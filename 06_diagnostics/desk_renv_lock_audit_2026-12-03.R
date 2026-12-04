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
# desk_renv_lock_audit_2026-12-03.R
#
# DESK, ABOUT 15 MINUTES, NO MCMC, NEEDS THE NETWORK (CHANGE_REGISTER B91, for D59).
#
# THE QUESTION (Matt, 2026-12-03). What does renv.lock pin, are the pins coherent, and can a
# technician restore them on the R they would install today?
#
# WHAT IT DOES. For every package in renv.lock it downloads the pinned version's source from CRAN
# (the current directory, else the Archive), reads its release date and its R requirement from the
# DESCRIPTION, and then tries to INSTALL that version on the R running this script, one R CMD INSTALL
# per pin in dependency order into an empty library. A pin that fails falls back to the session's own
# library so that its dependents are still tried, which separates a pin that cannot build on this R
# from one that only lost a dependency.
#
# IT JUDGES NOTHING AND NO RULE WAS WRITTEN FOR IT: it is a measurement of the lockfile against one R
# on one platform (written for the cloud container, Linux; a Windows machine installs binaries where
# CRAN or a snapshot serves the pinned version, and builds the rest from source exactly as here).
#
# HOW TO RUN   RENV_ACTIVATE_PROJECT=FALSE Rscript 06_diagnostics/desk_renv_lock_audit_2026-12-03.R <work dir>
#              (the work dir, outside the repository, receives the sources, the test library and the logs)
# WRITES       05_output/renv_lock_audit_2026-12-03.csv
###############################################################################
.a <- commandArgs(trailingOnly = TRUE); if (length(.a) != 1L) stop("give a work directory outside the repository")
WORK <- normalizePath(.a[1], mustWork = FALSE); TARS <- file.path(WORK, "tarballs"); LIB <- file.path(WORK, "lib"); LOGS <- file.path(WORK, "logs")
for (d_ in c(TARS, LOGS)) dir.create(d_, recursive = TRUE, showWarnings = FALSE)
unlink(LIB, recursive = TRUE); dir.create(LIB)
CRAN <- "https://cloud.r-project.org"
lk <- paste(readLines("renv.lock", warn = FALSE), collapse = "\n")
m <- regmatches(lk, gregexpr('"Package": *"[^"]+",\\s*"Version": *"[^"]+"', lk))[[1]]
d <- data.frame(package = sub('.*"Package": *"([^"]+)".*', "\\1", m), version = sub('.*"Version": *"([^"]+)".*', "\\1", m), stringsAsFactors = FALSE)
lock_R <- sub('.*"R": *\\{\\s*"Version": *"([^"]+)".*', "\\1", lk)
cat(sprintf("renv.lock: R %s, %d packages; this R: %s on %s\n", lock_R, nrow(d), R.version.string, R.version$platform))
tb <- function(i) file.path(TARS, sprintf("%s_%s.tar.gz", d$package[i], d$version[i]))
d$cran <- NA_character_
for (i in seq_len(nrow(d))) {
  f <- basename(tb(i))
  for (w in c("current", "archive")) {
    u <- if (w == "current") sprintf("%s/src/contrib/%s", CRAN, f) else sprintf("%s/src/contrib/Archive/%s/%s", CRAN, d$package[i], f)
    if (!file.exists(tb(i)) || w == "current") ok <- tryCatch(suppressWarnings(utils::download.file(u, tb(i), quiet = TRUE, mode = "wb")) == 0L, error = function(e) FALSE)
    if (isTRUE(ok) && file.exists(tb(i)) && file.size(tb(i)) > 500) { d$cran[i] <- w; break }
  }
}
if (anyNA(d$cran)) stop("not found on CRAN: ", paste(d$package[is.na(d$cran)], collapse = ", "))
desc <- lapply(seq_len(nrow(d)), function(i) { td <- tempfile(); dir.create(td); utils::untar(tb(i), files = file.path(d$package[i], "DESCRIPTION"), exdir = td)
  read.dcf(file.path(td, d$package[i], "DESCRIPTION"), fields = c("Depends", "Imports", "LinkingTo", "Date/Publication", "Packaged", "NeedsCompilation"))[1, ] })
g <- function(k) vapply(desc, function(x) if (is.na(x[[k]])) "" else gsub("\n", " ", x[[k]]), character(1))
d$published <- substr(ifelse(nzchar(g("Date/Publication")), g("Date/Publication"), g("Packaged")), 1, 10)
d$r_minimum <- ifelse(grepl("R \\(>=", g("Depends")), sub(".*R \\(>= *([0-9.]+)\\).*", "\\1", g("Depends")), "")
d$needs_compilation <- g("NeedsCompilation")
req <- setNames(lapply(seq_len(nrow(d)), function(i) intersect(trimws(sub("\\(.*", "", unlist(strsplit(paste(g("Depends")[i], g("Imports")[i], g("LinkingTo")[i], sep = ","), ",")))), d$package)), d$package)
ord <- character(0); left <- d$package
while (length(left)) { ok <- left[vapply(left, function(p) all(req[[p]] %in% ord), logical(1))]; if (!length(ok)) ok <- left[1]; ord <- c(ord, sort(ok)); left <- setdiff(left, ok) }
Sys.setenv(R_LIBS = paste(c(LIB, .libPaths()), collapse = .Platform$path.sep), MAKEFLAGS = "-j3")
d$installs <- NA; d$loads <- NA; d$seconds <- NA_real_; d$first_error <- ""
for (p in ord) {
  i <- match(p, d$package); lg <- file.path(LOGS, paste0(p, ".log")); t0 <- Sys.time()
  st <- suppressWarnings(system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", "--no-docs", "--no-test-load", paste0("--library=", LIB), shQuote(tb(i))), stdout = lg, stderr = lg, timeout = 2400))
  d$installs[i] <- identical(as.integer(st), 0L) && dir.exists(file.path(LIB, p))
  if (d$installs[i]) d$loads[i] <- identical(suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("-e", shQuote(sprintf("suppressMessages(loadNamespace('%s', lib.loc = '%s'))", p, LIB))), stdout = FALSE, stderr = FALSE)), 0L)
  else { t <- readLines(lg, warn = FALSE); e <- grep("error: |^ERROR: (?!compilation)", t, value = TRUE, perl = TRUE); d$first_error[i] <- if (length(e)) substr(trimws(sub(".*(error: |ERROR: )", "\\1", e[1])), 1, 160) else "?" }
  d$seconds[i] <- round(as.numeric(difftime(Sys.time(), t0, units = "secs")))
  cat(sprintf("%-16s %-12s %s\n", p, d$version[i], if (d$installs[i]) "OK" else paste("FAIL:", d$first_error[i])))
}
d$lock_r <- lock_R; d$tested_r <- as.character(getRversion()); d$tested_platform <- R.version$platform
utils::write.csv(d[order(d$package), ], "05_output/renv_lock_audit_2026-12-03.csv", row.names = FALSE)
cat(sprintf("\n%d pins: %d install on R %s, %d do not (%d of them published in 2025 or later); %d install and do not load. %d are archived on CRAN, %d current. Published %s to %s.\n",
            nrow(d), sum(d$installs), getRversion(), sum(!d$installs), sum(!d$installs & d$published >= "2025"), sum(d$installs & !d$loads %in% TRUE), sum(d$cran == "archive"), sum(d$cran == "current"), min(d$published), max(d$published)))
cat("Wrote 05_output/renv_lock_audit_2026-12-03.csv\n")
