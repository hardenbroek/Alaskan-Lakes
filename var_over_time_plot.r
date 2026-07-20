# script to plot data over time for the Chelsa data

library(terra)
library(ncdf4)
library(ggplot2)
#library(dplyr)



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

coords <- vect(coords)
file_path <- './Data/chelsa_cropped_nc/'

file_list <- list.files(path=file_path)

# Extract year and month as a sortable string "YYYY-MM"
dates <- gsub(".*_(\\d{2})_(\\d{4})_V.*\\.nc$", "\\2-\\1", file_list)

# Sort files by the extracted sortable date
file_list <- file_list[order(dates)]

# Print sorted list
print(file_list)


dat_list <- list()
i = 1

for(file in file_list){
    
    # need to get the order right
    fname <- paste0(file_path,file)
   
    nc_file <- rast(fname)
    dat <- extract(nc_file, coords)
    dat_list[[i]] <- dat
    i <- i+1        
}



years <-1980:2018

# Add the years as a column
combined_data <- do.call(rbind, lapply(seq_along(dat_list), function(i) {
  df <- dat_list[[i]]
  df$Year <- years[i]  # Add the year as a new column
  return(df)
}))


# Reshape the data to long format
library(reshape2)
combined_long <- melt(combined_data, id.vars = c("Year", "ID"), variable.name = "Variable", value.name = "Value")

# Plotting with ggplot2
library(ggplot2)
ggplot(combined_long, aes(x = Year, y = Value, color = ID)) +
  geom_line() +
  geom_point() +
  labs(title = "Comparison of rel humidity over time Chelsa",
       x = "Year", y = "hurs") +
       facet_wrap(~ ID, nrow = 4) +  # Create subplots for each ID
  theme_minimal() +
  theme(legend.position = "none")  # Remove legend if not needed
