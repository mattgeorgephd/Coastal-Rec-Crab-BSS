# renv's start-up check is switched off: it compares the library with what renv guesses the scripts use, and so
# calls this project "out-of-sync" for packages the lock holds on purpose (and scans 16,000 files to do it).
# setup_environment.R checks every installed version against renv.lock instead.
options(renv.config.synchronized.check = FALSE)
source("renv/activate.R")
