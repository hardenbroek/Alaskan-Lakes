# Function file for use in the Alaskan Lakes project
library(terra)
library(abind)
library(ncdf4)``

# Need a function for combining the Chelsa data into nc formatted arrays
geotiffs_to_nc <- function(filepath){
    # List of file paths to the tif files we need to combine
    file_paths <- list.files(path = filepath, pattern = "\\.tif$", full.names = TRUE) 
    n_files <- length(file_paths)

    # Initialize a raster stack with first file in it
    raster_stack <- rast(file_paths[1])

    print('creating combined array')
    combined_array <- as.array(raster_stack)

    print('files combined. Now creating nc file')
    # Define dimensions
    n_time <- dim(combined_array)[3]
    n_height <- dim(combined_array)[1]
    n_width <- dim(combined_array)[2]

    # Create a NetCDF file
    nc_file <- nc_create("combined_data.nc", 
                         list(ncdim_def("time", n_time),
                              ncdim_def("height", n_height),
                              ncdim_def("width", n_width)))

    # Define variable
    nc_var <- ncvar_def("parameter", "units", 
                         list(nc_dim("time"), nc_dim("height"), nc_dim("width")))

    print('writing to file')
    # Put the variable into the file    
    ncvar_put(nc_file, nc_var, combined_array)

    # Close the NetCDF file
    nc_close(nc_file)
}


# main:
geotiffs_to_nc(filepath = 'Data/chelsa_cropped/')