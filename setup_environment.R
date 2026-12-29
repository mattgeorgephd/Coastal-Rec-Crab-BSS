# -----------------------------------------------------------------------------
# Part of Coastal-Rec-Crab-BSS: recreational Dungeness crab creel estimation
# for Grays Harbor / Westport (WDFW).
# Copyright (C) 2024-2026 Washington Department of Fish and Wildlife.
#
# Adapted from CreelEstimates, the WDFW freshwater creel estimation framework:
#   https://github.com/dfw-wa/CreelEstimates   (licensed GPL-3.0).
# Substantial portions of the methodology, structure, and R/Stan code originate
# in CreelEstimates and remain (C) their authors under GPL-3.0; changes for
# recreational crab are by WDFW.
#
# This program is free software: you can redistribute it and/or modify it under
# the terms of the GNU General Public License, version 3, as published by the Free
# Software Foundation. It is distributed WITHOUT ANY WARRANTY; without even the
# implied
# warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
# General Public License for more details. You should have received a copy of
# the GNU General Public License along with this program (see the LICENSE file);
# if not, see <https://www.gnu.org/licenses/>.
# -----------------------------------------------------------------------------
###############################################################################
# setup_environment.R        ONE COMMAND THAT SETS A COMPUTER UP TO RUN THE MODEL
#
# WHAT YOU NEED FIRST (one request to IT): three programs, each installed the normal way.
#   R 4.6.2 for Windows   required. This script does not install R.
#   RStudio               needed to write the report: it brings pandoc, which nothing else here installs.
#   Git for Windows       to clone the repository, to update it, and so a run's manifest records its commit.
# If IT is at the machine anyway, ask for Rtools 4.5 with its defaults (C:\rtools45) as well: step 2
# below installs it otherwise, and on some machines that needs administrator rights.
# This script does the rest and tells you, at the end, READY or what is wrong.
# (Until 2026-12-29 this header asked IT for R alone and "nothing else"; a computer with only R has no
# pandoc and no git, CHANGE_REGISTER B103.)
#
# HOW TO RUN IT
#   RStudio:   open Coastal-Rec-Crab-BSS.Rproj, then in the Console:   source("setup_environment.R")
#   terminal:  in the repository folder:                                Rscript setup_environment.R
#   Add  --quick  (terminal) or set  BSS_SETUP_QUICK=1  to skip compiling the two Stan programs and
#   the regression harness (about ten minutes); the first model run then does the compiling.
#   Run it again any time: every step checks before it acts, so a second run changes nothing.
#
# WHAT IT DOES, IN ORDER
#   1. Checks that this is R 4.6 and that R was started in the repository folder.
#   2. Windows only: checks for Rtools 4.5 (the C++ compiler Stan needs every time it builds a model)
#      and, if it is missing, downloads the installer from CRAN and runs it with its defaults.
#   3. Installs the exact package versions in renv.lock into the project's own library
#      (renv::restore). They come as ready-built files from one dated snapshot of CRAN
#      (packagemanager.posit.co/cran/2026-09-01), so nothing is compiled and nothing can drift.
#   4. Checks every installed version against renv.lock.
#   5. Builds and samples a three-line Stan program: the compiler and rstan work together.
#   6. Checks pandoc, which the report needs (RStudio brings its own), and git. Neither is installed
#      here. Without pandoc the last line says READY and that the model must be run from RStudio.
#   7. Unless --quick: compiles the two model programs and runs the regression harness.
#   It writes setup_report.txt (what was found, and sessionInfo) beside this file.
#
# WHAT IT DOES NOT DO. It does not install R, RStudio or Git (IT does), it does not change R's own library, and
# it does not touch run_config.R or any input. CHANGE_REGISTER D59 and B92 are the record of why
# the set-up is shaped this way; README, "Setting up R", is the same protocol in prose.
###############################################################################
local({
  LOCK_R <- "4.6"; RTOOLS <- "45"; RTOOLS_DIR_URL <- "https://cran.r-project.org/bin/windows/Rtools/rtools45/files/"
  args <- commandArgs(trailingOnly = TRUE)
  quick <- "--quick" %in% args || nzchar(Sys.getenv("BSS_SETUP_QUICK"))
  res <- list(); pandoc_ok <- TRUE   # step 6 sets pandoc_ok; until then the verdict does not mention it
  note <- function(step, ok, detail) { res[[length(res) + 1L]] <<- data.frame(step = step, ok = ok, detail = detail, stringsAsFactors = FALSE)
    cat(sprintf("[%s] %s: %s\n", if (isTRUE(ok)) " ok " else if (is.na(ok)) "note" else "STOP", step, detail)) }
  finish <- function() {
    tab <- do.call(rbind, res); bad <- tab[tab$ok %in% FALSE, , drop = FALSE]
    verdict <- if (nrow(bad)) sprintf("NOT READY: %d step(s) need attention (%s)", nrow(bad), paste(bad$step, collapse = "; ")) else if (quick) "READY (quick: the Stan programs compile on the first run)" else "READY"
    if (!nrow(bad) && !pandoc_ok) verdict <- paste0(verdict, ", FROM RSTUDIO ONLY (no pandoc was found, so a run started from a terminal cannot write its report; see step 6)")
    si <- tryCatch(utils::capture.output(print(utils::sessionInfo())), error = function(e) conditionMessage(e))
    try(writeLines(c(sprintf("setup_environment.R, %s", format(Sys.time(), "%Y-%m-%d %H:%M")), verdict, "",
                     sprintf("%-5s %-34s %s", ifelse(tab$ok %in% TRUE, "ok", ifelse(is.na(tab$ok), "note", "STOP")), tab$step, tab$detail), "", si), "setup_report.txt"), silent = TRUE)
    cat("\n==== ", verdict, " ====\n", sep = ""); if (nrow(bad)) cat(paste0("  ", bad$step, ": ", bad$detail, collapse = "\n"), "\n")
    cat("Details: setup_report.txt\n"); invisible(nrow(bad) == 0L)
  }
  stop_here <- function() { ok <- finish(); if (!interactive()) quit(save = "no", status = if (ok) 0L else 1L); invisible(ok) }

  # ---- 1. R and the folder -------------------------------------------------------------------
  if (!file.exists("renv.lock") || !file.exists("run_estimation.R")) {
    note("1 the repository folder", FALSE, sprintf("R is running in '%s', which is not the repository. Open Coastal-Rec-Crab-BSS.Rproj in RStudio (or cd to the folder) and run this again.", getwd())); return(stop_here()) }
  rv <- paste(R.version$major, strsplit(R.version$minor, ".", fixed = TRUE)[[1]][1], sep = ".")
  if (rv != LOCK_R) { note("1 the R version", FALSE, sprintf("this is R %s; the model is locked to R %s (renv.lock says 4.6.2). Ask IT for R 4.6.2 for Windows; the installers are kept at https://cran.r-project.org/bin/windows/base/old/", getRversion(), LOCK_R)); return(stop_here()) }
  note("1 the R version", TRUE, sprintf("R %s (%s)%s", getRversion(), R.version$platform, if (as.character(getRversion()) != "4.6.2") "; the lock was made on 4.6.2, any 4.6.x uses the same packages" else ""))
  if (grepl("OneDrive", normalizePath(getwd(), winslash = "/", mustWork = FALSE), ignore.case = TRUE))
    note("1 the folder is inside OneDrive", NA, "it works, but OneDrive syncs thousands of package files and long paths can fail. A folder outside OneDrive (for example C:/git/Coastal-Rec-Crab-BSS) is the safer place for the clone.")

  # ---- 2. the C++ compiler --------------------------------------------------------------------
  if (.Platform$OS.type == "windows") {
    rtools_home <- function() { h <- c(Sys.getenv(paste0("RTOOLS", RTOOLS, "_HOME")), paste0("C:/rtools", RTOOLS)); h <- h[nzchar(h)]
      h <- h[file.exists(file.path(h, "usr", "bin", "make.exe"))]; if (length(h)) h[1] else "" }
    if (!nzchar(rtools_home())) {
      cat("Rtools 4.5 was not found. Downloading its installer from CRAN (about 500 MB)...\n")
      got <- tryCatch({
        pg <- paste(readLines(RTOOLS_DIR_URL, warn = FALSE), collapse = " ")
        f <- regmatches(pg, gregexpr(paste0("rtools", RTOOLS, "-[0-9]+-[0-9]+\\.exe"), pg))[[1]]; if (!length(f)) stop("no installer is listed at ", RTOOLS_DIR_URL)
        exe <- file.path(tempdir(), sort(unique(f), decreasing = TRUE)[1]); old <- options(timeout = 3600); on.exit(options(old), add = TRUE)
        utils::download.file(paste0(RTOOLS_DIR_URL, basename(exe)), exe, mode = "wb", quiet = FALSE)
        cat("Running the Rtools installer with its defaults (C:\\rtools45). If Windows asks for permission, allow it.\n")
        system2(exe, c("/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART"), wait = TRUE); basename(exe) }, error = function(e) structure(conditionMessage(e), class = "err"))
      if (!nzchar(rtools_home())) { note("2 Rtools 4.5", FALSE, sprintf("could not be installed automatically (%s). Download %s (the file rtools45-<numbers>.exe), run it and accept the defaults, then run this script again. If Windows refuses, ask IT to install Rtools 4.5.", if (inherits(got, "err")) got else "the installer finished but C:/rtools45 is not there", RTOOLS_DIR_URL)); return(stop_here()) }
    }
    note("2 Rtools 4.5", TRUE, sprintf("found at %s", rtools_home()))
  } else {
    cc <- nzchar(Sys.which("make")) && (nzchar(Sys.which("g++")) || nzchar(Sys.which("clang++")))
    note("2 a C++ compiler", if (cc) TRUE else FALSE, if (cc) "make and a C++ compiler are on the PATH" else "not found: install the Xcode command-line tools (macOS: xcode-select --install) or build-essential (Linux), then run this again")
    if (!cc) return(stop_here())
  }

  # ---- 3. the packages, exactly as locked -----------------------------------------------------
  if (!requireNamespace("renv", quietly = TRUE) || !nzchar(Sys.getenv("RENV_PROJECT"))) {
    if (identical(tolower(Sys.getenv("RENV_ACTIVATE_PROJECT")), "false")) { note("3 renv", FALSE, "RENV_ACTIVATE_PROJECT=FALSE is set, which switches the project library off. Unset it and run this again."); return(stop_here()) }
    tryCatch(source("renv/activate.R"), error = function(e) NULL) }
  if (!requireNamespace("renv", quietly = TRUE)) { note("3 renv", FALSE, "renv could not be loaded. Check the internet connection (it is downloaded once) and run this again."); return(stop_here()) }
  options(renv.consent = TRUE)
  r <- tryCatch({ renv::restore(prompt = FALSE); TRUE }, error = function(e) conditionMessage(e))
  if (!isTRUE(r)) { note("3 the packages (renv::restore)", FALSE, sprintf("%s. The usual causes: no internet connection, or a proxy that blocks packagemanager.posit.co (ask IT to allow it). Run this again when fixed; what is already installed is kept.", substr(r, 1, 300))); return(stop_here()) }
  cat("\n"); note("3 the packages (renv::restore)", TRUE, sprintf("project library %s", .libPaths()[1]))

  # ---- 4. every version against the lock ------------------------------------------------------
  lk <- renv::lockfile_read("renv.lock")$Packages
  have <- vapply(names(lk), function(p) { d <- suppressWarnings(utils::packageDescription(p, lib.loc = .libPaths(), fields = "Version")); if (is.na(d)) "" else d }, character(1))
  want <- vapply(lk, function(x) x$Version, character(1)); off <- names(lk)[have != want]
  if (length(off)) { note("4 versions match renv.lock", FALSE, sprintf("%d of %d differ: %s. Run renv::restore() in a fresh R session in this folder, then this script again.", length(off), length(lk), paste(sprintf("%s %s (lock %s)", off, ifelse(nzchar(have[off]), have[off], "missing"), want[off])[seq_len(min(6, length(off)))], collapse = ", "))); return(stop_here()) }
  note("4 versions match renv.lock", TRUE, sprintf("all %d packages; rstan %s, StanHeaders %s", length(lk), have[["rstan"]], have[["StanHeaders"]]))

  # ---- 5. the compiler and rstan together -----------------------------------------------------
  toy <- tryCatch({ fit <- suppressWarnings(suppressMessages(rstan::stan(model_code = "parameters { real y; } model { y ~ normal(0, 1); }", iter = 400, chains = 2, refresh = 0, seed = 1)))
    y <- rstan::extract(fit)$y; if (length(y) == 400L && abs(stats::sd(y) - 1) < 0.25) TRUE else "the toy model sampled but its draws are not standard normal" }, error = function(e) conditionMessage(e))
  if (!isTRUE(toy)) { note("5 Stan builds and samples", FALSE, sprintf("%s. On Windows this is almost always Rtools: check that C:/rtools45 exists and restart R.", substr(toy, 1, 300))); return(stop_here()) }
  note("5 Stan builds and samples", TRUE, "a toy program compiled and sampled")

  # ---- 6. pandoc ------------------------------------------------------------------------------
  pd <- tryCatch(rmarkdown::pandoc_available("1.14"), error = function(e) FALSE)
  pandoc_ok <- isTRUE(pd)
  note("6 pandoc (for the report)", if (pd) TRUE else NA, if (pd) sprintf("version %s", as.character(rmarkdown::pandoc_version())) else "not found from this session. RStudio brings its own: if RStudio is not installed, ask IT for it; then run the model from RStudio (Source run_estimation.R). For a terminal run install pandoc or set RSTUDIO_PANDOC.")
  gt <- nzchar(Sys.which("git")); cl <- file.exists(".git")
  note("6 git", if (gt && cl) TRUE else NA, if (gt && cl) "found, and this folder is a clone" else paste0(if (!gt) "git was not found" else "this folder is not a git clone (a downloaded ZIP?)", ". The model runs without it, but a run's manifest then cannot record its commit or whether the files were as committed, and the folder cannot be updated with git pull. Ask IT for Git for Windows and clone the repository with it."))

  # ---- 7. the model programs and the harness --------------------------------------------------
  if (!quick) {
    rstan::rstan_options(auto_write = TRUE)
    for (f in list.files("02_stan_models", pattern = "\\.stan$", full.names = TRUE)) {
      t0 <- Sys.time(); m <- tryCatch({ suppressWarnings(suppressMessages(rstan::stan_model(f))); TRUE }, error = function(e) conditionMessage(e))
      note(sprintf("7 compile %s", basename(f)), isTRUE(m), if (isTRUE(m)) sprintf("%.0f s", as.numeric(difftime(Sys.time(), t0, units = "secs"))) else substr(m, 1, 300)) }
    out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), shQuote("06_diagnostics/test_improvements_2026-08-25.R"), stdout = TRUE, stderr = TRUE))
    s <- grep("^==== [0-9]+ passed", out, value = TRUE); nf <- if (length(s)) as.integer(sub(".* ([0-9]+) failed.*", "\\1", s[length(s)])) else NA_integer_
    fl <- grep("^FAIL", out, value = TRUE); fl <- fl[!grepl("IGNORE", fl)]
    # On the files as cloned every check must pass. Once run_config.R or an input has been edited for a new season,
    # a few checks that pin the shipped 2024-25 window fail by design (NEW_SEASON_GUIDE, section 2), so on an
    # edited tree failures are reported and do not decide READY. Without git the tree is taken as cloned.
    edited <- tryCatch({ g <- suppressWarnings(system2("git", c("status", "--porcelain", "--untracked-files=no"), stdout = TRUE, stderr = FALSE)); length(g) > 0L && is.null(attr(g, "status")) }, error = function(e) FALSE)
    msg <- if (length(s)) paste0(trimws(gsub("=", "", s[length(s)])), if (length(fl)) paste0(". First: ", substr(fl[1], 1, 200)) else "") else "it did not finish; run Rscript 06_diagnostics/test_improvements_2026-08-25.R to see why"
    note("7 the regression harness", if (isTRUE(nf == 0L)) TRUE else if (edited && length(s)) NA else FALSE,
         if (isTRUE(nf == 0L) || !edited) msg else paste0(msg, ". Files in this folder differ from the commit, and a few checks that pin the shipped window fail by design after an edit; read the list before a run."))
  }
  stop_here()
})
