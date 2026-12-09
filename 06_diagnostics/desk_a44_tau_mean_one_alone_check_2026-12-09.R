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
# desk_a44_tau_mean_one_alone_check_2026-12-09.R
#
# DESK, SECONDS, NO MCMC (CHANGE_REGISTER A44, for D57). Reads one render against the
# authoritative run B99 and the run before it, B89, and judges it by the rule below.
#
# WHAT IS DECIDED. A43 (Matt's option (b) with (c) for D57) was adopted by its rule on
# 2026-12-09 and rendered as B99. Its render showed that (b), the shore's day spread at 0.35,
# bought nothing for a season's total or interval and raised the shore all-gear fit's divergent
# share (0.85% of draws on the pooled track against 0.32% on B89, 1.80% on the gear track
# against 0.09%). Matt, on reading it (2026-12-09): "I would rather have (c) alone, more
# divergences are not good". So: shared_tau_sigma = 0.15, the scalar, on both populations, with
# shared_tau_day_mean_one = TRUE kept.
#
# THE RULE (A44), WRITTEN AND COMMITTED WITH THE KEY, BEFORE THE RENDER WAS RUN.
# One render of run_config.R as committed with it, --model both, from a clean committed tree
# and a fresh fit cache. (The switch's OFF render is not repeated: B98 showed the mean-one
# branch changes nothing when it is not taken.) The configuration is adopted, and the render
# becomes the authoritative run, when every clause holds:
#   (1) every fit on both tracks passes the convergence gate and reports its BSS posterior;
#   (2) the gear cross-check is within cross_check_tolerance (verdict PASS);
#   (3) the Stan data are the decision: fit_data_summary.csv shows a day spread of 0.15,
#       tau_day_mean_one = 1 and shared_tau = 1 on all four fits, on both tracks;
#   (4) the deviation is mean-one: on each of the eight fits the mean over draws and days of the
#       reported daily turnover (L_out, from the run's ppc_draws_*.rds) divided by the posterior
#       mean of tau_bar is within [0.99, 1.01];
#   (5) THE BOAT FITS ARE B99's, BYTE FOR BYTE: on each track the two boat fits'
#       bss_draws_summed_<fit>.csv are byte-identical to B99's. Nothing A44 changes reaches a
#       boat fit: B99's boat fits already ran 0.15 with the mean-one deviation, so their Stan
#       program, data, sampler settings and seed are the same, and B98 showed that a render
#       repeats such a fit exactly;
#   (6) the shore fits are B89's with tau_bar re-labelled: at 0.15 the mean-one model is B89's
#       model with the prior centre applying to the mean day instead of the median day, 1.1%
#       lower in terms of a day's turnover. On each track the shore pot-closure expected catch
#       is within [-2.5%, +0.3%] of B89's (no I/E day reaches that fit: -1.1% expected) and the
#       shore all-gear expected catch within [-2.0%, +0.5%] (between -1.1%, the prior moving the
#       level, and 0, its four I/E days holding it; the rest is Monte Carlo error);
#   (7) THE REASON FOR THE CHANGE HOLDS: on each track the shore all-gear fit's divergent share
#       is BELOW B99's (below 0.0085 on the pooled track and below 0.0180 on the gear track).
# REPORTED, NOT JUDGED: the port total and its interval against B99 and B89, each component
# against both, each fit's tau_bar and divergent share against both, the adequacy flags against
# B99's, the PE against the BSS.
# STATED IN ADVANCE. (a) I expect the port within about 0.3% of B99's 84,870, the shore
# all-gear fit's divergent share near B89's (0.32% and 0.09%), and the interval unchanged; the
# shore fits are re-sampled from a start that differs from B89's by the re-labelling, so (6)
# and (7) are tolerances. (b) What is given up: the shore's day spread stays the boat's 0.15,
# below what the 40 I/E days show (a between-day log-SD of about 0.37, each day's sampling error
# included), so a SINGLE shore day's turnover interval is narrower than the data support. B99
# showed a season's total and interval do not depend on it. That is recorded as a limitation,
# not hidden. (c) If a clause fails, shared_tau_sigma goes back to A43's list, the failure is
# recorded and B99 stays the authoritative run; no clause is reworded after the read (Matt,
# 2026-11-26: the rule stands), and the choice goes back to Matt.
#
# HOW TO RUN  RENV_ACTIVATE_PROJECT=FALSE Rscript 06_diagnostics/desk_a44_tau_mean_one_alone_check_2026-12-09.R <pooled folder> <gear folder> [cross-check csv]
# WRITES      05_output/a44_tau_mean_one_alone_check_2026-12-09.csv
###############################################################################
.args <- commandArgs(trailingOnly = TRUE)
if (length(.args) < 2L) stop("usage: desk_a44_tau_mean_one_alone_check_2026-12-09.R <pooled folder> <gear folder> [cross-check csv]")
NEW <- list(pooled = .args[1], gear = .args[2])
CC <- if (length(.args) >= 3L) .args[3] else { x <- Sys.glob(file.path(dirname(NEW$pooled), "cross_check_*.csv")); x[length(x)] }
B89 <- list(pooled = "05_output/20261125/pooled-CPUE-2024-25-190951", gear = "05_output/20261125/gear-type-CPUE-model-2024-25-200438")
B99 <- list(pooled = "05_output/20261209/pooled-CPUE-2024-25-090411", gear = "05_output/20261209/gear-type-CPUE-model-2024-25-093509")
B89_CC <- "05_output/20261125/cross_check_20261125_190949.csv"; B99_CC <- "05_output/20261209/cross_check_20261209_090411.csv"
FITS <- c("shore_ring_net_only", "shore_all_gear", "private_boat_ring_net_only", "private_boat_all_gear")
COMP <- c(shore_ring_net_only = "shore (Pot closure)", shore_all_gear = "shore (All gear)", private_boat_ring_net_only = "private_boat (Pot closure)", private_boat_all_gear = "private_boat (All gear)")
RANGE <- list(shore_ring_net_only = c(-2.5, 0.3), shore_all_gear = c(-2.0, 0.5))
DIV_B99 <- c(pooled = 0.0085, gear = 0.0180)
rd <- function(f) utils::read.csv(f, stringsAsFactors = FALSE)
md5same <- function(a, b) file.exists(a) && file.exists(b) && identical(unname(tools::md5sum(a)), unname(tools::md5sum(b)))
fm <- function(x) format(x, big.mark = ",")
rows <- list()
add <- function(clause, what, observed, pass) rows[[length(rows) + 1L]] <<- data.frame(clause = clause, what = what, observed = observed, pass = pass, stringsAsFactors = FALSE)
info <- function(what, observed) add("reported", what, observed, NA)
comp_of <- function(d, f) { x <- rd(file.path(d, "pe_vs_bss_comparison.csv")); k <- which(tolower(gsub("[^a-z]", "", tolower(x$component))) == tolower(gsub("[^a-z]", "", tolower(COMP[[f]]))))
  if (length(k) != 1L) stop("component not found for ", f, " in ", d, ": ", paste(x$component, collapse = " | ")); x[k, ] }
divs <- function(d) { cr <- rd(file.path(d, "convergence_report.csv")); cr <- cr[match(paste0(FITS, "_Dungeness_Kept"), cr$fit), ]; stats::setNames(cr$divergence_fraction, FITS) }
cc <- rd(CC); cc89 <- rd(B89_CC); cc99 <- rd(B99_CC)
for (tr in names(NEW)) { n <- NEW[[tr]]
  cr <- rd(file.path(n, "convergence_report.csv")); fitted <- cr[!is.na(cr$ar_resolution), , drop = FALSE]; gate <- as.logical(fitted$pass_convergence) & fitted$method_selected == "BSS"
  add("1", sprintf("%s: every fit passes the gate and reports BSS", tr), sprintf("%d of %d fits", sum(gate, na.rm = TRUE), nrow(fitted)), nrow(fitted) == 4L && all(gate %in% TRUE))
  fs <- rd(file.path(n, "fit_data_summary.csv")); fs <- fs[match(paste0(FITS, "_Dungeness_Kept"), fs$fit), ]
  add("3", sprintf("%s: day spread 0.15, mean-one and shared on all four fits", tr),
      paste(sprintf("%s %.2f/%s/%s", FITS, fs$shared_tau_sigma, fs$tau_day_mean_one, fs$shared_tau), collapse = "; "),
      isTRUE(all.equal(fs$shared_tau_sigma, rep(0.15, 4))) && all(fs$tau_day_mean_one == 1L) && all(fs$shared_tau == 1L))
  for (f in FITS) {
    p <- file.path(n, sprintf("ppc_draws_%s_Dungeness_Kept.rds", f)); sp <- rd(file.path(n, sprintf("structural_params_%s_Dungeness_Kept.csv", f)))
    tb <- sp$mean[sp$parameter == "tau_bar[1]"]
    if (!file.exists(p) || length(tb) != 1L) { add("4", sprintf("%s %s: mean daily turnover over tau_bar within [0.99, 1.01]", tr, f), "the saved draws or the tau_bar row are missing", FALSE); next }
    L <- readRDS(p)$draws$L_out; r <- mean(L) / tb
    add("4", sprintf("%s %s: mean daily turnover over tau_bar within [0.99, 1.01]", tr, f), sprintf("%.4f (mean L %.4f, tau_bar mean %.4f)", r, mean(L), tb), r >= 0.99 && r <= 1.01)
  }
  for (f in FITS[3:4]) { a <- file.path(B99[[tr]], sprintf("bss_draws_summed_%s_Dungeness_Kept.csv", f)); s <- md5same(a, file.path(n, basename(a)))
    add("5", sprintf("%s %s: saved draws byte-identical to B99's", tr, f), if (s) "identical" else "DIFFER", s) }
  for (f in FITS[1:2]) { a <- comp_of(B89[[tr]], f)$BSS_catch; b <- comp_of(n, f)$BSS_catch; pct <- 100 * (b / a - 1); rg <- RANGE[[f]]
    add("6", sprintf("%s %s: expected catch within [%+.1f%%, %+.1f%%] of B89's", tr, f, rg[1], rg[2]), sprintf("%s against %s, %+.2f%%", fm(b), fm(a), pct), pct >= rg[1] && pct <= rg[2]) }
  dv <- divs(n)[["shore_all_gear"]]
  add("7", sprintf("%s shore_all_gear: divergent share below B99's %.4f", tr, DIV_B99[[tr]]), sprintf("%.4f (B99 %.4f, B89 %.4f)", dv, divs(B99[[tr]])[["shore_all_gear"]], divs(B89[[tr]])[["shore_all_gear"]]), isTRUE(dv < DIV_B99[[tr]]))
}
add("2", "the gear cross-check is within tolerance", sprintf("port %s [%s, %s]; gear %s, %+.2f%%, %s", fm(cc$pooled_median), fm(cc$pooled_lo95), fm(cc$pooled_hi95), fm(cc$gear_median), cc$gear_minus_pooled_pct, cc$verdict), identical(cc$verdict, "PASS"))
# REPORTED, NOT JUDGED
for (ref in list(list("B99", cc99), list("B89", cc89))) { c0 <- ref[[2]]
  info(sprintf("the port total against %s", ref[[1]]), sprintf("%s [%s, %s] against %s [%s, %s]: median %+.2f%%, half-width %+.1f%%", fm(cc$pooled_median), fm(cc$pooled_lo95), fm(cc$pooled_hi95),
       fm(c0$pooled_median), fm(c0$pooled_lo95), fm(c0$pooled_hi95), 100 * (cc$pooled_median / c0$pooled_median - 1), 100 * ((cc$pooled_hi95 - cc$pooled_lo95) / (c0$pooled_hi95 - c0$pooled_lo95) - 1))) }
for (tr in names(NEW)) { d0 <- divs(B89[[tr]]); d1 <- divs(B99[[tr]]); d2 <- divs(NEW[[tr]])
  for (f in FITS) { g <- function(d) { sp <- rd(file.path(d, sprintf("structural_params_%s_Dungeness_Kept.csv", f))); sp[sp$parameter == "tau_bar[1]", ] }
    a <- g(B89[[tr]]); b <- g(B99[[tr]]); x <- g(NEW[[tr]]); k <- comp_of(NEW[[tr]], f); k99 <- comp_of(B99[[tr]], f)$BSS_catch; k89 <- comp_of(B89[[tr]], f)$BSS_catch
    info(sprintf("%s %s: expected catch, tau_bar and the divergent share against B99 and B89; the PE against the BSS", tr, f),
         sprintf("catch %s (B99 %s, %+.2f%%; B89 %s, %+.2f%%); tau_bar mean %.3f, median %.3f [%.2f, %.2f] (B99 mean %.3f; B89 mean %.3f, the median day's); divergent %.4f (B99 %.4f, B89 %.4f); PE catch %s (SE %s), BSS %+.1f%%",
                 fm(k$BSS_catch), fm(k99), 100 * (k$BSS_catch / k99 - 1), fm(k89), 100 * (k$BSS_catch / k89 - 1), x$mean, x$median, x$lo95, x$hi95, b$mean, a$mean, d2[[f]], d1[[f]], d0[[f]], fm(k$PE_catch), fm(k$PE_catch_se), k$bss_vs_pe_catch_pct)) } }
for (tr in names(NEW)) if (file.exists(file.path(B99[[tr]], "model_adequacy.csv"))) { mn <- rd(file.path(NEW[[tr]], "model_adequacy.csv")); mo <- rd(file.path(B99[[tr]], "model_adequacy.csv")); fl <- grep("^flag_", names(mn), value = TRUE)
  for (f in FITS) { ff <- paste0(f, "_Dungeness_Kept"); fs_ <- function(m) { r <- m[m$fit == ff, ]; x <- fl[vapply(fl, function(k) isTRUE(as.logical(r[[k]])), logical(1))]; if (length(x)) paste(x, collapse = ", ") else "none" }
    info(sprintf("%s %s: adequacy flags, this render against B99", tr, f), sprintf("now: %s; B99: %s", fs_(mn), fs_(mo))) } }
res <- do.call(rbind, rows); ok <- all(res$pass[!is.na(res$pass)])
res$verdict <- if (ok) "ADOPTED BY THE RULE: every clause met" else "NOT MET: by the rule shared_tau_sigma goes back to A43's list and B99 stays the authoritative run"
op <- options(width = 250); print(res[, c("clause", "what", "observed", "pass")], row.names = FALSE, right = FALSE); options(op); cat("\nA44 render:", res$verdict[1], "\n")
out <- "05_output/a44_tau_mean_one_alone_check_2026-12-09.csv"; utils::write.csv(res, out, row.names = FALSE); cat("Wrote", out, "\n")
