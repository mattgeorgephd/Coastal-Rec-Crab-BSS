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
# prep_bss_crab_gear.R  (gear-resolved driver)
#
# Build the Stan data list for crab_bss_gear_resolved.stan (per-gear CPUE machinery,
# weighted gear proportions, gear_exclude, effort-unit spec via bss_effort_spec).
# Extracted from the gear-resolved driver and renamed prep_bss_crab_gear. Pure given
# its arguments.
###############################################################################

# force_resolution (improvement 7): when non-NULL, use this AR resolution verbatim,
# overriding both period_type and the adaptive selector. The escalation ladder in the
# driver passes each rung in turn; NULL preserves the historical behaviour.
prep_bss_crab_gear <- function(days, summ, est_catch_group, params, population_name, period_type,
                          gear_exclude = character(0), gear_regime = NULL, ie_data = NULL,
                          force_resolution = NULL) {

  eff <- summ$effort_index |> filter(count_sequence <= params$bss_max_count_seq)
  D <- nrow(days); G <- 1L; S <- 1L

  # --- BSS period / AR temporal resolution ---------------------------------
  # Shared selector: 03_R_functions/bss_ar_resolution.R. eff_d is built first
  # because the selector reports effort coverage. Default (params$ar_adaptive =
  # FALSE) passes the sub-season's explicit period_bss, reproducing the v5.x
  # fixed-period behavior exactly. Setting ar_adaptive = TRUE lets the data
  # choose, subject to params$ar_max_resolution. params$ar_force overrides both.
  eff_d <- eff |> left_join(days |> select(event_date,day_index), by="event_date") |> filter(!is.na(day_index))

  ar_sel <- bss_select_ar_resolution(
    days             = days,
    eff_d            = eff_d,
    population_name  = population_name,
    params           = params,
    fixed_resolution = if (!is.null(force_resolution)) force_resolution
                       else if (isTRUE(params$ar_adaptive)) NULL else period_type,
    gear_regime      = gear_regime
  )
  ar_resolution <- ar_sel$resolution
  P_n  <- ar_sel$P_n
  pvec <- ar_sel$pvec

  # v5.3: is_shore is computed early so that the boat-specific
  # gear_time_total filter and the L/h branches below can use it.
  is_shore <- (population_name == "shore")

  # 2026-09-28 (B45): no fishing-time filter here. The CPUE denominator filter below keeps
  # an interview when the effort unit's OWN column (number_of_gear under gear-deployments)
  # is finite and positive, as the pooled prep does. This line used to drop every interview
  # without a positive fishing_time_total as well, whatever the unit, so the gear track fitted
  # a strict subset of the pooled track's interviews: 3 in four seasons (2022-23 to 2025-26,
  # none in 2024-25), all shore, all of them with crab kept, i.e. crabbing interviews missing
  # only the hours the deployment unit does not use (Matt, 2026-09-28: keep them on both).
  int_cg <- summ$interview |>
    mutate(fish_count = .data[[est_catch_group]])

  int_d <- int_cg |>
    left_join(days |> select(event_date,day_index,day_type,day_type_idx), by="event_date") |>
    filter(!is.na(day_index)) |> distinct(interview_id, .keep_all=TRUE)

  # =========================================================================
  # v5.2 FIX 1: Incomplete trip filter
  # Crabbers still fishing at interview time have systematically lower CPUE
  # (-20% for pots/traps) because soak-time-dependent gear hasn't finished.
  # Ring nets are less affected (+4% bias) since they are checked frequently.
  # Including incomplete trips biases harvest estimates downward by ~7%.
  # =========================================================================
  n_before_trip_filter <- nrow(int_d)
  trip_status_counts <- int_d |> count(trip_status, name = "n")
  n_incomplete <- sum(int_d$trip_status == "Incomplete", na.rm = TRUE)
  n_complete <- sum(int_d$trip_status == "Complete", na.rm = TRUE)
  n_missing_status <- sum(is.na(int_d$trip_status))

  cat(sprintf("  Trip completion: %d complete, %d incomplete (%.0f%%), %d missing status\n",
              n_complete, n_incomplete,
              n_incomplete / max(n_complete + n_incomplete, 1) * 100,
              n_missing_status))

  # Report CPUE difference if both groups have data
  cpue_by_status <- int_d |>
    filter(fishing_time_total >= 0.5, fish_count >= 0) |>
    mutate(cpue = fish_count / fishing_time_total) |>
    group_by(trip_status) |>
    summarise(mean_cpue = mean(cpue), n = n(), .groups = "drop")
  if(nrow(cpue_by_status) >= 2) {
    cpue_comp <- cpue_by_status |> filter(trip_status == "Complete") |> pull(mean_cpue)
    cpue_inc <- cpue_by_status |> filter(trip_status == "Incomplete") |> pull(mean_cpue)
    if(length(cpue_comp) > 0 && length(cpue_inc) > 0 && cpue_comp > 0) {
      bias_pct <- (cpue_inc - cpue_comp) / cpue_comp * 100
      cat(sprintf("  CPUE: complete=%.3f, incomplete=%.3f (bias=%+.1f%%)\n",
                  cpue_comp, cpue_inc, bias_pct))
    }
  }

  if(isTRUE(params$filter_incomplete_trips)) {
    # Keep complete trips + missing status (which may be complete)
    int_d <- int_d |> filter(trip_status == "Complete" | is.na(trip_status))
    cat(sprintf("  Incomplete trip filter ON: %d → %d interviews (removed %d)\n",
                n_before_trip_filter, nrow(int_d), n_before_trip_filter - nrow(int_d)))
  } else {
    cat("  Incomplete trip filter OFF (v5.1 behavior)\n")
  }

  # --- 5b: I/E observations for this population and sub-season ---------------
  # Matched to day_index within the sub-season window. Shore only: the boat has no
  # shore I/E stream, so IE_n = 0 and sigma_IE is identified by its prior alone
  # (which is why that prior must be unconditional; see the Stan model's B1.6 note).
  # --- P1: effort-unit specification (shared with run_pe via bss_effort_spec) --
  eff_spec <- bss_effort_spec(is_shore, days, params)
  cat(sprintf("  Effort unit: %s (effort_scale_gear=%d)\n",
              eff_spec$unit, eff_spec$effort_scale_gear))

  # --- F2: I/E observation stream, population-aware ---------------------------
  #   shore: observation = crabber ARRIVALS (ie_trips); predicted = lambda_E * tau_shore
#          (trips). Crabber-hours against lambda_E * L applies only under a time unit;
#          pairing the two was the ~4x mismatch fixed as the 2026-08-25 defect (A).
  #   boat : observation = boat trips;    predicted = (lambda_E/R_G_boat) * tau
  # The boat stream is what identifies tau. It is inert this season (no WBL days
  # inside the window) but activates automatically as WBL I/E accumulates.
  ie_match <- tibble(day_index = integer(), ie_obs = numeric())
  ie_group_scale <- as.integer(!is_shore)

  if(!is.null(ie_data) && nrow(ie_data) > 0) {
    ie_pop  <- if(is_shore) "shore" else "private_boat"
    ie_want <- is_shore || isTRUE(params$use_boat_ie)
    if(ie_want) {
      ie_match <- ie_data |>
        filter(population == ie_pop) |>
        inner_join(days |> select(event_date, day_index), by = "event_date") |>
        filter(!is.na(day_index))
      # improvement 1/2 fix: the shore observation follows the effort unit, via
      # eff_spec$ie_obs_col. Under gear-deployments the predicted mean is
      # lambda_E * tau_shore = crabber TRIPS, so the observation is the crabber ARRIVAL
      # count; under a time unit it stays crabber-hours. The boat was already on trips
      # (F2). Before this fix the shore deployment path compared crabber-hours against
      # crabber-trips, a ~4x scale mismatch (see bss_effort_spec.R).
      .ie_col <- if (is_shore) (eff_spec$ie_obs_col %||% "ie_crabber_hours") else "ie_trips"
      if (!.ie_col %in% names(ie_match) && nrow(ie_match) > 0)
        stop("prep_bss_crab_gear(): I/E observation column '", .ie_col, "' missing from ie_data.",
             call. = FALSE)
      ie_match <- ie_match |>
        mutate(ie_obs = suppressWarnings(as.numeric(.data[[.ie_col]]))) |>
        filter(is.finite(ie_obs), ie_obs > 0)
      # Require a minimum number of boat I/E days before letting them inform tau.
      if(!is_shore && nrow(ie_match) < (params$ie_min_obs_boat %||% 2)) {
        if(nrow(ie_match) > 0)
          cat(sprintf("  Boat I/E: %d day(s) < ie_min_obs_boat; not used (tau stays prior-driven)\n",
                      nrow(ie_match)))
        ie_match <- ie_match[0, ]
      }
      # GR-8 (2026-07-13): symmetric shore guard. With only 1-2 in-window shore I/E days
      # the lognormal I/E likelihood barely informs L but lets sigma_IE (exponential(5),
      # mode at 0) shrink and stiffen against those few points, the funnel seen in the
      # sparse shore ring-net fit. Drop the stream so sigma_IE stays prior-only (decoupled).
      # Set ie_min_obs_shore = 0 to disable. Prior kept as exponential(5) on purpose
      # (tightening it would push the shore all-gear sigma_IE down; see item 4 / GR-9).
      if(is_shore && nrow(ie_match) > 0 && nrow(ie_match) < (params$ie_min_obs_shore %||% 3)) {
        cat(sprintf("  Shore I/E: %d day(s) < ie_min_obs_shore; not used (sigma_IE decoupled, GR-8)\n",
                    nrow(ie_match)))
        ie_match <- ie_match[0, ]
      }
    }
  }
  IE_n <- nrow(ie_match)
  cat(sprintf("  I/E observations: %d (%s)%s\n", IE_n,
              if(is_shore) (eff_spec$ie_obs_unit %||% "crabber-hours") else "boat trips -> tau",
              if(IE_n > 0) sprintf("  range %.0f-%.0f",
                                   min(ie_match$ie_obs), max(ie_match$ie_obs)) else ""))

  intA <- int_d |> filter(!is.na(number_of_gear), number_of_gear>0, angler_count>0)

  # v5.3: For boat fits, the CPUE denominator is gear-hours, not crabber-hours.
  # gear_time_total is computed in load_creel_data() from gear_hours (preferred)
  # or hours_fished * number_of_gear (fallback). Drop boat interviews lacking it
  # so the IntC likelihood (c ~ NegBin(lambda_C * h, r_C)) is well-defined.
  # P1: generic CPUE-denominator filter. The likelihood needs a finite, positive
  # h[a] for every interview, whatever effort unit is selected. Previously only
  # the boat had a filter, so a shore run under a non-default unit would have
  # pushed NA into stan_data.
  #
  # loo_effort_unit_comparison = TRUE additionally requires EVERY candidate
  # denominator to be valid, so the retained c[a] are identical across units and
  # elpd_loo is a valid model comparison. Set it TRUE for the comparison runs.
  # For 2024-25 shore this costs 2 of 2,869 interviews.
  h_cols_req <- if (isTRUE(params$loo_effort_unit_comparison))
                  bss_effort_h_candidates(is_shore) else eff_spec$h_col
  n_before_h <- nrow(int_d)
  for (hc in h_cols_req) {
    if (!hc %in% names(int_d)) stop("prep_bss_crab(): interview column '", hc,
                                    "' is missing; required for effort unit '",
                                    eff_spec$unit, "'.", call. = FALSE)
    v <- suppressWarnings(as.numeric(int_d[[hc]]))
    int_d <- int_d[is.finite(v) & v > 0, , drop = FALSE]
  }
  cat(sprintf("  CPUE denominator filter [%s%s]: %d -> %d interviews\n",
              eff_spec$unit,
              if (isTRUE(params$loo_effort_unit_comparison)) "; LOO-common subset" else "",
              n_before_h, nrow(int_d)))
  intA <- intA |> filter(interview_id %in% int_d$interview_id)

  # v5.1: bss_max_interviews = NULL means use full dataset (Issue 8)
  if(!is.null(params$bss_max_interviews) && nrow(int_d)>params$bss_max_interviews) {
    int_d <- bss_with_seed(42, int_d |> slice_sample(n=params$bss_max_interviews))   # B46: RNG restored
    intA <- intA |> filter(interview_id %in% int_d$interview_id)
  }

  # v5.3: is_shore now defined earlier in the function (see comment above).

  # =========================================================================
  # v5.1 GEAR-TYPE CLASSIFICATION: Word-boundary regex + weighted assignment
  # =========================================================================
  # Detect each gear type with word-boundary patterns to avoid false matches
  # (e.g., "hotpot" would not match \bpot\b). The iForm uses controlled

  # vocabulary, but word boundaries make this robust to future data changes.

  int_d <- int_d |>
    mutate(
      has_pot      = as.integer(str_detect(gear_type, "(?i)\\bpot\\b") &
                                !str_detect(gear_type, "(?i)\\bslip\\s*ring\\b")),
      has_ring_net = as.integer(str_detect(gear_type, "(?i)\\bring\\s*net\\b")),
      has_trap     = as.integer(str_detect(gear_type, "(?i)\\b(trap|star)\\b")),
      has_snare    = as.integer(str_detect(gear_type, "(?i)\\bsnare\\b")),
      # Number of gear types reported per interview
      n_gear_types_reported = has_pot + has_ring_net + has_trap + has_snare,
      n_gear_types_reported = pmax(n_gear_types_reported, 1L)  # fallback for unrecognized
    )

  # Compute effective sample sizes (sum of fractional weights per gear type)
  gear_effective_n <- c(
    Pot       = sum(int_d$has_pot / int_d$n_gear_types_reported),
    `Ring Net` = sum(int_d$has_ring_net / int_d$n_gear_types_reported),
    Trap      = sum(int_d$has_trap / int_d$n_gear_types_reported),
    Snare     = sum(int_d$has_snare / int_d$n_gear_types_reported)
  )

  # =========================================================================
  # REGULATORY EXCLUSION: Remove gear types prohibited in this sub-season.
  # During the ring-net sub-season (Sep 16 - Nov 30), pots are illegal.
  # Any "Pot" detections are recording artifacts from multi-gear crabbers
  # naming gear they own rather than gear actually deployed. Attempting to
  # fit a Pot CPUE AR(1) process with <6 fractional interviews causes
  # catastrophic sampler failure: 800+ divergent transitions, overflow in
  # C_sum_gear, and contamination of other gear-type parameters.
  # =========================================================================
  if(length(gear_exclude) > 0) {
    excluded <- intersect(names(gear_effective_n), gear_exclude)
    if(length(excluded) > 0) {
      gear_effective_n[excluded] <- 0
      # Zero out the has_ flags for excluded types so their fractional
      # weight redistributes to remaining gear types in the weight matrix.
      # E.g., "Pot, Ring Net" becomes "Ring Net" (weight 1.0 instead of 0.5).
      has_columns_excl <- c(Pot="has_pot", `Ring Net`="has_ring_net",
                            Trap="has_trap", Snare="has_snare")
      for(gt in excluded) {
        if(gt %in% names(has_columns_excl)) {
          int_d[[has_columns_excl[gt]]] <- 0L
        }
      }
      # Recompute n_gear_types_reported after exclusion
      int_d <- int_d |>
        mutate(n_gear_types_reported = pmax(has_pot + has_ring_net + has_trap + has_snare, 1L))
      cat(sprintf("  Regulatory exclusion: %s removed (prohibited this sub-season)\n",
                  paste(excluded, collapse = ", ")))
    }
  }

  # Gear types with sufficient effective interviews are modeled independently.
  # Threshold is set conservatively because fractional weights from multi-gear
  # interviews can inflate effective N beyond what the data truly supports.
  min_gear_n <- params$bss_min_gear_effective_n %||% 15
  gear_types_present <- names(gear_effective_n[gear_effective_n >= min_gear_n])

  # If fewer than 2 gear types qualify, collapse to a single "All" category
  if(length(gear_types_present) < 2) {
    gear_type_labels <- "All"
    G_gear <- 1L
    gear_weight_matrix <- matrix(1.0, nrow = nrow(int_d), ncol = 1)
    colnames(gear_weight_matrix) <- "All"
    cat("  Insufficient gear type diversity, using single 'All' category\n")
  } else {
    gear_type_labels <- sort(gear_types_present)
    G_gear <- length(gear_type_labels)

    # Build weight matrix: each interview gets equal weight across its
    # reported gear types (e.g., "Pot, Ring Net" → 0.5 Pot + 0.5 Ring Net)
    has_columns <- c(Pot="has_pot", `Ring Net`="has_ring_net",
                     Trap="has_trap", Snare="has_snare")
    weight_cols <- list()
    for(gt in gear_type_labels) {
      weight_cols[[gt]] <- int_d[[has_columns[gt]]] / int_d$n_gear_types_reported
    }
    gear_weight_matrix <- do.call(cbind, weight_cols)

    # Interviews with no weight in any modeled type → assign to most common
    row_sums <- rowSums(gear_weight_matrix)
    zero_rows <- (row_sums == 0)
    if(any(zero_rows)) {
      most_common_idx <- which.max(colSums(gear_weight_matrix))
      gear_weight_matrix[zero_rows, most_common_idx] <- 1.0
      row_sums[zero_rows] <- 1.0
    }
    # Normalize rows to sum to 1
    gear_weight_matrix <- gear_weight_matrix / rowSums(gear_weight_matrix)
  }

  # --- GR-7 Phase 1: per-gear CPUE (Option A1), shore only, via gear_resolved_G --
  # Legacy behavior (production, gear_resolved_G off): collapse the Stan-facing gear
  # dimension to a single "All" category, so gear-type catch is PE-apportioned. When
  # gear_resolved_G = TRUE AND this is a shore fit, instead keep a genuine per-gear
  # CPUE: only SINGLE-gear interviews feed a gear-specific CPUE (via gear_IntC),
  # multi-gear interviews form "Mixed", and effort is split across gears by the
  # pi_gear share through O[d,s,g] (see the Stan header's GR-7 A1 note). The boat
  # stays G = 1 (Pot-dominated; Phase 0 audit).
  gear_resolved <- isTRUE(params$gear_resolved_G) && is_shore

  # Single-gear label per interview (NA = multi-gear or unrecognized -> Mixed).
  single_lab <- dplyr::case_when(
    int_d$n_gear_types_reported == 1 & int_d$has_pot      == 1 ~ "Pot",
    int_d$n_gear_types_reported == 1 & int_d$has_ring_net == 1 ~ "Ring Net",
    int_d$n_gear_types_reported == 1 & int_d$has_trap     == 1 ~ "Trap",
    int_d$n_gear_types_reported == 1 & int_d$has_snare    == 1 ~ "Snare",
    TRUE ~ NA_character_)

  if (gear_resolved) {
    single_counts <- table(factor(single_lab, levels = c("Pot","Ring Net","Trap","Snare")))
    estimable     <- names(single_counts)[as.integer(single_counts) >= min_gear_n]
    n_mixed_like  <- sum(is.na(single_lab))            # multi-gear + unrecognized
    add_mixed     <- n_mixed_like >= min_gear_n
    gear_type_labels <- sort(estimable)
    if (add_mixed) gear_type_labels <- c(gear_type_labels, "Mixed")
    G_gear <- length(gear_type_labels)
  }

  if (gear_resolved && G_gear >= 2) {
    mixed_idx <- if (add_mixed) match("Mixed", gear_type_labels) else NA_integer_
    # gear_IntC: single-gear -> its gear index; multi/unrecognized/sub-threshold -> Mixed.
    gear_IntC_vec <- vapply(seq_len(nrow(int_d)), function(i) {
      lab <- single_lab[i]
      if (!is.na(lab) && lab %in% gear_type_labels) return(match(lab, gear_type_labels))
      if (!is.na(mixed_idx)) return(mixed_idx)
      return(1L)
    }, integer(1))
    # Hard one-hot weight matrix: Mixed is its OWN gear (whole share, not split).
    gear_weight_matrix <- matrix(0.0, nrow = nrow(int_d), ncol = G_gear)
    colnames(gear_weight_matrix) <- gear_type_labels
    gear_weight_matrix[cbind(seq_len(nrow(int_d)), gear_IntC_vec)] <- 1.0
    cat(sprintf("  GR-7 gear-resolved (A1): G = %d [%s]; single-gear feeds CPUE, Mixed = %d\n",
                G_gear, paste(gear_type_labels, collapse = ", "), n_mixed_like))
  } else {
    # Legacy / fallback: single "All" CPUE process, G = 1, PE-apportioned gear split.
    if (isTRUE(params$gear_resolved_G) && is_shore)
      cat("  GR-7: <2 estimable gears under the single-gear rule; using G = 1 'All'\n")
    else if (G_gear > 1)
      cat(sprintf("  NOTE: %d gear types qualify; G = 1 this run (set gear_resolved_G = TRUE for per-gear CPUE)\n", G_gear))
    gear_type_labels <- "All"
    G_gear <- 1L
    gear_weight_matrix <- matrix(1.0, nrow = nrow(int_d), ncol = 1)
    colnames(gear_weight_matrix) <- "All"
    gear_IntC_vec <- rep(1L, nrow(int_d))
  }

  # GR-7 A1: raise the Stan-facing gear dimension (was hardcoded G <- 1L at line 14).
  G <- G_gear

  cat(sprintf("  Gear types (%d): %s\n", G_gear, paste(gear_type_labels, collapse=", ")))
  cat(sprintf("  Effective N per gear type: %s\n",
    paste(sapply(1:G_gear, function(g) sprintf("%s=%.1f", gear_type_labels[g],
      colSums(gear_weight_matrix)[g])), collapse=", ")))

  # Report multi-gear interview fraction
  n_multi <- sum(int_d$n_gear_types_reported > 1)
  cat(sprintf("  Multi-gear interviews: %d of %d (%.0f%%)\n",
              n_multi, nrow(int_d), n_multi/max(nrow(int_d),1)*100))

  # =========================================================================
  # v5.1 EMPIRICAL pi_gear_data[P_n, 3, G_gear] with Laplace smoothing
  # =========================================================================
  # pi_gear is now DATA (not a Dirichlet parameter). Computed from interview
  # gear weights with Laplace smoothing (alpha=1) for each period × day_type.
  # Falls back to period-level, then sub-season-level if no interviews.

  n_day_types <- 3L  # 1=weekday, 2=weekend, 3=holiday
  alpha_smooth <- 1.0  # Laplace smoothing constant

  # Compute BSS period for each interview
  int_d$bss_period <- pvec[int_d$day_index]

  # Sub-season-level gear proportions (ultimate fallback)
  season_gear_sums <- colSums(gear_weight_matrix)
  season_pi <- (season_gear_sums + alpha_smooth) / (sum(season_gear_sums) + alpha_smooth * G_gear)

  pi_gear_data <- array(NA_real_, dim = c(P_n, n_day_types, G_gear))
  # v5.2 Fix B: Raw weighted counts for Dirichlet uncertainty propagation
  n_weighted_gear <- array(0, dim = c(P_n, n_day_types, G_gear))

  for(p in 1:P_n) {
    # Period-level proportions (intermediate fallback)
    mask_p <- (int_d$bss_period == p)
    if(any(mask_p)) {
      period_sums <- colSums(gear_weight_matrix[mask_p, , drop=FALSE])
      period_pi <- (period_sums + alpha_smooth) / (sum(period_sums) + alpha_smooth * G_gear)
    } else {
      period_pi <- season_pi
      period_sums <- season_gear_sums  # fallback raw counts for Dirichlet
    }

    for(dt in 1:n_day_types) {
      mask_pd <- mask_p & (int_d$day_type_idx == dt)
      if(any(mask_pd)) {
        dt_sums <- colSums(gear_weight_matrix[mask_pd, , drop=FALSE])
        pi_gear_data[p, dt, ] <- (dt_sums + alpha_smooth) / (sum(dt_sums) + alpha_smooth * G_gear)
        n_weighted_gear[p, dt, ] <- dt_sums  # raw counts for Stan Dirichlet
      } else {
        # Fallback: use period-level proportions and counts
        pi_gear_data[p, dt, ] <- period_pi
        n_weighted_gear[p, dt, ] <- if(any(mask_p)) period_sums else season_gear_sums
      }
    }
  }

  # --- GR-7 A1: effort-share offset O[d,s,g] from pi_gear_data ---------------
  # O is all-ones for G = 1 (production). For the per-gear build it carries the
  # pi_gear effort share for each day's (period, day_type), so in Stan
  # lambda_E[.,g] = (shared effort level) * O[.,.,g] with sum_g O = 1 (a
  # deterministic gear split of one identified effort total).
  O_arr <- array(1.0, dim = c(D, S, G))
  if (gear_resolved && G > 1) {
    dt_by_day <- days$day_type_idx
    for (d in seq_len(D)) {
      share <- pi_gear_data[pvec[d], dt_by_day[d], ]
      for (s in seq_len(S)) O_arr[d, s, ] <- share
    }
  }

  # --- Day type indices for Stan ---
  day_type_idx_vec <- days$day_type_idx

  # --- Sparse effort observation count ---
  n_gear <- if(is_shore) nrow(eff_d) else 0L
  n_trailer <- if(!is_shore) nrow(eff_d) else 0L
  n_effort_obs <- n_gear + n_trailer
  # 2026-10-18 (A39, the per-day effort effect; D45): one index per SAMPLED day for the effort
  # counts, so the Stan day effect (effort_day_effect = 1) can share a deviation across a day's
  # repeat counts. The same construction as prep_bss_crab_pooled.R.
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

  cat(sprintf("  Effort obs (NB-marginalized): %d (Gear_n + T_n)\n", n_effort_obs))

  # --- Phase 1b: OSP boat-count second effort stream (boat fits only) --------
  # OSP daily boat TOTAL (all private boats), a second observation of the SAME
  # latent effort (sum_g lambda_E) via kappa_OSP (the OSP/trailer overlap ratio ~3).
  # fetch_osp_boat_counts() de-dups, keeps observed zeros, and windows the series;
  # here we keep the days in THIS fit's day set. Behavior-neutral when OSP_n = 0
  # (shore, or use_osp_boat_counts = FALSE): kappa_OSP samples its prior. Mirrors
  # prep_bss_crab_pooled (Phase 1).
  osp_match <- tibble(event_date = as.Date(character()), day_index = integer(), count_quantity = numeric())
  if (!is_shore && isTRUE(params$use_osp_boat_counts)) {
    # D41 (c), 2026-10-19: the driver lifts the series into params (one file read per run, and an
    # ingest ERROR stops the run there, not at the first boat fit); the read below serves a
    # standalone call (the harness, a dump script).
    osp_raw <- params$osp_boat_series %||% fetch_osp_boat_counts(params)
    # improvement 8: crab-only rows ride along as an attribute; prefer what the driver
    # already lifted, fall back to this read so the prep works standalone.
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

  # --- Phase 2/3 + improvement 8: crabbing-fraction f Stan data (boat only, per stratum;
  # see 03_R_functions/crab_fraction.R). The OSP crab-only lower bound enters here.
  # D40: each day's observed boat volume (OSP total, else trailers x turnover centre),
  # for the crabbing share's volume term; unused on shore and when the term is off.
  f_day_volume <- if (!is_shore) crab_fraction_day_volume(days, eff_d, osp_match, eff_spec$L_data) else NULL
  cf_data <- crab_fraction_stan_data(is_shore, days, params, day_volume = f_day_volume)

  # --- improvement 4: opener effort covariates for THIS fit --------------------
  # The driver ran the screen and stored the selection in params$opener_selected and the
  # per-date flags in params$opener_flags. Columns that are not identifiable inside this
  # window are dropped here and reported. K_open = 0 reproduces the pre-2026-08-25 model.
  razor_extra <- if (is_shore && isTRUE(params$razor_dig_active)) "razor_nearby_dig" else character(0)
  # 2026-09-25: the marine hazard covariates (NWS SCA-or-higher, USCG bar restriction) ride
  # on the same block as extra columns; marine_hazard_prepare() in the driver joined their
  # per-date values onto params$opener_flags and stored the selection. Inert when "off".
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
  for (msg in open_spec$dropped)
    cat(sprintf("  Effort day covariate DROPPED for this fit: %s\n", msg))

  # v5.3: Defensive check. Stan declares Gear_A_boat as int<lower=1>.
  # number_of_gear is stored as numeric (load_creel_data line ~305), so a
  # fractional value (e.g. 0.5) would pass the intA filter (> 0) but cast
  # to 0L and crash the Stan validator. Whole-number gear counts should
  # always hold in practice, but verify before building the data list.
  if(!is_shore && nrow(intA) > 0) {
    if(any(as.integer(intA$number_of_gear) < 1L)) {
      stop("prep_bss_crab: Gear_A_boat contains values < 1 after as.integer(). ",
           "Inspect intA$number_of_gear for non-integer or sub-1 entries.")
    }
  }

  # Days that can inform L in THIS fit: the I/E days always, plus the OSP days when
  # osp_scale_is_tau puts L into the OSP mean. This is what the shared-turnover floor gates on.
  .n_L_informed <- as.integer((IE_n %||% 0L) +
                    if (isTRUE(params$osp_scale_is_tau)) (OSP_n %||% 0L) else 0L)
  .shared_tau <- bss_shared_tau_data(eff_spec, eff_spec$L_data, eff_spec$L_prior_sigma,
                                    params, population_name = population_name,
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
    D=D, G=G, S=S, P_n=P_n, period=pvec,
    w=days$day_type_num_weekend, holiday=days$day_type_num_holiday,
    sunday_split=.sun_split, sunday=.sun,   # A36
    # improvement 4: opener effort covariates (K_open = 0 reproduces the prior model)
    K_open = as.integer(open_spec$K_open),
    X_open_flat = as.numeric(open_spec$X_open),   # flat, column-major; Stan rebuilds the matrix
    # v5.3: Pots fish continuously while the trailer sits at the ramp,
    # so the daily fishing window for boats is 24 h. Shore crabbers
    # actively tend their gear, so the window remains day_length.
    # 5a/5b/F2/P1: per-day effort expansion factor L, a PARAMETER in both
    # populations (estimate_L = 1) with lognormal prior sd L_prior_sigma so its
    # uncertainty propagates. effort_scale_gear converts lambda_E (crabbers for
    # shore, gear for the boat) into the unit of h. See .effort_unit below.
    L_data        = eff_spec$L_data,
    estimate_L    = 1L,
    L_prior_sigma = eff_spec$L_prior_sigma,
    # improvement 2.1 (2026-08-27): shared turnover. Off unless params$shared_tau is TRUE,
    # and refused with a warning when L is not a constant turnover. See bss_shared_tau_data().
    shared_tau             = .shared_tau$shared_tau,
    shared_tau_prior_mu    = .shared_tau$shared_tau_prior_mu,
    shared_tau_prior_sigma = .shared_tau$shared_tau_prior_sigma,
    shared_tau_sigma       = .shared_tau$shared_tau_sigma,
    # D57 (B98, 2026-12-09): the day deviation around the shared level has mean one (1) or is the
    # former exp(sigma * z), whose mean is exp(sigma^2 / 2) (0, and an absent key). See the Stan data block.
    tau_day_mean_one       = bss_tau_day_mean_one(params),
    effort_scale_gear = eff_spec$effort_scale_gear,

    # F2: I/E observation stream. shore obs = crabber-hours, boat obs = trips.
    IE_n           = IE_n,
    day_IE         = if(IE_n > 0) ie_match$day_index else integer(0),
    section_IE     = if(IE_n > 0) rep(1L, IE_n) else integer(0),
    IE_obs         = if(IE_n > 0) ie_match$ie_obs else numeric(0),
    ie_group_scale = ie_group_scale,
    O_data = O_arr,   # GR-7 A1: fixed pi_gear effort share (all-ones when G = 1)

    # --- GR-7 Phase 2: Dirichlet gear-share uncertainty (toggle) --------------
    # gear_share_dirichlet turns the fixed O_data offset into a Dirichlet posterior
    # pi_gear ~ Dirichlet(alpha0_gear + n_weighted_gear) per period x day_type, so the
    # sampling uncertainty in the gear split flows into C_sum_gear. Forced off (0)
    # unless G > 1: a 1-simplex is degenerate, so it is inert on the G = 1 production
    # path and only activates for a gear-resolved (gear_resolved_G = TRUE) shore fit.
    gear_share_dirichlet = as.integer(isTRUE(params$gear_share_dirichlet) && G > 1),
    n_day_types          = n_day_types,
    day_type_idx         = as.integer(days$day_type_idx),
    n_weighted_gear      = n_weighted_gear,
    alpha0_gear          = params$alpha0_gear %||% 1.0,

    # Sparse effort observation count
    n_effort_obs = n_effort_obs,


    # Gear counts (shore only)
    Gear_n = n_gear,
    day_Gear = if(is_shore) eff_d$day_index else integer(0),
    section_Gear = if(is_shore) rep(1L,nrow(eff_d)) else integer(0),
    Gear_I = if(is_shore) as.integer(eff_d$count_quantity) else integer(0),

    # Trailer counts (boat only)
    T_n = n_trailer,
    day_T = if(!is_shore) eff_d$day_index else integer(0),
    section_T = if(!is_shore) rep(1L,nrow(eff_d)) else integer(0),
    T_I = if(!is_shore) as.integer(eff_d$count_quantity) else integer(0),
    # A39 (2026-10-18): the per-sampled-day index and the day effect, zero-size effect when off
    effort_day_effect = as.integer(.ede_on),   # A40: the fit's own switch, after the identification floor
    n_Eday = length(.eday_levels),
    Eday_Gear = if(is_shore) as.integer(.eday) else integer(0),
    Eday_T = if(!is_shore) as.integer(.eday) else integer(0),
    value_normal_sigma_uE = as.numeric(params$effort_day_effect_sd %||% 0.5),
    # D55 (B86, 2026-11-25): a sampled trailer day with no OSP count carries its fitted deviation
    # into the reported effort and catch under "carry_without_osp" (ships since A42); "level" is bit-identical
    boat_day_carry = bss_boat_day_carry(params),

    # Phase 1b: OSP boat-count stream (empty for shore / when toggle off)
    OSP_n = OSP_n,
    day_OSP = if(OSP_n > 0) osp_match$day_index else integer(0),
    section_OSP = if(OSP_n > 0) rep(1L, OSP_n) else integer(0),
    OSP_I = if(OSP_n > 0) as.integer(round(osp_match$count_quantity)) else integer(0),

    # Direct crabber counts (reserved)
    Crab_n=0L, day_Crab=integer(0), section_Crab=integer(0),
    Crab_I=integer(0), p_I_crab=1.0,

    # Interview CPUE data (with gear weights, v5.1 Issue 4)
    # v5.3: For boats, h is gear-hours to match lambda_E (gear in water).
    # For shore, h remains crabber-hours.
    IntC=nrow(int_d), day_IntC=int_d$day_index, gear_IntC=gear_IntC_vec,
    section_IntC=rep(1L,nrow(int_d)), c=as.integer(int_d$fish_count),
    # P1/F2: CPUE denominator, matched to the effort unit (see bss_effort_spec()).
    h = eff_spec$h_fun(int_d),

    # Gear-per-crabber expansion (shore only)
    IntA_gear = if(is_shore) nrow(intA) else 0L,
    Gear_A = if(is_shore) as.integer(intA$number_of_gear) else integer(0),
    A_A_gear = if(is_shore) as.integer(intA$angler_count) else integer(0),

    # Gear-per-boat-group expansion (boat only)
    # v5.3: Replaces T_A_int / A_A_trailer. The Stan model learns R_G_boat
    # (mean gear deployed per boat group) directly from observed
    # number_of_gear via Gear_A_boat[a] ~ Poisson(R_G_boat). The intA
    # filter already enforces number_of_gear > 0 and angler_count > 0,
    # which satisfies the Stan constraint int<lower=1> Gear_A_boat[].
    IntA_trailer = if(!is_shore) nrow(intA) else 0L,
    Gear_A_boat  = if(!is_shore) as.integer(intA$number_of_gear) else integer(0),



    # R_G estimation control (v5.1 Issue 5)
    # NOTE: estimate_R_G / R_G_fixed are not declared in the Stan model; R_G is
    # always a parameter with a proper lognormal prior. Retained for Option A.
    estimate_R_G = as.integer(is_shore),
    R_G_fixed = params$R_G_fixed_boat,

    # Hyperparameters (v5.1 Issue 7: Cauchy scales tightened to 2)
    value_cauchyDF_sigma_eps_E=2, value_cauchyDF_sigma_r_E=2,
    value_cauchyDF_sigma_eps_C=2, value_cauchyDF_sigma_r_C=2,
    value_betashape_phi_E_scaled=2, value_betashape_phi_C_scaled=2,
    value_normal_sigma_B1=1,
    value_normal_sigma_B2=.hol_sd,   # A35: holiday_prior_sd
    value_normal_sigma_B1_C=1,
    value_normal_sigma_B1_sun=.sun_sd,   # A36: sunday_prior_sd
    value_normal_sigma_B_open=1,   # improvement 4 (opener effort covariates)
    use_B1_C = as.integer(isTRUE(params$estimate_B1_C)),
    value_normal_mu_mu_C=log(0.5), value_normal_sigma_mu_C=2,
    value_normal_mu_mu_E=if(is_shore) log(25) else log(10),
    value_normal_sigma_mu_E=2,
    value_cauchyDF_sigma_mu_C=2, value_cauchyDF_sigma_mu_E=2,
    # B46 (2026-09-28): the R_G prior, resolved exactly as prep_bss_crab_pooled() does (the
    # season's interview gear-per-crabber ratio, or the R_G_prior_mu / _sigma sensitivity
    # override). The gear Stan used to hard-code lognormal(log(1.3), 0.3), the 2024-25 value.
    R_G_prior_mu    = params$R_G_prior_mu %||% summ$empirical_R_G %||% 1.3,
    R_G_prior_sigma = params$R_G_prior_sigma %||% 0.3,

    # Phase 1b: OSP scale (kappa_OSP) prior center + log-SD (see prep_bss_crab_pooled).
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
    osp_scale_is_tau       = .osp_scale_is_tau_fit,   # A41: 0 for a fit below the shared-turnover floor

    # --- D6 (2026-09-13): zero-inflated interview catch, ported from the pooled model ----
    # SHIPS OFF FOR THIS TRACK. catch_zi_tracks defaults to "pooled", so zi_catch is 0 here
    # under the shipped configuration and this fit is bit-identical to the pre-port model
    # (theta_C is declared zero-size at zi_catch = 0, so the unconstrained parameter vector
    # does not change). Before the port this prep emitted nothing at all and the Stan model
    # had no theta_C, so estimate_catch_zi = TRUE was read and silently ignored on this
    # track. Scoping is per FIT as on the pooled side: only the populations named in
    # catch_zi_populations get it, which leaves the boat fits of the same run as an
    # untouched negative control.
    zi_catch = as.integer(isTRUE(params$estimate_catch_zi) &&
                          "gear_resolved" %in% (params$catch_zi_tracks %||% "pooled") &&
                          population_name %in% (params$catch_zi_populations %||% "shore")),
    zi_catch_prior_a = as.numeric(params$zi_catch_prior_a %||% 1),
    zi_catch_prior_b = as.numeric(params$zi_catch_prior_b %||% 9),

    # Metadata for output (not passed to Stan)
    .gear_type_labels = gear_type_labels,
    .ar_resolution    = ar_resolution,
    # improvement 6: POST-FILTER interview count the CPUE likelihood actually sees.
    .n_interviews_fitted = nrow(int_d),
    # improvement 4: column labels for B_open (Stan carries only the index).
    .opener_labels    = paste(open_spec$labels, collapse = ","),   # scalar; "" when K_open = 0
    .effort_unit      = eff_spec$unit,
    .h_unit           = eff_spec$unit,
    # L's OWN unit (a turnover under deployments, hours under a time unit), kept
    # separate from the effort unit so outputs can label it correctly.
    .L_unit           = eff_spec$L_unit %||% NA_character_,
    # 2026-08-27: I/E observation PROVENANCE, so fit_data_summary.csv can record which
    # column the shore likelihood consumed. The 2026-08-25 unit fix changed exactly this and
    # no run output named it, so a reader could not tell a fixed run from a legacy one.
    # 2026-08-30: the boat label now matches the pooled track's exactly. The two tracks read
    # "boat trips -> tau" and "boat trips" for the same quantity, which invites a reader to
    # think they differ.
    .ie_obs_unit      = if (is_shore) (eff_spec$ie_obs_unit %||% NA_character_) else "boat trips",
    .ie_obs_col       = if (is_shore) (eff_spec$ie_obs_col  %||% NA_character_) else "ie_trips",
    # 2026-08-30: the count the shared-turnover floor gates on.
    .n_L_informed     = .n_L_informed
  )

  # F4: minimal interview frame for the CPUE-estimator and saturation diagnostics.
  # Carried as an ATTRIBUTE, not a list element: rstan::stan(data=) tolerates the
  # dot-prefixed atomic vectors above, but a data frame inside the data list is a
  # needless risk. gear_time_total is retained for boats even though it no longer
  # enters the likelihood, because the saturation exponent needs it.
  # Safe accessor: a missing column yields NULL, and as.numeric(NULL) is length 0,
  # which would make tibble() error on recycling. Return all-NA of the right
  # length instead so a missing column degrades the diagnostic, not the run.
  .col_num <- function(df, nm) {
    if (!nm %in% names(df)) return(rep(NA_real_, nrow(df)))
    suppressWarnings(as.numeric(df[[nm]]))
  }
  attr(stan_data, "effort_day_repeat_days") <- .n_repeat_days   # A40: how many sampled days carry repeat counts
  attr(stan_data, "shared_tau_refusal") <- .shared_tau_refusal   # A41: what this fit ran below the floor ("none" above it)
  attr(stan_data, "cpue_data") <- tibble(
    catch           = .col_num(int_d, "fish_count"),
    h               = as.numeric(eff_spec$h_fun(int_d)),
    number_of_gear  = .col_num(int_d, "number_of_gear"),
    gear_time_total = .col_num(int_d, "gear_time_total")
  )

  # F5: write_run_level_diagnostics() reads attr(stan_data, "ar_resolution")
  # (the pooled convention). Set it as well as the dot-prefixed element so both
  # readers work.
  attr(stan_data, "ar_resolution") <- ar_resolution
  # review item 1B: the per-stratum f audit table (label, walk link, contact and OSP
  # sums); the driver writes it beside the posterior f so f_crab_out[k] is readable.
  attr(stan_data, "f_strata") <- attr(cf_data, "f_strata")
  attr(stan_data, "effort_unit")   <- eff_spec$unit

  # F4: fail in seconds, not after hours of sampling. C = E * lambda_C is catch
  # only if E and h carry the same unit.
  bss_assert_effort_units(stan_data$.effort_unit, stan_data$.h_unit, population_name)
  stan_data
}
