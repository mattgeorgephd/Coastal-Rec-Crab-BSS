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
# =============================================================================
# diagnose_effort_overdispersion.R
#
# T1.5 step 2: decompose the effort-count posterior predictive variance into its
# latent (process/parameter) and observation (negative-binomial) parts, so the
# lever behind the effort over-dispersion seen in the PPC (central-hump PITs,
# coverage_50 ~ 0.63-0.75 vs the nominal 0.50) is identified before any prior or
# model change is made.
#
# WHY THIS CANNOT RUN ON THE COMMITTED CSVs
#   The decomposition needs the JOINT posterior draws of the latent effort
#   intensity lambda_E_S at each effort-observation day together with the r_E,
#   R_G and trailer-expansion draws (R_G_boat on the current pooled model; R_T only on a
#   legacy fit, see below). The committed outputs carry only summaries (structural_*
#   has r_E as a mean; bss_daily_effort_* has E = lambda_E * L as daily
#   quantiles), so this operates on the in-memory stanfit objects.
#
# THE MATH (law of total variance)
#   Each gear count is   Gear_I[i] ~ NB2(mu_i, r_E),  mu_i = lambda_E[d_i] * R_G
#   Each trailer count is T_I[i]   ~ NB2(mu_i, r_E),  mu_i = lambda_E[d_i] * m
#     where m is the trailer MULTIPLIER, which is model-dependent and is a RECIPROCAL on
#     the current pooled model: POOL-1 retired R_T (it was pinned at 1.00 by a bernoulli on
#     a vector of ones) in favour of R_G_boat, with mean lambda_E / R_G_boat. So
#     m = 1 / R_G_boat where the fit declares R_G_boat, and m = R_T only on a legacy fit.
#     bss_trailer_par() / bss_trailer_multiplier() resolve this; do not hard-code either.
#   NB2(mu, r) has mean mu and variance mu + mu^2 / r. Integrating the predictive
#   over the posterior of (mu_i, r_E):
#       Var(Y_i) = E[ Var(Y_i | mu_i, r_E) ] + Var( E[Y_i | mu_i, r_E] )
#                = E[mu_i] + E[mu_i^2 / r_E] + Var(mu_i)
#   giving three additive components per observation:
#       V_pois   = E[mu_i]            irreducible Poisson sampling
#       V_nb     = E[mu_i^2 / r_E]    NB observation over-dispersion  (r_E lever)
#       V_latent = Var(mu_i)          process + parameter uncertainty (sigma_eps_E
#                                     / single-cell level lever, T2.5)
#   Summed across observations and normalized, the shares say which reducible
#   component dominates the over-wide predictive:
#       share_nb  > share_latent  ->  the r_E / sigma_r_E prior is the lever (T1.5
#                                     option 5a; pair with the T1.3 sweep)
#       share_latent > share_nb   ->  the latent scale sigma_eps_E or the T2.5
#                                     single-cell level redundancy is the lever
#   V_pois is irreducible (Poisson floor); it is reported for context, not as a
#   lever.
#
# THE PER-DAY EFFORT EFFECT (A39) IS A FOURTH COMPONENT (D58, 2026-12-09)
#   On a fit that carries it, the count's mean is mu_i * F, F = exp(sigma_uE z - sigma_uE^2 / 2),
#   z ~ N(0, 1) the sampled day's deviation, so E[F] = 1 and E[F^2] = exp(sigma_uE^2). For a
#   count on a NEW day, by the law of total variance over (mu_i, r_E, sigma_uE) and z:
#       Var(Y_i) = E[mu_i] + E[mu_i^2 exp(sigma_uE^2) / r_E]
#                  + E[mu_i^2 (exp(sigma_uE^2) - 1)] + Var(mu_i)
#       V_pois   = E[mu_i]                               unchanged
#       V_nb     = E[mu_i^2 exp(sigma_uE^2) / r_E]       the NB term at the day's own mean
#       V_day    = E[mu_i^2 (exp(sigma_uE^2) - 1)]       the day-to-day spread the model fits
#       V_latent = Var(mu_i)                             unchanged
#   Until 2026-12-09 this file used the first decomposition on such a fit, the model before
#   A39: the day effect's variance was missing from the total and from the NB term, so the
#   shares were not the fitted model's. share_day_effect is 0 on a fit without the effect,
#   whose other columns are the earlier ones exactly. V_day is the modelled spread of effort
#   between days at one level; it is reported, and it is not a lever to tune.
#
# WHAT THIS DOES NOT DO
#   It does not, by itself, prove the model is over-dispersed; the PPC
#   (ppc_calibration_*) establishes that. This attributes the over-dispersion to
#   a tunable part. It changes nothing in the model and writes only CSVs, so it
#   is safe to add to any run. A correction (tightening sigma_r_E, or addressing
#   the latent scale) is a separate, sign-off-gated step (T1.5 step 5).
#
# USAGE
#   Pipeline mode (recommended; writes a committed output every run). Add a chunk
#   after section 7.12 (the per-fit model diagnostics):
#
#     ```{r effort_overdispersion, eval = run_bss}
#     cat("\n=== Effort over-dispersion decomposition (T1.5) ===\n")
#     for (label in names(bss_all)) {
#       b <- bss_all[[label]]
#       if (is.null(b$fit)) next                 # PE-only entry: nothing to fit
#       write_effort_overdispersion_diag(
#         b$fit,
#         if (!is.null(b$bss_data)) b$bss_data else NULL,
#         label, output_dir)
#     }
#     ```
#
#   Post-run / same-session mode (no re-run; bss_all still in memory):
#
#     write_effort_overdispersion_diag(
#       bss_all[["shore_all_gear_Dungeness_Kept"]]$fit,
#       bss_all[["shore_all_gear_Dungeness_Kept"]]$bss_data,
#       "shore_all_gear_Dungeness_Kept", output_dir)
#
# OUTPUT
#   effort_overdispersion_decomp_<label>.csv  one row per data_type (gear/trailer)
#     with n_obs, n_draws_used, rE_median, R_median, mean_mu, the four variance
#     shares (share_day_effect is 0 on a fit without the per-day effort effect), the predictive and NB-only variance-to-mean ratios, the attached PPC
#     coverage_50 / pit_sd if ppc_calibration_<label>.csv is present, and the
#     lever verdict.
#   effort_overdispersion_byobs_<label>.csv   per-observation components (small;
#     n_obs is in the low hundreds) for plotting or closer inspection.
#
# Auto-sourced by the RMD's purrr::walk(list.files(here("03_R_functions"), ...),
# source). Every piece is tryCatch-wrapped so it cannot break a run.
# =============================================================================

# Decompose one set of effort observations (a single data_type) into the three
# variance components. obs_days is an integer vector into 1:D; Rdraws is the
# length-nd expansion-ratio draw vector (R_G for gear; the trailer MULTIPLIER, 1/R_G_boat
# on the current pooled model, for trailer -- see bss_trailer_multiplier()); rEdraws
# is the length-nd r_E draw vector; lamE is the [nd, D] latent-intensity matrix.
# sig: NULL (no per-day effort effect; the three-part decomposition of every earlier run) or
# the length-nd sigma_uE draw vector (D58: the four-part one).
.eod_decompose <- function(lamE, obs_days, Rdraws, rEdraws, min_valid = 20, sig = NULL) {
  nd <- nrow(lamE)
  lam_obs <- lamE[, obs_days, drop = FALSE]          # [nd, n_obs]
  # mu[i, j] = lam_obs[i, j] * Rdraws[i]. Column-wise recycling of a length-nd
  # vector down an nd-row matrix gives exactly this per-draw scaling (the same
  # recycling verified in the PPC fix). Rdraws and rEdraws are length nd.
  mu  <- lam_obs * Rdraws
  mu[!is.finite(mu)] <- NA                            # weakly-identified fits can
                                                      # overflow exp(); drop those
                                                      # draws per observation
  mu2 <- mu * mu
  if (is.null(sig)) {
    mu2_over_r <- mu2 / rEdraws                       # mu2[i,j] / rEdraws[i]
    E_day <- rep(0, ncol(mu))
  } else {
    e2 <- exp(sig^2)                                  # E[F^2] per draw; recycles down the rows
    mu2_over_r <- mu2 * e2 / rEdraws
    E_day <- colMeans(mu2 * (e2 - 1), na.rm = TRUE)
  }

  n_valid <- colSums(is.finite(mu))
  E_mu  <- colMeans(mu,         na.rm = TRUE)
  E_mu2 <- colMeans(mu2,        na.rm = TRUE)
  E_nb  <- colMeans(mu2_over_r, na.rm = TRUE)
  Var_mu <- pmax(E_mu2 - E_mu^2, 0)                   # clamp tiny negative (fp)

  keep <- is.finite(E_mu) & is.finite(E_nb) & is.finite(Var_mu) & is.finite(E_day) &
          (n_valid >= min_valid) & (E_mu > 0)
  V_pois <- E_mu[keep]; V_nb <- E_nb[keep]; V_latent <- Var_mu[keep]; V_day <- E_day[keep]
  days_k <- obs_days[keep]
  # the three-part sum is kept as it was written, so a fit without the effect is bit-identical
  V_total <- if (is.null(sig)) V_pois + V_nb + V_latent else V_pois + V_nb + V_day + V_latent

  S_pois <- sum(V_pois); S_nb <- sum(V_nb); S_lat <- sum(V_latent); S_day <- sum(V_day)
  S_tot  <- if (is.null(sig)) S_pois + S_nb + S_lat else S_pois + S_nb + S_day + S_lat

  list(
    n_obs        = length(V_pois),
    n_dropped    = sum(!keep),
    mean_mu      = mean(V_pois),
    share_poisson         = if (S_tot > 0) S_pois / S_tot else NA_real_,
    share_nb_overdisp     = if (S_tot > 0) S_nb  / S_tot else NA_real_,
    share_latent          = if (S_tot > 0) S_lat / S_tot else NA_real_,
    share_day_effect      = if (S_tot > 0) S_day / S_tot else NA_real_,
    pred_vmr_mean = mean(V_total / V_pois),           # predictive variance / mean
    nb_vmr_mean   = mean((V_pois + V_nb) / V_pois),   # NB-only (1 + E[mu^2/r]/E[mu])
    byobs = data.frame(
      day = days_k, mean_mu = V_pois,
      V_poisson = V_pois, V_nb_overdisp = V_nb, V_latent = V_latent,
      V_day_effect = V_day,
      V_total = V_total,
      pred_vmr = V_total / V_pois,
      stringsAsFactors = FALSE
    )
  )
}

write_effort_overdispersion_diag <- function(fit, stan_data, label, output_dir,
                                             n_draws_use = 2000, seed = 1L) {
  # 2026-09-28: SEEDED, with the caller's RNG restored. The draw subsample below was the last
  # unseeded one in the per-fit outputs: the 2026-08-27 pass seeded save_run_diagnostics() and
  # bss_ppc_calibration() and missed this one, so effort_overdispersion_* moved between two
  # renders of bit-identical fits (measured on the authoritative run against rung M6, same
  # shore fits: rE_median 5.338 -> 5.371, the variance shares in the third decimal) while
  # every other per-fit file matched byte for byte. The restore keeps any later RNG consumer
  # where it was.
  .had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  .old_seed <- if (.had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE) else NULL
  on.exit({
    if (.had_seed) assign(".Random.seed", .old_seed, envir = globalenv())
    else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) rm(".Random.seed", envir = globalenv())
  }, add = TRUE)
  res <- tryCatch({
    if (is.null(fit)) { cat(sprintf("  %s: no fit; skipped.\n", label)); return(invisible(NULL)) }
    if (is.null(stan_data)) {
      cat(sprintf("  %s: stan_data not carried on the fit; skipped (add bss_data to bss_all).\n", label))
      return(invisible(NULL))
    }

    # Model-agnostic trailer expansion (pooled R_T vs gear-resolved R_G_boat).
    trailer_par <- bss_trailer_par(fit)
    ex <- rstan::extract(fit, pars = bss_extract_pars(fit, c("lambda_E_S", "r_E", "R_G")))
    ndraw <- length(ex$r_E)
    set.seed(as.integer(seed))
    use <- if (ndraw > n_draws_use) sort(sample.int(ndraw, n_draws_use)) else seq_len(ndraw)
    nd  <- length(use)

    # Same hardened reduction as the PPC: lambda_E_S is array[S] matrix[D,G];
    # rstan returns [iter, S, D, G]; reduce to [draws, D] for the S=1, G=1 pooled
    # model and guard dropped size-1 dims.
    get_lam <- function(arr) {
      d <- dim(arr)
      m <- if (length(d) == 4) arr[use, 1, , 1]
           else if (length(d) == 3) arr[use, , 1]
           else if (length(d) == 2) arr[use, ]
           else stop(sprintf("unexpected lambda dims: %s", paste(d, collapse = "x")))
      matrix(m, nrow = nd)
    }
    lamE <- get_lam(ex$lambda_E_S)                    # [draws, D]

    # Scalars come back as length-1-dim arrays; as.numeric strips the stray dim
    # (the Fix-3 lesson) so the column-wise recycling in .eod_decompose is correct.
    rE <- as.numeric(ex$r_E[use])
    RG <- as.numeric(ex$R_G[use])
    # .eod_decompose computes mu = lam_obs * Rdraws, so the trailer stream needs
    # the MULTIPLIER form: 1/R_G_boat wherever the fit declares R_G_boat (which is BOTH
    # production models today; the pooled one retired R_T in POOL-1), or R_T on a legacy
    # fit that still declares it. bss_trailer_par() picks; do not assume by model. The
    # reported R_median for the trailer is therefore that multiplier, not
    # R_G_boat itself, on the gear-resolved model.
    RT <- bss_trailer_multiplier(ex, trailer_par, use)
    # D58 (2026-12-09): the per-day effort effect's sigma_uE draws on the same subset, NULL
    # on a fit without it (zinb_ppc.R). Both effort streams of a fit carry the one effect.
    de <- bss_day_effect_draws(fit, stan_data, use)

    # Optionally attach the PPC miscalibration for side-by-side reading.
    ppc_path <- file.path(output_dir, sprintf("ppc_calibration_%s.csv", label))
    ppc <- if (file.exists(ppc_path)) {
      tryCatch(utils::read.csv(ppc_path, stringsAsFactors = FALSE), error = function(e) NULL)
    } else NULL
    ppc_lookup <- function(dt) {
      if (is.null(ppc)) return(c(coverage_50 = NA_real_, pit_sd = NA_real_))
      row <- ppc[ppc$data_type == dt, , drop = FALSE]
      if (nrow(row) == 0) return(c(coverage_50 = NA_real_, pit_sd = NA_real_))
      c(coverage_50 = row$coverage_50[1], pit_sd = row$pit_sd[1])
    }

    verdict <- function(d) {
      if (!is.finite(d$share_nb_overdisp) || !is.finite(d$share_latent)) return("indeterminate")
      if (is.finite(d$share_day_effect) && d$share_day_effect > 0 &&
          d$share_day_effect >= d$share_nb_overdisp && d$share_day_effect >= d$share_latent)
        return("the per-day effort deviation dominates: the day-to-day spread the model fits (sigma_uE, A39); reported, not a lever")
      if (d$share_nb_overdisp >= d$share_latent)
        "observation NB over-dispersion dominates: lever is r_E / sigma_r_E prior (T1.5 5a; pair with T1.3)"
      else
        "latent process variance dominates: lever is sigma_eps_E or the single-cell level (T2.5), not r_E"
    }

    types <- list()
    if (!is.null(stan_data$Gear_n) && stan_data$Gear_n > 0)
      types[["gear"]]    <- list(days = as.integer(stan_data$day_Gear), R = RG)
    if (!is.null(stan_data$T_n) && stan_data$T_n > 0 && !is.null(RT))
      types[["trailer"]] <- list(days = as.integer(stan_data$day_T),    R = RT)

    if (length(types) == 0) {
      cat(sprintf("  %s: no gear or trailer effort observations; skipped.\n", label))
      return(invisible(NULL))
    }

    summ_rows <- list(); byobs_all <- list()
    D <- ncol(lamE)
    for (dt in names(types)) {
      days <- types[[dt]]$days
      days <- days[is.finite(days) & days >= 1 & days <= D]
      if (length(days) == 0) next
      d <- .eod_decompose(lamE, days, types[[dt]]$R, rE, sig = de$sig)
      pc <- ppc_lookup(dt)
      summ_rows[[dt]] <- data.frame(
        fit = label, data_type = dt,
        n_obs = d$n_obs, n_obs_dropped = d$n_dropped, n_draws_used = nd,
        rE_median = stats::median(rE), R_median = stats::median(types[[dt]]$R),
        mean_mu = round(d$mean_mu, 3),
        share_poisson      = round(d$share_poisson, 4),
        share_nb_overdisp  = round(d$share_nb_overdisp, 4),
        share_latent       = round(d$share_latent, 4),
        share_day_effect   = round(d$share_day_effect, 4),
        pred_vmr_mean = round(d$pred_vmr_mean, 3),
        nb_vmr_mean   = round(d$nb_vmr_mean, 3),
        ppc_coverage_50 = round(unname(pc["coverage_50"]), 4),
        ppc_pit_sd      = round(unname(pc["pit_sd"]), 4),
        lever = verdict(d),
        stringsAsFactors = FALSE
      )
      bo <- d$byobs; bo$data_type <- dt
      byobs_all[[dt]] <- bo
      cat(sprintf(
        "  %s [%s]: n=%d | shares pois/NB/latent/day = %.2f/%.2f/%.2f/%.2f | pred VMR %.2f (NB-only %.2f)%s\n      -> %s\n",
        label, dt, d$n_obs, d$share_poisson, d$share_nb_overdisp, d$share_latent, d$share_day_effect,
        d$pred_vmr_mean, d$nb_vmr_mean,
        if (is.finite(pc["coverage_50"])) sprintf(" | PPC cov50 %.2f, pit_sd %.3f", pc["coverage_50"], pc["pit_sd"]) else "",
        verdict(d)))
    }

    if (length(summ_rows) > 0) {
      summ <- do.call(rbind, summ_rows)
      utils::write.csv(summ, file.path(output_dir,
        sprintf("effort_overdispersion_decomp_%s.csv", label)), row.names = FALSE)
    }
    if (length(byobs_all) > 0) {
      bo <- do.call(rbind, byobs_all)
      bo <- bo[, c("data_type", "day", "mean_mu", "V_poisson", "V_nb_overdisp",
                   "V_latent", "V_day_effect", "V_total", "pred_vmr")]
      utils::write.csv(bo, file.path(output_dir,
        sprintf("effort_overdispersion_byobs_%s.csv", label)), row.names = FALSE)
    }
    invisible(TRUE)
  }, error = function(e) {
    cat(sprintf("  [eod] %s skipped: %s\n", label, conditionMessage(e)))
    invisible(NULL)
  })
  res
}
