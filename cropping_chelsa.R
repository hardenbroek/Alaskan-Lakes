# Function file for use in the Alaskan Lakes project
library(terra)
library(abind)
library(ncdf4)

filepath <- 'Data/rsds'
newfilepath <- 'Data/rsds/chelsa_cropped/'
# Need a function for combining the Chelsa data into nc formatted arrays
# List of file paths to the tif files we need to combine
file_paths <- list.files(path = filepath, pattern = "\\.tif$", full.names = TRUE) 
n_files <- length(file_paths)


# set cropping coordinates for a bounding box around the lakes of interest
al_extent <- ext(-170,-130,55,75)


print('Reading..')
for (i in 2:n_files) {
    next_rast <- rast(file_paths[i])  # Read the GeoTIFF file
    base_name <- tools::file_path_sans_ext(basename(file_paths[i]))
    fname <- paste0(base_name,"_cropped.tif")
    cropped_rast <- crop(next_rast, al_extent)
    print(fname)
    writeRaster(cropped_rast,filename = file.path(newfilepath,fname),overwrite=TRUE)
}

## for testing:
next_rast <- rast(file_paths[1])
cropped_rast <- crop(next_rast,al_extent)
plot(cropped_rast)
