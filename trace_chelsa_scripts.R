# This scripts file includes the following functions
#
# delta_get
# 
# This takes an observation and model reference vectors with corresponding
# time series and has optional arguments for a method and method parameters.
# It will calculate a delta value (difference) between the two inputs.
#
#
# delta_apply
#
# This function assumes you have a delta value such as one calculated by
# the delta_get function, and applys this to a time series to be adjusted.
# It takes the delta and a time series to be adjusted as an input, with optional
# inputs for the method to use and method parameters.
#
#
# extract_trace
#
# This function is intended to extract data from a set of locations and time
# points.
# It expects a netCDF file as an input and is designed to work with the
# TraCE dataset. It then takes coordinates for locations (lat,lon) where the
# data is needed and an optional elevation argument, then a start time and
# end time to determine the periods from which the data is wanted.


# Delta change function
delta_get <- function(obs_ref,
                      mod_ref,
                      method,
                      shape_weibull = 1,
                      shape_beta = 1,
                      scale_weibull = 1) {
  if (!method %in% c("additive",
                     "multiplicative",
                     "multiplicative_weibull",
                     "multiplicative_beta")) {
    stop("Invalid method. Choose from 'additive', 'multiplicative',
         'multiplicative_weibull', or 'multiplicative_beta'.")
  }
  # Compute the delta change between observation and model for reference period)
  delta <- switch(method,
                  "additive" = obs_ref - mod_ref,
                  "multiplicative" = obs_ref / mod_ref,
                  "multiplicative_weibull" = {
                    obs_ref_weibull <- qweibull(as.numeric(obs_ref),
                                                shape_weibull,
                                                scale_weibull)
                    mod_ref_weibull <- qweibull(as.numeric(mod_ref),
                                                shape_weibull,
                                                scale_weibull)
                    obs_ref_weibull / mod_ref_weibull
                  },
                  "multiplicative_beta" = {
                    obs_ref_beta <- qbeta(as.numeric(obs_ref),
                                          shape_beta,
                                          shape_beta)
                    mod_ref_beta <- qbeta(as.numeric(mod_ref),
                                          shape_beta,
                                          shape_beta)
                    obs_ref_beta / mod_ref_beta
                  })

  return(delta)
}

delta_apply <- function(delta,
                        mod_future,
                        method,
                        shape_weibull = 1,
                        shape_beta = 1,
                        scale_weibull = 1) {
  if (length(delta) > 1) {
    delta <- mean(as.numeric(delta))
  }
  # Apply the delta change to the future modelled value
  mod_future_adjusted <- switch(method,
                                "additive" = mod_future + delta,
                                "multiplicative" = mod_future * delta,
                                "multiplicative_weibull" = pweibull(qweibull(as.numeric(mod_future), shape_weibull, scale_weibull) * delta, shape_weibull, scale_weibull),
                                "multiplicative_beta" = pbeta(qbeta(as.numeric(mod_future), shape_beta, shape_beta) * delta, shape_beta, shape_beta))
  return(mod_future_adjusted)
}

extract_trace <- function(fname, coords, elevation = 0, timestart, timecount, variable) {

  ncfile <- nc_open(fname)

  # extract latitude and longditude and elevation if it exists
  dims <- names(ncfile$dim)
  if ("lev" %in% dims) {
    elev <= TRUE
    lev <- ncvar_get(ncfile, "lev")
  } else {
    elev <- FALSE
  }
  lat <- ncvar_get(ncfile, "lat")
  lon <- ncvar_get(ncfile, "lon")

  # preallocate dataframe to store results
  trace_lakes <- data.frame((matrix(ncol=timecount,nrow = 0)))
  # Find the closest coordinates from the TraCE data:
  for (i in 1:length(coords$lon)) {
    # Find the index of the closest latitude
    lat_index <- which.min(abs(lat - coords$lat[i]))
    # Find the index of the closest longitude
    lon_index <- which.min(abs(lon - coords$lon[i]))
    if (elev) {
      # Find the index of the closest elevation
      elev_index <- which.min(abs(lev - elevation[i]))
      # start point (lon, lat, time)
      tstart <- c(lon_index, lat_index, elev_index, timestart)
      # the number to read from the start point.
      count <- c(1, 1, 1, timecount)
    } else {
      tstart <- c(lon_index, lat_index, timestart)
      # the number to read from the start point.
      count <- c(1, 1, timecount)
    }


    # this will need to be for the lon and lat closest to Alaska, and the
    # time point closest to 1980, 264600 is the number of time steps,
    # 240 months should take this back to 1980, as we want 1980:2000 to get
    # the time period that is comparible to the CHELSA
    # NB: we want the highest 'lev' as the highest pressure is
    # the lowest elevation (about 60m?)

    trace_lakes[i, ] <- ncvar_get(ncfile,
                                  variable,
                                  start = tstart,
                                  count = count)

  }
  # Add an ID column to match the dataframe produced by terra::extract on CHELSA
  trace_lakes <- cbind(ID = rep(1:length(coords$lon)), trace_lakes)
  nc_close(ncfile)
  return(trace_lakes)
}
