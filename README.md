# Alaskan Lakes

Adjusting paleo climate data to closer match different lakes in Alaska, to be used as an input to a larger climate model for estimating methane emmissions.

## About

The overall project is looking at methane emissions from lakes in Alaska, with an interest in comparisons between lakes and how the emissions have changed over time.
This part of the project is to generate modified climate variables that can be used as inputs to a larger model of methane emissions, where the modified variables account in some form for the geographic variation by bias correcting them using fine grained data. 

The R code this is based on was from Dirk Karger

### Project Team

| Name  | Role | Affiliation
| ------------- | ------------- | ------------- |
| Maarten van Hardenbroek  | PI | Newcastle University (formerly)  |
| Frances Turner | RSE  | Newcastle Universtiy  |

### Handover notes

The Chelsa.R code currently runs, expecting the variable of interest to be set and to be pointed to the relevant TraCE netCDF file, and a folder containing the relevant CHELSA data. 
It produces adjusted TraCE data for the full paleo timescale of the TraCE simulation, corrected based on a comparison of the CHELSA data and the corresponding TraCE time points for coordinates closest to the lakes of interest. 

Next Steps:
- Check Chelsa units for precipitation, there seems to be an order of magnitude difference between Chelsa and TraCE when converting according to the recorded units.
- troubleshoot the netcdf_maker.r script to convert the csv files into a netCDF input. 
This script is set up but currently producing errors. 
- There is a strange issue with TraCE SNOW/WIND data where there are NaNs above 63.075 lat. Current workaround was to run with the highest possible lat, but further investigation would be good. Potentiallty re-downloading TraCE SNOW/WIND to sanity check, or contacting the researchers involved in creating the data to ask if they are aware of this. 
- Issue #5, plotting the comparison of paleo vs adjusted paleo data. Have saved files for the non-adjusted TraCE at lakes in the same csv format as the adjusted ones, but there is an issue with the plotting script (Plotting.r) as the data is so large it is difficult to render. Attempted to chunk it up and plot in sections but this is not yet working - possibly just needs the chunk size tuning? There may be better ways to visualise this. 


## Getting Started

### Prerequisites

- R
- R libraries:
  - terra
  - abind
  - ncdf4

### Installation

Install R if you don't have it. 
Clone the repo
`git clone ...`

### Running Locally

How to run the application on your local system. 
`cd` into repository folder from command line.
Make sure the data to be processed is in a Data subdirectory.
First, crop the CHELSA tif files using cropping_chelsa.R
Then update variables in the CHELSA.R file to point to the relevant TraCE file, and relevant CHELSA folder, and the variable name of interest (using TraCE syntax).
Run `Rscript CHELSA.R`
This should produce a csv file of adjusted data, in the form lakes x time.
Additionally, figures comparing the TraCE, CHELSA and adjusted TraCE will be produced for each lake. 

### Main Branch
Protected and can only be pushed to via pull requests. It should be considered stable and a representation of production code.

### Dev Branch
Should be considered fragile; code should compile and run, but features may be prone to errors.

### Feature Branches
A branch per feature that is being worked on.

https://nvie.com/posts/a-successful-git-branching-model/

