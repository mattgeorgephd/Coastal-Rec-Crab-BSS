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
# desk_d58_ppc_check_2026-12-09.R
#
# DESK, SECONDS, NO MCMC (CHANGE_REGISTER B97, for D58). Reads a re-render of the authoritative
# run's fits made with the repaired effort predictive checks and judges the repair.
#
# WHAT WAS BUILT (Matt's decision of 2026-12-09, D58 option (a)). bss_ppc_calibration(),
# pit_block() and .eod_decompose() now carry the per-day effort factor on a fit that has it:
# the gear and trailer rows of ppc_calibration_<fit>.csv and ppc_byobs_<fit>.csv are
# DAY-INTEGRATED (a count scored against its predictive on a new day, the deviation integrated
# out by quadrature), the CONDITIONAL rows (each count at its day's fitted deviation) go to
# ppc_calibrationcond_<fit>.csv and ppc_byobscond_<fit>.csv, and the variance decomposition gains
# a fourth share, share_day_effect. The arithmetic is in 03_R_functions/zinb_ppc.R.
#
# THE RE-RENDER. Rscript run_estimation.R --model both with BSS_FIT_CACHE_DIR pointing at the
# saved fits of B95's render, which are B89's draw for draw, so no fit is sampled and only what
# is computed from the fits can differ.
#
# THE RULE, WRITTEN AND COMMITTED WITH THE CODE, BEFORE THE RE-RENDER WAS RUN.
# The repair is ACCEPTED when every clause holds. B89 is the reference, pooled and gear:
#   05_output/20261125/pooled-CPUE-2024-25-190951 and
#   05_output/20261125/gear-type-CPUE-model-2024-25-200438.
#   (1) ONLY DIAGNOSTICS MOVED. On both tracks every fit's bss_draws_summed_<fit>.csv and the
#       port total file are byte-identical to B89's. If this fails the re-render is not the same
#       fits and nothing else is read.
#   (2) A FIT WITHOUT THE EFFECT IS UNTOUCHED (the two pot-closure fits of each track; a fit
#       whose files exist in neither folder is vacuous). ppc_calibration_ and ppc_byobs_ are
#       byte-identical to B89's; no ...cond_ file is written; the two decomposition files equal
#       B89's in every column B89 holds, and the new columns (share_day_effect, V_day_effect)
#       are 0; the fit's model_adequacy.csv row is identical.
#   (3) A FIT WITH THE EFFECT CHANGES ONLY ITS EFFORT ROWS (the two all-gear fits of each
#       track). The osp and catch rows of ppc_calibration_ and ppc_byobs_ are identical to
#       B89's; the gear and trailer rows of ppc_byobs_ keep B89's day_index, observed and
#       fitted_mean (the integrated mean is the level, because the factor has mean one); the
#       two ...cond_ files exist with the main files' rows and columns, their osp and catch rows
#       identical to the main files'; in the decomposition V_poisson and V_latent equal B89's
#       per count and V_total is not below B89's.
#   (4) THE NUMBERS ARE THE DESK MEASUREMENT'S (pooled track, 05_output/ppc_day_effect_2026-11-27.csv,
#       measured 2026-11-27 on 2,000 other draws with 20 simulated deviations per draw). For
#       the shore gear stream and the boat trailer stream, in ppc_calibration_ (400 draws) and
#       in ppc_byobs_ (1,500 draws): the integrated coverage_50 within 0.03 and the PIT mean
#       within 0.015 of the desk's integrated row; the same for the conditional files against
#       the desk's conditional row. (0.03 is the desk's own 0.02 allowance between draw subsets
#       plus the simulation error of its 20 deviations; one count is 0.003 to 0.005 of a coverage.)
#   (5) THE DECOMPOSITION ADDS UP. On every fit of both tracks the four shares sum to 1 within
#       2e-4 (four values rounded to 4 places); share_day_effect is above 0 on a fit with the
#       effect.
#   (6) THE HARNESS PASSES with its new D58 assertions (checked by running it; not read here).
# THE READING, NOT A CLAUSE. model_adequacy.csv is read as it comes. EXPECTED from the desk
# measurement: the pooled boat all-gear fit's flag_pit_bias is FALSE and no effort stream of
# the pooled track raises a calibration flag. A flag an effort stream raises under the
# integrated statistic is the MODEL'S, is reported as found and opens an item; it does not fail
# the repair. The gear track's figures have no desk reference and are reported as measured.
# STATED IN ADVANCE. (a) A failed clause means the repair is not accepted as built: the code is
# corrected and a second attempt is declared; no clause is reworded after the read. (b) B89
# stays the authoritative run and its folder keeps its diagnostics as produced; the re-render's
# folders are committed as the repaired diagnostics of the same fits. (c) The integrated PIT
# scores each count marginally; the counts of one day share a deviation, so the sampling SD of
# a coverage is on days (about 0.042 on both streams), not counts. (d) No estimate can move.
#
# HOW TO RUN  RENV_ACTIVATE_PROJECT=FALSE Rscript 06_diagnostics/desk_d58_ppc_check_2026-12-09.R <pooled folder> <gear folder>
# WRITES      05_output/d58_ppc_check_2026-12-09.csv
###############################################################################
.args <- commandArgs(trailingOnly = TRUE)
if (length(.args) < 2L) stop("usage: desk_d58_ppc_check_2026-12-09.R <re-rendered pooled folder> <re-rendered gear folder>")
NEW <- list(pooled = .args[1], gear = .args[2])
B89 <- list(pooled = "05_output/20261125/pooled-CPUE-2024-25-190951", gear = "05_output/20261125/gear-type-CPUE-model-2024-25-200438")
OFF <- c("shore_ring_net_only_Dungeness_Kept", "private_boat_ring_net_only_Dungeness_Kept")
ON  <- c("shore_all_gear_Dungeness_Kept", "private_boat_all_gear_Dungeness_Kept")
rd <- function(f) utils::read.csv(f, stringsAsFactors = FALSE)
md5same <- function(a, b) file.exists(a) && file.exists(b) && identical(unname(tools::md5sum(a)), unname(tools::md5sum(b)))
rows <- list()
add <- function(clause, what, observed, pass) rows[[length(rows) + 1L]] <<- data.frame(clause = clause, what = what, observed = observed, pass = pass, stringsAsFactors = FALSE)
eq <- function(a, b) isTRUE(all.equal(a, b, check.attributes = FALSE, tolerance = 0))
for (tr in names(NEW)) {
  o <- B89[[tr]]; n <- NEW[[tr]]; fn <- function(d, pat, f) file.path(d, sprintf(pat, f))
  # (1)
  for (f in c(OFF, ON)) add("1", sprintf("%s %s: saved draws byte-identical to B89's", tr, f), if (md5same(fn(o, "bss_draws_summed_%s.csv", f), fn(n, "bss_draws_summed_%s.csv", f))) "identical" else "DIFFER", md5same(fn(o, "bss_draws_summed_%s.csv", f), fn(n, "bss_draws_summed_%s.csv", f)))
  pt <- md5same(file.path(o, "port_total_Dungeness_Kept.csv"), file.path(n, "port_total_Dungeness_Kept.csv"))
  add("1", sprintf("%s: the port total file byte-identical to B89's", tr), if (pt) "identical" else "DIFFER", pt)
  mo <- rd(file.path(o, "model_adequacy.csv")); mn <- rd(file.path(n, "model_adequacy.csv"))
  key <- intersect(c("fit", "label"), names(mo))[1]
  # (2)
  for (f in OFF) {
    if (!file.exists(fn(o, "ppc_calibration_%s.csv", f)) && !file.exists(fn(n, "ppc_calibration_%s.csv", f))) { add("2", sprintf("%s %s: no files in either folder", tr, f), "vacuous", TRUE); next }
    a <- md5same(fn(o, "ppc_calibration_%s.csv", f), fn(n, "ppc_calibration_%s.csv", f)); b <- md5same(fn(o, "ppc_byobs_%s.csv", f), fn(n, "ppc_byobs_%s.csv", f))
    nocond <- !file.exists(fn(n, "ppc_calibrationcond_%s.csv", f)) && !file.exists(fn(n, "ppc_byobscond_%s.csv", f))
    dec <- vapply(c("effort_overdispersion_decomp_%s.csv", "effort_overdispersion_byobs_%s.csv"), function(p) {
      if (!file.exists(fn(o, p, f))) return(!file.exists(fn(n, p, f)))
      x <- rd(fn(o, p, f)); y <- rd(fn(n, p, f)); new <- setdiff(names(y), names(x))
      all(names(x) %in% names(y)) && eq(x, y[, names(x), drop = FALSE]) && length(new) == 1L && all(y[[new]] == 0) }, logical(1))
    adq <- eq(mo[mo[[key]] == f, , drop = FALSE], mn[mn[[key]] == f, names(mo), drop = FALSE])
    add("2", sprintf("%s %s (no effect): ppc_calibration, ppc_byobs byte-identical; no cond file; decomposition equal in B89's columns with the new column 0; adequacy row identical", tr, f),
        sprintf("calibration %s, byobs %s, cond files %s, decomposition %s, adequacy row %s", a, b, if (nocond) "none" else "WRITTEN", all(dec), adq), a && b && nocond && all(dec) && adq)
  }
  # (3) and (5)
  for (f in ON) {
    co <- rd(fn(o, "ppc_calibration_%s.csv", f)); cn <- rd(fn(n, "ppc_calibration_%s.csv", f)); bo <- rd(fn(o, "ppc_byobs_%s.csv", f)); bn <- rd(fn(n, "ppc_byobs_%s.csv", f))
    oth <- function(d) d[d$data_type %in% c("osp", "catch"), , drop = FALSE]; eff <- function(d) d[d$data_type %in% c("gear", "trailer"), , drop = FALSE]
    a <- eq(oth(co), oth(cn)) && eq(oth(bo), oth(bn))
    b <- eq(eff(bo)[, c("data_type", "day_index", "observed", "fitted_mean")], eff(bn)[, c("data_type", "day_index", "observed", "fitted_mean")])
    cf <- file.exists(fn(n, "ppc_calibrationcond_%s.csv", f)) && file.exists(fn(n, "ppc_byobscond_%s.csv", f))
    cc <- if (cf) { x <- rd(fn(n, "ppc_calibrationcond_%s.csv", f)); y <- rd(fn(n, "ppc_byobscond_%s.csv", f))
      identical(names(x), names(cn)) && identical(x$data_type, cn$data_type) && identical(names(y), names(bn)) && nrow(y) == nrow(bn) && eq(oth(x), oth(cn)) && eq(oth(y), oth(bn)) } else FALSE
    eo <- rd(fn(o, "effort_overdispersion_byobs_%s.csv", f)); en <- rd(fn(n, "effort_overdispersion_byobs_%s.csv", f))
    d <- nrow(eo) == nrow(en) && eq(eo$V_poisson, en$V_poisson) && eq(eo$V_latent, en$V_latent) && all(en$V_total >= eo$V_total)
    add("3", sprintf("%s %s (effect): osp and catch rows identical; effort rows keep day, count and fitted mean; cond files present and consistent; V_poisson and V_latent as B89's, V_total not below", tr, f),
        sprintf("other streams %s, effort rows %s, cond files %s, decomposition %s", a, b, cc, d), a && b && cc && d)
  }
  for (f in c(OFF, ON)) { p <- fn(n, "effort_overdispersion_decomp_%s.csv", f); if (!file.exists(p)) next
    x <- rd(p); s <- x$share_poisson + x$share_nb_overdisp + x$share_latent + x$share_day_effect
    ok <- all(abs(s - 1) <= 2e-4) && (if (f %in% ON) all(x$share_day_effect > 0) else all(x$share_day_effect == 0))
    add("5", sprintf("%s %s: the four shares sum to 1; the day-effect share is %s", tr, f, if (f %in% ON) "above 0" else "0"),
        paste(sprintf("%s: pois %.3f, NB %.3f, latent %.3f, day %.3f", x$data_type, x$share_poisson, x$share_nb_overdisp, x$share_latent, x$share_day_effect), collapse = "; "), ok) }
}
# (4)
desk <- rd("05_output/ppc_day_effect_2026-11-27.csv")
for (i in which(desk$mean_form %in% c("integrated", "conditional"))) {
  f <- desk$fit[i]; st <- desk$stream[i]; suf <- if (desk$mean_form[i] == "integrated") "" else "cond"
  cal <- rd(file.path(NEW$pooled, sprintf("ppc_calibration%s_%s.csv", suf, f))); cal <- cal[cal$data_type == st, ]
  by <- rd(file.path(NEW$pooled, sprintf("ppc_byobs%s_%s.csv", suf, f))); by <- by[by$data_type == st, ]
  got <- c(cal_cov = cal$coverage_50, cal_pit = cal$pit_mean, by_cov = mean(by$in_50), by_pit = mean(by$pit))
  ok <- abs(got["cal_cov"] - desk$coverage_50[i]) <= 0.03 && abs(got["by_cov"] - desk$coverage_50[i]) <= 0.03 && abs(got["cal_pit"] - desk$pit_mean[i]) <= 0.015 && abs(got["by_pit"] - desk$pit_mean[i]) <= 0.015
  add("4", sprintf("pooled %s %s, %s: coverage_50 within 0.03 and PIT mean within 0.015 of the desk's %.3f and %.3f", sub("_Dungeness_Kept", "", f), st, desk$mean_form[i], desk$coverage_50[i], desk$pit_mean[i]),
      sprintf("calibration file %.3f and %.3f; per-count file %.3f and %.3f", got["cal_cov"], got["cal_pit"], got["by_cov"], got["by_pit"]), unname(ok))
}
# THE READING
for (tr in names(NEW)) { mn <- rd(file.path(NEW[[tr]], "model_adequacy.csv")); mo <- rd(file.path(B89[[tr]], "model_adequacy.csv")); key <- intersect(c("fit", "label"), names(mn))[1]
  fl <- grep("^flag_", names(mn), value = TRUE)
  for (f in ON) { r <- mn[mn[[key]] == f, ]; r0 <- mo[mo[[key]] == f, ]
    rows[[length(rows) + 1L]] <- data.frame(clause = "reading", what = sprintf("%s %s: the adequacy flags raised, re-render against B89", tr, f),
      observed = sprintf("now: %s; B89: %s", { x <- fl[vapply(fl, function(k) isTRUE(as.logical(r[[k]])), logical(1))]; if (length(x)) paste(x, collapse = ", ") else "none" },
                         { x <- fl[vapply(fl, function(k) isTRUE(as.logical(r0[[k]])), logical(1))]; if (length(x)) paste(x, collapse = ", ") else "none" }), pass = NA, stringsAsFactors = FALSE) }
  for (f in ON) { cal <- rd(file.path(NEW[[tr]], sprintf("ppc_calibration_%s.csv", f))); cal <- cal[cal$data_type %in% c("gear", "trailer"), ]
    cnd <- rd(file.path(NEW[[tr]], sprintf("ppc_calibrationcond_%s.csv", f))); cnd <- cnd[cnd$data_type %in% c("gear", "trailer"), ]
    old <- rd(file.path(B89[[tr]], sprintf("ppc_calibration_%s.csv", f))); old <- old[old$data_type %in% c("gear", "trailer"), ]
    rows[[length(rows) + 1L]] <- data.frame(clause = "reading", what = sprintf("%s %s %s: coverage_50, coverage_95, PIT mean", tr, f, cal$data_type),
      observed = sprintf("integrated %.3f, %.3f, %.3f; conditional %.3f, %.3f, %.3f; B89 as computed %.3f, %.3f, %.3f", cal$coverage_50, cal$coverage_95, cal$pit_mean, cnd$coverage_50, cnd$coverage_95, cnd$pit_mean, old$coverage_50, old$coverage_95, old$pit_mean), pass = NA, stringsAsFactors = FALSE) }
}
res <- do.call(rbind, rows)
c1 <- all(res$pass[res$clause == "1"]); allok <- all(res$pass[!is.na(res$pass)])
res$verdict <- if (!c1) "NOT READ: clause (1) failed, the re-render is not B89's fits" else if (allok) "ACCEPTED: clauses (1) to (5) met (clause (6) is the harness run)" else "NOT ACCEPTED AS BUILT: a clause failed; correct the code and declare a second attempt"
op <- options(width = 250); print(res[, c("clause", "what", "observed", "pass")], row.names = FALSE, right = FALSE); options(op); cat("\nD58 repair:", res$verdict[1], "\n")
utils::write.csv(res, "05_output/d58_ppc_check_2026-12-09.csv", row.names = FALSE); cat("Wrote 05_output/d58_ppc_check_2026-12-09.csv\n")
