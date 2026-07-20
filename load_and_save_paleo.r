# Script to load and save full paleo trace data for the lakes for 
# different variables in order to save RAM for paleo comparison plots!
# load the package
library(terra)
library(ncdf4)
library(stringr)
source("./trace_chelsa_scripts.R")

variable = "WIND"

fname <- paste0("Data/TraCE-21K-II.monthly.",variable,".nc")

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


lakes_elevation <- c(803,
                     265,
                     238,
                     290,
                     482,
                     870,
                     934)



full_paleo <- extract_trace(fname,
                            coords_df,
                            lakes_elevation,
                            timestart = 1,
                            timecount = 264600,
                            variable = variable)


if (variable == "WIND" || variable == "SNOW"){
  full_paleo[1:5,1:length(full_paleo)] <- full_paleo[7,1:length(full_paleo)]
}

write.csv(full_paleo,
          paste0("TraCE",variable,"_at_lakes.csv"),
          row.names = FALSE)