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
# bss_effort_spec.R
#
# P1: single source of truth for the effort unit of a population, used by BOTH
# prep_bss_crab() (which builds the Stan data) and run_pe() (which builds the
# point estimate). Keeping one function means the BSS and the PE can never end
# up on different scales, which is exactly the failure that made the 2026-07-09
# PE-versus-BSS comparison meaningless.
#
# WHY THIS EXISTS
#   c[a] ~ NB2(lambda_C * h[a], r_C) asserts catch is PROPORTIONAL to h. The
#   pipeline measures that assumption every run (cpue_linearity_*.csv). On the
#   2026-07-09 run:
#       boat, gear-deployments : beta_h = 0.754  (95% CI 0.468 to 1.039)  OK
#       shore, crabber-hours   : beta_h = 0.571  (95% CI 0.500 to 0.641)  FAIL
#       shore ring, crabber-hr : beta_h = 0.620  (95% CI 0.530 to 0.710)  FAIL
#   So crabber-hours is not a valid effort unit for shore. Rather than assume the
#   boat's answer transfers, offer the candidates and let PSIS-LOO decide.
#
# THE UNIT ALGEBRA
#   The gear-count likelihood is Gear_I ~ NB2(lambda_E * R_G, r_E), so for SHORE
#   lambda_E is CRABBERS and lambda_E * R_G is GEAR. For the BOAT the trailer
#   likelihood is T_I ~ NB2(lambda_E / R_G_boat, r_E), so lambda_E is GEAR.
#
#   The Stan model forms E = lambda_E * E_scale * L, with
#   E_scale = R_G when effort_scale_gear = 1 and 1 otherwise. Therefore:
#
#     population  unit               h                  E_scale  L            I/E observation
#     ----------  -----------------  -----------------  -------  -----------  ----------------
#     shore       crabber-hours      fishing_time_total    1     L_eff (hrs)  crabber-hours
#     shore       gear-hours         gear_time_total     R_G     L_eff (hrs)  crabber-hours
#     shore       gear-deployments   number_of_gear      R_G     tau_shore    crabber TRIPS
#     boat        gear-deployments   number_of_gear        1     tau_boat     boat trips
#
#   In every row E and h carry the same unit, which is the invariant that
#   bss_assert_effort_units() checks before sampling.
#
# THE I/E OBSERVATION COLUMN (improvement 1/2 fix, 2026-08-25)
#   The last column above is new, and it fixes a live unit error. The shore I/E likelihood
#   is  IE_obs ~ lognormal(log(lambda_E * L), sigma_IE).  Under crabber-hours that was
#   right: lambda_E is crabbers present and L is L_effective in HOURS, so lambda_E * L is
#   crabber-hours, matching ie_crabber_hours. The v7.7 move to gear-deployments replaced L
#   with tau_shore (a dimensionless turnover, ~1.7) but left the observation as
#   crabber-hours, so since v7.7 the model has been comparing crabber-HOURS against a
#   predicted lambda_E * tau = crabber-TRIPS. On a typical WDF20 day that is ~331 observed
#   against ~80 predicted, a ~4x mismatch the gear-count stream then has to absorb; it is
#   the most likely mechanism behind the unexplained shore all-gear sigma_IE ~ 1.07 (GR-9).
#   The BOAT stream was already correct (F2: observation = boat trips, predicted =
#   groups x tau). The spec now names the matching observation column per unit, and both
#   preps read it, so the two can no longer drift.
#
#   Both quantities come from the SAME I/E presence series, so nothing new is measured:
#       L_effective = crabber-hours / peak present   (~5.3 h)
#       turnover    = arrivals      / peak present   (~1.72)
#   and their ratio is the implied trip length, 3.07 h against an interview mean of
#   3.23 h. Production expands on the turnover, so the turnover is what the I/E stream
#   must observe.
#
#   params$ie_shore_obs_unit = "crabber_hours" forces the historical (mismatched under
#   deployments) behaviour, for reproducing pre-2026-08-25 runs.
#
# HOW TO CHOOSE
#   Run the model once per candidate value of params$shore_effort_unit and
#   compare elpd_loo on the CATCH stream in loo_summary_*.csv. The catch
#   observations c[a] are identical across runs; only h[a] and the model change,
#   so the comparison is a valid model comparison. Higher elpd_loo wins.
#
# RETURNS a list:
#   unit               character label, also used for the unit assertion
#   h_col              the interview column used as the CPUE denominator
#   h_fun(int_d)       numeric vector of h for the Stan data
#   effort_scale_gear  0L or 1L, passed to Stan
#   L_data             per-day expansion factor (hours, or a turnover)
#   L_prior_sigma      log-scale SD on L_data
###############################################################################

bss_effort_spec <- function(is_shore, days, params = list()) {

  D <- nrow(days)

  .num <- function(df, nm) {
    if (!nm %in% names(df)) return(rep(NA_real_, nrow(df)))
    suppressWarnings(as.numeric(df[[nm]]))
  }

  if (!is_shore) {
    # Boat: lambda_E is already gear, so no R_G conversion. L is the deployment
    # turnover tau_boat, identified by the OSP/trailer overlap (shared_tau) and by WBL
    # I/E ingress counts when available.
    # 2026-09-08 (review item 3): tau_boat_prior_mu may be the string "calibration" in
    # run_config; the driver resolves it to a number through bss_resolve_tau_boat_prior()
    # BEFORE any prep runs. Refuse an unresolved value here rather than hand Stan a string.
    .tau_b <- params$tau_boat_prior_mu %||% bss_tau_fallback("private_boat", params)
    if (!is.numeric(.tau_b) || length(.tau_b) != 1L || !is.finite(.tau_b) || .tau_b <= 0)
      stop("bss_effort_spec(): params$tau_boat_prior_mu is not a positive number (got ",
           deparse(.tau_b), "). Call bss_resolve_tau_boat_prior(params, osp_overlap) first ",
           "(the drivers do this right after the OSP overlap diagnostic).", call. = FALSE)
    return(list(
      unit              = "gear-deployments",
      h_col             = "number_of_gear",
      h_fun             = function(int_d) .num(int_d, "number_of_gear"),
      effort_scale_gear = 0L,
      L_data            = rep(.tau_b, D),
      L_prior_sigma     = rep(params$tau_boat_prior_sigma %||% 0.5, D),
      ie_obs_col        = "ie_trips",           # boat ingress count (F2)
      ie_obs_unit       = "boat trips",
      L_unit            = "turnover (trips per present group per day)"
    ))
  }

  unit <- params$shore_effort_unit %||% "gear-deployments"   # D37: the shipped unit, not the invalid crabber-hours
  allowed <- c("crabber-hours", "gear-hours", "gear-deployments")
  if (!unit %in% allowed) {
    stop("params$shore_effort_unit must be one of: ",
         paste(allowed, collapse = ", "), " (got '", unit, "')", call. = FALSE)
  }

  switch(unit,
    "crabber-hours" = list(
      unit              = unit,
      h_col             = "fishing_time_total",
      h_fun             = function(int_d) .num(int_d, "fishing_time_total"),
      effort_scale_gear = 0L,                 # lambda_E is already crabbers
      L_data            = days$L_mu,          # effective day length, hours
      L_prior_sigma     = days$L_prior_sigma,
      ie_obs_col        = "ie_crabber_hours",
      ie_obs_unit       = "crabber-hours",
      L_unit            = "effective day length (hours)"
    ),
    "gear-hours" = list(
      unit              = unit,
      h_col             = "gear_time_total",
      h_fun             = function(int_d) .num(int_d, "gear_time_total"),
      effort_scale_gear = 1L,                 # crabbers -> gear via R_G
      L_data            = days$L_mu,
      L_prior_sigma     = days$L_prior_sigma,
      ie_obs_col        = "ie_crabber_hours",
      ie_obs_unit       = "crabber-hours",
      L_unit            = "effective day length (hours)"
    ),
    "gear-deployments" = {
      # tau_shore: trips per gear-slot per day. The historical 1.7 is arrivals / PEAK
      # presence over the WDF20 I/E days; since 2026-09-08 (review item 2) the driver can
      # derive arrivals / presence AT THE COUNT HOURS from the I/E time column
      # (estimate_shore_turnover, ~2.5 on 2024-25) and resolve "derived" to that number
      # BEFORE any prep runs. Refuse an unresolved string here.
      .tau_s <- params$tau_shore_prior_mu    %||% bss_tau_fallback("shore", params)
      .sd_s  <- params$tau_shore_prior_sigma %||% 0.3
      if (!is.numeric(.tau_s) || length(.tau_s) != 1L || !is.finite(.tau_s) || .tau_s <= 0 ||
          !is.numeric(.sd_s) || !is.finite(.sd_s) || .sd_s <= 0)
        stop("bss_effort_spec(): params$tau_shore_prior_mu / _sigma are not resolved numbers (got ",
             deparse(.tau_s), " / ", deparse(.sd_s), "). Call bss_resolve_tau_shore_prior() first ",
             "(the drivers do this right after the I/E read).", call. = FALSE)
      list(
      unit              = unit,
      h_col             = "number_of_gear",
      h_fun             = function(int_d) .num(int_d, "number_of_gear"),
      effort_scale_gear = 1L,                 # crabbers -> gear via R_G
      L_data            = rep(.tau_s, D),
      L_prior_sigma     = rep(.sd_s, D),
      # improvement 1/2 fix: under deployments the predicted I/E quantity is
      # lambda_E * tau_shore = crabber TRIPS, so the observation must be the crabber
      # ARRIVAL count, not crabber-hours. ie_shore_obs_unit = "crabber_hours" restores
      # the historical (mismatched) pairing.
      ie_obs_col        = if (identical(params$ie_shore_obs_unit %||% "auto", "crabber_hours"))
                            "ie_crabber_hours" else "ie_trips",
      ie_obs_unit       = if (identical(params$ie_shore_obs_unit %||% "auto", "crabber_hours"))
                            "crabber-hours (LEGACY, unit-mismatched under deployments)"
                          else "crabber trips",
      L_unit            = "turnover (trips per gear-slot per day)"
    )}
  )
}

# Per-population lookup for a key that may be a scalar or a named list
# (shared_tau_min_obs, shared_tau_sigma since 2026-09-08). A missing population in a
# named list falls back to `default`.
.bss_per_pop <- function(x, population_name, default) {
  if (is.null(x)) return(default)
  if (is.list(x)) {
    v <- x[[population_name]]
    if (is.null(v)) return(default)
    return(v)
  }
  x
}


# Candidate CPUE denominators for a population. Used to build the common
# interview subset when comparing effort units by PSIS-LOO: elpd_loo is only
# comparable across models fitted to the SAME observations c[a], so every
# candidate denominator must be valid on every retained interview.
bss_effort_h_candidates <- function(is_shore) {
  if (is_shore) c("fishing_time_total", "gear_time_total", "number_of_gear")
  else          c("number_of_gear")
}

# ---------------------------------------------------------------------------
# D57 (B98, 2026-12-09): the Stan data flag tau_day_mean_one from run_config's
# shared_tau_day_mean_one. TRUE makes the day deviation around the shared turnover mean-one,
# L[d] = tau_bar * exp(sigma z - sigma^2 / 2); FALSE or an absent key is the former exp(sigma z).
# Anything that is not a single TRUE or FALSE stops the run: a mistyped value must not fall back
# silently to the other model.
bss_tau_day_mean_one <- function(params) {
  v <- params$shared_tau_day_mean_one
  if (is.null(v)) return(0L)
  if (!is.logical(v) || length(v) != 1L || is.na(v))
    stop("shared_tau_day_mean_one must be TRUE or FALSE", call. = FALSE)
  as.integer(v)
}

# ---------------------------------------------------------------------------
# improvement 2.1 (2026-08-27): SHARED-TURNOVER Stan data, with the guard.
#
# Returns the four `shared_tau*` fields both .stan models declare. Off by default, and
# REFUSED (with a warning, not an error, so a batch never dies on it) whenever L is not a
# turnover: under a time-denominated shore unit L_data is the per-day L_effective
# regression, and collapsing that to one shared level would discard real day-to-day
# structure rather than pool information about a constant.
#
# The prior centre and SD are taken from the SAME L_data / L_prior_sigma the per-day
# parameterization uses, so `shared_tau = 1` changes how information is pooled and not what
# the model is told a priori about the level. shared_tau_sigma (the fixed day-to-day spread)
# defaults to half the prior SD: large enough that the per-day deviation is not a token,
# small enough that it cannot substitute for the level it sits around.
# `n_informed` is the count of days that can actually inform L in THIS fit. See the floor
# discussion in the body.
bss_shared_tau_data <- function(eff_spec, L_data, L_prior_sigma, params = list(),
                                population_name = "", n_informed = NA_integer_,
                                quiet = FALSE) {
  # 2026-09-08: shared_tau_sigma and shared_tau_min_obs may be per-population named lists
  # (list(shore = ..., private_boat = ...)) or scalars; see .bss_per_pop().
  .sts <- .bss_per_pop(params$shared_tau_sigma, population_name, NULL)
  off <- list(shared_tau = 0L,
              shared_tau_prior_mu    = as.numeric(stats::median(L_data)),
              shared_tau_prior_sigma = as.numeric(stats::median(L_prior_sigma)),
              shared_tau_sigma       = as.numeric(.sts %||% (0.5 * stats::median(L_prior_sigma))))
  if (!isTRUE(params$shared_tau)) return(off)

  l_unit <- eff_spec$L_unit %||% NA_character_
  if (is.na(l_unit) || grepl("day length", l_unit, ignore.case = TRUE)) {
    warning(sprintf(paste0("shared_tau = TRUE ignored for %s: L is '%s', not a turnover. ",
                           "A single shared level is only meaningful when L_data is constant ",
                           "across days."), population_name, l_unit), call. = FALSE)
    return(off)
  }
  # L_data must actually be constant for a shared level to be the same object.
  if (diff(range(L_data)) > 1e-8) {
    warning(sprintf(paste0("shared_tau = TRUE ignored for %s: L_data varies across days ",
                           "(range %.4f-%.4f), so there is no single level to share."),
                    population_name, min(L_data), max(L_data)), call. = FALSE)
    return(off)
  }
  # ---------------------------------------------------------------------------
  # THE INFORMED-DAY FLOOR (2026-08-30), from the 2026-08-29 batch.
  #
  # A shared level propagates the evidence on the observed days across ALL days, which is the
  # point of it and also its hazard. In the 2026-08-29 batch the toggle was global, and the
  # SHORE all-gear fit has exactly 4 in-window I/E days out of 289. Turning shared_tau on
  # moved that component +17.9% (20,898 -> 24,629 crab) on the strength of those four
  # observations, with a tau_bar interval of [1.358, 2.979] that still CONTAINS the 1.700
  # prior centre, no measurable improvement in fit (gear PIT 0.5005 -> 0.5012, catch elpd
  # -0.18), and no replication in the gear track, which put the same parameter at 1.681.
  #
  # The boat is the opposite case and is why the feature exists: 130 OSP days inform its
  # level, tau_bar lands at 2.597 [2.064, 3.249] excluding the 1.200 prior centre, it agrees
  # with the independent OSP/trailer overlap calibration (2.01-3.03), and it pulls the trailer
  # and OSP PIT means toward nominal simultaneously and in opposite directions.
  #
  # WHAT COUNTS AS INFORMED. Any day carrying an observation whose likelihood contains L.
  # That is the I/E days always, plus the OSP days when osp_scale_is_tau = 1 puts L into the
  # OSP mean. The caller passes the count; NA means "unknown", and an unknown count does NOT
  # block the feature (the guard would otherwise fire on every caller that has not been
  # updated), but it is reported so it cannot pass unnoticed.
  #
  # ON THE DEFAULT OF 15, stated plainly because a threshold chosen after seeing the results
  # is worth distrusting. The observed counts are 4 (shore all-gear), 0 (shore pot closure),
  # 130 (boat all-gear) and 18 (boat pot closure). Any threshold in 5..18 separates the shore
  # from the boat, so the choice within that range is not what decides the outcome; what
  # decides it is the gap between 4 and 130. 15 is set just below the boat pot closure's 18
  # deliberately, because that fit gave tau_bar 1.873 [1.219, 2.780] on the pooled track and
  # 2.050 [1.415, 2.930] on the gear track - two passing fits, both excluding 1.2 - and
  # discarding a corroborated cross-track result to buy margin on a threshold would be the
  # wrong trade. A run that wants the conservative answer sets shared_tau_min_obs = 20 and
  # loses the boat pot closure; that sensitivity is worth checking once.
  floor_n <- as.integer(.bss_per_pop(params$shared_tau_min_obs, population_name, 15L))
  if (!is.na(n_informed) && n_informed < floor_n) {
    # A41 (2026-10-20, D49 option (iii), Matt): which structure a refused fit runs.
    #   "shared_prior" (ships): the shared structure is KEPT, one tau_bar ~ lognormal(log(centre),
    #     prior SD) scaling every day with the fixed day spread, and observed by NO day: the caller
    #     sets osp_scale_is_tau = 0 for the fit (its OSP totals then observe presence through
    #     kappa_OSP) and drops the boat I/E stream. The season effort is centred on the calibration
    #     centre and carries the prior's whole uncertainty.
    #   "per_day": the former fallback, D independent per-day draws at the prior (shared_tau = 0),
    #     whose season sum sits at the lognormal MEAN, centre * exp(sigma^2 / 2), with the turnover's
    #     uncertainty averaged over the days (D49). Bit-identical to every render before A41.
    mode <- params$shared_tau_refusal %||% "shared_prior"
    if (!mode %in% c("shared_prior", "per_day"))
      stop(sprintf("shared_tau_refusal must be \"shared_prior\" or \"per_day\", not \"%s\"", mode), call. = FALSE)
    if (identical(mode, "shared_prior")) {
      unobs <- off; unobs$shared_tau <- 1L
      attr(unobs, "refusal") <- "shared_prior"
      if (!isTRUE(quiet)) {
        cat(sprintf(paste0("  SHARED TURNOVER refused for %s: %d day(s) can inform L, below shared_tau_min_obs = %d. ",
                           "A41: one tau_bar ~ Lognormal(log(%.3f), %.2f) scales every day (day spread %.2f) and no day observes it.\n"),
                    population_name, n_informed, floor_n, unobs$shared_tau_prior_mu, unobs$shared_tau_prior_sigma, unobs$shared_tau_sigma))
        if (identical(population_name, "private_boat") && exists("bss_warn", mode = "function"))
          bss_warn("turnover", sprintf(paste0("Shared boat turnover REFUSED for this fit (A41, D49): %d day(s) can inform L (OSP + boat I/E), ",
                                              "below shared_tau_min_obs = %d, so tau_bar is ONE season-level draw from its prior, lognormal(log(%.3f), %.2f), ",
                                              "scaling every day with the fixed day spread %.2f and observed by no day: the OSP boat totals, if any, observe ",
                                              "presence through the free scale kappa_OSP (osp_scale_is_tau = 0 for this fit) and the boat I/E stream is dropped. ",
                                              "The boat effort's centre and interval are the prior's. Expected only when the fit has (almost) no OSP days."),
                                       n_informed, floor_n, unobs$shared_tau_prior_mu, unobs$shared_tau_prior_sigma, unobs$shared_tau_sigma))
      }
      return(unobs)
    }
    if (!isTRUE(quiet)) {
      cat(sprintf(paste0("  SHARED TURNOVER refused for %s: %d day(s) can inform L, below ",
                         "shared_tau_min_obs = %d. Falling back to per-day draws.\n"),
                  population_name, n_informed, floor_n))
      # 2026-10-02: a refusal changes the boat turnover's structure (per-day draws instead of one
      # tau_bar), and it only reached a console the report hides. On 2025-26 as delivered it
      # refuses the boat ALL-GEAR fit, which has no OSP day (all 23 are in the pot closure), so
      # it must be in the report's warnings section. The shore is refused by design (4 and 0
      # informed days on 2024-25), so only a boat refusal is a run warning.
      if (identical(population_name, "private_boat") && exists("bss_warn", mode = "function"))
        bss_warn("turnover", sprintf(paste0("Shared boat turnover REFUSED for this fit: %d day(s) can inform L (OSP + boat I/E), ",
                                            "below shared_tau_min_obs = %d, so L falls back to independent per-day draws ",
                                            "around the prior centre (the structure shared_tau was adopted to remove). ",
                                            "Expected only when the fit has (almost) no OSP days."), n_informed, floor_n))
    }
    return(off)
  }

  on <- off; on$shared_tau <- 1L
  if (!isTRUE(quiet))
    cat(sprintf(paste0("  SHARED TURNOVER on: one tau_bar ~ Lognormal(log(%.3f), %.2f) ",
                       "with a fixed day-to-day spread of %.2f (was %d independent per-day draws).\n"),
                on$shared_tau_prior_mu, on$shared_tau_prior_sigma, on$shared_tau_sigma,
                length(L_data)))
  if (!isTRUE(quiet))
    cat(sprintf("    informed days: %s (floor %d)\n",
                if (is.na(n_informed)) "unknown" else as.character(n_informed), floor_n))
  on
}

# ---------------------------------------------------------------------------
# D55 (B86, 2026-11-25): the Stan data flag boat_day_carry from run_config's
# boat_day_effect_reporting. "level" (shipped until A42, 2026-11-26) -> 0: every boat day reports the level, as since
# A39. "carry_without_osp" -> 1: a sampled trailer day with no OSP count carries its fitted
# day deviation into the reported effort and catch, as a shore day does. Anything else stops:
# a misspelt value must not fall through to the default silently. Shared by both preps.
# ---------------------------------------------------------------------------
bss_boat_day_carry <- function(params = list()) {
  v <- params$boat_day_effect_reporting %||% "level"
  if (!is.character(v) || length(v) != 1L || !v %in% c("level", "carry_without_osp"))
    stop(sprintf("boat_day_effect_reporting must be \"level\" or \"carry_without_osp\" (got %s)", paste(format(v), collapse = ", ")), call. = FALSE)
  as.integer(identical(v, "carry_without_osp"))
}

# -----------------------------------------------------------------------------
# D51 (closed 2026-12-09 on Matt's option (a), "leave it and state it"). The shore I/E
# observation is the WDF20 crabber arrival count, Float 20's alone (Matt, 2026-12-09: the tally
# sampler counts Float 20 only), and Stan compares it with lambda_E * L, where lambda_E is the
# level the gear counts calibrate: Float 20 plus Floats 17-21, 1.20 times Float 20's gear. So
# the stream reads the turnover about 18% low and pulls a shore fit's tau_bar below its derived
# centre in proportion to the fit's in-window I/E days. The likelihood is LEFT AS IT IS by
# decision; this function is the statement: every fit that keeps the stream writes one note to
# the run warnings, which both reports print. It changes no Stan data and no fit. Called by
# both preps after every rule that can drop the stream, so a fit without it writes nothing.
# -----------------------------------------------------------------------------
bss_note_shore_ie_one_float <- function(is_shore, IE_n, population_name, gear_regime = NULL) {
  if (!isTRUE(is_shore) || !isTRUE(IE_n > 0)) return(invisible(NULL))
  msg <- sprintf(paste0(
    "Shore I/E stream in the likelihood of %s/%s (%d in-window tally day(s)): the tally counts arrivals on Float 20 only, ",
    "and the model compares them with an effort level calibrated to the gear on Float 20 plus Floats 17-21 (1.20 times Float 20's). ",
    "The stream therefore reads the turnover about 18%% low and pulls this fit's tau_bar below its derived centre in proportion to ",
    "those days, so this fit's BSS effort and catch are low by that pull: by desk approximation 1%% to 4%% on the 2024-25 shore ",
    "all-gear fit (4 days) and about 10%% on a fit with 16. Known and left as it is by decision ",
    "(CHANGE_REGISTER D51, option (a), 2026-12-09; Method v2.0, limitation 17). The PE and the turnover derivation are not affected."),
    population_name, if (is.null(gear_regime)) "?" else gear_regime, as.integer(IE_n))
  if (exists("bss_warn", mode = "function")) bss_warn("I/E", msg, severity = "note")
  invisible(msg)
}
