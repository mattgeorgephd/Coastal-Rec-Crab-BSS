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
# ZERO-INFLATED NEGATIVE BINOMIAL POSTERIOR-PREDICTIVE ARITHMETIC
# -----------------------------------------------------------------------------
# WHY THIS FILE EXISTS
#   The catch likelihood became a MIXTURE on 2026-09-02 (`zi_catch = 1`):
#
#       P(Y = 0) = theta + (1 - theta) * NB2(0 | mu, r)
#       P(Y = y) =         (1 - theta) * NB2(y | mu, r)      for y > 0
#
#   Stan's `log_lik` was written against that mixture from the start, so `elpd_loo`,
#   the Pareto k diagnostics and every loo-derived number have always been correct.
#   The R-side posterior-predictive checks were NOT: `pit_block()` in
#   save_run_diagnostics.R and `calib()` in model_diagnostics.R both computed the
#   PIT, the coverage flags and `p_zero` from a plain NB2, i.e. from a likelihood the
#   model no longer used.
#
# WHAT THAT COST (2026-09-03 batch, stage Z1, shore all-gear catch stream)
#   ppc_byobs reported 676 observed zeros against 419.0 expected, z = +15.4, and the
#   batch recorded a REVIEW verdict reading "the zero bin got WORSE" against the
#   NB2 baseline's 605.4 / z = +3.8. The mixture expectation is 637.9, z = +2.0: the
#   zero bin narrows by about half, which is what the parameter was added to do. The
#   shore pot-closure replicate went from z = +2.9 to z = +0.8 the same way. The
#   feature was very nearly rejected on a diagnostic computed under the wrong model.
#   `pit_mean` (0.4325 against 0.4984), `pit_sd`, `coverage_50` (0.405 against 0.457)
#   and the `flag_pit_bias = TRUE` that Z1 raised on the shore all-gear fit are the
#   same artefact: with theta absorbing the excess zeros, lambda_C rises, and scoring
#   the observed zeros against the risen NB2 mean alone drags the PIT down.
#
# THE RULE THIS FILE ENFORCES
#   Every R-side predictive statistic is computed under the SAME likelihood Stan
#   sampled. `theta = NULL` reproduces the pre-2026-09-04 NB2 arithmetic bit for bit,
#   so every stream other than catch, and every run with `estimate_catch_zi = FALSE`,
#   is untouched. Only the catch stream of a zi_catch = 1 fit takes the mixture path.
#
# THE PIT IS NOT THE OBVIOUS FORMULA
#   The randomized PIT is F(y-1) + U * f(y), U ~ Uniform(0, 1), and its expectation
#   over U is F(y-1) + 0.5 * f(y). Under the mixture F(-1) = 0 while F(y) for y >= 0
#   carries the whole point mass theta, so the y = 0 case does NOT reduce to
#   theta + (1 - theta) * pit_nb2:
#
#       y = 0 :  0.5 * (theta + (1 - theta) * NB2_pmf(0))
#       y > 0 :  theta + (1 - theta) * (NB2_cdf(y-1) + 0.5 * NB2_pmf(y))
#
#   Folding the two lines into one expression is the natural mistake and it puts the
#   zero observations at roughly theta too high, which flatters the calibration of
#   exactly the observations the parameter was introduced to explain.
###############################################################################

# Randomized-PIT expectation for one observation, averaged over posterior draws.
#   y     scalar observed count
#   mu    numeric vector of draws of the NB2 mean
#   size  numeric vector of draws of the NB2 dispersion (same length as mu)
#   theta NULL (plain NB2) or a numeric vector of draws of the mixing weight
#   w     NULL (every draw weighs the same: mean(), the arithmetic of every run before
#         2026-12-09) or a weight per element summing to one (D58: the draws expanded over
#         the quadrature nodes of the per-day effort deviation, bss_day_effect_expand())
.bss_zi_wmean <- function(x, w) if (is.null(w)) mean(x) else sum(w * x)
bss_zi_pit <- function(y, mu, size, theta = NULL, w = NULL) {
  if (is.null(theta)) {
    return(.bss_zi_wmean(stats::pnbinom(y - 1, size = size, mu = mu) +
                         0.5 * stats::dnbinom(y, size = size, mu = mu), w))
  }
  if (y == 0) {
    .bss_zi_wmean(0.5 * (theta + (1 - theta) * stats::dnbinom(0, size = size, mu = mu)), w)
  } else {
    .bss_zi_wmean(theta + (1 - theta) * (stats::pnbinom(y - 1, size = size, mu = mu) +
                                         0.5 * stats::dnbinom(y, size = size, mu = mu)), w)
  }
}

# Model-implied P(Y = 0) for one observation, averaged over posterior draws. This is
# summed over ALL observations to form the expected zero count; see the note in
# save_run_diagnostics.R about why it must not be read off the observed zeros only.
bss_zi_p_zero <- function(mu, size, theta = NULL, w = NULL) {
  nb0 <- stats::dnbinom(0, size = size, mu = mu)
  if (is.null(theta)) .bss_zi_wmean(nb0, w) else .bss_zi_wmean(theta + (1 - theta) * nb0, w)
}

# Model-implied P(Y = k) for one observation, averaged over draws, for any k >= 1.
# Added 2026-09-05 because the ZERO bin alone was shown to be an insufficient check: the
# ZINB prototype halved the zero-bin z on shore all-gear (+3.8 -> +2.0) while the elpd
# split by count size showed the misfit had MIGRATED to y = 1 (-42.0 nats at 16.7 SE on
# 236 ones). With theta absorbing structural zeros, r_C doubles (0.95 -> 1.83), the NB2
# tightens, and the "almost-zero" count of 1 becomes the bin the model cannot reach.
# Excess mass at 0 AND 1 relative to NB2 is the signature of a two-regime process, which
# a hurdle or two-component mixture fits and a ZINB cannot. A count-bin table has to be
# read as a whole; a single bin passing is not evidence.
bss_zi_p_k <- function(k, mu, size, theta = NULL, w = NULL) {
  nbk <- stats::dnbinom(k, size = size, mu = mu)
  if (is.null(theta)) .bss_zi_wmean(nbk, w) else if (k == 0) .bss_zi_wmean(theta + (1 - theta) * nbk, w) else .bss_zi_wmean((1 - theta) * nbk, w)
}

###############################################################################
# THE PER-DAY EFFORT EFFECT IN THE EFFORT PREDICTIVE CHECKS (D58, 2026-12-09)
#
# Since A39 and A40 a gear or trailer count of a fit that carries the per-day effort
# effect has the likelihood mean
#     lambda_E[day] * m * exp(sigma_uE * uE_raw[eday] - sigma_uE^2 / 2),
# m the stream's expansion multiplier and eday the count's sampled-day index (Eday_Gear /
# Eday_T). bss_ppc_calibration(), pit_block() and .eod_decompose() formed the mean as
# lambda_E[day] * m, the model before A39, so on such a fit their effort rows described a
# model that was not the one fitted (the flag_pit_bias on the authoritative boat all-gear
# fit was the diagnostic's: 06_diagnostics/desk_ppc_day_effect_2026-11-27.R). Matt's
# decision (2026-12-09, option (a)): the three carry the factor, with the DAY-INTEGRATED
# statistic under the existing file names and the CONDITIONAL one beside it, as B85 did
# for the held-out-week check.
#
#   day-integrated   the count scored against its predictive on a NEW day at the same
#                    level: the deviation z ~ N(0, 1) integrated out of
#                    NB2(mu0 exp(sigma z - sigma^2 / 2), r_E). This is the calibration
#                    question (is a count the model has not seen a draw from what the model
#                    predicts for it), and it is what the gear and trailer rows of
#                    ppc_calibration_<fit>.csv and ppc_byobs_<fit>.csv hold on such a fit.
#                    Each count is scored marginally: the counts of one sampled day share a
#                    deviation, so their PITs are not independent and the sampling SD of a
#                    coverage is sqrt(0.25 / days), on days, not counts.
#   conditional      the count scored at its own day's FITTED deviation, the likelihood's
#                    mean. The deviation was fitted to the same counts, so this over-covers
#                    by construction (0.73 and 0.77 against a nominal 0.50 on B89); it is
#                    written to ppc_calibrationcond_<fit>.csv and ppc_byobscond_<fit>.csv,
#                    all streams, the OSP and catch rows the same as in the main file, and
#                    is not what the adequacy table reads.
#
# The integral is the trapezoid rule on z in [-8, 8] at step 0.25 (65 nodes); the integrand
# is a smooth function of z under a Gaussian weight, for which the rule converges
# geometrically, and bss_day_effect_grid_gap() measures the change on every other node.
# A fit without the effect takes none of this code: its files are those of every earlier run.
###############################################################################

# The draws of the per-day effort effect on the `use` subset, or NULL when the fit does
# not carry it. STOPS when the Stan data say the fit carries it and the draws cannot be
# read: degrading silently to the mean without the factor is the defect D58 was.
bss_day_effect_draws <- function(fit, stan_data, use) {
  if (!identical(as.integer(stan_data$effort_day_effect %||% 0L), 1L)) return(NULL)
  x <- try(rstan::extract(fit, pars = c("sigma_uE", "uE_raw")), silent = TRUE)
  if (inherits(x, "try-error") || is.null(x$sigma_uE) || !length(x$sigma_uE) || is.null(x$uE_raw))
    stop("the fit carries the per-day effort effect but sigma_uE / uE_raw cannot be extracted", call. = FALSE)
  sig <- as.numeric(x$sigma_uE)
  U <- matrix(x$uE_raw, nrow = length(sig))
  if (length(sig) < max(use)) stop("the per-day effort effect draws are shorter than the draw subset", call. = FALSE)
  list(sig = sig[use], U = U[use, , drop = FALSE])
}

# [draws x counts] the fitted day factor of each count: exp(sigma_uE * uE_raw[eday] - sigma_uE^2 / 2).
bss_day_effect_factor <- function(de, eday) {
  eday <- as.integer(eday)
  if (any(!is.finite(eday)) || any(eday < 1L) || any(eday > ncol(de$U)))
    stop("a count's day-effect index is outside uE_raw", call. = FALSE)
  exp(de$sig * de$U[, eday, drop = FALSE] - 0.5 * de$sig^2)
}

# The quadrature grid of the deviation: nodes z and weights summing to one.
bss_day_effect_grid <- function(h = 0.25, zmax = 8) {
  z <- seq(-zmax, zmax, by = h); w <- stats::dnorm(z); list(z = z, w = w / sum(w))
}

# One count's draws expanded over the grid: mu [draws * nodes] = mu0 exp(sigma z - sigma^2 / 2),
# size (and theta, when given) repeated to match, and w the weight of each element (the
# node's weight over the number of draws), so that bss_zi_pit(y, mu, size, w = w) is the
# day-integrated PIT. mu0, size and sig are the count's kept draws, the same length.
bss_day_effect_expand <- function(mu0, size, sig, grid = bss_day_effect_grid()) {
  nd <- length(mu0); K <- length(grid$z)
  list(mu = as.vector(mu0 * exp(outer(sig, grid$z) - 0.5 * sig^2)),
       size = rep(size, times = K), w = rep(grid$w, each = nd) / nd)
}

# The grid check: the day-integrated PIT of one count on the grid against the same on
# every other node. Used by the harness and by the writers' warning.
bss_day_effect_grid_gap <- function(y, mu0, size, sig, h = 0.25, zmax = 8) {
  f <- bss_day_effect_expand(mu0, size, sig, bss_day_effect_grid(h, zmax))
  cgrid <- bss_day_effect_grid(2 * h, zmax)
  g <- bss_day_effect_expand(mu0, size, sig, cgrid)
  abs(bss_zi_pit(y, f$mu, f$size, w = f$w) - bss_zi_pit(y, g$mu, g$size, w = g$w))
}

# Pull theta_C draws for the CATCH stream, or NULL when the fit is plain NB2.
#   Returns a numeric vector on the `use` draw subset, or NULL. NULL is returned for
#   any failure, so a fit that predates the parameter, or an extraction that throws,
#   degrades to the NB2 arithmetic rather than aborting the diagnostics block.
bss_zi_theta_draws <- function(fit, stan_data, use) {
  if (!identical(as.integer(stan_data$zi_catch %||% 0L), 1L)) return(NULL)
  th <- try(rstan::extract(fit, pars = "theta_C")$theta_C, silent = TRUE)
  if (inherits(th, "try-error") || is.null(th)) return(NULL)
  th <- as.numeric(th)
  if (length(th) < max(use)) return(NULL)
  th[use]
}
