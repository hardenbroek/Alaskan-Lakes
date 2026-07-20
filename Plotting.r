# Plotting paleo time series data (CHELSA adjusted vs. original)

source("./trace_chelsa_scripts.R")

method = "additive"
variable = "TSMN"
# Load in the data
paleo_adjusted <- read.csv(paste0("Data/Adjusted_TraCE_for_lake_coords/TraCE",variable,method,"_adjusted_at_lakes.csv"))

paleo_orig <- read.csv(paste0("Data/TraCE",variable,"_at_lakes.csv"))


steps <- seq(1, length(paleo_orig), by = 500)

lake_names <- c("E5 Oil Spill (A30)",
                "Woody bottom pond",
                "lake Ruppert",
                "lake Quartz",
                "lake Jan",
                "Clarence Lake",
                "Deadman Lake")

# Loop through each lake and plot the time series directly
for (i in 1:nrow(paleo_orig)) {
    for (ii in 1:4){#(length(steps)-1)) {
        # Extract the time series for the current lake (i-th row)
        original_ts <- paleo_orig[i, steps[ii]:steps[ii + 1]]
        adjusted_ts <- paleo_adjusted[i, steps[ii]:steps[ii + 1]]
        
        # Plot the original data
        png(paste0(lake_names[i],"_",method,"_",variable,"_t:",steps[ii],":",steps[ii+1],"plot.png", sep = ""))  # Save the plot to a PNG file
        plot(original_ts, col = "blue",
            main = paste("Lake", i), 
            ylim = range(c(original_ts, adjusted_ts)))  # Set y-axis range to encompass both series
        lines(adjusted_ts, col = "red")  # Add the adjusted time series
        legend("topright", legend = c("Original", "Adjusted"), 
                col = c("blue", "red"), lty = 1)  # Add a legend
        dev.off()  # Close the PNG device
    }
}