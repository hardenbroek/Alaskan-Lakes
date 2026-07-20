#!/bin/bash

for tiff in Data/chelsa_cropped/*.tif; do
    base_name=$(basename "$tiff" .tif)

    nc_file="${base_name}.nc"

    echo gdal_translate -of netCDF "$tiff" "$nc_file"

done

cdo mergetime *.nc CHELSA_hurs_1980-2018.nc