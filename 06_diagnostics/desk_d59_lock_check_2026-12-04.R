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
# desk_d59_lock_check_2026-12-04.R
#
# DESK, SECONDS, NEEDS THE NETWORK FOR CLAUSE (3): reads the four clauses of the D59 rule
# (CHANGE_REGISTER B92, committed with the re-baselined lock before anything was run) against a
# fresh clone that ran setup_environment.R and against a finished render. The rule is in the register;
# this script only reads it:
#   (1) the fresh clone's setup_report.txt says READY, and every package of renv.lock is installed at the lock's
#       version in the clone's library paths: its project library, then R's own library. THIS IS THE CLAUSE AS
#       CORRECTED FOR THE THIRD ATTEMPT (B95), declared before that attempt was run. As first written it said "its
#       project library holds", and the second attempt read 124 of 125 by that letter (B94,
#       05_output/d59_lock_check_2026-12-04_attempt2.csv): MASS, a recommended package, is at the lock's version in
#       R's own library, and renv leaves it there.
#   (2) the six Stan toolchain packages are at the versions B89 was rendered with
#   (3) every pinned version is in the lock repository's WINDOWS binary index for R 4.6
#   (4) the render under the project library: every fit on both tracks passes the gate, the eight
#       fits' saved draws are byte-identical to B89's, the cross-check passes
#
# HOW TO RUN  RENV_ACTIVATE_PROJECT=FALSE Rscript 06_diagnostics/desk_d59_lock_check_2026-12-04.R <fresh clone> <pooled folder> <gear folder> <cross_check csv>
# WRITES      05_output/d59_lock_check_2026-12-04.csv
###############################################################################
.a <- commandArgs(trailingOnly = TRUE); if (length(.a) != 4L) stop("give the fresh clone, the pooled run folder, the gear run folder and the cross_check_*.csv")
CLONE <- .a[1]; NEW <- c(pooled = .a[2], gear = .a[3]); CC <- .a[4]
B89 <- c(pooled = "05_output/20261125/pooled-CPUE-2024-25-190951", gear = "05_output/20261125/gear-type-CPUE-model-2024-25-200438")
TOOLCHAIN <- c(rstan = "2.32.7", StanHeaders = "2.32.10", Rcpp = "1.1.2", RcppEigen = "0.3.4.0.2", BH = "1.90.0-1", RcppParallel = "6.2.1")
FITS <- c("shore_ring_net_only", "shore_all_gear", "private_boat_ring_net_only", "private_boat_all_gear")
rd <- function(p) utils::read.csv(p, stringsAsFactors = FALSE, check.names = FALSE)
rows <- list(); add <- function(clause, what, observed, pass) rows[[length(rows) + 1L]] <<- data.frame(clause = clause, what = what, observed = observed, pass = isTRUE(pass), stringsAsFactors = FALSE)
lk <- paste(readLines("renv.lock", warn = FALSE), collapse = "\n")
m <- regmatches(lk, gregexpr('"Package": *"[^"]+",\\s*"Version": *"[^"]+"', lk))[[1]]
want <- setNames(sub('.*"Version": *"([^"]+)".*', "\\1", m), sub('.*"Package": *"([^"]+)".*', "\\1", m))
# 2026-12-04, after the first read: the lock's REPOSITORY url. The first version of this line took the last "URL" in the
# file, which in renv 1.2's lockfile is a package's own home page, so clause (3) could not be read. A defect of this reader.
repo <- sub('.*"Repositories": *\\[\\s*\\{\\s*"Name": *"[^"]+",\\s*"URL": *"([^"]+)".*', "\\1", lk); lock_R <- sub('.*"R": *\\{\\s*"Version": *"([^"]+)".*', "\\1", lk)
# (1)
rep_ <- file.path(CLONE, "setup_report.txt"); v <- if (file.exists(rep_)) readLines(rep_, warn = FALSE)[2] else "no setup_report.txt"
add("1", "the fresh clone's setup_environment.R ends READY", v, identical(v, "READY"))
lib <- Sys.glob(file.path(CLONE, "renv", "library", "*", "R-*", "*")); ipp <- if (length(lib)) utils::installed.packages(lib.loc = lib[1])[, "Version"] else character(0)
own <- tryCatch(utils::installed.packages(lib.loc = .Library)[, "Version"], error = function(e) character(0))
ip <- c(ipp, own[setdiff(names(own), names(ipp))])          # the project library first, then R's own, as the session resolves them
off <- names(want)[is.na(ip[names(want)]) | ip[names(want)] != want]
add("1", sprintf("every one of the lock's %d packages is installed at the lock's version in the clone's library paths (its project library, then R's own; lock R %s)", length(want), lock_R), sprintf("%d of %d%s", length(want) - length(off), length(want), if (length(off)) paste0("; off: ", paste(off, collapse = ", ")) else ""), !length(off) && length(want) > 100L)
off <- setdiff(names(want), names(ipp))
# INFORMATION, NOT A CLAUSE: which of the lock's packages come from R's own library and not the project library. R ships the
# recommended packages, and renv leaves one there when it is already at the lock's version. Not part of the verdict.
rows[[length(rows) + 1L]] <- data.frame(clause = "1 (information)", what = "the lock's packages that come from R's own library, with the version it holds",
                                        observed = if (length(off)) paste(sprintf("%s: lock %s, R's own library %s", off, want[off], ifelse(is.na(own[off]), "absent", own[off])), collapse = "; ") else "none", pass = NA, stringsAsFactors = FALSE)
# (2)
add("2", "the six Stan toolchain packages at B89's versions, in the lock and in the library", paste(sprintf("%s %s", names(TOOLCHAIN), ip[names(TOOLCHAIN)]), collapse = ", "), all(want[names(TOOLCHAIN)] == TOOLCHAIN) && all(ip[names(TOOLCHAIN)] == TOOLCHAIN))
# (3)
w <- tryCatch({ con <- url(paste0(repo, "/bin/windows/contrib/4.6/PACKAGES")); on.exit(try(close(con), silent = TRUE)); d <- read.dcf(con, fields = c("Package", "Version")); setNames(d[, "Version"], d[, "Package"]) }, error = function(e) NULL)
offw <- if (is.null(w)) names(want) else names(want)[is.na(w[names(want)]) | w[names(want)] != want]
add("3", sprintf("every pinned version is a Windows binary for R 4.6 at %s", repo), if (is.null(w)) "the index could not be read" else sprintf("%d of %d%s", length(want) - length(offw), length(want), if (length(offw)) paste0("; off: ", paste(offw, collapse = ", ")) else ""), !is.null(w) && !length(offw))
# (4)
for (tr in names(NEW)) {
  cr <- rd(file.path(NEW[[tr]], "convergence_report.csv")); fitted <- cr[!is.na(cr$ar_resolution), , drop = FALSE]
  gate <- as.logical(fitted$pass_convergence) & fitted$method_selected == "BSS"
  add("4", sprintf("%s: every fit passes the gate", tr), sprintf("%d of %d fits pass", sum(gate, na.rm = TRUE), nrow(fitted)), nrow(fitted) == 4L && all(gate %in% TRUE))
  for (f in FITS) { a <- file.path(B89[[tr]], sprintf("bss_draws_summed_%s_Dungeness_Kept.csv", f)); b <- file.path(NEW[[tr]], basename(a))
    same <- file.exists(a) && file.exists(b) && identical(unname(tools::md5sum(a)), unname(tools::md5sum(b)))
    add("4", sprintf("%s %s: saved draws byte-identical to B89's", tr, f), if (same) "identical" else "DIFFER", same) }
}
mf <- Sys.glob(file.path(dirname(NEW[["pooled"]]), "run_manifest_*.txt")); mt <- if (length(mf)) paste(readLines(mf[length(mf)], warn = FALSE), collapse = "\n") else ""
lockv <- c(sprintf("readxl_%s", want[["readxl"]]), sprintf("ggplot2_%s", want[["ggplot2"]])); seen <- vapply(lockv, grepl, logical(1), x = mt, fixed = TRUE); clean <- grepl("git tree *: *clean", mt)
# the manifest does not record the library path; its sessionInfo does record versions, and readxl and ggplot2 are two
# attached packages whose locked versions differ from the container's own library (1.5.0 and 4.0.3 against 1.6.0 and 4.0.4)
add("4", "rendered with the lock's packages (the manifest's sessionInfo, where the lock and the container's own library differ) on a clean tree", sprintf("%s; git tree %s", paste(lockv, ifelse(seen, "loaded", "NOT loaded"), collapse = ", "), if (clean) "clean" else "NOT clean"), all(seen) && clean)
cc <- rd(CC); pt <- function(d) { x <- rd(Sys.glob(file.path(d, "port_total_*.csv"))[1]); x[x$Estimate == "Expected_Catch", c("BSS_median", "BSS_lo95", "BSS_hi95")] }
p <- pt(NEW[["pooled"]])
add("4", "the port total and the cross-check", sprintf("port %s [%s, %s]; gear %s, %+.2f%%, %s", format(p$BSS_median, big.mark = ","), format(p$BSS_lo95, big.mark = ","), format(p$BSS_hi95, big.mark = ","), format(cc$gear_median, big.mark = ","), cc$gear_minus_pooled_pct, cc$verdict),
    identical(cc$verdict, "PASS") && isTRUE(all.equal(as.numeric(unlist(p)), c(85477, 72037, 102630))))
res <- do.call(rbind, rows); res$verdict <- if (all(res$pass[!is.na(res$pass)])) "ADOPTED: every clause met" else "NOT MET: by the rule the lock goes back and D59 stays open"
op <- options(width = 240); print(res[, c("clause", "what", "observed", "pass")], row.names = FALSE, right = FALSE); options(op); cat("\nD59:", res$verdict[1], "\n")
utils::write.csv(res, "05_output/d59_lock_check_2026-12-04.csv", row.names = FALSE); cat("Wrote 05_output/d59_lock_check_2026-12-04.csv\n")
