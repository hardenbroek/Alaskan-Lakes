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


filenames_chelsa <- "Data/wind/chelsa_cropped" #"Data/RELHUM/chelsa_cropped"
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

# These two variables, wind and snow, have NANs in some coordinates:
if (variable == "WIND" || variable == "SNOW"){
  coords_df[1:5, 2] <- 63.075 # closest to the boundry before the NaNs
}

hurs_ref <- extract_trace(fname,
                          coords_df,
                          lakes_elevation,
                          timestart = 264337,
                          timecount = 263,
                          variable = variable)

hurs_paleo <- extract_trace(fname,
                            coords_df,
                            lakes_elevation,
                            timestart = 263837,
                            timecount = 500,
                            variable = variable)

coords <- vect(coords_df)

hurs_cur <- extract(chelsa_rast, coords)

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
  #Convert to seconds:
  months_adjust <- months_adjust*86400
  # NB: can't just apply element wise so need to do to each row:
  for (i in 1:length(lake_names)){
    hurs_cur[i,1:length(hurs_cur)] <- hurs_cur[i,1:length(hurs_cur)] / months_adjust
  }
}

if (variable == "FSDS"){
  hurs_cur <- hurs_cur / 0.0864
}

scale = 1000
chelsa_scale = 1

hurs_cur <- hurs_cur[1:7,2:length(hurs_cur)] * chelsa_scale 
hurs_ref <- hurs_ref[1:7,2:length(hurs_ref)] * scale
hurs_paleo <- hurs_paleo[1:7,2:length(hurs_paleo)] * scale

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

# may want to do this with using /max to be safer? But might over normalise?

# Initialize a dataframe to store the results
deltas <-  data.frame(matrix(ncol = ncol(hurs_cur), nrow = 0))
adjusted_values <- data.frame(matrix(ncol = ncol(hurs_paleo), nrow = 0))
method <- "multiplicative" 
# You can change this to the desired method
#
# Options:
# additive
# multiplicative
# multiplicative_beta
# multiplicative_weibull


# Loop over each row and apply the delta_change function
for (i in 1:length(coords_df$lat)) {
  deltas[i, ] <- delta_get(
    obs_ref = hurs_cur[i, ],
    mod_ref = hurs_ref[i, ],
    method = method
  )
  # if the reference contains a zero value then INFs can appear, need to deal with these
  # This should not happen for the additive method, so just for multiplicative
  # Therefore if INF replace with 1, that way you are not changing the paleo value
  # as multiplying it by 1 will keep it the same
  deltas[deltas == Inf] <- 1

  adjusted_values[i,] <- delta_apply(
    delta = deltas[i,],
    mod_future = hurs_paleo[i,],
    method = method
  )
  plot_list <- list(as.numeric(hurs_cur[i,]),
    as.numeric(hurs_ref[i, ]),
    as.numeric(hurs_paleo[i, ]),
    as.numeric(adjusted_values[i, ])
  )
  png(paste0(variable,lake_names[i],"_",method,".png"))
  # check the results:
  boxplot(plot_list, 
          names = c("CHELSA","TraCE'79-Y2K","TraCE paleo","Paleo adjusted"),
          main = paste("Boxplot for",lake_names[i]),
          xlab = "Datasets",
          ylab = paste("Normalised",variable))
  dev.off()
}

# code to adjust the whole paleo dataset
# As it is massive, doing this line by line and then saving as csv
full_paleo <- extract_trace(fname,
                            coords_df,
                            lakes_elevation,
                            timestart = 1,
                            timecount = 264600,
                            variable = variable)

if (variable == "WIND" || variable == "SNOW"){
  full_paleo[1:5,1:length(full_paleo)] <- full_paleo[7,1:length(full_paleo)]
}
full_paleo <- full_paleo*scale

adjusted_full <- data.frame(matrix(ncol=ncol(full_paleo), nrow = 0))
for (i in 1:length(coords_df$lat)) {
  adjusted_full[i,] <- delta_apply(
    delta = deltas[i, ],
    mod_future = full_paleo[i, ],
    method = method
  )
}

write.csv(adjusted_full*1/scale,
          paste0("TraCE",variable, method, "_adjusted_at_lakes.csv"),
          row.names = FALSE)