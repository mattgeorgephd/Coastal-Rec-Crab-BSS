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
# desk_d57_tau_day_check_2026-12-09.R
#
# DESK, SECONDS, NO MCMC (CHANGE_REGISTER B98 and A43, for D57). Reads two renders against the
# authoritative run B89 and judges them by the rule below.
#
# WHAT IS DECIDED AND BUILT. D57: the shore fits have run their shared turnover with the boat's
# day spread, 0.15, which nobody chose for the shore. Matt's decision (2026-12-09): option (b)
# with (c), shared_tau_sigma = list(shore = 0.35, private_boat = 0.15) and a MEAN-ONE day
# deviation, L[d] = tau_bar * exp(sigma z - sigma^2 / 2), on both populations and both tracks
# (run_config's shared_tau_day_mean_one, Stan data tau_day_mean_one; B98).
#
# THE RULE (A43), WRITTEN AND COMMITTED WITH THE SWITCH, BEFORE EITHER RENDER WAS RUN.
# Two renders of run_config.R, --model both, each from a clean committed tree.
#
#   OFF (B98). run_config.R as committed with the switch: shared_tau_sigma = 0.15 and
#   shared_tau_day_mean_one = FALSE, the former model on the changed Stan programs.
#     (0) All eight fits' bss_draws_summed_<fit>.csv and both port total files are byte-identical
#         to B89's, and the cross-check row is B89's. If this fails the switch has a defect:
#         nothing is adopted, and the ON render is not made, until it is corrected and this
#         render repeated.
#
#   ON (A43). run_config.R with the two keys at Matt's decision and nothing else changed. The
#   configuration is adopted, and the render becomes the authoritative run, when every clause holds:
#     (1) every fit on both tracks passes the convergence gate and reports its BSS posterior;
#     (2) the gear cross-check is within cross_check_tolerance (verdict PASS);
#     (3) the Stan data are the decision: fit_data_summary.csv shows a day spread of 0.35 on the
#         two shore fits and 0.15 on the two boat fits, tau_day_mean_one = 1 and shared_tau = 1
#         on all four, on both tracks;
#     (4) the deviation is mean-one: on each of the eight fits the mean over draws and days of
#         the reported daily turnover (L_out, from the run's ppc_draws_*.rds) divided by the
#         posterior mean of tau_bar is within [0.99, 1.01]. MEASURED ON B89 BEFORE THIS RULE WAS
#         WRITTEN, on its four pooled fits: 1.0114, 1.0110, 1.0109 and 1.0111, and on its four
#         gear-track fits 1.0114, 1.0111, 1.0111 and 1.0112: the lognormal mean
#         exp(0.15^2 / 2) = 1.0113, on observed and unobserved days alike;
#     (5) the boat is held by its OSP counts: on each track the boat all-gear expected catch is
#         within 1.5% of B89's and the boat pot-closure expected catch within 3%. (The boat keeps
#         0.15; its tau_bar is re-labelled from the median day to the mean day, about +1.1%, and
#         the season's level, which the OSP days set, should not move. Two renders of one boat
#         all-gear posterior differ by about 0.2%.)
#     (6) the shore moves no further than the two mechanisms allow: on each track the shore
#         pot-closure expected catch falls within [-2.5%, +0.3%] of B89's (no I/E day reaches that
#         fit, so its level falls by the lognormal-mean excess it carried, 1.1%), and the shore
#         all-gear expected catch within [-2.0%, +4.0%] (the floor is tau_bar unmoved, -1.1%; the
#         ceiling is tau_bar back at its derived centre, +2.9%, because under the wider spread
#         its four I/E days, which read the turnover low, D51, pull it less).
#   REPORTED, NOT JUDGED: the port total and its interval, each component against B89, each
#   fit's tau_bar, the adequacy flags against the repaired diagnostics of B89's fits
#   (05_output/20261209/pooled-CPUE-2024-25, B97), the PE against the BSS.
#   STATED IN ADVANCE. (a) All eight fits are re-sampled, so no fit is expected to reproduce
#   B89's draws; (5) and (6) are tolerances, not equalities, for that reason. (b) I do not
#   predict the sign of the shore all-gear movement: the two mechanisms oppose. (c) The day
#   spread barely widens a SEASON's interval (independent day deviations average out over 76 or
#   289 days); what 0.35 changes for the totals is how much the I/E days pull the shore's
#   tau_bar, which is D51's subject. (d) If a clause of the ON render fails, both keys go back
#   to their former values, the failure is recorded, and B89 stays the authoritative run; no
#   clause is reworded after the read (Matt, 2026-11-26: the rule stands).
#
# HOW TO RUN  RENV_ACTIVATE_PROJECT=FALSE Rscript 06_diagnostics/desk_d57_tau_day_check_2026-12-09.R off|on <pooled folder> <gear folder> [cross-check csv]
# WRITES      05_output/d57_tau_day_check_2026-12-09_<off|on>.csv
###############################################################################
.args <- commandArgs(trailingOnly = TRUE)
if (length(.args) < 3L || !.args[1] %in% c("off", "on")) stop("usage: desk_d57_tau_day_check_2026-12-09.R off|on <pooled folder> <gear folder> [cross-check csv]")
MODE <- .args[1]; NEW <- list(pooled = .args[2], gear = .args[3])
CC <- if (length(.args) >= 4L) .args[4] else { x <- Sys.glob(file.path(dirname(NEW$pooled), "cross_check_*.csv")); x[length(x)] }
B89 <- list(pooled = "05_output/20261125/pooled-CPUE-2024-25-190951", gear = "05_output/20261125/gear-type-CPUE-model-2024-25-200438")
B89_CC <- "05_output/20261125/cross_check_20261125_190949.csv"
FITS <- c("shore_ring_net_only", "shore_all_gear", "private_boat_ring_net_only", "private_boat_all_gear")
COMP <- c(shore_ring_net_only = "shore (Pot closure)", shore_all_gear = "shore (All gear)", private_boat_ring_net_only = "private_boat (Pot closure)", private_boat_all_gear = "private_boat (All gear)")
RANGE <- list(shore_ring_net_only = c(-2.5, 0.3), shore_all_gear = c(-2.0, 4.0), private_boat_ring_net_only = c(-3, 3), private_boat_all_gear = c(-1.5, 1.5))
rd <- function(f) utils::read.csv(f, stringsAsFactors = FALSE)
md5same <- function(a, b) file.exists(a) && file.exists(b) && identical(unname(tools::md5sum(a)), unname(tools::md5sum(b)))
rows <- list()
add <- function(clause, what, observed, pass) rows[[length(rows) + 1L]] <<- data.frame(clause = clause, what = what, observed = observed, pass = pass, stringsAsFactors = FALSE)
comp_of <- function(d, f) { x <- rd(file.path(d, "pe_vs_bss_comparison.csv")); k <- which(tolower(gsub("[^a-z]", "", tolower(x$component))) == tolower(gsub("[^a-z]", "", tolower(COMP[[f]]))))
  if (length(k) != 1L) stop("component not found for ", f, " in ", d, ": ", paste(x$component, collapse = " | ")); x[k, ] }
cc <- rd(CC); cc0 <- rd(B89_CC)
if (MODE == "off") {
  for (tr in names(NEW)) { for (f in FITS) { a <- file.path(B89[[tr]], sprintf("bss_draws_summed_%s_Dungeness_Kept.csv", f)); s <- md5same(a, file.path(NEW[[tr]], basename(a)))
      add("0", sprintf("%s %s: saved draws byte-identical to B89's", tr, f), if (s) "identical" else "DIFFER", s) }
    s <- md5same(file.path(B89[[tr]], "port_total_Dungeness_Kept.csv"), file.path(NEW[[tr]], "port_total_Dungeness_Kept.csv"))
    add("0", sprintf("%s: the port total file byte-identical to B89's", tr), if (s) "identical" else "DIFFER", s) }
  k <- c("pooled_median", "pooled_lo95", "pooled_hi95", "gear_median", "gear_lo95", "gear_hi95", "gear_minus_pooled_pct", "verdict")
  add("0", "the cross-check row is B89's", sprintf("port %s [%s, %s]; gear %s, %+.2f%%, %s", cc$pooled_median, cc$pooled_lo95, cc$pooled_hi95, cc$gear_median, cc$gear_minus_pooled_pct, cc$verdict), isTRUE(all.equal(cc[, k], cc0[, k], check.attributes = FALSE)))
  for (tr in names(NEW)) { fs <- rd(file.path(NEW[[tr]], "fit_data_summary.csv"))
    rows[[length(rows) + 1L]] <- data.frame(clause = "information", what = sprintf("%s: the day spread and the mean-one flag each fit ran", tr),
      observed = paste(sprintf("%s %.2f/%s", sub("_Dungeness_Kept", "", fs$fit), fs$shared_tau_sigma, fs$tau_day_mean_one), collapse = "; "), pass = NA, stringsAsFactors = FALSE) }
} else {
  for (tr in names(NEW)) { o <- B89[[tr]]; n <- NEW[[tr]]
    cr <- rd(file.path(n, "convergence_report.csv")); fitted <- cr[!is.na(cr$ar_resolution), , drop = FALSE]; gate <- as.logical(fitted$pass_convergence) & fitted$method_selected == "BSS"
    add("1", sprintf("%s: every fit passes the gate and reports BSS", tr), sprintf("%d of %d fits", sum(gate, na.rm = TRUE), nrow(fitted)), nrow(fitted) == 4L && all(gate %in% TRUE))
    fs <- rd(file.path(n, "fit_data_summary.csv")); fs <- fs[match(paste0(FITS, "_Dungeness_Kept"), fs$fit), ]
    want <- ifelse(grepl("^shore", FITS), 0.35, 0.15)
    add("3", sprintf("%s: day spread 0.35 on the shore fits and 0.15 on the boat fits, mean-one and shared on all four", tr),
        paste(sprintf("%s %.2f/%s/%s", FITS, fs$shared_tau_sigma, fs$tau_day_mean_one, fs$shared_tau), collapse = "; "),
        isTRUE(all.equal(fs$shared_tau_sigma, want)) && all(fs$tau_day_mean_one == 1L) && all(fs$shared_tau == 1L))
    for (f in FITS) {
      p <- file.path(n, sprintf("ppc_draws_%s_Dungeness_Kept.rds", f)); sp <- rd(file.path(n, sprintf("structural_params_%s_Dungeness_Kept.csv", f)))
      tb <- sp$mean[sp$parameter == "tau_bar[1]"]
      if (!file.exists(p) || length(tb) != 1L) { add("4", sprintf("%s %s: mean daily turnover over tau_bar within [0.99, 1.01]", tr, f), "the saved draws or the tau_bar row are missing", FALSE); next }
      L <- readRDS(p)$draws$L_out; r <- mean(L) / tb
      add("4", sprintf("%s %s: mean daily turnover over tau_bar within [0.99, 1.01]", tr, f), sprintf("%.4f (mean L %.4f, tau_bar mean %.4f)", r, mean(L), tb), r >= 0.99 && r <= 1.01)
    }
    for (f in FITS) { a <- comp_of(o, f)$BSS_catch; b <- comp_of(n, f)$BSS_catch; pct <- 100 * (b / a - 1); rg <- RANGE[[f]]
      add(if (grepl("^shore", f)) "6" else "5", sprintf("%s %s: expected catch within [%+.1f%%, %+.1f%%] of B89's", tr, f, rg[1], rg[2]), sprintf("%s against %s, %+.2f%%", format(b, big.mark = ","), format(a, big.mark = ","), pct), pct >= rg[1] && pct <= rg[2]) }
  }
  add("2", "the gear cross-check is within tolerance", sprintf("port %s [%s, %s]; gear %s, %+.2f%%, %s", format(cc$pooled_median, big.mark = ","), format(cc$pooled_lo95, big.mark = ","), format(cc$pooled_hi95, big.mark = ","), format(cc$gear_median, big.mark = ","), cc$gear_minus_pooled_pct, cc$verdict), identical(cc$verdict, "PASS"))
  # REPORTED, NOT JUDGED
  info <- function(what, observed) rows[[length(rows) + 1L]] <<- data.frame(clause = "reported", what = what, observed = observed, pass = NA, stringsAsFactors = FALSE)
  info("the port total against B89", sprintf("%s [%s, %s] against %s [%s, %s]: median %+.2f%%, half-width %+.1f%%", format(cc$pooled_median, big.mark = ","), format(cc$pooled_lo95, big.mark = ","), format(cc$pooled_hi95, big.mark = ","),
       format(cc0$pooled_median, big.mark = ","), format(cc0$pooled_lo95, big.mark = ","), format(cc0$pooled_hi95, big.mark = ","), 100 * (cc$pooled_median / cc0$pooled_median - 1), 100 * ((cc$pooled_hi95 - cc$pooled_lo95) / (cc0$pooled_hi95 - cc0$pooled_lo95) - 1)))
  for (tr in names(NEW)) for (f in FITS) { g <- function(d) { sp <- rd(file.path(d, sprintf("structural_params_%s_Dungeness_Kept.csv", f))); sp[sp$parameter == "tau_bar[1]", ] }
    a <- g(B89[[tr]]); b <- g(NEW[[tr]]); x <- comp_of(NEW[[tr]], f)
    info(sprintf("%s %s: tau_bar, and the PE against the BSS", tr, f), sprintf("tau_bar mean %.3f, median %.3f [%.2f, %.2f] (B89: %.3f, %.3f [%.2f, %.2f]); PE catch %s (SE %s), BSS %s, %+.1f%%", b$mean, b$median, b$lo95, b$hi95, a$mean, a$median, a$lo95, a$hi95,
         format(x$PE_catch, big.mark = ","), format(x$PE_catch_se, big.mark = ","), format(x$BSS_catch, big.mark = ","), x$bss_vs_pe_catch_pct)) }
  REP <- list(pooled = "05_output/20261209/pooled-CPUE-2024-25", gear = "05_output/20261209/gear-type-CPUE-model-2024-25")
  for (tr in names(NEW)) if (file.exists(file.path(REP[[tr]], "model_adequacy.csv"))) { mn <- rd(file.path(NEW[[tr]], "model_adequacy.csv")); mo <- rd(file.path(REP[[tr]], "model_adequacy.csv")); fl <- grep("^flag_", names(mn), value = TRUE)
    for (f in FITS) { ff <- paste0(f, "_Dungeness_Kept"); fs_ <- function(m) { r <- m[m$fit == ff, ]; x <- fl[vapply(fl, function(k) isTRUE(as.logical(r[[k]])), logical(1))]; if (length(x)) paste(x, collapse = ", ") else "none" }
      info(sprintf("%s %s: adequacy flags, this render against B89's fits with the repaired diagnostics", tr, f), sprintf("now: %s; B89 (B97): %s", fs_(mn), fs_(mo))) } }
}
res <- do.call(rbind, rows); ok <- all(res$pass[!is.na(res$pass)])
res$verdict <- if (MODE == "off") { if (ok) "OFF REPRODUCES B89: the switch is inert when off; the ON render may be made" else "OFF DIFFERS FROM B89: a defect in the switch; nothing is adopted until it is corrected" } else {
  if (ok) "ADOPTED BY THE RULE: every clause met" else "NOT MET: by the rule both keys go back and B89 stays the authoritative run" }
op <- options(width = 250); print(res[, c("clause", "what", "observed", "pass")], row.names = FALSE, right = FALSE); options(op); cat("\nD57,", MODE, "render:", res$verdict[1], "\n")
out <- sprintf("05_output/d57_tau_day_check_2026-12-09_%s.csv", MODE); utils::write.csv(res, out, row.names = FALSE); cat("Wrote", out, "\n")
