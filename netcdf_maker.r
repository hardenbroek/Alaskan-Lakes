# A script to convert csv information to netCDF format
library(terra)
library(ncdf4)
library(stringr)
source("./trace_chelsa_scripts.R")


# Read csv:
variable <- "RELHUM"
units <- "K"
method <- "additive"
mv <- NaN
longname <- "Relative Humidity"

data <- read.csv(paste0("./Data/Adjusted_TraCE_for_lake_coords/TraCE_",variable,"_",method,"_adjusted_at_lakes.csv"))


# Load time:
fname <- "./Data/TraCE-21K-II.monthly.FSDS.nc"
file <- nc_open(fname)
time <- ncvar_get(file, "time")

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

lake_names <- c("E5_OilSpill_A30",
                "Woodybottompond",
                "lakeRuppert",
                "lakeQuartz",
                "lakeJan",
                "ClarenceLake",
                "DeadmanLake")

# load reference file:
ncfile <- nc_open("/Users/administrator/Documents/Alaskan_Lakes/tasmin14_endgoalformat.nc")

# make new nc file
i=1
#for (i in 1:length(lake_names)){

    fname_new <- paste0("TraCE_",variable,"_",method,"_",lake_names[i])
    lon <- ncdim_def("longditude", "degrees_east", coords_df[i,1])
    lat <- ncdim_def("latitude",  "degrees_north", coords_df[i,2])

    time <- ncdim_def("time", "ka BP", time)

    var <- ncvar_def(variable, units, list(lon, lat, time), longname, mv)

    ncnew <- nc_create(fname_new, list(var))
    
    ncvar_put(ncnew, var, data[i,1:length(data)])

    nc_close(ncnew)
#}