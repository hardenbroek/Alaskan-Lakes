# script to plot data over time for the Chelsa and TraCE data
#
# Ideally want subplots for each lake, with the values over
# time compared and a legend showing which value is which

library(terra)
library(ncdf4)
library(ggplot2)
library(reshape2)
library(tidyr)
library(dplyr)
library(stringr)

extract_trace <- function(fname, coords, timestart, timecount) {

  ncfile <- nc_open(fname)
  lev <- ncvar_get(ncfile, "lev")
  # the number to read from the start point.
  count <- c(1, 1, 1, timecount)
  #time <- ncvar_get(ncfile, "time", start = 264360, count = 240)

  # extract latitude and longditudes
  lat <- ncvar_get(ncfile, "lat")
  lon <- ncvar_get(ncfile, "lon")

  # preallocate dataframe to store results
  trace_lakes <- data.frame((matrix(ncol=timecount,nrow = 0)))
  # Find the closest coordinates from the TraCE data:
  for (i in 1:length(coords$lon)) {
    # Find the index of the closest latitude
    lat_index_t <- which.min(abs(lat - coords$lat[i]))
    # Find the index of the closest longitude
    lon_index_t <- which.min(abs(lon - coords$lon[i]))

    # start point (lon, lat, time)
    tstart <- c(lon_index_t, lat_index_t, dim(lev), timestart)
    # this will need to be for the lon and lat closest to Alaska, and the 
    # time point closest to 1980, 264600 is the number of time steps, 
    # 240 months should take this back to 1980, as we want 1980:2000 to get 
    # the time period that is comparible to the CHELSA
    # NB: we want the highest 'lev' as the highest pressure is 
    # the lowest elevation (about 60m?)

    trace_lakes[i, ] <- ncvar_get(ncfile, "RELHUM", start = tstart, count = count)

  }
  # Add an ID column to match the dataframe produced by the terra::extract on CHELSA
  trace_lakes <- cbind(ID = rep(1:7),trace_lakes)
  nc_close(ncfile)
  
  return(trace_lakes)
}


# Read in the coordinates:
coords <- data.frame(lon = c(-149.458,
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

coords_vect <- vect(coords)

filenames_chelsa <- "Data/chelsa_cropped"
chelsa <- list.files(filenames_chelsa,
                     full.names = TRUE,
                     pattern = ".tif$")

date_info <- str_extract(chelsa, "(\\d{2})_(\\d{4})")
year_month_combined <- gsub("(\\d{2})_(\\d{4})", "\\2_\\1", date_info)  # Create "YYYY_MM"
# Sort the filenames based on the "YYYY_MM" combined string
sorted_chelsa <- chelsa[order(year_month_combined)]

chelsa_rast <- rast(sorted_chelsa)
chelsa_lakes <- terra::extract(chelsa_rast, coords_vect)

fname <- "Data/TraCE-21K-II.monthly.RELHUM.nc"
trace_lakes <- extract_trace(fname, coords, timestart = 264337, timecount = 263)

# now need to create a list of size 7x240. This should give us 1x240 for each loop
plot_data <- data.frame()

# remove the ID column
chelsa_lakes <- chelsa_lakes[, !names(chelsa_lakes) %in% "ID"]
trace_lakes <- trace_lakes[, !names(trace_lakes) %in% "ID"]

# Convert data1 into a tidy data frame
data1_long <- trace_lakes %>%
  mutate(location = rownames(trace_lakes)) %>%
  gather(key = "time", value = "Relative_Humidity", -location) %>%
  mutate(time = rep(1:ncol(trace_lakes), each = nrow(trace_lakes)),
         dataset = "TraCE")
  mutate(location = factor(location, levels = paste0("Lake", as.character(1:7))))

# Convert data2 into a tidy data frame
data2_long <- chelsa_lakes %>%
  mutate(location = rownames(chelsa_lakes)) %>%
  gather(key = "time", value = "Relative_Humidity", -location) %>%
  mutate(time = rep(1:ncol(chelsa_lakes), each = nrow(chelsa_lakes)),
         dataset = "CHELSA")
  mutate(location = factor(location, levels = paste0("Lake", as.character(1:7))))

head(data1_long)
head(data2_long)
# Ensure consistent column names (to avoid errors when binding)
# If necessary, ensure both data frames have the same structure (time, value, location, dataset)
# We need to ensure the 'location' and 'dataset' columns are correctly added
data1_long <- data1_long %>%
  select(location, time, Relative_Humidity, dataset)

data2_long <- data2_long %>%
  select(location, time, Relative_Humidity, dataset)

# Combine the data from both datasets
plot_data <- dplyr::bind_rows(data1_long, data2_long)

# Convert the location column to a factor for consistent ordering
plot_data$location <- factor(plot_data$location, levels = paste("Location", 1:7))

png("relhum_bylake_CHELSAvsTraCE.png")
# Plot using ggplot2
ggplot(plot_data, aes(x = time, y = value, color = dataset)) +
  geom_line() +
  facet_wrap(~location, scales = "free_y") +   # Creates separate subplots for each location
  labs(title = "Comparison of Two Datasets Over Time",
       x = "Time",
       y = "Value") +
  theme_minimal() +
  theme(legend.position = "top")  # Adjust legend position
dev.off()