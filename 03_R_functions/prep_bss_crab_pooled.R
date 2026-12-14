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
# prep_bss_crab_pooled.R  (pooled-CPUE driver)
#
# Build the Stan data list for crab_bss_pooled.stan (adaptive AR resolution, data-
# driven R_G prior, L_effective, effort-unit spec via bss_effort_spec). Extracted
# from the pooled driver and renamed prep_bss_crab_pooled (distinct from the gear-
# resolved prep_bss_crab_gear). Pure given its arguments.
###############################################################################

# force_resolution (improvement 7): when non-NULL, use this AR resolution verbatim,
# bypassing both the coverage rule and ar_max_resolution. The escalation ladder in the
# driver passes each rung in turn; NULL preserves the historical data-driven behaviour.
prep_bss_crab_pooled <- function(days, summ, est_catch_group, params, population_name,
                          gear_regime = NULL, ie_data = NULL, force_resolution = NULL) {

  eff <- summ$effort_index |> filter(count_sequence <= params$bss_max_count_seq)
  D <- nrow(days); G <- 1L; S <- 1L

  eff_d <- eff |> left_join(days |> select(event_date,day_index), by="event_date") |> filter(!is.na(day_index))

  is_shore <- (population_name == "shore")

  # --- P1/POOL-3/POOL-7: effort-unit specification (shared with run_pe via the module
  # 03_R_functions/bss_effort_spec.R, so the BSS and PE can never land on different
  # scales). As of v7.7 BOTH components are on gear-deployments (h = number_of_gear):
  #   shore -> E_scale = R_G (lambda_E is crabbers -> gear), L = tau_shore   (POOL-7)
  #   boat  -> E_scale = 1   (lambda_E is already gear),     L = tau_boat    (POOL-1/3)
  # replacing the old crabber-hours (shore) and flat gear-hours L = 24 (boat) scales.
  # Set params$shore_effort_unit = "crabber-hours" to revert shore only.
  eff_spec <- bss_effort_spec(is_shore, days, params)
  cat(sprintf("  Effort unit: %s (effort_scale_gear=%d)\n",
              eff_spec$unit, eff_spec$effort_scale_gear))

  # --- Adaptive AR temporal resolution (POOL-6: shared selector) ------------
  # Resolution selection (the finest daily/weekly/monthly the effort series
  # supports), the per-population cap (params$ar_max_resolution), the
  # params$ar_force experiment override, and the day -> AR-period mapping now
  # live in the shared module 03_R_functions/bss_ar_resolution.R
  # (bss_select_ar_resolution), so the pooled and gear-resolved tracks use ONE
  # selector and cannot drift. Pooled is the DATA-DRIVEN caller:
  # fixed_resolution = NULL means 'pick from data density, then apply the cap'.
  # gear_regime lets the cap differ by sub-season (e.g. the pooled shore caps its
  # thin pot-closure fit at biweekly while the all-gear fit stays data-driven at
  # daily); NULL preserves the original per-population cap behavior.
  ar_sel        <- bss_select_ar_resolution(days, eff_d, population_name, params,
                                             fixed_resolution = force_resolution,
                                             gear_regime = gear_regime)
  ar_resolution <- ar_sel$resolution
  P_n           <- ar_sel$P_n
  pvec          <- ar_sel$pvec

  # --- Interview data (all interviews used, no subsampling) ---
  int_cg <- summ$interview |>
    mutate(fish_count = .data[[est_catch_group]])

  # P1/POOL-3/POOL-7: the CPUE denominator is the effort unit's h column (boat and,
  # as of v7.7, shore: number_of_gear = deployments; shore reverts to
  # fishing_time_total = crabber-hours if shore_effort_unit is changed back). Drop
  # interviews lacking a finite positive h so c[a] ~ NB2(lambda_C * h, r_C) is
  # well-defined, whatever effort unit is selected.
  h_vec_name <- eff_spec$h_col
  .hv <- suppressWarnings(as.numeric(int_cg[[h_vec_name]]))
  int_cg <- int_cg[is.finite(.hv) & .hv > 0, , drop = FALSE]
  cat(sprintf("  CPUE denominator: %s (%s), %d interviews with valid h\n",
              h_vec_name, eff_spec$unit, nrow(int_cg)))

  int_d <- int_cg |> left_join(days |> select(event_date,day_index), by="event_date") |>
    filter(!is.na(day_index)) |> distinct(interview_id, .keep_all=TRUE)

  # POOL-2: incomplete-trip filter for the BSS CPUE likelihood. Incomplete trips
  # (soak-time gear not yet retrieved) read ~-20% low for pots/traps, biasing the
  # shore CPUE, hence the publication shore estimate, low. Gear-resolved filters
  # these; pooled previously did not (trip_status was computed at L504 but never
  # used). Toggle with params$filter_incomplete_trips (default TRUE). Missing
  # status is KEPT (a blank completed_trip may be complete; dropping it loses data).
  # The filter also propagates to intA below (the gear-per-group / trailer set),
  # matching the gear-resolved structure.
  n_before_trip_filter <- nrow(int_d)
  if(isTRUE(params$filter_incomplete_trips)) {
    int_d <- int_d |> filter(trip_status == "Complete" | is.na(trip_status))
    cat(sprintf("  Incomplete-trip filter ON: %d -> %d interviews (removed %d)\n",
                n_before_trip_filter, nrow(int_d), n_before_trip_filter - nrow(int_d)))
  } else {
    cat("  Incomplete-trip filter OFF (retaining all trips)\n")
  }

  intA <- int_d |> filter(!is.na(number_of_gear), number_of_gear>0, angler_count>0)

  # POOL-1: Stan declares Gear_A_boat as int<lower=1>, fed from as.integer(number_of_gear).
  # number_of_gear is whole pots, but guard defensively: drop any boat interview whose
  # integer gear count is < 1 so the Gear_A_boat[a] ~ poisson(R_G_boat) term never
  # receives a 0 (which aborts the fit). Never triggers on clean data.
  if(!is_shore && nrow(intA) > 0) {
    .ng_int <- as.integer(suppressWarnings(as.numeric(intA$number_of_gear)))
    n_bad <- sum(!is.finite(.ng_int) | .ng_int < 1)
    if(n_bad > 0) {
      cat(sprintf("  POOL-1: dropping %d boat interview(s) with gear count < 1\n", n_bad))
      intA <- intA[is.finite(.ng_int) & .ng_int >= 1, , drop = FALSE]
    }
  }

  cat(sprintf("  Using ALL %d interviews (no subsampling)\n", nrow(int_d)))

  # --- Effort expansion factor L (from the effort spec) ---
  # P1/POOL-3: L is a PARAMETER in BOTH populations now (estimate_L = 1). BOTH are
  # TURNOVERS since v7.7, and both centres are now data-derived: shore tau_shore (2.477 on
  # 2024-25, from the I/E time column) and boat tau_boat (~2.98, from the OSP/trailer
  # calibration, and shared across the boat fits as tau_bar). This comment said "the I/E-
  # derived effective day length in hours" for shore and "~1.2" for the boat until
  # 2026-09-12; both were retired, the first by v7.7 and the second on 2026-09-08. The
  # boat's L replaced the old flat L = 24 gear-hours (POOL-3). Its prior SD
  # comes from the effort spec so uncertainty propagates into the boat total.
  L_data_vec      <- eff_spec$L_data
  L_sigma_vec     <- eff_spec$L_prior_sigma
  estimate_L_flag <- 1L
  # 2026-09-12: the label is READ FROM THE SPEC, not hard-coded per population. It said
  # "effective day length, hours" for shore in every run log since v7.7, which is the
  # retired unit; bss_effort_spec() is the single source of the unit and already carries it.
  cat(sprintf("  L (%s): range [%.2f, %.2f], sigma [%.2f, %.2f], estimate_L=1\n",
              eff_spec$L_unit %||% if(is_shore) "shore turnover" else "tau_boat, deployment turnover",
              min(L_data_vec), max(L_data_vec), min(L_sigma_vec), max(L_sigma_vec)))

  # --- Sparse effort observation counts ---
  n_gear <- if(is_shore) nrow(eff_d) else 0L
  n_trailer <- if(!is_shore) nrow(eff_d) else 0L
  n_effort_obs <- n_gear + n_trailer
  # 2026-10-18 (D45 lever, B68): one index per SAMPLED day for the effort counts, so the Stan
  # day effect (effort_day_effect = 1) can share a deviation across a day's repeat counts.
  .eday_levels <- sort(unique(eff_d$day_index))
  .eday <- match(eff_d$day_index, .eday_levels)
  # A40 (2026-10-19): THE IDENTIFICATION FLOOR. The day effect is identified only where a day carries
  # repeat counts; with one count per day it is the count noise under another name and sigma_uE trades
  # off with sigma_r_E along a ridge (B69: n_eff 301 on the shore pot-closure fit). Below the floor the
  # term is OFF for this fit, which is the model without it bit for bit, and the run warnings say so.
  .n_repeat_days <- sum(table(eff_d$day_index) >= 2L)
  .ede_on <- isTRUE(params$effort_day_effect)
  .ede_floor <- as.integer(params$effort_day_effect_min_repeat_days %||% 0L)
  if (.ede_on && .n_repeat_days < .ede_floor) {
    .ede_on <- FALSE
    .msg <- sprintf(paste0("%s/%s: the per-day effort effect is OFF for this fit: %d sampled day(s) carry repeat counts, below ",
                           "effort_day_effect_min_repeat_days = %d (A40); the fit is the model without the term, bit for bit"),
                    population_name, gear_regime %||% "", .n_repeat_days, .ede_floor)
    cat("  ", .msg, "\n")
    if (exists("bss_warn", mode = "function")) bss_warn("effort day effect", .msg, severity = "note")
  } else if (.ede_on) {
    cat(sprintf("  Per-day effort effect ON for this fit: %d sampled day(s) carry repeat counts (floor %d)\n", .n_repeat_days, .ede_floor))
  }
  cat(sprintf("  Sparse eps_E_H: %d effort obs\n", n_effort_obs))

  # --- Phase 1: OSP boat-count second effort stream (boat fits only) ---------
  # OSP daily boat TOTAL (all private boats), observed on ~148 in-window days
  # (mostly summer). Enters Stan as a second observation of the SAME latent
  # lambda_E via kappa_OSP (the OSP/trailer overlap ratio ~3), so dense summer OSP
  # tightens boat effort while the trailer stream carries the OSP-dark winter.
  # fetch_osp_boat_counts() already de-dups, keeps observed zeros, and windows the
  # series; here we keep the days that fall in THIS fit's day set. Behavior-neutral
  # when OSP_n = 0 (shore, or use_osp_boat_counts = FALSE): kappa_OSP samples its prior.
  osp_match <- tibble(event_date = as.Date(character()), day_index = integer(), count_quantity = numeric())
  if (!is_shore && isTRUE(params$use_osp_boat_counts)) {
    # D41 (c), 2026-10-19: the driver lifts the series into params (one file read per run, and an
    # ingest ERROR stops the run there, not at the first boat fit); the read below serves a
    # standalone call (the harness, a dump script).
    osp_raw <- params$osp_boat_series %||% fetch_osp_boat_counts(params)
    # improvement 8: the crab-only rows ride along as an attribute. Prefer whatever the
    # driver already lifted into params (one read per run); fall back to this read so the
    # prep works standalone.
    if (is.null(params$osp_crab_rows)) params$osp_crab_rows <- attr(osp_raw, "osp_crab_rows")
    if (!is.null(osp_raw) && nrow(osp_raw) > 0) {
      osp_match <- osp_raw |>
        inner_join(days |> select(event_date, day_index), by = "event_date") |>
        filter(!is.na(day_index))
    }
  }
  OSP_n <- nrow(osp_match)
  if (OSP_n > 0)
    cat(sprintf("  OSP boat-count stream: %d in-window days (kappa_OSP prior center %.2f)\n",
                OSP_n, params$osp_scale_prior_mu %||% 3.0))

  # --- Phase 2/3: crabbing-fraction f Stan data (boat only, per stratum; see crab_fraction.R) ---
  # D40: each day's observed boat volume (OSP total, else trailers x turnover centre),
  # for the crabbing share's volume term; unused on shore and when the term is off.
  f_day_volume <- if (!is_shore) crab_fraction_day_volume(days, eff_d, osp_match, L_data_vec) else NULL
  cf_data <- crab_fraction_stan_data(is_shore, days, params, day_volume = f_day_volume)

  # --- I/E observations (population-aware since A37, 2026-10-16; D35) ---
  # improvement 1/2 fix: the shore OBSERVED quantity follows the effort unit, via
  # eff_spec$ie_obs_col. Under gear-deployments the Stan predicted mean is
  # lambda_E * tau_shore = crabber TRIPS, so the observation is the crabber ARRIVAL count
  # (ie_trips); under a time unit it stays crabber-hours. Before this fix the deployment
  # path compared crabber-hours against crabber-trips (a ~4x scale mismatch; see
  # bss_effort_spec.R). Set params$ie_shore_obs_unit = "crabber_hours" to reproduce it.
  # A37 (D35): the BOAT stream, as prep_bss_crab_gear() has fed it since GR-7 Phase 1: the WBL
  # boat I/E days' trips (ie_trips), predicted (lambda_E / R_G_boat) * tau (ie_group_scale = 1
  # in Stan), read when use_boat_ie = TRUE and at least ie_min_obs_boat days fall in the
  # window. It is what identifies tau_boat directly. Until A37 this track never fed it, so on
  # a season with boat I/E days the two tracks' boat turnovers were informed differently (D35).
  # 2024-25 has no WBL boat I/E day in the window and 2025-26 one (below the floor), so on both
  # the Stan data are what they were.
  ie_obs_col  <- if (is_shore) (eff_spec$ie_obs_col  %||% "ie_crabber_hours") else "ie_trips"
  ie_obs_unit <- if (is_shore) (eff_spec$ie_obs_unit %||% "crabber-hours") else "boat trips"
  ie_match <- tibble(event_date = Date(), ie_obs = numeric())
  ie_group_scale <- as.integer(!is_shore)
  ie_want <- is_shore || isTRUE(params$use_boat_ie)
  if(!is.null(ie_data) && nrow(ie_data) > 0 && ie_want) {
    if (!ie_obs_col %in% names(ie_data))
      stop("prep_bss_crab_pooled(): the I/E observation column '", ie_obs_col,
           "' required by effort unit '", eff_spec$unit, "' is missing from ie_data. ",
           "fetch_ie_data() should emit it; check 03_R_functions/bss_day_length.R.",
           call. = FALSE)
    ie_match <- ie_data |>
      filter(population == if (is_shore) "shore" else "private_boat") |>
      inner_join(days |> select(event_date, day_index), by = "event_date") |>
      mutate(ie_obs = suppressWarnings(as.numeric(.data[[ie_obs_col]]))) |>
      filter(!is.na(day_index), is.finite(ie_obs), ie_obs > 0)
  }

  IE_n <- nrow(ie_match)
  if(IE_n > 0) {
    cat(sprintf("  I/E observations: %d days (%s range: %.0f-%.0f; predicted lambda_E * L where L is %s)\n",
                IE_n, ie_obs_unit, min(ie_match$ie_obs), max(ie_match$ie_obs),
                eff_spec$L_unit %||% "the expansion factor"))
  } else {
    cat("  I/E observations: 0\n")
  }

  # GR-8 (2026-07-13): drop the shore I/E stream when it has fewer than
  # params$ie_min_obs_shore in-window observations. With only 1-2 I/E days the lognormal
  # I/E likelihood barely informs the effective day length L, but it lets sigma_IE
  # (exponential(5), mode at 0) shrink and stiffen against those few points, a funnel
  # that drove divergences in the sparse shore pot-closure fit. Dropping the stream
  # leaves sigma_IE prior-only (decoupled, like the boat), removing the funnel at
  # negligible information loss. Set ie_min_obs_shore = 0 to disable. The prior is left
  # as exponential(5) ON PURPOSE: tightening it (e.g. lognormal(log(0.3), 0.5)) would
  # push the shore all-gear sigma_IE (~1.07) down and force possibly-unrepresentative
  # I/E days to bind harder; see the shore-I/E representativeness diagnostic (GR-9 / item 4).
  # A37 (D35): the boat floor, as in prep_bss_crab_gear(): fewer than ie_min_obs_boat WBL days
  # do not inform tau (2025-26 as delivered has one, 2025-12-19).
  ie_min_obs_boat <- params$ie_min_obs_boat %||% 2L
  if (!is_shore && IE_n > 0 && IE_n < ie_min_obs_boat) {
    .msg <- sprintf("Boat I/E stream dropped for %s/%s: %d in-window WBL day(s) < ie_min_obs_boat = %d; tau stays prior- and OSP-driven.",
                    population_name, gear_regime %||% "?", IE_n, ie_min_obs_boat)
    cat("  ", .msg, "\n", sep = "")
    if (exists("bss_warn", mode = "function")) bss_warn("I/E", .msg, severity = "note")
    IE_n <- 0L
  }
  ie_min_obs_shore <- params$ie_min_obs_shore %||% 3L
  if (is_shore && IE_n > 0 && IE_n < ie_min_obs_shore) {
    .msg <- sprintf("I/E stream dropped for %s/%s: %d in-window obs < ie_min_obs_shore = %d; sigma_IE left decoupled (GR-8 guard).",
                    population_name, gear_regime %||% "?", IE_n, ie_min_obs_shore)
    cat("  ", .msg, "\n", sep = "")
    if (exists("bss_warn", mode = "function")) bss_warn("I/E", .msg, severity = "note")   # 2026-09-29: for the report's warnings section
    IE_n <- 0L
  }

  # --- R_G prior (data-driven by default; overridable for prior sensitivity) ---
  # T1.3 (2026-07-12): params$R_G_prior_mu / R_G_prior_sigma override the data-driven
  # empirical R_G so the prior-sensitivity sweep (backlog T1.3 / critique 2) is a config
  # change, not a code edit. Leave both unset for production (the data-driven value). To
  # sweep, set params$R_G_prior_mu to 1.0, the empirical value (~1.28), and 1.5 in turn
  # and compare the port totals (a tighter R_G_prior_sigma makes the prior bind harder).
  R_G_empirical   <- params$R_G_prior_mu %||% summ$empirical_R_G
  R_G_prior_sigma <- params$R_G_prior_sigma %||% 0.3
  .rg_src <- if (is.null(params$R_G_prior_mu)) "data-driven" else "OVERRIDE (prior sensitivity)"
  cat(sprintf("  R_G prior = Lognormal(log(%.2f), %.2f) [%s]\n",
              R_G_empirical, R_G_prior_sigma, .rg_src))

  # Weakly-informative level priors (sigma 2, so the data dominate). Boat lambda_E
  # is gear in the water on the deployment scale; lambda_C is crab per deployment.
  # Matches crab_bss_gear_resolved.stan's boat priors.
  mu_E_prior <- if(is_shore) log(25) else log(10)
  mu_C_prior <- log(0.5)

  # A31: the Stan code for run_config$mu_hier_collapse_single (validated here, so a typo stops
  # the prep rather than silently fitting the wrong model).
  bss_mu_hier_collapse_code <- function(x) {
    x <- tolower(as.character(x %||% "both"))
    code <- c(none = 0L, effort = 1L, both = 2L)[x]
    if (length(x) != 1L || is.na(code))
      stop("run_config$mu_hier_collapse_single must be \"none\", \"effort\" or \"both\" (got ", deparse(x), ").", call. = FALSE)
    unname(code)
  }
  # POOL-4: resolve the collapse_mu_hier lever (global logical OR per-population
  # named list). Passed to Stan as an int. Since T2.5 (2026-09-29) the Stan program
  # collapses the level hierarchy by itself whenever S == 1 (every production fit), so
  # this lever only changes a fit with more than one section.
  collapse_flag <- if(is.list(params$collapse_mu_hier)) {
    isTRUE(params$collapse_mu_hier[[population_name]])
  } else {
    isTRUE(params$collapse_mu_hier)
  }

  # improvement 4: OTHER-FISHERY OPENER EFFORT COVARIATES (generalizes the razor-only B3).
  # The driver has already run the screen and stored the per-population selection in
  # params$opener_selected and the per-date flags in params$opener_flags. Here we build
  # this fit's own D x K_open matrix and drop any column that is not identifiable inside
  # THIS window. K_open = 0 reproduces the pre-2026-08-25 model exactly.
  # The compatibility razor_dig_mode switch contributes its column through `extra`, and
  # opener_design_matrix() de-duplicates, so razor can never be counted twice.
  razor_extra <- if (is_shore && isTRUE(params$razor_dig_active)) "razor_nearby_dig" else character(0)
  # 2026-09-25: the marine hazard covariates (NWS SCA-or-higher, USCG bar restriction) ride
  # on the same block as extra columns. marine_hazard_prepare() (both drivers) has already
  # joined their per-date values onto params$opener_flags and stored the per-population
  # selection; nothing here changes when marine_hazard_mode = "off" (an empty selection).
  # 2026-09-27 (the adopted method): the selection is per population; which fits it enters is
  # per sub-season (marine_hazard_gear_regimes; "all_gear" as shipped, so the pot-closure fit
  # carries no marine term). marine_hazard_terms_for() applies that and says when it withholds.
  marine_extra <- marine_hazard_terms_for(params, population_name, gear_regime)
  for (.mh_note in attr(marine_extra, "note") %||% character(0)) cat(sprintf("  %s\n", .mh_note))
  open_sel    <- (params$opener_selected %||% list())[[population_name]] %||% character(0)
  open_spec   <- opener_design_matrix(days, open_sel, params$opener_flags, params,
                                      extra = c(razor_extra, marine_extra))
  if (open_spec$K_open > 0)
    cat(sprintf("  Effort day covariates on the K_open block (%d): %s\n", open_spec$K_open,
                paste(open_spec$labels, collapse = ", ")))
  for (msg in open_spec$dropped) {
    cat(sprintf("  Effort day covariate DROPPED for this fit: %s\n", msg))
    if (exists("bss_warn", mode = "function")) bss_warn("covariates", sprintf("Effort day covariate DROPPED for %s/%s: %s", population_name, gear_regime %||% "?", msg))
  }

  # Days that can inform L in THIS fit: the I/E days always, plus the OSP days when
  # osp_scale_is_tau puts L into the OSP mean. This is what the shared-turnover floor gates on.
  .n_L_informed <- as.integer((IE_n %||% 0L) +
                    if (isTRUE(params$osp_scale_is_tau)) (OSP_n %||% 0L) else 0L)
  .shared_tau <- bss_shared_tau_data(eff_spec, L_data_vec, L_sigma_vec, params,
                                    population_name = population_name,
                                    n_informed = .n_L_informed)

  # A41 (2026-10-20, D49 option (iii)): a fit below the floor keeps ONE tau_bar that no day observes.
  # Its OSP boat totals, if any, then observe presence through the free scale kappa_OSP
  # (osp_scale_is_tau = 0 for THIS fit; inert when OSP_n = 0), and the boat I/E stream, which observes
  # presence times L directly, is dropped. .n_L_informed keeps the count that decided the refusal.
  .shared_tau_refusal <- attr(.shared_tau, "refusal") %||% "none"
  .osp_scale_is_tau_fit <- as.integer(isTRUE(params$osp_scale_is_tau))
  if (identical(.shared_tau_refusal, "shared_prior")) {
    .osp_scale_is_tau_fit <- 0L
    if (IE_n > 0) {
      .msg <- sprintf("Boat I/E stream dropped for %s/%s under the shared-turnover refusal (A41): its %d day(s) would observe the level no day may inform.",
                      population_name, gear_regime %||% "?", IE_n)
      cat("  ", .msg, "\n", sep = "")
      if (exists("bss_warn", mode = "function")) bss_warn("I/E", .msg)
      ie_match <- ie_match[0, , drop = FALSE]; IE_n <- 0L
    }
  }
  # D51 (2026-12-09, Matt's option (a)): a shore fit that keeps its I/E stream says what that
  # stream does to its turnover, in the run warnings. No Stan data changes.
  bss_note_shore_ie_one_float(is_shore, IE_n, population_name, gear_regime)

  # A36 (2026-10-16): the Saturday/Sunday split. sunday (the Stan data name; `sun` until B84,
  # 2026-11-25, renamed because Stan 2.39 mangles it, D53) is the calendar Sunday (prep_days_crab's
  # day_type_num_sunday; derived here when a caller built `days` without it), and the split is
  # on only under run_config sunday_split, so an off run's Stan data differ in nothing but these
  # fields and B1_sun stays zero-size.
  .sun <- if (!is.null(days$day_type_num_sunday)) as.integer(days$day_type_num_sunday) else as.integer(bss_weekday(days$event_date) == "Sunday")
  .sun_split <- as.integer(isTRUE(params$sunday_split))
  # A35 (2026-10-16): the holiday increments' prior scale, from run_config (holiday_prior_sd;
  # 1, the former hard-coded value, when the key is absent); A36: the Sunday increment's.
  .hol_sd <- as.numeric(params$holiday_prior_sd %||% 1)
  .sun_sd <- as.numeric(params$sunday_prior_sd %||% 0.5)

  stan_data <- list(
    D=D, G=G, S=S,
    P_n=P_n, period=pvec,
    w=days$day_type_num_weekend, holiday=days$day_type_num_holiday,
    sunday_split=.sun_split, sunday=.sun,   # A36
    K_open = as.integer(open_spec$K_open),
    X_open_flat = as.numeric(open_spec$X_open),   # flat, column-major; Stan rebuilds the matrix
    O=array(1.0, dim=c(D,S,G)),
    collapse_mu_hier = as.integer(collapse_flag),   # POOL-4 lever (0 = v6.8 default)
    # A31 (2026-09-29): which S == 1 level hierarchies to collapse (run_config
    # mu_hier_collapse_single): "none" = 0 (the pre-A31 model exactly), "effort" = 1, "both" = 2.
    mu_hier_collapse_single = bss_mu_hier_collapse_code(params$mu_hier_collapse_single),

    L_data = L_data_vec,
    estimate_L = estimate_L_flag,
    L_prior_sigma = L_sigma_vec,
    # improvement 2.1 (2026-08-27): shared turnover. Off unless params$shared_tau is TRUE,
    # and refused with a warning when L is not a constant turnover. See bss_shared_tau_data().
    shared_tau             = .shared_tau$shared_tau,
    shared_tau_prior_mu    = .shared_tau$shared_tau_prior_mu,
    shared_tau_prior_sigma = .shared_tau$shared_tau_prior_sigma,
    shared_tau_sigma       = .shared_tau$shared_tau_sigma,
    # D57 (B98, 2026-12-09): the day deviation around the shared level has mean one (1) or is the
    # former exp(sigma * z), whose mean is exp(sigma^2 / 2) (0, and an absent key). See the Stan data block.
    tau_day_mean_one       = bss_tau_day_mean_one(params),
    effort_scale_gear = as.integer(eff_spec$effort_scale_gear),  # P1/POOL-3

    n_effort_obs = n_effort_obs,

    Gear_n = n_gear,
    day_Gear = if(is_shore) eff_d$day_index else integer(0),
    section_Gear = if(is_shore) rep(1L,nrow(eff_d)) else integer(0),
    Gear_I = if(is_shore) as.integer(eff_d$count_quantity) else integer(0),

    T_n = n_trailer,
    day_T = if(!is_shore) eff_d$day_index else integer(0),
    section_T = if(!is_shore) rep(1L,nrow(eff_d)) else integer(0),
    T_I = if(!is_shore) as.integer(eff_d$count_quantity) else integer(0),
    # D45 lever (2026-10-18): the per-sampled-day index and the lever, zero-size effect when off
    effort_day_effect = as.integer(.ede_on),   # A40: the fit's own switch, after the identification floor
    n_Eday = length(.eday_levels),
    Eday_Gear = if(is_shore) as.integer(.eday) else integer(0),
    Eday_T = if(!is_shore) as.integer(.eday) else integer(0),
    value_normal_sigma_uE = as.numeric(params$effort_day_effect_sd %||% 0.5),
    # D55 (B86, 2026-11-25): a sampled trailer day with no OSP count carries its fitted deviation
    # into the reported effort and catch under "carry_without_osp" (ships since A42); "level" is bit-identical
    boat_day_carry = bss_boat_day_carry(params),

    # Phase 1: OSP boat-count stream (empty for shore / when toggle off)
    OSP_n = OSP_n,
    day_OSP = if(OSP_n > 0) osp_match$day_index else integer(0),
    section_OSP = if(OSP_n > 0) rep(1L, OSP_n) else integer(0),
    OSP_I = if(OSP_n > 0) as.integer(round(osp_match$count_quantity)) else integer(0),

    Crab_n=0L, day_Crab=integer(0), section_Crab=integer(0),
    Crab_I=integer(0), p_I_crab=1.0,

    IntC=nrow(int_d), day_IntC=int_d$day_index, gear_IntC=rep(1L,nrow(int_d)),
    section_IntC=rep(1L,nrow(int_d)), c=as.integer(int_d$fish_count),
    # P1/POOL-3: CPUE denominator matched to the effort unit (see bss_effort_spec()).
    h = as.numeric(eff_spec$h_fun(int_d)),

    # --- Zero-inflated catch likelihood (2026-09-02) --------------------------
    # PER FIT, not per run. The 2026-09-01 zero-bin read found the misfit on the SHORE catch
    # stream only (z = +3.8 all-gear, +2.9 pot closure) while every boat stream sat inside
    # |z| = 2.3, so scoping it to the populations named in catch_zi_populations turns the
    # boat fits of the SAME run into an untouched negative control: they carry zi_catch = 0
    # and must come back bit-identical to a control run. That is a free control, and it is
    # why this is not a single global toggle.
    # 2026-09-13 (D6): catch_zi_tracks gates the feature per TRACK as well as per
    # population. It ships as "pooled", so this line is unchanged in behaviour here and the
    # gear prep's matching line is OFF. The gate is written on both sides rather than only
    # the gear side, so the key means one thing and a reader does not have to know which
    # track silently ignores it -- which is exactly the confusion D6 came from.
    zi_catch = as.integer(isTRUE(params$estimate_catch_zi) &&
                          "pooled" %in% (params$catch_zi_tracks %||% "pooled") &&
                          population_name %in% (params$catch_zi_populations %||% "shore")),
    # Beta(1, 9): mean 0.10, most mass below 0.25. Weakly informative and centred well above
    # the excess actually observed (about 71 zeros in 1,649, i.e. theta near 0.04), so it
    # neither pins theta_C at zero nor asserts a large inflation the data has not shown.
    zi_catch_prior_a = as.numeric(params$zi_catch_prior_a %||% 1),
    zi_catch_prior_b = as.numeric(params$zi_catch_prior_b %||% 9),

    IntA_gear = if(is_shore) nrow(intA) else 0L,
    Gear_A = if(is_shore) as.integer(intA$number_of_gear) else integer(0),
    A_A_gear = if(is_shore) as.integer(intA$angler_count) else integer(0),

    # POOL-1: gear-per-boat-group interviews. R_G_boat is learned from observed
    # number_of_gear via Gear_A_boat[a] ~ poisson(R_G_boat). Replaces the degenerate
    # T_A_int (all ones, so bernoulli pinned R_T at 1) / A_A_trailer. intA is already
    # filtered to number_of_gear > 0, satisfying Stan's int<lower=1> Gear_A_boat[].
    IntA_trailer = if(!is_shore) nrow(intA) else 0L,
    Gear_A_boat  = if(!is_shore) as.integer(intA$number_of_gear) else integer(0),

    IE_n = IE_n,
    day_IE = if(IE_n > 0) ie_match$day_index else integer(0),
    section_IE = if(IE_n > 0) rep(1L, IE_n) else integer(0),
    IE_crabber_hours = if(IE_n > 0) ie_match$ie_obs else numeric(0),   # unit per eff_spec$ie_obs_unit
    ie_group_scale = ie_group_scale,   # A37 (D35): 1 on the boat, where the observation is trips

    # Tightened Cauchy scales
    value_cauchyDF_sigma_eps_E=1, value_cauchyDF_sigma_r_E=1,
    value_cauchyDF_sigma_eps_C=1, value_cauchyDF_sigma_r_C=1,
    value_betashape_phi_E_scaled=2, value_betashape_phi_C_scaled=2,
    value_normal_sigma_B1=1, value_normal_sigma_B2=.hol_sd,   # A35: holiday_prior_sd
    value_normal_sigma_B1_C=1,
    value_normal_sigma_B2_C=.hol_sd,   # item 6a (holiday CPUE effect); A35: holiday_prior_sd
    value_normal_sigma_B1_sun=.sun_sd,   # A36: sunday_prior_sd
    value_normal_sigma_B_open=1,   # improvement 4 (opener effort covariates)
    estimate_cpue_density=as.integer(isTRUE(params$estimate_cpue_density)),  # item 6b (off by default)
    log_E_ref=mu_E_prior,        # item 6b: center the density covariate at the effort level prior
    value_normal_mu_mu_C=mu_C_prior, value_normal_sigma_mu_C=2,
    value_normal_mu_mu_E=mu_E_prior, value_normal_sigma_mu_E=2,
    value_cauchyDF_sigma_mu_C=1, value_cauchyDF_sigma_mu_E=1,

    R_G_prior_mu = R_G_empirical,
    R_G_prior_sigma = R_G_prior_sigma,

    # Phase 1: kappa_OSP prior center (OSP/trailer overlap ratio ~3) + log-SD.
    osp_scale_prior_mu = params$osp_scale_prior_mu %||% 3.0,
    osp_scale_prior_sigma = params$osp_scale_prior_sigma %||% 0.3,

    # Phase 2/3: crabbing fraction f (boat only, per stratum); see 03_R_functions/crab_fraction.R.
    apply_crab_fraction    = cf_data$apply_crab_fraction,
    crab_fraction_estimate = cf_data$crab_fraction_estimate,
    n_f_strata             = cf_data$n_f_strata,
    f_stratum              = cf_data$f_stratum,
    crab_fraction_value    = cf_data$crab_fraction_value,
    crab_fraction_alpha0   = cf_data$crab_fraction_alpha0,
    crab_fraction_beta0    = cf_data$crab_fraction_beta0,
    crab_fraction_n_total  = cf_data$crab_fraction_n_total,
    crab_fraction_n_crab   = cf_data$crab_fraction_n_crab,
    # improvement 8: OSP crab-only counts as a hard lower bound on f
    osp_crab_lower         = cf_data$osp_crab_lower,
    osp_f_n_total          = cf_data$osp_f_n_total,
    osp_f_n_crab           = cf_data$osp_f_n_crab,
    # 2026-08-26 FIX: these five were declared in the .stan data block by the
    # 2026-08-25 patch but never forwarded out of crab_fraction_stan_data(), so Stan
    # failed at data initialization on every fit and returned an empty stanfit. See
    # 03_R_functions/bss_stan_fit.R, which now refuses to sample with an incomplete
    # data list rather than letting the failure surface 300 lines downstream.
    OSPF_n                 = cf_data$OSPF_n,
    osp_f_stratum          = cf_data$osp_f_stratum,
    osp_f_total            = cf_data$osp_f_total,
    osp_f_crab             = cf_data$osp_f_crab,
    osp_f_kappa_prior_mu   = cf_data$osp_f_kappa_prior_mu,
    # review item 1B (2026-09-08): the dynamic f. Declared unconditionally in the .stan
    # data block, so forwarded on every path (inert-valued unless crab_fraction_dynamic).
    crab_fraction_dynamic  = cf_data$crab_fraction_dynamic,
    f_walk_prev            = cf_data$f_walk_prev,
    f_walk_gap             = cf_data$f_walk_gap,
    f_level_mu             = cf_data$f_level_mu,
    f_level_sd             = cf_data$f_level_sd,
    f_walk_sd_prior        = cf_data$f_walk_sd_prior,
    f_walk_df              = cf_data$f_walk_df,
    CFI_n                  = cf_data$CFI_n,
    cfi_stratum            = cf_data$cfi_stratum,
    cfi_total              = cf_data$cfi_total,
    cfi_crab               = cf_data$cfi_crab,
    cfi_kappa_prior_mu     = cf_data$cfi_kappa_prior_mu,
    # 2026-09-09: the combo-trip share c, observed from the contacts' trip types
    combo_dynamic          = cf_data$combo_dynamic,
    c_level_mu             = cf_data$c_level_mu,
    c_level_sd             = cf_data$c_level_sd,
    c_walk_sd_prior        = cf_data$c_walk_sd_prior,
    CFC_n                  = cf_data$CFC_n,
    cfc_stratum            = cf_data$cfc_stratum,
    cfc_crab               = cf_data$cfc_crab,
    cfc_combo              = cf_data$cfc_combo,
    cfc_kappa_prior_mu     = cf_data$cfc_kappa_prior_mu,
    # D40 (2026-10-04): the crabbing share's day-level volume term (inert unless
    # crab_fraction_volume = TRUE under the dynamic f; see crab_fraction.R)
    f_volume               = cf_data$f_volume,
    fvol_beta_prior_sd     = cf_data$fvol_beta_prior_sd,
    fvol_centre            = cf_data$fvol_centre,
    cfi_x                  = cf_data$cfi_x,
    osp_f_x                = cf_data$osp_f_x,
    osp_scale_is_tau       = .osp_scale_is_tau_fit   # A41: 0 for a fit below the shared-turnover floor
    # POOL-1: R_T_alpha / R_T_beta removed. R_G_boat carries a fixed lognormal prior
    # in the Stan model (log(4), 0.5), matching crab_bss_gear_resolved.stan.
  )

  # Store AR resolution for downstream reporting
  attr(stan_data, "ar_resolution") <- ar_resolution
  # review item 1B: the per-stratum f audit table (label, walk link, contact and OSP
  # sums); the driver writes it beside the posterior f so f_crab_out[k] is readable.
  attr(stan_data, "f_strata") <- attr(cf_data, "f_strata")
  # improvement 6: the POST-FILTER interview count the CPUE likelihood actually sees, so
  # the driver can apply bss_min_interviews_fitted. The pre-existing sufficiency guard
  # counts UNFILTERED interviews and therefore reads looser than reality.
  attr(stan_data, "n_interviews_fitted") <- nrow(int_d)
  # improvement 4: column labels for B_open (Stan carries only the index).
  attr(stan_data, "opener_labels") <- open_spec$labels

  # POOL-5: attach the per-interview CPUE data + effort-unit tags so the shared CPUE
  # diagnostics (03_R_functions/bss_cpue_diagnostics.R) run per fit. The tags feed
  # bss_assert_effort_units() (effort E and the CPUE denominator h must share a unit).
  # As of v7.7 BOTH components are gear-deployments/gear-deployments (the shore line here
  # used to say crabber-hours and was stale from before the shore unit move), so the
  # assertion passes; the
  # saturation/linearity CSVs then confirm the deployment scale is valid for pots
  # (boat catch is flat in soak HOURS but linear in deployments). cpue_data is an
  # ATTRIBUTE, not a stan_data list entry, so rstan never processes it (GR-13); the
  # two dot-prefixed unit tags are plain scalars, tolerated by rstan::stan().
  stan_data[[".effort_unit"]] <- eff_spec$unit   # E = lambda_E * E_scale * L, same unit as h
  stan_data[[".h_unit"]]      <- eff_spec$unit
  # L's OWN unit, which is NOT the effort unit: L is a turnover (dimensionless) under
  # gear-deployments and hours under a time unit. Kept separate so the L output CSV can
  # label the column correctly instead of borrowing the effort unit.
  stan_data[[".L_unit"]]      <- eff_spec$L_unit %||% NA_character_
  stan_data[[".ie_obs_unit"]] <- ie_obs_unit   # A37: "boat trips" on the boat
  # 2026-08-27: the machine-readable partner of .ie_obs_unit (ie_trips vs ie_crabber_hours).
  stan_data[[".ie_obs_col"]]  <- ie_obs_col   # A37: ie_trips on the boat
  # 2026-08-30: the count the shared-turnover floor gates on, reported so a reader can see
  # WHY a fit did or did not get a shared level.
  stan_data[[".n_L_informed"]] <- .n_L_informed
  # A41 (2026-10-20): what this fit ran below the floor ("none" above it); an attribute, so the fit
  # cache key (B71) and every 2024-25 data list are untouched.
  attr(stan_data, "shared_tau_refusal") <- .shared_tau_refusal
  # gear_time_total is retained for the saturation diagnostic even though the boat
  # no longer uses it as the CPUE denominator (h is now number_of_gear).
  attr(stan_data, "effort_day_repeat_days") <- .n_repeat_days   # A40: how many sampled days carry repeat counts
  attr(stan_data, "cpue_data") <- tibble(
    catch           = as.numeric(int_d$fish_count),
    h               = as.numeric(eff_spec$h_fun(int_d)),
    number_of_gear  = suppressWarnings(as.numeric(int_d[["number_of_gear"]]  %||% rep(NA_real_, nrow(int_d)))),
    gear_time_total = suppressWarnings(as.numeric(int_d[["gear_time_total"]] %||% rep(NA_real_, nrow(int_d))))
  )

  stan_data
}
