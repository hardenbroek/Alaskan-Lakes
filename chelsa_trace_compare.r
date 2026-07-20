# load the package
library(terra)
library(ncdf4)
library(stringr)
source("./trace_chelsa_scripts.R")

# NB: need to get the TraCE hurs data for the closest location to the
# lakes for the time period corresponding roughly to the CHELSA period
# 1980:2018.TraCE data seems to only go up to 2000AD so I will need to
# compare for the period from 1980-2000. This will be the mod_ref, then
# need to repeat the data points seven times to match the 7xtime vector
# from Chelsa
# The Chelsa points will be obs_ref
# Then initially use the rest of the TraCE hurs as the mod_future/paleo.
#
# Then use the delta value to transform the other TraCE variables from 1
# data point to 7 for the lakes


filenames_chelsa <- "Data/Precipitation/chelsa_cropped" #"Data/RELHUM/chelsa_cropped"
chelsa <- list.files(filenames_chelsa,
                     full.names = TRUE,
                     pattern = ".tif$")

date_info <- str_extract(chelsa, "(\\d{2})_(\\d{4})")
year_month_combined <- gsub("(\\d{2})_(\\d{4})", "\\2_\\1", date_info)
# Sort the filenames based on the "YYYY_MM" combined string
sorted_chelsa <- chelsa[order(year_month_combined)]
# get CHELSA data up to the end of the year 2000 to match with the TraCE data
chelsa_rast <- rast(sorted_chelsa[1:263])

coords_df <- data.frame(lon = c(-149.458,
                                -154.231,
                                -152.244,
                                -145.819,
                                -143.5502,
                                -147.8108158,
                                -148.2650006),
                        lat = c(68.642,
                                67.076,
                                67.071,
                                64.1217,
                                63.3353,
                                62.6783751,
                                63.00591959))

lake_names <- c("E5 Oil Spill (A30)",
                "Woody bottom pond",
                "lake Ruppert",
                "lake Quartz",
                "lake Jan",
                "Clarence Lake",
                "Deadman Lake")

lakes_elevation <- c(803,
                     265,
                     238,
                     290,
                     482,
                     870,
                     934)

variable <- "SNOW"
fname <- paste0("Data/TraCE-21K-II.monthly.",variable,".nc") #"Data/RELHUM/TraCE-21K-II.monthly.RELHUM.nc"

hurs_ref <- extract_trace(fname,
                          coords_df,
                          lakes_elevation,
                          timestart = 264337,
                          timecount = 263,
                          variable = variable)



coords <- vect(coords_df)

hurs_cur <- extract(chelsa_rast, coords)

# These two variables, wind and snow, have NANs in some coordinates:
if (variable == "WIND" || variable == "SNOW"){
  hurs_ref[1:5,1:length(hurs_ref)] <- hurs_ref[7,1:length(hurs_ref)]
}

# adjust values according to distribution (e.g. a beta needs 0-1 and not 1-100)
# NB: remember to check units!
# NB: for precipitation, need to convert units for chelsa to kg/m2/s

if (variable == "PRECT" || variable == "SNOW"){
  months <- c(31,28,31,30,31,30,31,31,30,31,30,31)
  leapmonths <- c(31,29,31,30,31,30,31,31,30,31,30,31)

  months_adjust <- numeric(0)

  years <- 1979:2000
  # Leap years between 1979 and 2000
  for (year in years){
    if ((year %% 4 == 0 && year %% 100 != 0) || (year %% 400 == 0)){
      months_adjust <- c(months_adjust, leapmonths)
    } else {
      months_adjust <- c(months_adjust, months)
    }
  }
  # Need to make sure the months adjust is the same size as hurs_cur, which should be from feb 1979 to the end of 2000
  # So cut out the months not needed:
  months_adjust <- months_adjust[2:length(months_adjust)]
  hurs_cur <- hurs_cur / (months_adjust * 86400)
}

if (variable == "FSDS"){
  hurs_cur <- hurs_cur / 0.0864
}

scale = 0.0001
chelsa_scale = 0.0001

# remove indexes (first column) and scale
hurs_cur <- hurs_cur[1:7,2:length(hurs_cur)] * chelsa_scale 
hurs_ref <- hurs_ref[1:7,2:length(hurs_ref)] * scale

if (variable == "SNOW") {
  # need to load temp data and threshold off that
  filenames_chelsa <- "Data/tas/chelsa_cropped" #"Data/RELHUM/chelsa_cropped"
  chelsa <- list.files(filenames_chelsa,
                      full.names = TRUE,
                      pattern = ".tif$")

  date_info <- str_extract(chelsa, "(\\d{2})_(\\d{4})")
  year_month_combined <- gsub("(\\d{2})_(\\d{4})", "\\2_\\1", date_info)
  # Sort the filenames based on the "YYYY_MM" combined string
  sorted_chelsa <- chelsa[order(year_month_combined)]
  # get CHELSA data up to the end of the year 2000 to match with the TraCE data
  chelsa_rast <- rast(sorted_chelsa[1:263])
  tas <- extract(chelsa_rast, coords)
  tas <- tas[2:length(tas)]
  hurs_cur[tas > 2730] <- 0 # using 2730 as 273 is the freezing point in K and this seems to be K*10?
}

# Plot:

# Loop through each row and save the plot as a PNG file
for(i in 1:nrow(hurs_cur)) {
  # Extract the i-th row from both df1 and df2
  x <- hurs_cur[i, ]
  y <- hurs_ref[i, ]
  
  # Create a filename for each plot (e.g., "plot_row_1.png")
  filename <- paste("lake", lake_names[i],"_",variable,".png", sep="")
  
  # Open a PNG device to save the plot
  png(filename = filename, width = 800, height = 600)  # You can adjust width and height
  
  # Create the plot for the i-th row of df1 vs the i-th row of df2
  plot(x, y, 
       type="line",           # "o" means both points and lines
       col="blue",         # Line color
       xlab="df1 values",  # X-axis label
       ylab="df2 values",  # Y-axis label
       main=paste(lake_names),  # Title
       xlim=c(min(c(x, y)), max(c(x, y))),  # Set x-limits based on the data
       ylim=c(min(c(x, y)), max(c(x, y)))   # Set y-limits based on the data
  )
  
  # Close the PNG device, saving the plot to file
  dev.off()
  
  # Optional: Print a message to let you know the plot was saved
  cat("Saved plot for row", i, "as", filename, "\n")
}