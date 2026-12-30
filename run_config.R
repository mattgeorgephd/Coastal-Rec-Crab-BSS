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
# run_config.R  --  the single control surface for a production run.
#
# ---------------------------------------------------------------------------
# HOW TO READ THIS FILE. It is one flat list, in five sections, ordered so that a
# reader who wants to know WHAT THE MODEL DOES can stop at the end of section 2.
#
#   1. THE RUN                 the season window, the input workbooks, the sites, the
#                              sampler. Changes when the season or the machine changes;
#                              nothing here is a methodological choice.
#   2. THE METHOD OF RECORD    the adopted decisions that ARE Method v2.0. Each has a
#                              run behind it. Changing one changes what the model is.
#   3. DIAGNOSTICS             on in production, reported beside the estimate, and none
#                              of them changes a number.
#   4. SENSITIVITY / EXPERIMENT LEVERS   rarely touched. Experiment overrides, features
#                              that are built and deliberately off, rejected alternatives
#                              kept so they can be re-priced.
#   5. GEAR-RESOLVED ONLY      read by the cross-check model; the pooled model ignores it.
#
# A key a given model does not read is silently ignored by that model, which is why
# model-specific toggles can sit in one shared list.
# ---------------------------------------------------------------------------
#
# ---------------------------------------------------------------------------
# THE CANONICAL RUN. As shipped, this file IS the configuration of the authoritative run: the
# single 2024-25 season, both models (the pooled headline and its gear-resolved cross-check),
# Method v2.0, the boat all-gear advisory-day term (section 2.10, A30), the collapsed
# single-section level hierarchies (A31, mu_hier_collapse_single = "both", section 4.5),
# every chain started within init_r = 0.5 (B51, section 1.5), and, on the gear track only,
# the per-population AR periods and the zero-inflated shore catch (D3 and D6, adopted
# together 2026-10-02, A32 and B62; section 5 and section 2).
#
# and, since 2026-10-04, OSP's crab-only count (A33) and the day-level crabbing share (A34), and,
# since 2026-10-16, the holiday prior at 0.5 (A35), the Saturday/Sunday split (A36), the pooled
# boat I/E path (A37, inert on 2024-25) and the comonotone pairing of the shore fits' draws in the
# port total (A38), rendered on the cloud container 2026-10-17 and accepted 2026-10-18 (B67), and,
# since 2026-10-18/19, the per-day effort effect (A39, section 2.1) with its identification floor
# (A40), rendered on the cloud container 2026-10-19 from 3fbecc5 and accepted the same day (B70),
# and, since 2026-11-25/26, a sampled trailer day without an OSP count carrying its own deviation
# (A42, section 2.1), rendered on the cloud container 2026-11-25 from 3985e2e and accepted by Matt
# on 2026-11-26 as a one-time exception to its rule (B89), and, since 2026-12-09, a mean-one day
# deviation around the shared turnover with the day spread 0.15 on both populations (A44, which
# keeps the mean-one half of A43 and takes its shore spread of 0.35 back; section 2.2), rendered
# on the cloud container 2026-12-09 from 16db585 and adopted by a rule written before its
# render (B101):
#
#   05_output/20261209/pooled-CPUE-2024-25-220016
#   port total 85,026  [71,539, 102,154]      4 of 4 components fitted, all BSS
#   05_output/20261209/gear-type-CPUE-model-2024-25-223741:
#                       84,906, -0.14%, the cross-check PASSES
#   (the run it replaced the same day, B99, A43's render: 05_output/20261209/pooled-CPUE-2024-25-090411,
#    84,870 [71,408, 101,969], cross-check 84,624, -0.29%; before it B89:
#    05_output/20261125/pooled-CPUE-2024-25-190951,
#    85,477 [72,037, 102,630], cross-check 85,179, -0.35%; then B70, and the runs before it:)
#
#   05_output/20261019/pooled-CPUE-2024-25
#   port total 86,497  [72,869, 104,595]      4 of 4 components fitted, all BSS
#   05_output/20261019/gear-type-CPUE-model-2024-25:
#                       86,285, -0.25%, the cross-check PASSES
#   (the run it replaced: 05_output/20261017/pooled-CPUE-2024-25, 86,113 [72,407, 103,557], B67;
#    before it 05_output/20261003/pooled-CPUE-2024-25, 87,932 [75,193, 105,271], B65)
#
# B65 was Matt's render of this file as shipped at 4490fbe on a clean tree (committed c2cb6af;
# CHANGE_REGISTER B65), judged by the A33/A34 rule written before it ran. It replaced:
#
#   05_output/20260929/pooled-CPUE-2024-25-220449
#   port total 99,822  [82,090, 124,718]      (cross-check 99,294, -0.53%)
#
# That pooled folder is stage A of 06_diagnostics/run_authoritative_batch_2026-09-29.R: this
# file as shipped at 2523e8e, rendered by run_estimation.R with model = "both" on a clean tree
# (Matt, 2026-09-29 to 30, committed d30161a; CHANGE_REGISTER B61). D3 and D6 touch only the
# gear driver, so the pooled render is unchanged by them. The gear folder is the same batch's
# stage D6: this file's configuration as shipped now, at the same code, the same inputs and
# the same bss_seed, so it IS the render of this file's gear track (only run_tag differs, and
# run_tag names the folder and nothing else). On the same machine a render of this file
# reproduced both to the crab (B38) until A33 and A34 moved it. The gear cross-check it replaced was
# 05_output/20260930/gear-type-CPUE-model-2024-25 (98,382, -1.44%: monthly shore all-gear,
# plain NB2 catch). The pooled run superseded
# 05_output/20260928/pooled-CPUE-2024-25 (99,873 [82,414, 124,438], B50; every component within
# 0.02 posterior SD of this run, before A31 and init_r = 0.5), which had superseded
# 05_output/20260927/pooled-CPUE-canonical-2024-25 (96,118 [79,418, 120,558], before the
# Float 17-21 fill, B45), which had superseded ladder rung R4
# (05_output/20260910/pooled-CPUE-IMP-R4-shore-tau-newf, 94,376), whose fits were the
# 2026-09-27 render's with marine_hazard_mode = "off" (rung M1 of the marine ladder re-rendered
# them bit for bit; CHANGE_REGISTER D28 closed 2026-09-12 the window gap that once separated
# the shipped file from the ladder). The authoritative
# total and its caveats live in ONE place, the box at the top of
# 07_documentation/development_notes/PIPELINE_STATUS.md; do not take an estimate from
# anywhere else in the repository without checking it there.
#
# The two-season 2023-25 span that used to ship here is kept commented out in section 1.2
# below. It is OUT OF SCOPE
# (Matt, 2026-09-28; CHANGE_REGISTER D8 closed): seasons before 2024-25 were exploratory and
# not the current protocol. It was also blocked on data (no 2023-24 vessel tally or charter
# roster).
# ---------------------------------------------------------------------------
#
# ---------------------------------------------------------------------------
# RUNNING A NEW SEASON OR A NEW WINDOW? Start with 07_documentation/NEW_SEASON_GUIDE.md,
# which walks the whole workflow (naive run -> AR ladder -> read the diagnostics -> pin
# resolutions -> production run -> gear-track cross-check). The 2024-25 season was the
# DEVELOPMENT TEST SEASON; the architecture is built to run on any window the user
# selects (full season, part of a season, or a multi-season span via a vector
# season_filter). THE NINE PER-SEASON KEYS MUST BE REVISITED TOGETHER, and they are all
# in section 1.2 below; change run_tag (section 1.1) with them, since a season token in it
# that is not in season_filter stops the run (B46):
#
#   the window       est_date_start, est_date_end
#   the data filter  season_filter (must match the season column of the workbooks;
#                    a stale value now stops the run with a plain message)
#   the calendar     pot_closure_start, pot_closure_end, pot_open_date,
#                    census_start_date, census_end_date, commercial_opener
#                    (plus crabbing_holidays.xlsx rows and, for the spillover
#                    diagnostic only, fishery_opener_dates.xlsx rows)
#
# validate_season_window() warns when any of the structural dates falls outside the
# estimation window, which is the check that a rollback from a multi-season span needs.
# Three more groups to revisit on new data (the first two in section 2, the third in section 5):
#
#   the AR caps      ar_max_resolution (2024-25-derived; RE-DERIVE with the ladder,
#                    ar_escalate + ar_rung_adequacy, before trusting them on new data)
#   season-derived   every key tagged "SEASON-DERIVED": prior centres, floors, the set
#   priors/floors    crabbing fraction. Revisit, do not assume.
#   the gear periods gear_period_bss (section 5): the gear track's operative AR periods;
#                    its shore entries mirror the pooled shore caps (A32), so change them
#                    with ar_max_resolution or the cross-check is no longer like for like.
#
# Multi-season spans (2026-09-10, CHANGE_REGISTER A14): a span containing several pot
# closures is expressed with `pot_closures` (one entry per season) plus `census_windows`
# (a named per-season list); the report then adds season-level totals. See
# 07_documentation/NEW_SEASON_GUIDE.md section 7 for the four settings that must agree.
# ---------------------------------------------------------------------------
#
# ---------------------------------------------------------------------------
# WHERE THIS WORK STANDS (context; updated 2026-12-14). Read this before treating any
# number in this repository as an estimate.
#
# NOTHING HAS BEEN PUBLISHED. WDFW has published no recreational Dungeness crab
# harvest estimate from this pipeline. Until 2026-09-28 the `main` branch held the
# state of the model BEFORE two things happened: a meeting with the WDFW freshwater
# creel team, and confirmation from OSP that they can supply daily boat-count data.
# The `OSP-boat-count-incorporation` branch, the work incorporating both, merged
# into `main` on 2026-09-28 (pull request #5) and again on 2026-11-18 (pull request
# #8: A31 to A41 and B70) and on 2026-12-08 (pull request #10: A42, B78 to B95 and the
# authoritative run of that date, B89) and on 2026-12-13 (pull request #11: A43, A44, B96 to
# B101 and the authoritative run, B101); `main` is the method of record. This branch and
# `main` name the same run.
# There is therefore NO published
# figure that a change here has to stay consistent with, and continuity with an
# earlier internal run is not by itself a reason to prefer one modelling choice
# over another.
#
# WHAT METHOD v2.0 IS, in one paragraph. Boat effort is the OSP daily port count of
# returning vessels, converted to crab effort by a crabbing fraction `f` that is a
# per-stratum (year-month) logit random walk observed by the coastal crab samplers'
# interview contacts, with a combo-trip share `c` on its own walk; the within-day
# turnover is estimated from the OSP/trailer overlap, one level per boat fit shared across its days.
# Shore effort is the dock gear count expanded by a turnover derived from the I/E time
# column. Both components are on gear-deployments. Shore catch is zero-inflated negative
# binomial, everything else NB2. The commercial vessels are an exact census over the
# tally days; the charter vessels are an expansion over their trip roster. Every fit is
# gated, and a fit that fails the gate reports the design-based Point Estimator instead.
# The four changes that distinguish v2.0 from v1.0 in the number are the dynamic `f`,
# the derived shore turnover, the calibration boat turnover and the census split; together
# +31% (the 2026-09-11 ladder).
#
# WHAT THE OSP DATA IS, and why the boat model is built the way it is. OSP will
# provide, per day: (a) the TOTAL number of vessels returning, and (b) the
# fraction of those that were CRABBING ONLY. (a) IS IN HAND and is what the boat
# effort stream now runs on. (b) WAS DELIVERED 2026-10-02 (WPTPrivateCrabOnly, B64) AND IS
# ON SINCE 2026-10-04 (A33, section 2.4b). (b) deliberately EXCLUDES combo
# trips that included crabbing alongside another fishery, so it is a LOWER BOUND
# on the vessels that did any crabbing, not the crabbing fraction itself. That
# is exactly what `osp_crab_lower` / `f_lower` exist for: under the shipped dynamic f the
# crab-only share observes f x (1 - c), c the combo-trip share (its own walk, observed by the
# sampler's typed contacts). Do not wire the crab-only column in as if it were f. Before
# A33, `f` rested on the sampler interview contacts alone.
#
# WHAT THE OSP DATA IS FOR. Two things, in order: improve the ACCURACY of the
# boat harvest estimate, and reduce its UNCERTAINTY. Before the OSP stream the
# boat rested on `tau_boat` ~ 1.2 from two I/E days, with catch proportional to
# it at elasticity 1.0; the dense OSP series identifies the turnover directly.
# The acknowledged limitation is that more BOAT INTERVIEWS are needed next
# season; no amount of boat counting fixes a thin CPUE sample.
#
# THE AR ESCALATION LADDER came out of the FW creel team meeting. The idea is
# that a component should report at the finest AR resolution its own sampler
# behaviour supports, decided per run rather than frozen into config. It is
# implemented as `ar_escalate` plus `ar_escalate_stop` / `ar_escalate_select`
# in section 4.2, and it ships OFF so a production run is reproducible; turn it on
# deliberately.
# ---------------------------------------------------------------------------
#
# This is the ONE file you edit to run the estimation. Set the RUN SELECTION
# block (which model), then set the toggles below, then launch with either:
#
#     source("run_estimation.R")          # in RStudio (Source, not Knit)
#   or
#     Rscript run_estimation.R            # from a terminal, unattended
#     Rscript run_estimation.R --model gear_resolved             # CLI override
#
# How it works: run_estimation.R injects `run_config` (defined below) into the
# render environment of the chosen .Rmd. As of the 2026-07-12 restructure (P5),
# run_config is the BASE parameter set and each model layers its own internal
# tuning on top: each .Rmd does `params <- modifyList(run_config, params)`, where the
# driver's own `params <- list(` block (called `params_model` in the documents) holds ONLY that model's specifics (Stan file, per-fit
# sampler settings, gate thresholds, AR-selector thresholds, model constants).
# The two key sets are INTENDED to be disjoint; a key in both is decided silently by the
# driver (params_model wins), so grep both params_model blocks before adding a key here.
# This file is the SINGLE SOURCE OF TRUTH for every user-selectable toggle,
# including the AR resolution map in section 2.6; the two .Rmd files no longer carry
# their own copies, so there is nothing to keep in sync. The AR map is per-model (the
# two models legitimately differ), so each driver selects its slice
# (run_config$ar_max_resolution$<model>) right after the merge.
#
# Standalone knit: each .Rmd sources THIS file automatically when `run_config`
# is not already present (the `if (!exists("run_config")) source(...)` guard in
# its setup chunk), so knitting a model .Rmd directly in RStudio uses exactly
# the same toggles as an orchestrated run. You never have to edit the .Rmd.
###############################################################################


# ============================ RUN SELECTION ================================ #
#            ^^^^ edit these two lines for a routine run ^^^^

model       <- "pooled"        # "pooled", "gear_resolved" or "both"
                               # "pooled" is the HEADLINE estimator and the one the
                               # authoritative run used. "gear_resolved" is the
                               # cross-check. "both" (2026-09-28) renders the two in turn
                               # and writes 05_output/<date>/cross_check_<stamp>.csv
                               # comparing their Expected_Catch port totals against
                               # run_config$cross_check_tolerance (2%).

# REMOVED 2026-09-13: `run_weather`, and with it the weather-tide covariate module.
# The FWC creel team advised against using weather covariates and weather on its own was
# not helpful; the module's own committed conclusion was already EXCLUSION, and its Stan
# fork had drifted about 40 data variables behind the production model, so it could not
# have been run without a re-base first. `run_estimation.R` is now single-path and stops
# with a message if `--weather` or `--no-weather` is passed. The finding is kept at
# 07_documentation/WEATHER_COVARIATE_ANALYSIS.md and the module's method document at
# 07_documentation/archive/weather-tide-covariate-module-REMOVED.md. CHANGE_REGISTER A29.
#
# The OTHER-fishery opener covariates are a different mechanism and are NOT removed: they
# are built, tested and inert in section 4.3 below.

# =========================================================================== #


# ===================== USER TOGGLES (single source) ======================== #
# Everything a user changes season to season or to steer the model lives here, in the
# five sections mapped at the top of this file.

run_config <- list(

  # ============================================================================
  # 1. THE RUN: what season, from what files, with what sampler
  # ----------------------------------------------------------------------------
  # Everything in this section changes when you change the season or the machine you
  # run on. Nothing in it is a methodological choice. The nine per-season keys in 1.2
  # MUST be revisited together; validate_season_window() stops or warns if they do not
  # agree with each other or with the data.
  # ============================================================================

  # --- 1.1 Run identity and output labelling -------------------------------
  # run_tag names THIS run's output subfolder, so same-day runs of a model do not
  # overwrite each other: 05_output/<date>/<model>-<run_tag>. Blank = the driver appends an
  # HHMMSS timestamp instead. Purely cosmetic: config_delta() ignores it and no fit or
  # estimate depends on it. run_rg_sweep.R and the dated batch runners set it per run, so a
  # batch's folders never collide with a production one.
  # 2026-09-28 (B46, bss_output_dir.R): a tag naming a season (yyyy-yy) that season_filter
  # does not hold STOPS the run, so change it with the window; a second same-day render under
  # one tag gets "-HHMMSS" appended instead of mixing its files into the first run's folder.
  run_tag           = "2024-25",
  # the "both" cross-check criterion: the gear-resolved Expected_Catch port total within this
  # fraction of the pooled one (run_estimation.R section 7; the 2% agreed 2026-08-26)
  cross_check_tolerance = 0.02,
  # (project_name and fishery_name were removed 2026-09-28, B46: no code read them, and the
  # fishery name hard-coded "2024-25". The reports name the modelled seasons from season_filter.)

  # --- 1.2 The season window and the structural dates (the nine per-season keys) ---
  # SHIPPED: THE SINGLE 2024-25 SEASON. This is the window of the authoritative run,
  # 05_output/20261209/pooled-CPUE-2024-25-220016, 85,026 [71,539, 102,154] (B101), and of
  # 05_output/20261209/pooled-CPUE-2024-25-090411, 84,870 [71,408, 101,969] (B99), and of
  # 05_output/20261125/pooled-CPUE-2024-25-190951, 85,477 [72,037, 102,630] (B89), and of
  # 05_output/20261019/pooled-CPUE-2024-25, 86,497 [72,869, 104,595] (and of the runs before it:
  # 05_output/20261017/pooled-CPUE-2024-25, 86,113 [72,407, 103,557]; 05_output/20261003/pooled-CPUE-2024-25, 87,932 [75,193, 105,271]; 05_output/20260929/pooled-CPUE-2024-25-220449, 99,822; 05_output/20260928/pooled-CPUE-2024-25,
  # 99,873; the 2026-09-27 render, 96,118; and R4, 94,376).
  #
  # Restored 2026-09-12, closing CHANGE_REGISTER D28. Between 2026-09-10 and 2026-09-12
  # this file shipped the staged 2023-25 two-season span while the ladder pinned 2024-25 on
  # every rung, so a clone running run_estimation.R did NOT reproduce the authoritative run,
  # and what it did produce was short by the 2023-24 commercial/charter catch: no vessel
  # tally or charter roster was ever kept for that season, so its census component is 0 and
  # estimate_comm_charter() only WARNS (D8). The span is not lost; it is written out with
  # its data prerequisites in 07_documentation/NEW_SEASON_GUIDE.md section 7.
  #
  # ALL NINE KEYS BELOW BELONG TO ONE SEASON. Change one, change them all, and let
  # validate_season_window() check you: it stops on a season_filter that does not match the
  # workbooks, and WARNS when a structural date falls outside the estimation window. The
  # 2026-09-11 ladder pin missed pot_open_date and commercial_opener in exactly that way.
  est_date_start    = "2024-09-16",   # first day of the estimation window
  est_date_end      = "2025-09-15",   # last day
  # A vector runs a multi-season span (e.g. c("2024-25", "2025-26")) with a matching est
  # window; every listed season needs rows in the workbooks and a holiday calendar. A stale
  # value stops the run loudly (validate_season_window.R).
  season_filter     = "2024-25",
  # MULTI-SEASON CLOSURE CALENDAR (2026-09-10, A14). NULL on a single season, which takes
  # the byte-identical scalar path below. Non-NULL outranks the scalar pair: one entry per
  # pot closure in the span, each with its season label; build_subseasons() then emits
  # ring_net_only_<season> / all_gear_<season> per closure, plus all_gear_pre_<season1> for
  # any window before the first closure, and the report rolls fits up to season totals
  # (season_totals.csv plus an HTML table).
  pot_closures      = NULL,
  # Pot-closure window: the period when pots are NOT legal (only non-pot gear: ring nets,
  # snares, traps). Given explicitly rather than assumed to start at the season start, so a
  # season whose start does not coincide with the closure start is supported. If the closure
  # starts after est_date_start or ends before est_date_end the driver adds the corresponding
  # all-gear period(s) automatically (03_R_functions/build_subseasons.R).
  # Keep pot_open_date = pot_closure_end + 1.
  pot_closure_start = "2024-09-16",   # = the season start
  pot_closure_end   = "2024-11-30",   # = the day before pots become legal
  # pot_open_date has exactly THREE consumers, all per-season and none of them a model term:
  # the "Pots open" vertical line on the season plots (pot_closure_markers), the gear
  # driver's monthly-panel vline, and build_subseasons()'s fallback for a NULL
  # pot_closure_end. A stale value is therefore COSMETIC, not silently wrong -- but it is
  # the key a rollback forgets, which is why validate_season_window() warns on it.
  #   2026-09-12 CORRECTION (CHANGE_REGISTER A14): the note that stood here said this date
  #   fed the L_effective I/E regression split, and called that a known multi-season
  #   approximation. IT DID NOT. estimate_L_effective() took pot_open_date as a formal
  #   argument and never referenced it in the body; its only predictors are yday (quadratic)
  #   and day type. The dead argument is gone. THE REAL multi-season approximation is that
  #   the regression POOLS every season's I/E days into one yday -> L curve, which is
  #   documented at the function; check the residuals by season in L_effective_ie_detail.csv
  #   before trusting a span whose seasons have different day-length behaviour.
  pot_open_date     = "2024-12-01",   # pots legal from this date
  # PER-SEASON CENSUS WINDOWS (2026-09-10). NULL on a single season. Non-NULL outranks the
  # scalar pair below: a named list season -> c(start, end), one commercial/charter window
  # per season, expanded recursively and summed with by_season kept.
  census_windows    = NULL,
  # THE COMMERCIAL/CHARTER CENSUS WINDOW: pots legal (Dec 1) through the last day before the
  # coastal commercial fishery opened and those vessels stopped fishing as recreational.
  #   2023-24  opened Feb 1, 2024 coastwide (WDFW bulletin, "Washington's coastal Dungeness
  #            crab commercial season opens Feb. 1"); no tally exists for this window.
  #   2024-25  the tally ran Dec 3 to Feb 8, 2025; the coastal opener was Feb 11 (shipped).
  #   2025-26  Grays Harbor opened Jan 4, 2026 (WDFW news release 2025-12-29); the tally ran
  #            Dec 1 to Jan 3 with the gear-set days noted on the sheet.
  census_start_date = "2024-12-01",
  census_end_date   = "2025-02-08",
  # The coastal commercial opener: reported, and the reason the census window ends where it
  # does. CORRECTED 2026-09-12: this file shipped "2025-01-01", which is not the 2024-25
  # opener. The ladder's window pin already carried the right date, so the authoritative run
  # is unaffected; the stale value would have mislabelled a run made straight from config.
  commercial_opener = "2025-02-11",
  #
  # -- OTHER WINDOWS, READY TO PASTE OVER THE NINE KEYS ABOVE ---------------------
  # Swap the whole block; never one key. NEW_SEASON_GUIDE.md section 7.1 carries the canonical
  # block, the 2025-26 block and a 2024-26 span example, with the data prerequisites and the
  # failure modes spelled out. run_tag is NOT one of the keys to paste: it is set once, in
  # section 1.1 above, so EDIT that line. A second run_tag in this list would be ignored in
  # favour of the first, and since 2026-11-27 (B90) the file stops on any key set twice.
  #
  # -- single season 2025-26 (data through 2026-09-08; the season ends 2026-09-15) ----
  #   est_date_start    = "2025-09-16",   est_date_end      = "2026-09-15",
  #   season_filter     = "2025-26",
  #   pot_closures      = NULL,
  #   pot_closure_start = "2025-09-16",   pot_closure_end   = "2025-11-30",
  #   pot_open_date     = "2025-12-01",
  #   census_windows    = NULL,
  #   census_start_date = "2025-12-01",   census_end_date   = "2026-01-03",
  #   commercial_opener = "2026-01-04",
  #   and in section 1.1:  run_tag = "season-2025-26"
  #   KNOWN FIRST (corrected 2026-09-28): the 2025-26 OSP record is PARTIAL and the rest is awaited
  #   from OSP. WBL_boat_counts.xlsx holds 23 OSP days (17 Sep to 18 Oct 2025, 14 of them paired
  #   with Westport trailer counts) and ingress_egress.xlsx one WBL boat day (2025-12-19), so the
  #   turnover calibration would fire on autumn-only overlap and apply it to the winter. Wait for
  #   the full record before quoting a 2025-26 boat total. Corrected 2026-10-02 in the guide and
  #   here 2026-11-27: all 23 OSP days are in the pot closure, so the boat ALL-GEAR fit has no OSP
  #   day and runs one tau_bar at its prior that no day observes (A41). The tally has 23 days and
  #   the charter roster 11 Westport trips.
  #
  # -- two-season span 2023-25: OUT OF SCOPE (Matt, 2026-09-28). Kept only as the record of what
  #    shipped here until 2026-09-12 (CHANGE_REGISTER D28). Seasons before 2024-25 were exploratory:
  #    their sampling coverage and protocol (one peak count a day in 2023-24) do not support this
  #    model, so do NOT run this block. A multi-season span is supported mechanically from 2024-25
  #    on (pot_closures + census_windows; NEW_SEASON_GUIDE.md section 7). --------------------
  #   est_date_start    = "2023-09-16",   est_date_end      = "2025-09-15",
  #   season_filter     = c("2023-24", "2024-25"),
  #   pot_closures      = list(
  #     list(season = "2023-24", start = "2023-09-16", end = "2023-11-30"),
  #     list(season = "2024-25", start = "2024-09-16", end = "2024-11-30")
  #   ),
  #   pot_closure_start = "2024-09-16",   pot_closure_end   = "2024-11-30",
  #   pot_open_date     = "2024-12-01",
  #   census_windows    = list(
  #     "2023-24" = c("2023-12-01", "2024-01-31"),
  #     "2024-25" = c("2024-12-01", "2025-02-08")
  #   ),
  #   census_start_date = "2024-12-01",   census_end_date   = "2025-02-08",
  #   commercial_opener = "2025-02-11",
  #   and in section 1.1:  run_tag = "two-season-2023-25"
  #   WHY IT IS BLOCKED: no vessel tally and no charter roster were ever kept for 2023-24,
  #   so that season's commercial/charter component is 0 and estimate_comm_charter() only
  #   WARNS (D8). A two-season port total is short by the whole 2023-24 commercial/charter
  #   catch, and the warning arrives four hours into a knit. If you run the span, read the
  #   census section of the report before quoting a total. The 2023-24 census window ends
  #   Jan 31, 2024 because the coastal commercial fishery opened Feb 1, 2024 (WDFW
  #   bulletin). What IS there after the 2026-09-10 rebuild: effort counts (4,116 on 360
  #   days), the 2023-24 gear count (D15), and the holiday calendar. Two caveats on the
  #   season itself: WBL_boat_counts.xlsx starts March 2024, so most of its boat runs
  #   trailer-only; and the Grays Harbor 2023-24 shifts were shorter (median 4.1 h against
  #   6.0 h), so the contact-based crabbing fraction covers less of the day.
  # -------------------------------------------------------------------------------

  # --- 1.3 Input workbooks and sheets --------------------------------------
  # Every pipeline input is an .xlsx workbook (converted from CSV on 2026-07-16) with
  # one "data" sheet; dates are ISO yyyy-mm-dd text. Filenames are parameters so a
  # workbook can be swapped without touching the readers. The I/E, holiday, and
  # fishery-opener workbooks keep their own filename keys in the sections below.
  effort_file       = "effort_combined.xlsx",
  interview_file    = "interview_combined.xlsx",
  tally_file        = "wes_commercial_tally.xlsx",
  input_sheet       = "data",         # sheet name shared by the flat input workbooks
  charter_trips_file  = "charter_trips.xlsx",
  charter_trips_sheet = "data",
  # EFFECTIVE DAY LENGTH, and what production actually uses (improvement 2).
  # The I/E surveys give two derived quantities per survey day, from the same 15-minute
  # presence series:
  #   L_effective = crabber-hours / peak crabbers present   (~5.3 h mean; "hours of
  #                 crabbing one snapshot crabber is worth")
  #   turnover    = crabber arrivals / peak crabbers present (~1.72 over 30 WDF20 days)
  # Their ratio is the implied trip length, 5.26 / 1.72 = 3.07 h, against an interview
  # mean trip length of 3.23 h -- two independent sources 5% apart, which is the free
  # consistency check on the method.
  # PRODUCTION USES THE TURNOVER, NOT THE DAY LENGTH. Since shore moved to
  # gear-deployments (v7.7) the expansion is E = lambda_E * R_G * tau_shore, so L in the
  # Stan model is tau_shore (2.48 derived on 2024-25, dimensionless), NOT L_effective in hours.
  # L_effective, the day_length column and the civil-twilight comparison are computed only under a
  # time-denominated shore_effort_unit or day_length_diagnostics = TRUE (since 2026-09-29, B55),
  # and are not on the estimation path unless shore_effort_unit is set back to a time unit. The regression fallback ladder below
  # (regression -> grand mean -> civil twilight) governs L_effective only.
  # BOATS: L is tau_boat (deployment turnover), NOT 24 h. The old flat L = 24 gear-hours
  # was removed in POOL-3 / v7.6 when the boat moved to gear-deployments.
  ie_data_file      = "ingress_egress.xlsx",
  ie_sheet          = "data",
  # High-effort non-weekend days treated as weekend for day-typing. These used to be
  # a hardcoded as.Date(c(...)) vector here and were duplicated in the weather module;
  # they now live in ONE editable workbook, 04_input_files/crabbing_holidays.xlsx
  # (columns: season, date, holiday_name), so the season-to-season update is a
  # spreadsheet edit and multiple seasons coexist in one file. All three drivers read
  # it via 03_R_functions/read_crabbing_holidays.R, which filters to season_filter and
  # STOPS if the file, the required columns, or the requested season are missing (so a
  # mistyped season can never silently blank out holiday day-typing). Override the
  # name/sheet with these keys.
  crabbing_holidays_file  = "crabbing_holidays.xlsx",
  crabbing_holidays_sheet = "data",
  # SAMPLER SHIFTS (2026-09-09): 04_input_files/sampler_shifts.xlsx (built from the survey
  # export by build_sampler_shifts.R): check-in / check-out per survey. Read for the
  # shift-coverage diagnostic (shift_coverage_*.csv, contact_hour_by_trip_type.csv): what
  # share of a day's boat returns the shift covers and whether the trip-type mix drifts
  # with the hour inside it. crab_fraction_shift_weighting is the hook for a return-time
  # weighting of the classification once an all-day return profile exists (OSP); "none"
  # is the only implemented value (see sampler_shifts.R for why).
  sampler_shifts_file  = "sampler_shifts.xlsx",
  sampler_shifts_sheet = "data",

  # --- 1.4 Sites, areas and the location filters ---------------------------
  # Surfaced here (mirroring the ingress/egress ie_shore_location / ie_boat_location
  # below) so a different port or site set can be run without editing fetch_crab_data*.
  # A key left unset falls back to the historical Grays Harbor / Westport value.
  gh_creel_location  = "Grays Harbor",                         # interview creel_location filter
  gh_effort_areas    = c("Westport Docks Float 20","Westport Docks Float 17-21",
                         "Westport Boat Launch","Westport Marina","Westport Jetty",
                         "Ocean Shores Boat Launch","Damon Point"),   # effort creel_area whitelist
  shore_dock_float20 = "Westport Docks Float 20",              # paired shore gear-count floats
  shore_dock_float17 = "Westport Docks Float 17-21",
  # A Float 20 count with no Float 17-21 count beside it is UNSAMPLED at Float 17-21 (a second
  # sampler counts it when on shift and free), not empty. "ratio" (METHOD OF RECORD since
  # 2026-09-28, B45) fills it with round(R x that Float 20 count), R the month's ratio of
  # time-paired Float 17-21 to Float 20 counts (the all-pairs ratio when the month has fewer
  # than shore_f17_ratio_min_pairs pairs); "zero" is the pre-B45 behaviour, for pricing it.
  shore_f17_fill = "ratio",
  shore_f17_ratio_min_pairs = 5,
  boat_launch_areas  = c("Westport Boat Launch","Ocean Shores Boat Launch"),  # boat-trailer count sites
  charter_roster_port = "Westport",
  ie_shore_location = "WDF20",       # location_name kept as the SHORE I/E series
  ie_boat_location  = "WBL",         # location_name kept as the BOAT I/E series
  ie_filter_by_season = FALSE,       # FALSE pools all seasons of I/E rows (the shore turnover derivation, D24, and the
                                     #   time-unit L_effective regression); TRUE keeps season_filter only.

  # --- 1.5 Sampler (MCMC). Not methodological: these move the draws, not the posterior. ---
  bss_chains        = 4,
  bss_cores         = 4,
  bss_seed          = 20260619,       # fixed seed for reproducible fits
  # Initial-value radius for every fit on both tracks (2026-09-29, B51; D33). rstan draws each
  # chain's starting point uniformly on (-init_r, init_r) on the unconstrained scale, default 2.
  # At 2 a chain of the shore all-gear fit can start in the mouth of the sigma_mu_E funnel and
  # stay there (T2.5): one render of the B44-B49 code failed its gate that way, while a refit
  # of the same data and seed at 0.5 gave four clean chains (1.6% divergences, R-hat 1.000).
  # It changes where chains START, not the posterior they sample; a well-mixed fit is the same
  # fit in distribution, but not the same draws, so a render at 0.5 does not reproduce a render
  # at 2 to the crab. The authoritative run of 2026-09-28 (05_output/20260928/) used 2.
  bss_init_r        = 0.5,
  bss_max_count_seq = 3,              # cap on count sequences per day

  # ============================================================================
  # 2. THE METHOD OF RECORD (Method v2.0)
  # ----------------------------------------------------------------------------
  # These keys ARE the method. Every one of them is an adopted decision with a run
  # behind it, recorded in 07_documentation/development_notes/CHANGE_REGISTER.md and
  # described in 07_documentation/BSS-GH-pooled-CPUE-model-documentation.md. Changing
  # one does not tune the model, it changes what the model IS, and the reported total
  # moves. If you change one, say so in the register and re-run the ladder rung that
  # isolates it.
  # ============================================================================

  # --- 2.1 Scope and strata ------------------------------------------------
  # (estimate_red_rock, the Red Rock catch group, was removed 2026-09-28, B44: Dungeness only.)
  # WEEKEND DEFINITION (changed 2026-08-25, improvement 3). Friday was previously
  # typed as a weekend day; the 2024-25 data say it is a weekday. Within month, paired
  # across the 12 months carrying both day types:
  #   shore gear count  log(Fri/Sat) = -0.844 (Fri = 0.43x Sat), t = -8.88, p = 2.4e-6
  #                     log(Fri/Mon-Thu) = +0.190 (1.21x),        t =  1.81, p = 0.10
  #   boat trailers     log(Fri/Sat) = -0.507 (0.60x),            t = -3.81, p = 0.003
  #                     log(Fri/Mon-Thu) = -0.005 (0.99x),        t = -0.05, p = 0.96
  # So Friday is statistically indistinguishable from a weekday and 1.7-2.3x below
  # Saturday. Pooling it into "weekend" dragged the fitted weekend multiplier from
  # 2.34x to 1.74x (shore) and 1.81x to 1.42x (boat), and regressing log effort on
  # month + day-type shows moving Friday to the weekday stratum cuts the residual
  # variance the AR(1) must absorb by 15% (shore) / 5% (boat).
  days_wkend        = c("Saturday", "Sunday"),
  # THE SATURDAY/SUNDAY SPLIT (2026-10-16, A36; Matt). Sunday is sampled on 10 of 196 boat
  # days and 4 of 145 shore days in the 2024-25 all-gear window (the pot closure adds none
  # for the shore), so the pooled weekend effect B1 is Saturday's effect applied to every
  # Sunday with Saturday's precision. TRUE adds a Sunday increment to the BSS weekend EFFORT
  # effect on both tracks, B1_sun ~ normal(0, sunday_prior_sd), so a Sunday is
  # exp(B1 + B1_sun) against a Saturday's exp(B1) (and a holiday exp(B2) more on top of
  # whichever day it fell on; the indicator is the calendar Sunday, prep_days_crab's
  # day_type_num_sunday, so days_wkend does not move it). What informs it: the Sundays that
  # WERE counted. For the boat all-gear fit that is OSP's totals on 27 Sundays and 28
  # Saturdays (means 77.6 and 88.8 boats, so about -13% on Sunday) and the 10 trailer-count
  # Sundays (8.5 against Saturday's 9.2); for the shore, 4 gear-count Sundays (39.9 against
  # 57.0). Where Sundays were not counted the prior holds the increment near zero, which is
  # the pooled model's assumption carried honestly rather than asserted. The CPUE process
  # keeps its pooled weekend effect (B1_C on w): there is no finding about Sunday CPUE and
  # the Sunday interviews are few. The PE's (week x day-type) strata are unchanged (a Sunday
  # stratum would be empty in 46 of 52 weeks). FALSE is bit-identical to the model without the
  # split (B1_sun is zero-size). Stan data, no recompile. Its field-plan partner, sampling
  # more Sundays, stays in PIPELINE_STATUS Section 6.
  # THE RULE (A35/A36, written before the render; the full text is CHANGE_REGISTER A36): the
  # render of this file as shipped (--model both) is adopted if every fit on both tracks passes
  # the gate, no chain is stuck, the cross-check is within cross_check_tolerance, and B1_sun is
  # sampled cleanly on all eight fits (R-hat < 1.01, n_eff > 400); each fit's B1_sun and B2, the
  # components' movement and exp(B1_sun) beside OSP's raw 0.87 are reported, not judged.
  sunday_split      = TRUE,
  sunday_prior_sd   = 0.5,            # normal(0, sd) on the Sunday increment, log scale
  # THE HOLIDAY PRIOR (2026-10-16, A35; Matt). The holiday increments B2 (effort) and B2_C
  # (CPUE, pooled track) had a hard-coded normal(0, 1) prior. A holiday is one of 13 days
  # in 2024-25 and 2 of them fall in the pot closure, where B2 sat on its prior
  # (0.0 [-2.0, 2.0] on both pot-closure fits, B65); on the boat all-gear fit it read
  # 0.35 [-0.13, 0.87]. normal(0, 0.5) says a holiday is within about a factor of 2.7 of
  # the weekend it sits on at 95%, which the sampled holidays do not contradict, and it
  # stops a thin fit's holidays from wandering. Set 1 to restore the former prior exactly.
  holiday_prior_sd  = 0.5,
  # THE PER-DAY EFFORT EFFECT (2026-10-18, A39; Matt: "adopt the D45 lever on both tracks").
  # Float 20 takes three counts on most two-sampler days and they are near-replicates
  # (intraclass correlation 0.83 on 2024-25); the trailer count is a snapshot of a day OSP
  # counts in full. The effort likelihood treated each count as an independent draw about
  # the day's level, which over-determined the day and let r_E be set by the within-day
  # spread (D45). TRUE multiplies each count's expectation by exp(uE[day] - sigma_uE^2/2),
  # mean ONE across days (so lambda_E keeps its meaning and an unsampled day's expected
  # effort is the level), one uE per sampled day, uE ~ normal(0, sigma_uE),
  # sigma_uE ~ half-normal(effort_day_effect_sd); on a shore day with gear counts the totals
  # carry the fitted deviation; the boat keeps the level on an OSP day (OSP pins it) and, since A42,
  # carries the deviation on a sampled trailer day without an OSP count (boat_day_effect_reporting,
  # below). Both Stan programs;
  # the flag is Stan data. Priced on the container 2026-10-18 as the B68 lever (campaign
  # 1z.14): shore all-gear half-width +7.5% with the point +1.1%, boat +4.0% and +0.2%, the
  # port SD +2.5%; sigma_uE 0.42 (shore) and 0.84 (boat). FALSE restores every render before
  # it bit for bit (checked draw for draw on both tracks).
  # THE RULE (A39, written before the render; the full text is CHANGE_REGISTER A39): the
  # render of this file as shipped (--model both) is adopted if every fit on both tracks
  # passes the gate, no chain is stuck, the cross-check is within cross_check_tolerance, and
  # sigma_uE is sampled cleanly on all eight fits (R-hat < 1.01, n_eff > 400); each fit's
  # sigma_uE, the components' movement against B67 and the interval widening are reported,
  # not judged. If a clause fails, the key goes back to FALSE and the failure is recorded.
  # THE OUTCOME (B69, 2026-10-18): the render met clauses (1) to (3) (8 of 8 gates, no stuck
  # chain, cross-check -0.06%) and FAILED (4) on the pooled shore pot-closure fit, where every
  # sampled day has one count and sigma_uE trades off with sigma_r_E (n_eff 301; the gear
  # track's same fit 413; the other six fits 906 to 3,661). The key went back to FALSE per the
  # rule, and Matt chose the identification floor (CHANGE_REGISTER B69, option a).
  # THE IDENTIFICATION FLOOR (2026-10-19, A40; Matt: "proceed with option a"). The term is
  # identified only where a day carries repeat counts, so each fit switches it on only when at
  # least effort_day_effect_min_repeat_days of its sampled days carry two or more counts; below
  # the floor the fit is the model without the term, bit for bit, and the run warnings say so.
  # On 2024-25 the floor is insensitive from 2 to 44: the shore all-gear fit has 83 such days,
  # the boat all-gear 45, the boat pot closure 1, the shore pot closure 0, so the term is on for
  # the two all-gear fits of each track and off for the pot-closure fits.
  # THE RULE (A40, written before the render; the full text is CHANGE_REGISTER A40): the render
  # of this file as shipped (--model both) is adopted if (1) every fit on both tracks passes the
  # gate, (2) no chain is stuck, (3) the cross-check is within cross_check_tolerance, (4) sigma_uE
  # is sampled cleanly on every fit where the term is ON (R-hat < 1.01, n_eff > 400), and (5)
  # every fit where the term is OFF reproduces B67's fit draw for draw. Reported, not judged: each
  # fit's sigma_uE and repeat-count days, the components' movement against B67, the interval.
  effort_day_effect    = TRUE,
  effort_day_effect_sd = 0.5,          # half-normal scale of sigma_uE (log scale)
  effort_day_effect_min_repeat_days = 5,   # A40: the identification floor (sampled days with 2+ counts)
  # D55 (2026-11-25, B86): WHAT A SAMPLED TRAILER DAY WITH NO OSP COUNT REPORTS. A39 keeps the
  # LEVEL on every boat day, on the premise that the trailer counts' shared deviation is a
  # snapshot nuisance and OSP's every-boat total pins the day. On an OSP day that holds: the
  # day's L[d] is set by OSP's count. On a trailer day without one (every December to February
  # day, 92 of 143 sampled trailer days on 2024-25, every boat day of 2025-26 so far) it was
  # tested (06_diagnostics/desk_boat_day_deviation_osp_2026-11-25.R, rule first): on the 51 days
  # of 2024-25 with both counts, the trailer deviation predicts OSP's boat total against the
  # level with slope 0.93 [0.73, 1.12] (R^2 0.65; carrying it beats the level when the slope
  # exceeds 0.5), so it is real boat effort, not snapshot. "carry_without_osp" carries each such
  # day's fitted deviation into its reported effort and catch, as a shore day does (an OSP day
  # keeps the level times its own L[d], or OSP's day would be counted twice). The carried day's
  # crabbing share is taken at its carried volume, as A34's share is a function of the day's real
  # volume. Priced exactly from B70's fit (generated quantities only, no refit): boat
  # all-gear 35,462 to 34,361 (-3.1%), port about -1.3%. "level" shipped until A42 (bit-identical to
  # every render before it); the choice was Matt's (CHANGE_REGISTER D55; the related D56 is separate).
  # Stan data, no recompile.
  # ADOPTED 2026-11-25 (A42; Matt: "D55: adopt carry_without_osp").
  # THE RULE (A42, written and committed with the switch before the render): the render of run_config.R as shipped, --model both, on a clean tree, is adopted as the authoritative run if (1) every fit on both tracks passes the convergence gate and no chain is stuck; (2) the six fits the switch cannot reach (the four shore fits, which have no trailer counts, and the two boat pot-closure fits, where A40's floor keeps the per-day effect off) reproduce B70's saved draws byte for byte; (3) on the two boat all-gear fits every row of structural_params_*.csv equals B70's (the switch acts only in the generated quantities, so the sampler's draws are B70's), except the boat-weighted share rows, which it is built to change; (4) the pooled boat all-gear expected catch equals B86's exact replay, 34,361.4, within 0.5 crab; (5) the cross-check is within cross_check_tolerance.
  # Reported, not judged: the port total and its interval, the gear track's boat all-gear figure, the boat catch by month, the PE against the BSS.
  # If a clause fails, the key goes back to "level", the failure is recorded, and B70 stays the authoritative run.
  # RENDERED 2026-11-25 (B89): clauses (1), (2) and (5) met, (3) and (4) NOT MET. The rule assumed the
  # switch could not move the sampler's draws; it does, because Stan draws the generated quantities'
  # random numbers from the sampler's stream, so the render is another realisation of the same posterior
  # (60 structural parameters within Monte Carlo error of B70's, the largest 0.04 posterior SD) and the
  # switch is exact on its own draws (-3.22%). ACCEPTED BY MATT 2026-11-26 AS THE AUTHORITATIVE RUN, AS A
  # ONE-TIME EXCEPTION ("yes, accept the render, but only this one time, the rule should stand for future
  # runs"): a render that fails a clause of its rule written beforehand is not adopted, and a rule is not
  # rewritten after its read. CHANGE_REGISTER A42 and B89.
  boat_day_effect_reporting = "carry_without_osp",   # A42, the authoritative run B89 | "level" reproduces B70
  sections          = c(1),
  period_pe         = "week",         # PE temporal stratum

  # --- 2.2 The effort unit and the two turnovers ---------------------------
  # Shore and boat CPUE denominators. As of pooled v7.7 / gear-resolved v5.5 both
  # components run on gear-DEPLOYMENTS: the pipeline's own linearity diagnostic
  # flags every time-denominated unit as invalid for pots (shore beta_h 0.57 for
  # crabber-hours, 0.73 for gear-hours, 1.05 for deployments; deployments is the
  # only harvest-unbiased unit). Routed through 03_R_functions/bss_effort_spec.R
  # so the BSS and PE always share a unit. Set shore_effort_unit = "crabber-hours"
  # to revert shore only.
  shore_effort_unit      = "gear-deployments",  # "crabber-hours" | "gear-hours" | "gear-deployments"
  gear_per_group_default = 4.0,       # PE fallback gear-per-boat-group when no interview records it
  # WHAT WAS WRONG. The shore I/E likelihood is  IE_obs ~ lognormal(log(lambda_E * L),
  # sigma_IE).  When shore ran on crabber-hours that was right: lambda_E is crabbers
  # present and L was L_effective in HOURS, so lambda_E * L is crabber-hours, which is
  # what ie_crabber_hours holds.  The v7.7 move to gear-deployments replaced L with
  # tau_shore (a dimensionless turnover, ~1.7) but left the OBSERVATION as crabber-hours,
  # so the model has since been comparing crabber-HOURS against a predicted
  # lambda_E * tau = crabber-TRIPS.  On a typical WDF20 survey day that is ~331 observed
  # against ~80 predicted, a ~4x scale mismatch that the gear-count stream then has to
  # fight; it is the most likely mechanism behind the unexplained shore all-gear
  # sigma_IE ~ 1.07 (backlog GR-9).  The BOAT stream was already fixed this way in F2
  # (observation = boat trips, predicted = groups x tau); this puts shore on the same
  # footing.
  #
  # "auto" (default, CORRECTED): the observation follows shore_effort_unit --
  #     gear-deployments -> IE_obs = crabber ARRIVALS (ie_trips), predicted lambda_E * tau_shore
  #     crabber-hours / gear-hours -> IE_obs = ie_crabber_hours,  predicted lambda_E * L_eff
  # "crabber_hours": force the historical (mismatched under deployments) behavior, for
  #     reproducing pre-2026-08-25 runs exactly.
  # THIS MOVES THE SHORE NUMBER. It is the headline inference change in this patch and
  # must be confirmed by a run against Run 6 / the OSP validation baseline.
  ie_shore_obs_unit      = "auto",    # "auto" | "crabber_hours"
  # 1.7 is arrivals / PEAK presence over the WDF20 I/E days (SEASON-DERIVED, 2024-25).
  # The Stan effort likelihood calibrates lambda_E to the gear counts AT THE HOURS THEY
  # WERE TAKEN, and 81% of 2024-25 counts fall between 10:00 and 13:59, where presence
  # averages 0.69 of the daily peak (40 I/E days with the `time` column added
  # 2026-09-08). The multiplier those counts need is arrivals / presence-at-count-time,
  # about 2.5, and the shore component is proportional to it.
  # "derived" resolves the centre from THIS run's I/E time column and count hours
  # (03_R_functions/bss_day_length.R, estimate_shore_turnover; written to
  # shore_turnover_*.csv EVERY run whatever this key says), sets the log-SD to the
  # bootstrap log-SE (floored at tau_shore_prior_sigma_floor), and waives the shore
  # shared-turnover floor so ONE shared shore level carries the level uncertainty.
  # ADOPTED 2026-09-09 (Matt): the count hours were not in the I/E workbook when 1.7 was
  # derived, so the old turnover was the wrong quantity, not a competing estimate; both
  # keys ship "derived". Rung R4 of 06_diagnostics/run_improvements_2026-09-08.R still
  # isolates the change (R3 pins 1.7) so its size on the shore is on the record. To hold
  # the old value: set tau_shore_prior_mu = 1.7 and tau_shore_prior_sigma = 0.3, and since A41
  # also shared_tau_refusal = "per_day" (with a numeric prior the shore floor is not waived, so
  # the shore fits fall below it; read from the code, not confirmed by a run).
  tau_shore_prior_mu     = "derived", # shore deployment turnover from the I/E time column (2.48 on 2024-25)
  tau_shore_prior_sigma  = "derived", # bootstrap log-SE of the level, floored below
  tau_shore_prior_sigma_floor = 0.10, # never claim better than 10% level precision from the prior
  # SEASON-DERIVED fallback (D36, 2026-09-29): used by "derived" when the I/E time column is
  # absent or has fewer than tau_shore_derive_min_days days. The 2024-25 derivation (40 I/E
  # days), not the retired 1.7 (arrivals over PEAK presence, the wrong quantity). A fallback
  # is recorded in the report's warnings section and run_warnings.csv, and its log-SD is 0.3.
  tau_shore_prior_mu_fallback = 2.477,
  tau_shore_derive_min_days   = 10,   # minimum I/E days behind a derived centre
  # WHICH I/E DAYS THE DERIVED CENTRE USES (surfaced 2026-09-11 by the first full ladder
  # run; CHANGE_REGISTER D24). FALSE (shipped) pools EVERY I/E interval day in the
  # workbook. On the 2024-25 run that is 40 days spanning 2023-08 to 2026-08, of which 6
  # are inside the season and 4 inside the all-gear sub-season the resulting 2.477 scales
  # by 1.36 -- so the shipped value is a multi-season quantity, and it is the SAME number
  # whichever season you run. That was not documented and NEW_SEASON_GUIDE described it as
  # derived from the window; the boat side ("calibration") really is window-filtered, this
  # one never was.
  #
  # It stays pooled by default because 6 days is a thin basis for the second-largest mover
  # in the series, and because the derivation needs a diel profile (presence by hour) that
  # a handful of days estimates badly. TRUE restricts it to the estimation window so the
  # alternative can be priced. Every run now reports n_days_in_window, n_days_total and
  # tau_in_window in shore_turnover_summary.csv either way.
  #
  # THE IN-WINDOW CHECK THAT EXISTS TODAY is sigma_IE in the fitted output: the shore
  # likelihood is arrivals ~ lognormal(log(lambda_E * tau_shore), sigma_IE), so if the
  # pooled turnover over-expands this window's counts, sigma_IE grows. On the 2024-25 run
  # it went 0.373 -> 0.577 (+55%) when the derived centre was adopted, on FOUR in-window
  # days -- a direction, not a measurement. A paired gear count on every I/E day is the
  # field fix; see PIPELINE_STATUS section 1v.
  tau_shore_derive_window_only = FALSE,  # FALSE (shipped) = pool all I/E days | TRUE = window only
  # "calibration" resolves the prior centre from THIS window's OSP/trailer overlap
  # (03_R_functions/bss_turnover_prior.R): the implied turnover of the
  # tau_boat_calibration_metric row of osp_trailer_overlap_calibration.csv, i.e. the
  # OSP daily boat total divided by the trailer snapshot on the paired days. The
  # mean-per-visit metric is the consistent choice because the Stan likelihood treats
  # every trailer count as an observation of lambda_E / R_G_boat (so the model's trailer
  # level is the per-visit mean) and the PE expands mean_count per day the same way.
  # The resolved number REPLACES this key at run time, so the PE (review item 5), the
  # shared-turnover prior and the sensitivity projection all read one value.
  # WHY. The previous centre, 1.2 from two WBL I/E days, was shrinking the adopted
  # tau_bar (2.60 [2.06, 3.25]) about 13% below its likelihood-only value (~2.97),
  # and the PE still expanded on 1.2, so the boat PE-vs-BSS gap was mostly two turnovers
  # disagreeing. A number here (e.g. 1.2) restores the historical behaviour exactly.
  # The prior is deliberately WIDE (log-SD 0.5): the overlap days are in the likelihood
  # too, and at 0.5 the prior carries ~6% of the posterior precision, so the double use
  # is harmless. Do not tighten below 0.3 without removing the overlap from one side.
  tau_boat_prior_mu      = "calibration",
  tau_boat_prior_sigma   = 0.5,
  tau_boat_calibration_metric = "trailer_mean_per_visit",  # | "trailer_max_per_day" | "trailer_sum_per_day"
  # SEASON-DERIVED fallback (D36, 2026-09-29) for a window with no usable OSP/trailer overlap
  # (OSP absent, the overlap diagnostic failed, or fewer than tau_boat_calibration_min_pairs
  # paired days): the 2024-25 calibration on the SHIPPED metric, trailer_mean_per_visit
  # (3.03, 61 paired days). It was 2.7, the max-per-day metric's value, so a fallback also
  # changed metric silently. Recorded in the report's warnings section and run_warnings.csv.
  tau_boat_prior_mu_fallback  = 3.03,
  tau_boat_calibration_min_pairs = 3,
  # FALSE (default) keeps the historical parameterization: L is D INDEPENDENT per-day draws,
  # each anchored on tau_*_prior_mu, with nothing pooling information across days. The
  # 2026-08-26 ladder showed what that costs. Because no shared parameter exists, an
  # observation stream covering a SUBSET of days cannot move the season-level turnover:
  # 4 shore I/E days out of 289 leave the median L at 1.6998 against a prior centre of
  # 1.7000, and 148 OSP days out of 289 leave the boat at 1.201 against 1.200 -- while the
  # OSP/trailer overlap calibration puts the real turnover at 2.0-3.0 and the free kappa_OSP
  # sat at 3.15. The ~2.5x conflict goes into the OSP overdispersion instead (r_OSP ~ 1.6),
  # and shows up independently as a boat trailer PIT mean of 0.42 against a nominal 0.50.
  #
  # TRUE replaces the D anchors with ONE estimated tau_bar and a fixed day-to-day spread, so
  # every observed day informs a common level. It is REFUSED (with a warning) whenever L is
  # not a constant turnover, e.g. under a time-denominated shore unit.
  #
  # THIS MOVES THE BOAT NUMBER. osp_scale_is_tau roughly doubles the private-boat harvest,
  # and this decides whether the size of that doubling comes from the data or from the prior.
  #
  # ADOPTED 2026-09-01 (was FALSE) on the evidence of the 2026-08-30 Stage 5 batch; the full
  # argument is in development_notes/stage5-batch-review-2026-08-31.md. Five independent
  # lines agree and none dissent:
  #   1. It improves the stream it should and leaves the other alone: trailer elpd -573.8 ->
  #      -559.1 (+14.7 nats) for 3.1 effective parameters, catch elpd -451.4 -> -451.5.
  #   2. It adds no unreliable LOO points (Pareto k > 0.7 stays at 0) and does not raise
  #      p_loo as a fraction of n_obs (8.0% either way).
  #   3. Every calibration statistic moves toward nominal: OSP PIT mean 0.579 -> 0.520
  #      (nominal 0.500), PIT sd 0.277 -> 0.285 (nominal 0.289), coverage_50 unchanged at
  #      0.508 (nominal 0.500); trailer PIT mean 0.424 -> 0.484.
  #   4. It replicates across the two independently parameterized CPUE tracks to 0.03% on
  #      tau_bar itself (pooled 2.5969, gear-resolved 2.5962) and 0.80% on the component.
  #   5. The posterior 2.597 [2.064, 3.249] straddles the INDEPENDENT OSP/trailer overlap
  #      calibration of 2.01-3.03, which is computed from different data (n = 61).
  # The contrary case that was tested and REJECTED is a daily boat AR, which reaches a
  # similar-looking gain by absorption: 27-48 effective parameters on 195 observations, the
  # catch stream 3.8 nats WORSE, 2 then 16 Pareto k above 0.7, sigma_r_OSP collapsing 0.806
  # -> 0.086, and OSP coverage_50 at 0.977 against a nominal 0.500. Do not adopt it.
  #
  # WHO RUNS IT (corrected 2026-11-27, B90; this block said "boat-only in effect" until then).
  # With a NUMERIC shore prior the floor below keeps the shore out: a global toggle had moved the
  # SHORE all-gear component +17.9% on 4 informed days out of 289, with an interval containing its
  # own prior centre and no replication in the gear track. AS SHIPPED the shore prior is "derived"
  # (since 2026-09-09), which WAIVES the shore floor, so all four fits run one shared tau_bar: the
  # boat's is identified by its OSP days, the shore's sits close to its derived prior and is what
  # carries the turnover's uncertainty into the shore interval (and D51 is about what its 4 I/E days
  # do to it).
  shared_tau             = TRUE,
  # Fixed day-to-day log-scale spread of L around tau_bar. PINNED at the value every
  # adopted run used (0.15 = half of the old 0.3 prior SD) on 2026-09-08, because the boat
  # prior SD moved to 0.5 (above) and the NULL default (half the prior SD) would have
  # widened the day-to-day spread to 0.25 as a silent side effect of re-centring the prior.
  # May be a per-population list; the shore's between-day spread of the count-hour
  # turnover is ~0.37 (log-SD, 40 I/E days), the boat's 0.15 is the value every adopted
  # run used. Written 2026-09-08: "kept as a scalar (boat-only in effect) until the derived shore
  # prior is adopted, when list(shore = 0.35, private_boat = 0.15) is the recommended setting".
  # The derived shore prior WAS adopted the next day and this key was never revisited, so the shore
  # fits have run their shared tau_bar with a day spread of 0.15 ever since (CHANGE_REGISTER D57,
  # found 2026-11-27, B90). MATT'S DECISION (2026-12-09): option (b) with (c), the shore at 0.35
  # with a mean-one day deviation (the next key). Built as B98 with both keys at their FORMER
  # values (the scalar 0.15 and FALSE), and a render of that file reproduced B89 draw for draw;
  # set here on 2026-12-09 under the rule in CHANGE_REGISTER A43, written before either render.
  # ADOPTED BY THAT RULE the same day: the render of the file with that list, B99, met every clause
  # and was the authoritative run (port 84,870, -0.71% against B89; D57 closed). What it showed: the
  # wider shore spread widens a single shore day's interval and NOT the season's (half-width
  # -0.1%), it did not move the shore all-gear tau_bar, and it raised that fit's divergent share
  # (0.85% pooled, 1.80% gear track; the gate is 5%).
  # The scalar 0.15 with shared_tau_day_mean_one = FALSE is the model of every render to B89.
  # A44 (2026-12-09): MATT, ON READING B99, CHOSE (c) ALONE ("I would rather have (c) alone, more
  # divergences are not good"): the scalar 0.15 on both populations, the mean-one deviation kept.
  # Set here under the rule in CHANGE_REGISTER A44, written before its render. ADOPTED BY THAT
  # RULE the same day: the render of this file, B101, met all seven clauses and is the
  # authoritative run (port 85,026, +0.18% against B99, -0.53% against B89; the boat fits B99's
  # byte for byte; the shore all-gear fit's divergent share 0.19% pooled, 0.22% gear track).
  # list(shore = 0.35, private_boat = 0.15) reproduces B99. What is given up, knowingly: the
  # shore's spread stays the boat's value, below what the I/E days show, so a single shore day's
  # turnover interval is narrower than the data support; a season's total and interval do not
  # depend on it (B99). Do not raise the shore's spread in passing.
  shared_tau_sigma       = 0.15,
  # D57 (B98, 2026-12-09): whether the day deviation around the shared turnover has MEAN ONE.
  #   FALSE  L[d] = tau_bar * exp(sigma z): tau_bar is the median day's turnover, and the days no
  #          observation reaches average tau_bar * exp(sigma^2 / 2), 1.1% above tau_bar at 0.15 and
  #          6.3% at 0.35. The model of every render to B89; bit-identical.
  #   TRUE   L[d] = tau_bar * exp(sigma z - sigma^2 / 2): tau_bar is the mean day's turnover, which
  #          is what both prior centres are (a ratio of pooled sums), and the day spread widens a
  #          day's interval without moving the season's level.
  # Stan data (tau_day_mean_one) on both tracks; the Stan programs changed, so the first run after
  # B98 recompiles. Acts only under shared_tau = TRUE. The batch runners whose runs predate it pin
  # FALSE, and the scalar 0.15 above, in resolve_cfg().
  shared_tau_day_mean_one = TRUE,
  # Minimum days that can INFORM L (I/E days, plus OSP days when osp_scale_is_tau = 1) before
  # a fit is allowed a shared level; below it the fit degrades to per-day draws with a printed
  # reason. Stated explicitly here rather than left to the helper default, because it is the
  # thing that makes the line above boat-only under a numeric shore prior. Observed counts: shore all-gear 4, shore pot
  # closure 0, boat all-gear 130, boat pot closure 18. Any threshold in 5..18 separates the
  # shore from the boat; 15 sits just below 18 deliberately, to keep the boat pot closure,
  # whose tau_bar (1.873 pooled, 2.050 gear-resolved) is corroborated across tracks. Setting
  # 20 drops that component out of the feature and is worth running once as a sensitivity.
  # SEASON-DERIVED floor: under a numeric shore prior 15 makes the shared turnover boat-only on
  # 2024-25 (130 OSP-informed days vs 4 and 0 shore); as shipped the shore entry resolves to 0
  # (next lines). A season with sparse OSP coverage can drop the boat
  # below this floor; the run prints the informed-day count next to this decision.
  # 2026-09-08: may also be a per-population list, list(shore = 0, private_boat = 15);
  # bss_resolve_tau_shore_prior() sets the shore entry to 0 when the shore prior is derived.
  shared_tau_min_obs     = 15,
  # A41 (2026-10-20, D49 option (iii), Matt): what a fit BELOW the floor runs (any population's;
  # as shipped only a boat fit can be, since the shore floor is waived). "shared_prior" (ships)
  # keeps the shared structure, one tau_bar ~ lognormal(log(centre), tau_boat_prior_sigma) scaling
  # every day with the fixed day spread above, and lets NO day observe it (the fit's OSP boat totals,
  # if any, observe presence through the free scale kappa_OSP, osp_scale_is_tau = 0 for that fit;
  # the boat I/E stream is dropped): the season effort is centred on the calibration centre and
  # carries the prior's whole uncertainty, which is the truth of a season without OSP days.
  # "per_day" is the former fallback, D independent per-day draws at the prior (shared_tau = 0),
  # whose season sum sits at the lognormal MEAN, centre * exp(sigma^2 / 2), 13% above the centre at
  # the shipped log-SD 0.5, with the turnover's uncertainty averaged over the days (D49, found by
  # the 2025-26 readiness render, B75); bit-identical to every render before A41. No 2024-25 fit
  # is below the floor, so the authoritative run does not read this key.
  shared_tau_refusal     = "shared_prior",

  # --- 2.3 The OSP port boat-count stream (the second boat effort stream) ---
  # Adds the OSP daily boat-total series (fetch_osp_boat_counts) as a SECOND boat
  # effort observation on the same latent lambda_E, scaled by the OSP within-day
  # turnover kappa_OSP. Both tracks (pooled + gear-resolved) carry the stream. FALSE
  # reproduces the pre-Phase-1 boat EXACTLY. PRODUCTION DEFAULT = TRUE (adopted
  # 2026-07-31, validation batch): OSP contributes on its 148 operating days and the
  # model degrades to trailer-only outside them. Changes the boat effort posterior,
  # so validate by run.
  use_osp_boat_counts   = TRUE,
  # 2026-09-28 (B46): the OSP workbook's location and reading rules, surfaced here (they were
  # %||% defaults inside fetch_osp_boat_counts.R and diagnose_osp_trailer_overlap.R, so a new
  # file or port could not be set from the control surface).
  osp_boat_counts_file  = "WBL_boat_counts.xlsx",   # 04_input_files/; Year, Month, Day + the columns below
  osp_boat_counts_sheet = "Sheet1",
  osp_dupe_resolve      = "mean",                   # a date with DISAGREEING duplicate rows: mean | sum | max | first
  osp_match_trailer_area = "Westport Boat Launch",  # the trailer site the OSP/trailer overlap calibration pairs with
  osp_effort_col        = "WestportPrivateEffort",  # OSP daily ALL-boat total column
  # OSP CRAB-ONLY column (improvement 8, 2026-08-25). Optional extra column in
  # WBL_boat_counts.xlsx holding the count of SAMPLED boats OSP labelled as crabbing ONLY.
  # The first name present wins. OSP DELIVERED it on 2026-10-02 as "WPTPrivateCrabOnly" (sheet
  # "crabbing trips" of 04_input_files/raw/OSP_WPT_boat_counts_crab_trips_2026-10-02.xlsx; 253
  # classified days, 2024-03-09 to 2025-10-17), carried into WBL_boat_counts.xlsx under that
  # name; "crabbing_only" was the name expected before delivery and stays accepted. The same
  # sheet's "WPTPrivateCrabAlso" is NOT carried and must not be: it is counted from the free-text
  # NOTES field of OSP's sampling form, not a menu item, so it is opportunistic and was not
  # consistently sampled (Matt, from OSP, 2026-10-02). Since A33 (2026-10-04,
  # use_osp_crab_lower = TRUE, below) the column observes f x (1 - c) on the boat fits; with the
  # key FALSE it would feed only the run's osp_crab_only_daily.csv. See the use_osp_crab_lower
  # block for the combo-trip problem this column does and does not solve.
  osp_crab_only_col     = c("WPTPrivateCrabOnly", "crabbing_only", "WestportCrabOnlyEffort"),
  # OSP'S SAMPLING (2026-09-28, B48; Erica, OSP). OSP samples every k-th private boat at a rate
  # fixed for the day from the anticipated effort and the staff on the docks, so the crab-only
  # count is out of the boats SAMPLED, and the floor on f is crabbing_only / (rate x total).
  # The binomial n per day comes from, first available: the number sampled
  # (osp_crab_checked_col), the day's rate (osp_sample_rate_col, 0.5 or 50) times the day's
  # total, else the manual's MINIMUM-rate schedule for the day's count
  # (04_input_files/osp_sampling_rates.xlsx: <30 all, 30-50 80%, 51-75 2/3, 76-100 50%,
  # 101-150 40%, 151-200 1/3, >200 25%). A schedule day's n is a lower bound (OSP may sample
  # above the minimum), so ask OSP for the day's rate or count. osp_sampling_rate_source:
  # "auto" (that order), "column" (stop on a day with neither column), "schedule" (ignore the
  # columns), "none" (n = the day's total: the pre-B48 reading, only for an every-boat census).
  osp_crab_checked_col  = "WestportCrabClassified",
  osp_sample_rate_col   = "WestportPrivateSampleRate",
  osp_sampling_rate_source = "auto",
  osp_sampling_rates_file  = "osp_sampling_rates.xlsx",
  # the crab-only column's unit: "count" of boats, or "fraction" of the boats sampled; and its
  # basis: "sampled" (a count among the sampled boats, OSP's raw tally) or "expanded" (already
  # divided by the rate to all boats; converted back to the sampled count)
  osp_crab_only_unit    = "count",
  osp_crab_only_basis   = "sampled",
  # D39 (2026-10-19): an OSP day with boats and NO crab-only value. OSP's crab-trips sheet appears
  # to be built from crab-trip records, which cannot list a zero day (17 such days in the 2024-25
  # window, 9 of them in September and October 2024; CHANGE_REGISTER D39); the question is with
  # OSP. "unclassified" (shipped; the reading since B64) drops the day from the crab-only rows,
  # which fits the share to zero-truncated data and reads it high if the days are zeros; "zero"
  # reads the day as a classified day with 0 crab-only boats (n from the sampling rate). Both
  # readings were priced on the container on 2026-10-19 (campaign 1z.17). Flip to "zero" only on
  # OSP's answer; a mixed answer needs OSP's classified-day list, not this key.
  osp_absent_day        = "unclassified",
  # SEASON-DERIVED from the 2024-25 OSP/trailer overlap days:
  osp_scale_prior_mu    = 3.0,        # kappa_OSP prior center = OSP/trailer overlap ratio
                                      #   (1 / mean-per-visit origin slope ~0.33 -> ~3.0;
                                      #   validation posterior kappa_OSP = 3.15, 95% [2.50, 3.91])
  osp_scale_prior_sigma = 0.3,
  # osp_scale_is_tau: makes the OSP mean use L (= tau_boat) as the within-day boat
  # turnover, so the dense OSP series (148 days) identifies tau_boat directly (closes
  # GR-12). FALSE keeps the free kappa_OSP OSP scale (Phase 1), which quarantines the
  # turnover question. PRODUCTION DEFAULT = TRUE (adopted 2026-07-31).
  # RESOLVED 2026-07-31: the crab-creel trailer count is an INSTANTANEOUS snapshot, so the
  # OSP/trailer ratio (~2.7-3.0; model kappa_OSP = 3.15) is REAL within-day boat turnover,
  # and the old tau_boat prior (~1.2) was a ~2x UNDER-count. TRUE therefore corrects that
  # bias and raises the boat effort/catch ~2x vs the free-kappa_OSP config (validation
  # Step 6 boat ~27.7k vs Step 3b ~13.8k). Caveat retained: the exact multiplier assumes
  # the trailer snapshot is timed representatively (not a fixed daily peak); see the
  # 2026-07-31 validation review. Requires use_osp_boat_counts = TRUE. Validate by run.
  osp_scale_is_tau          = TRUE,

  # --- 2.4 The crabbing fraction f, from the coastal crab samplers' interviews ---
  # f = share of private boats at the launch that are crabbing (vs other fisheries).
  # Trailer and OSP counts are ALL boats, so f converts all-boat effort to crab effort;
  # without f the model implicitly assumes f = 1 (biases the boat catch high). f is
  # applied in the BSS boat generated quantities ONLY (scales effort + catch), decoupled
  # from sampling. Hybrid: a Beta prior centered on the SET VALUE below, updated by the
  # crab-creel I/E crab-vs-total classification once it lands (columns ie_crab_col /
  # ie_total_col in ingress_egress.xlsx); until then f uses the set value.
  # NOTE: 0.3 is a STARTING set value chosen by Matt, NOT a measured estimate; it scales
  # the boat catch and effort to ~30% of the f = 1 value (validation Step 3/Step 4 confirm
  # the boat scales exactly linearly in f, CPUE invariant). Replace with the WBL egress
  # pilot's f_hat when it lands. The PE is f-adjusted too (Phase 2b), so the boat PE and
  # BSS both carry f. Set use_crab_fraction = FALSE to reproduce the pre-Phase-2 boat
  # (f = 1). PRODUCTION DEFAULT = TRUE (adopted 2026-07-31).
  # 2026-09-08 (review item 1): the classification data now EXIST (the sampler contacts,
  # crab_fraction_source) and f is a month-by-month random walk observed by them
  # (crab_fraction_dynamic, below); the set value is only the level prior's centre.
  use_crab_fraction         = TRUE,
  # crab_fraction_strata: "none" (one scalar f = Phase 2) | "month" | "day_type" |
  # "month_day_type" | "opener" | "month_opener" (the last two with the opener covariates). Per-stratum f (a Beta prior per stratum, updated by that stratum's
  # I/E classification counts). "none" reproduces Phase 2 exactly. Move to "month" once the
  # pilot classifies enough boats per month; a single annual f over-states the summer crab
  # share (summer is tuna/salmon-dominated), which is where the harvest is largest.
  # REVIEW ITEM 1 (2026-09-08): "month" (year-qualified, chronological) is now the shipped
  # stratification, because the classification data exist (crab_fraction_source below).
  crab_fraction_strata      = "month",
  # Where the classification rows come from: "interviews" = the sampler contacts (every
  # private boat approached at the launch, crabbing or not; 422 on 2024-25, share 0.49
  # pooled, 0.9+ in Dec-Feb, 0.26 in Jul-Sep; a combo trip counts as CRABBING), "ie" = the
  # WPT/WBL egress classification columns (blank until the pilot delivers), "both".
  # CAVEAT carried, not hidden: contacts happen during sampler shifts, so boats returning
  # outside the shift are not classified; if finfish boats return later than crab boats
  # the contact share overstates f, most in summer. OSP's all-day crabbing-only column was the
  # out-of-sample check (crab_fraction_source_rows in crab_fraction.R; inside the model's
  # f(1 - c) interval in all seven OSP months of 2025, D2) until A33 fitted it.
  crab_fraction_source      = "both",
  # TRUE replaces the per-stratum Beta/Binomial f above with a random walk on the log-odds
  # of f across the month strata in chronological order, observed PER DAY by the sampler
  # boat contacts (crab_fraction_source) and, since A33 (use_osp_crab_lower = TRUE), by
  # the OSP counts through f x (1 - c), c the combo-trip share among crabbing boats:
  #     logit f[k] = logit f[k-1] + sigma_f * z[k],   sigma_f learned,  z ~ Student-t
  # A month with five contacts borrows from its neighbours instead of falling back to the
  # 0.30 placeholder; the per-day beta-binomial treats one day's contacted fleet as one
  # correlated observation, not n independent trials. f still enters generated quantities
  # only (effort and CPUE are untouched by construction). FALSE reproduces the legacy
  # construction exactly (the Phase A control rung, run_improvements_2026-09-08.R R3a).
  # The legacy path's crab_fraction_prior_kappa = 20 is why Phase A under-uses the winter
  # contacts: Beta(6, 14) is worth twenty boats at 0.30, so a 46-of-47 December comes out
  # near 0.78; the walk carries no such anchor beyond its first month.
  crab_fraction_dynamic     = TRUE,
  # SEASON-DERIVED placeholder (no supporting observations; see CHANGE_REGISTER D2):
  crab_fraction_set         = 0.3,    # set value = Beta prior mean and the thin-data fallback
  crab_fraction_prior_kappa = 20,     # Beta concentration (prior SD ~0.10 at mean 0.3)
  crab_fraction_fixed       = NA,     # a number PINS f exactly (no uncertainty; sensitivity)
  crab_fraction_min_obs     = 20,     # min classified boats before the I/E Binomial updates f
  # Level prior of the FIRST stratum of each walk chain, on the logit scale, centred on
  # logit(crab_fraction_set). 1.5 is deliberately weak (95% of prior mass on f in roughly
  # 0.02-0.89); a tight prior at 0.30 would drag a near-1 winter month down by a third.
  crab_fraction_level_sd    = 1.5,
  # Half-normal scale of sigma_f, the SD of one month's step in logit f. The 2024-25
  # monthly contact shares move by RMS ~1.5 logits per month, part of it sampling noise;
  # with ~12 strata sigma_f is weakly identified and this prior matters. Read the
  # sigma_f_out posterior against it (bss_summary_*.csv / crab_fraction_strata_*.csv).
  crab_fraction_walk_sd_prior = 1.5,
  # Student-t degrees of freedom of the walk steps. The two regime jumps of a season (into
  # the winter, when the finfish fisheries close and nearly every boat out is crabbing,
  # and out of it) are real, not noise; heavy-tailed steps let them through without
  # loosening every quiet month. 0 (or negative) gives the Gaussian walk.
  crab_fraction_walk_df     = 4,
  # Beta-binomial concentration of the DAILY contact shares (lognormal centre, log-SD
  # 0.75). Most contact days hold 1-4 boats, where beta-binomial ~ binomial and this
  # rests on its prior; it bites on the busy days (20+ contacts).
  crab_fraction_contact_kappa_prior_mu = 20,
  # theta's prior in an OSP-INFORMED stratum under the LEGACY f construction: the share of
  # non-crab-labelled boats that were also crabbing. 0.15 is a PLACEHOLDER with the same
  # standing f = 0.3 had before the pilot: a guess, not a measurement. Under the shipped
  # dynamic f (A18) these two keys reach only the legacy prior: the live combo-share prior
  # is crab_fraction_combo_level below, and OSP's count enters as an observation of
  # f(1 - c) (A33), not as a bound turned into a level (D42, 2026-10-18). The WPT egress
  # classification pins c wherever both streams cover the same stratum, which is the
  # strongest argument for running the egress pilot on days OSP is also in port.
  crab_fraction_combo_share = 0.15,
  crab_fraction_combo_kappa = 8,      # Beta concentration (prior SD ~0.12 at mean 0.15)
  # THE COMBO-TRIP SHARE c (2026-09-09). The interview workbook now carries every contacted
  # boat's TRIP TYPE (crab only / <fishery> & crab / finfish only / non fishing), so c, the
  # share of crabbing boats that also fished another fishery, is OBSERVED per day and gets
  # the same per-stratum logit walk as f (its own step SD). 2024-25 at the launches: 43
  # combos of 143 crabbing boats, none in Dec-Feb, half or more in the salmon and
  # bottomfish months. c does not move the boat total (f does); it is what OSP's
  # crabbing-only count reads low by, so f(1 - c) (f_lower_out) is the prediction of that
  # column, and when OSP delivers it the comparison is the check on the shift-time
  # contacts against an all-day count. The keys below are the walk's priors.
  crab_fraction_combo_level = 0.3,       # level prior centre (an anchored stratum's c)
  crab_fraction_combo_level_sd = 1.5,    # its logit SD (weak; the level is learned)
  crab_fraction_combo_walk_sd_prior = 1.5,  # half-normal scale of sigma_c
  crab_fraction_combo_kappa_prior_mu = 20,  # beta-binomial concentration of the daily combo shares
  # Which interviews are the f classification: the boats the trailer and OSP counts
  # measure are those launched at the ramp, and a private boat interviewed at the marina
  # or the docks is moored, not trailered (2024-25: 300 contacts at the launches, 34 at the
  # marina, all crab-only, 88 at the docks). NULL = boat_launch_areas; "all" = every
  # private-boat interview (the 2026-09-08 behaviour).
  crab_fraction_contact_areas = NULL,
  # Aggregate BOTH f streams (egress classification and OSP crab-only) over the fit's own
  # day set, so the stratum theta is pinned on and the stratum f_lower is bounded by
  # describe the same dates. FALSE restores the older behaviour where the egress rows were
  # pooled across the whole workbook. Behaviour-neutral today (the egress columns are blank).
  crab_fraction_restrict_to_fit = TRUE,
  # The PE's per-stratum shrinkage under the dynamic model: Beta(set * kappa, (1 - set) *
  # kappa) with ONE pseudo-contact, so an informed month is essentially its observed share;
  # months under crab_fraction_min_obs are interpolated on the logit scale from their
  # informed neighbours (the design-based partner of the walk, without its smoothing).
  crab_fraction_pe_prior_kappa = 1,
  crab_fraction_shift_weighting = "none",
  shift_coverage_ie_min_days = 10,     # boat-I/E days the WBL series needs before it is used alone
                                      # (legacy construction; under crab_fraction_dynamic it is the
                                      #  PE's interpolation trigger only, every day enters the BSS)
  ie_crab_col               = "boats_crabbing",  # ingress_egress column: crab-classified boats
  ie_total_col              = "boats_total",     # ingress_egress column: total classified boats

  # --- 2.4b ADOPTED 2026-10-04 (A33), rendered in B65: the OSP crab-only stream ---
  # THE PROBLEM. OSP reports, per day, the number of SAMPLED private boats that were ONLY
  # crabbing (WPTPrivateCrabOnly, delivered 2026-10-02, B64). It does not count combo trips:
  # a boat that crabs AND fishes another fishery is labelled by the other fishery. So the
  # OSP crab-only share is a LOWER BOUND on the crabbing fraction f, not f.
  #
  # HOW IT ENTERS (the shipped dynamic f, crab_fraction_dynamic = TRUE). Per OSP day j in a
  # month stratum k:
  #     osp_crab_j ~ BetaBinomial(n_j, f[k] * (1 - c[k]), kappa_O)
  # where n_j is the boats OSP SAMPLED that day (osp_sampling_rate_source above; the minimum-
  # rate schedule on every 2024-25 day, since no daily rate came with the data), c[k] is the
  # combo-trip share among crabbing boats (its own walk, observed by the sampler's typed
  # contacts) and kappa_O ~ lognormal(log(crab_fraction_osp_kappa_prior_mu), 0.75) is
  # estimated from the spread of the daily shares. A stratum with fewer than
  # crab_fraction_osp_min_obs sampled boats sends no OSP rows. f still enters generated
  # quantities only, so the boat total stays linear in f and the model CPUE is untouched.
  # (The legacy construction, crab_fraction_dynamic = FALSE, uses a hard bound instead,
  # f = f_lower + (1 - f_lower) * theta; see 03_R_functions/crab_fraction.R. It is not shipped.)
  #
  # WHY ON (Matt, 2026-10-03: "Set the use osp crab lower to on"). The column it was built to
  # read is now delivered and uncontaminated (the notes-derived WPTPrivateCrabAlso is not
  # carried). Out of sample, OSP's monthly share at the schedule n fell inside the
  # authoritative run's own f(1 - c) 95% interval in all seven OSP months of 2025. Container
  # refits of the boat all-gear fit at production settings (B64 follow-up, scratch, not a
  # render): off 46,947 [31,769, 69,621]; on 46,538 [32,451, 67,969] (-0.9%, interval 6%
  # narrower, 0 divergences); f moves only in March to September (Apr 0.625 -> 0.572,
  # Jul 0.417 -> 0.386, Sep 0.198 -> 0.267), December to February within 0.007. With n =
  # every returning boat (osp_sampling_rate_source = "none", a bound, not an option) the same
  # fit reads 43,006: that 7.6% is the most that OSP sampling above its minimum rate could
  # move this fit, and is why the day's actual rate is still worth asking OSP for (D2).
  # THE RULE (A33 with A34, written before the render, revised 2026-10-04 before any render):
  # the authoritative render of this file (Rscript run_estimation.R --model both) is adopted if
  # (1) every fit on both tracks passes the convergence gate, (2) no chain is stuck, (3) the gear
  # cross-check is within cross_check_tolerance (2%), and (4) beta_fvol's 95% interval excludes
  # zero on both tracks' boat all-gear fits (else crab_fraction_volume goes back to FALSE). The
  # boat totals, the December to February f and each OSP month's boat-weighted crab-only share
  # beside OSP's own expansion are REPORTED, not judged. A33's first clause (4), "December to
  # February f moves by less than 0.25 posterior SD", was RETIRED with D40: it was written to
  # catch OSP information leaking into the winter months, and the volume term changes f in every
  # month by design (one slope per fit, and f_crab_out is now the share at central volume), so
  # it no longer tests what it was written for; the container refit moves February's
  # boat-weighted f +0.6 SD.
  # Requires use_osp_boat_counts = TRUE. FALSE restores the 2026-09-29 model exactly.
  use_osp_crab_lower        = TRUE,
  # D40 (2026-10-04): THE CRABBING SHARE VARIES WITH THE DAY'S BOAT VOLUME, within a month.
  # TRUE (needs crab_fraction_dynamic = TRUE) gives each day its own share,
  #     logit f_d = eta_f[month] + beta * (log V_d - the month's central log volume),
  # in both classification streams (V_d observed: OSP's daily total, else the day's mean
  # trailer count x its turnover centre) and in the totals (V_d the model's own daily boat
  # volume, (lambda_E / R_G_boat) x L, on every day), so the month's share the totals apply
  # is BOAT-WEIGHTED. Without it the per-day beta-binomial fits close to the AVERAGE day's
  # share, and OSP's crab-only share falls on busy days: in June to September 2025 the
  # likelihood's share was 1.41x to 1.59x the boat-weighted one (CHANGE_REGISTER D40). On
  # OSP's own 2024-25 days a quasi-binomial fit of the same form gives beta = -0.88 (SE
  # 0.105) and reproduces OSP's monthly expansion estimate (July 0.082 against 0.081).
  # FALSE leaves every fit bit-identical to the model without the term. Changing it does
  # not force a recompile (Stan data only).
  crab_fraction_volume      = TRUE,
  crab_fraction_volume_beta_sd = 1,   # normal(0, sd) prior on beta, logit per log unit of volume
  crab_fraction_osp_min_obs = 20,     # min OSP-classified boats in a stratum before the bound binds
  # Beta-binomial concentration for the DAILY OSP crab-only shares. The bound is fitted
  # one observation PER DAY, not on the stratum sum: summing ~150 operating days at ~50
  # boats would give a Binomial n of ~7,500 and an f_lower SD near 0.005, which ~150
  # correlated daily observations do not support. kappa is estimated from the spread of
  # the daily shares, so the bound's precision is measured rather than assumed. 20 centres
  # it on a daily share SD of about 0.10 at a mean of 0.30; large kappa -> binomial.
  crab_fraction_osp_kappa_prior_mu = 20,

  # --- 2.5 The catch likelihood --------------------------------------------
  # The 2026-09-01 zero-bin read found the NB2 places too little mass at zero on the SHORE
  # catch stream and only there: shore all-gear 676 observed zeros vs 605.4 expected
  # (z = +3.8, n = 1,649), shore pot closure 146 vs 118.5 (z = +2.9), every boat stream
  # inside |z| = 2.3. estimate_catch_zi = TRUE adds a structural-zero component theta_C to
  # the catch likelihood of the populations named below, so a single run carries the shore
  # fits as treatment and the boat fits as an untouched negative control.
  #
  # THE SEASON TOTAL IS SCALED BY (1 - theta_C) in generated quantities. lambda_C is fitted
  # to the non-inflated component and rises to absorb the zeros theta_C removes, so an
  # unscaled total would be inflated by 1/(1 - theta_C) purely by turning the feature on.
  # Judge it on elpd_loo for the catch stream and on the zero bin, not on the total.
  # Changing this forces a Stan recompile.
  # 2026-09-07: ADOPTED alongside the weekly shore AR (ar_max_resolution below). The two
  # changes are additive (+95 crab of interaction on a 21,500 component) and together give
  # the best-behaved fit this project has produced: ZERO Pareto k above 0.7, the only such
  # fit. Compared like for like at weekly, the ZINB halves both count bins on shore
  # all-gear (zero z +3.7 -> +2.0, one z -6.1 -> -3.3) and closes both on the pot-closure
  # replicate, for +11.6 nats at 2.30 paired SE.
  # WHICH TRACKS (catch_zi_tracks, added 2026-09-13 with the D6 Stan port). Until that
  # port, crab_bss_gear_resolved.stan had no theta_C and prep_bss_crab_gear.R never emitted
  # zi_catch, so the gear track read this flag and IGNORED it, fitting plain NB2 and making
  # the two-track cross-check compare UNLIKE shore catch likelihoods (about -0.3% of the
  # pooled shore component). The port removed the asymmetry from the MODEL but NOT from the
  # shipped configuration until 2026-10-02, deliberately: it was not flipped on the strength
  # of symmetry alone, because a feature that earns its parameter on the pooled shore
  # likelihood need not earn it on the gear track's.
  # 2026-10-02: ADOPTED on the gear track (D6, with D3; CHANGE_REGISTER A32). It earned it
  # on its own test, against a converged baseline: the authoritative batch's D6R against D3R
  # (both at seed 20260620) gave +10.1 nats at 2.14 paired SE on the shore all-gear catch,
  # both count bins improved (zero z 3.58 -> 2.07, one z -6.10 -> -3.47), theta_C 0.165
  # against the pooled track's 0.170. The gain is NET: zeros +20.4 and counts 3 to 16 +33.7,
  # single-crab trips -37.7 (-17.5 SE). The first D6 pair (seed 20260619, 1.99 SE) was
  # judged against a D3 fit with a trapped chain and is not a test; the 2026-09-14 rung
  # measured +11.3 at 2.29 SE. It also steadied the weekly gear fit (see gear_period_bss).
  estimate_catch_zi     = TRUE,
  catch_zi_populations  = c("shore"),
  catch_zi_tracks       = c("pooled", "gear_resolved"),   # "pooled", "gear_resolved", or both
  # SEASON-DERIVED prior shape (chosen from the 2024-25 zero bin; weakly informative):
  zi_catch_prior_a      = 1,          # Beta(1, 9): mean 0.10, most mass below 0.25,
  zi_catch_prior_b      = 9,          # comfortably above the ~0.04 the zero bin implies
  #
  # 2026-09-04 RESULT OF THE PROTOTYPE (stage Z1, 2026-09-03 batch), after two corrections
  # to the way it was SCORED. Both corrections went the same way, toward the feature:
  #   elpd, paired: +14.8 nats at a paired SE of 5.5, i.e. 2.69 SE, clearing the stated
  #     2 SE bar. The batch had compared +14.8 against se_elpd_loo (about 46 nats), which
  #     is the SE of ONE model total, dominated by across-observation variation that is
  #     common to both models and cancels in the difference. See loo_elpd_paired.R.
  #   zero bin, under the MIXTURE: 676 observed against 637.9 expected, z = +2.0, from the
  #     NB2 baseline's 605.4 / z = +3.8. The batch computed 419.0 / z = +15.4 because the
  #     R-side PPC scored a ZINB fit as plain NB2. See zinb_ppc.R.
  #   replicate (shore pot closure, a separate fit on different data): theta_C 0.107
  #     against 0.179, elpd +9.1 at 1.96 SE, zero bin z +2.9 -> +0.8.
  # RENDERED RESULT (stage Z2, 2026-09-04 batch; supersedes the 2026-09-05 reading below).
  # Every objection is answered by rendered output:
  #   zero bin  676 observed vs 638.5 expected, z = +2.0, from the NB2's 605.5 / +3.8
  #   ONE bin   236 vs 285.0, z = -3.2, against the NB2's 236 vs 335.4, z = -6.1
  #   catch coverage_50 0.4645 (-2.9 SD) against the NB2's 0.4572 (-3.5 SD)
  #   elpd +14.8 at 2.69 PAIRED SE, replicated at 1.96 SE on the pot-closure fit
  # The 2026-09-05 note said the misfit had MIGRATED to y=1. That was wrong: it could not
  # be checked at the time because the NB2 baseline had no p_one column. The ZINB halves
  # BOTH ends. And the -42.0 nat elpd loss at y=1 is not a shape failure, it is the mass
  # tax a mixture levies on every non-zero observation: log(1 - 0.178) x 236 = -46.3. The
  # r_C tightening (0.947 -> 1.828) repays it at y >= 3, which carries 87% of the catch.
  #
  # SETTLED 2026-09-07 BY STAGE C1 (weekly + ZINB). Compared like for like at the SAME
  # resolution against L1, which is the comparison every earlier run lacked:
  #     shore all-gear  zero bin  z +3.7 -> +2.0     one bin  z -6.1 -> -3.3
  #     shore pot clos. zero bin  z +2.9 -> +0.7     one bin  z -3.5 -> -1.2
  #     elpd +11.6 nats at 2.30 PAIRED SE (it was +14.8 / 2.69 at daily)
  #     Pareto k > 0.7: 1 -> 0, the only fit in this project with none
  # The gain SHRINKS when the effort process is no longer overfitted, which is the right
  # direction and the expected size: it was not an artefact of daily absorbing structure
  # the catch likelihood should have explained. The two changes are ADDITIVE, +95 crab of
  # interaction on a 21,500 component.
  #
  # WHAT IT DOES NOT FIX. The all-gear one bin is still 3.3 SD out and the catch stream is
  # under-covered at every AR resolution: the data has more zeros AND fewer ones than the
  # mixture predicts, i.e. it is more bimodal than a zero-inflated NB can be. A hurdle
  # model, or a two-component NB with its own mean in the low regime, is the shape that
  # fits it; the remaining gain is bounded at roughly 6% of the catch, so that effort can
  # be judged before it is spent.
  #
  # ADOPTED 2026-09-07 together with the weekly shore AR, in ONE adoption render, and
  # gate-confirmed 2026-09-08. It is part of the method of record; the prose above is the
  # evidence that put it there, kept so the decision can be re-examined rather than retold.

  # --- 2.6 AR temporal resolution: the per-population caps and the data floors ---
  # Cap on the finest AR resolution the data-driven selector may choose, per
  # population. The two models legitimately differ, so both maps live here and each
  # driver reads run_config$ar_max_resolution$<model> just after it merges run_config:
  #   pooled:        runs adaptive AR, capped here (the boat at monthly; see the map).
  #   gear_resolved: reads its map only when ar_adaptive = TRUE; production
  #                  gear-resolved is ar_adaptive = FALSE (fixed period_bss), so its
  #                  map is dormant. Coarser than pooled: with gear_resolved_G = TRUE the
  #                  latent AR is P_n x (G*S), several times the pooled dimension (production
  #                  runs G = 1, where the two are the same size).
  # A population absent from a map defaults to "daily" (no cap). A population's
  # entry may be a single resolution (applied to all its sub-seasons) OR a named
  # list keyed by gear_regime ("all_gear" | "pot_closure", from build_subseasons)
  # for a PER-SUB-SEASON cap; an unlisted regime falls back to a "default" key,
  # then to "daily". The pooled shore uses this to cap the all-gear fit at WEEKLY
  # (adopted 2026-09-07; the ladder found daily overfitted) while capping the thin
  # pot-closure (ring-net) fit at
  # biweekly: the pot-closure fit funnels at daily AR (~1,165 divergences on Run 1),
  # fails its gate, and falls back to PE; biweekly removes the funnel so it reports
  # BSS, matching the gear track's biweekly ring-net period_bss. (Until 2026-09-07 the
  # all-gear fit was left data-driven at daily.) The gear_resolved map takes
  # the SAME per-sub-season structure; its values mirror the gear track's PRE-A32 fixed
  # period_bss (monthly all-gear, biweekly ring-net); since A32 the gear shore all-gear fit
  # runs weekly through gear_period_bss (section 5). NOTE the gear map is dormant
  # in production: gear-resolved runs ar_adaptive = FALSE, so fixed_resolution =
  # period_bss bypasses the cap. It is consulted only in the ar_adaptive = TRUE
  # experiment, where it now agrees with the fixed periods instead of the old
  # blanket "weekly".
  # SEASON-DERIVED, the WHOLE MAP: every cap below was settled on 2024-25 data (the boat
  # monthly cap by the 2026-07 reconciliation, the shore pot-closure biweekly cap by the
  # Run 6 funnel, the shore all-gear weekly cap by the 2026-09-04 ladder). On a NEW season
  # these are starting points, not answers: run the ladder (ar_escalate, with
  # ar_rung_adequacy = TRUE) and re-derive them. See NEW_SEASON_GUIDE.md.
  ar_max_resolution = list(
    # 2026-09-07 ADOPTION: pooled shore all_gear "daily" -> "weekly". See Section 1k of
    # VALIDATION_CAMPAIGN.md. The 2026-09-04 ladder showed daily is OVERFITTED (p_loo 35.2% of
    # n_obs, 41 Pareto k above 0.7, coverage_50 0.701 at +7.1 sampling SD, miscalibration
    # flag set); at weekly those become 9.6%, 1, 0.559 (+2.3 SD) and clear. ONLY daily is
    # an outlier: weekly, biweekly and monthly sit within 0.5 sampling SD of each other and
    # span 3.6% in catch, so the evidence does not choose among them and the agreed rule
    # does, reporting the finest rung that PASSES the gate.
    # NOTE the routing. Stage C1 reached weekly through ar_force, an experiment lever that
    # bypasses both the selector and the cap; this reaches it by letting the data-driven
    # selector pick daily and then coarsening. The two were verified to produce
    # byte-identical Stan data before this edit, and run_adoption_2026-09-07.R gates on the
    # fits being bit-identical to C1. If that gate FAILS, revert this line AND
    # estimate_catch_zi together: the routing would be at fault, not the resolution.
    pooled        = list(shore = list(all_gear = "weekly",
                                      pot_closure = "biweekly"),
                         private_boat = "monthly"),
    gear_resolved = list(shore = list(all_gear = "monthly",
                                      pot_closure = "biweekly"),
                         private_boat = "monthly")
  ),
  # The pooled bracket is now measured across all four rungs (C2, 2026-09-04):
  #     rung   cov50 gear      cov50 catch    total p_loo  bad k   catch   PI rel
  #     daily  0.7010 (+7.1SD) 0.4572 (-3.5)     153.6      41    20,898  0.2974
  #     weekly 0.5659 (+2.3SD) 0.4433 (-4.6)      54.8       1    21,547  0.2530
  #   biweekly 0.5659 (+2.3SD) 0.4500 (-4.1)      34.2       0    21,383  0.2291
  #    monthly 0.5788 (+2.8SD) 0.4506 (-4.0)      22.2       0    20,771  0.2209
  # ONLY DAILY IS AN OUTLIER. The three coarse rungs sit within 0.5 sampling SD of each
  # other and span 3.6% in catch, so the evidence does not choose between them; the agreed
  # rule (finest rung that PASSES the gate) selects WEEKLY, and that is defensible here
  # because weekly is adequate on every statistic rather than merely passing a gate that
  # everything passes. NOTE the correction: the "monthly is also bad, cov50 0.035, -16.4 SD"
  # figure quoted from 2026-08-31 onward is from the GEAR-RESOLVED model, a different
  # likelihood with per-gear CPUE, and never applied to this one.
  # The catch stream is under-covered at EVERY resolution (-3.5 to -4.6 SD). That is a
  # likelihood problem, not a resolution problem; see estimate_catch_zi in section 2.5.
  #
  # ADOPTED 2026-09-07 and gate-confirmed 2026-09-08: the shipped cap above is "weekly".
  # The gate was that the adoption render reproduce 05_output/20260904/pooled-CPUE-LZ-C1-
  # weekly-zi bit-identically, because C1 reached weekly through ar_force (an experiment
  # lever that bypasses the cap) and production reaches it through the cap: same
  # resolution, different routing, nothing else moving. It did, across 10,253 shared
  # parameter rows at full precision.

  # (THE 2026-09-04 STATE, kept as the record of how the weekly cap was reached; the cap above
  # has shipped "weekly" since 2026-09-07.) ar_max_resolution$pooled then left shore all-gear
  # data-driven, which selected DAILY. The
  # ladder fitted it at daily / weekly / biweekly / monthly and ALL FOUR passed the
  # convergence gate, so the gate cannot choose between them. Adequacy can:
  #        rung   P_n   catch    p_loo/n_obs   bad Pareto k   gear coverage_50
  #        daily  289   20,898       0.352          41         0.701  (+7.1 SD)
  #        weekly  44   21,547       0.096           1         0.559  (+2.1 SD)
  #      biweekly  21   21,383        n/a          n/a           n/a
  #       monthly  10   20,771        n/a          n/a           n/a
  # The four rungs span only 3.7% in catch, so this is a smaller lever on the number than
  # feared; but daily is spending about one effective parameter per three observations and
  # is flagged miscalibrated, and weekly is not. elpd favours daily by 85.8 nats on the
  # effort stream and must NOT be believed: that is 1.08 nats per additional effective
  # parameter, and 41 of the daily fit's 311 gear observations have Pareto k above 0.7, so
  # PSIS-LOO has failed for 13% of the stream being cited. Moving to weekly takes the port
  # total from 71,450 to 72,122 (+0.94%). Biweekly and monthly have NO adequacy because
  # only the rung the ladder keeps reaches write_bss_diagnostics(); ar_rung_adequacy
  # (section 3.2) fixed that, and the port totals quoted here (71,450 -> 72,122) are
  # themselves superseded; see the box at the top of PIPELINE_STATUS.md.
  # LOWERED 20 -> 15. This was the only thing stopping the private-boat POT-CLOSURE
  # component from ever reaching the sampler: it carries 17 interviews, so at a floor of
  # 20 it was never fitted and entered the port total as a fixed PE point with no
  # interval. Together with the commercial/charter census (also a constant), roughly 18%
  # of the port total carried no uncertainty at all. At 15 that component now attempts a
  # BSS. Both thresholds previously lived in each driver's params_model, where they
  # silently overrode run_config; they now live HERE only.
  #
  # It is surgical: shore all-gear (2,741), shore pot-closure (856) and boat all-gear
  # (145) are all far above either value, so no other component's behaviour changes.
  #
  # HONEST EXPECTATION. 17 interviews over 76 days with ~44 effort counts is very thin.
  # The fit may well fail the convergence gate and fall back to PE anyway -- which is a
  # BETTER outcome than today, because the failure will then be a measured gate verdict
  # with per-fit diagnostics attached rather than a threshold decision made before any
  # data were looked at. Do not read a passing fit here as a precise estimate; read the
  # extrapolation-transparency and coverage rows alongside it.
  bss_min_interviews = 15,
  # SECOND floor, applied AFTER prep drops h <= 0 rows and (when filtering) incomplete
  # trips. The pre-existing guard counts UNFILTERED interviews, so it reads looser than
  # the count the likelihood actually sees; that was harmless when every component had
  # hundreds to spare and is not harmless at 15. NULL = reuse bss_min_interviews.
  bss_min_interviews_fitted = NULL,

  # --- 2.7 The Point Estimator ---------------------------------------------
  # =========================================================================
  # THE PE's THREE UNSAMPLED-CELL LEVERS (rebuilt 2026-09-12; one shared
  # implementation in 03_R_functions/pe_effort_strata.R, used by both PE runners)
  # The PE stratifies by (week x day_type) from the SAMPLED days and left-joins the
  # calendar. Roughly half of every component's calendar days therefore sit in a cell
  # that is either UNSAMPLED (no sampled day at all) or SINGLETON (exactly one), and the
  # three levers below say what happens to each. On 2024-25 that is not a corner case:
  #
  #   component            cells  unsampled        singleton        effort with no variance
  #   shore all-gear         93   21 (45 days)     37 (82 days)     54% (SE read 1.5%)
  #   boat all-gear          93   23 (48 days)     34 (77 days)     49% (SE read 5.5%)
  #   shore pot-closure      24    1 ( 1 day )     10 (19 days)     41%
  #   boat pot-closure       24    6 (11 days)      7 (14 days)     29%
  #
  # WHY THIS IS NOT PE-ONLY, contrary to the note that stood here until 2026-09-12. A
  # component whose convergence gate FAILS reports its PE in the port total: as seeded draws
  # with its PE catch SE since B73 (2026-10-19), as a CONSTANT with no interval before. The boat pot closure is
  # the component most likely to fall back. So these levers can reach the headline.
  # =========================================================================
  #
  # 1. THE CPUE OF A CELL WITH NO SURVIVING INTERVIEWS (item 2, 2026-07-13; extended
  #    2026-09-12). A cell can carry expanded effort and still have no interview left
  #    after the incomplete-trip filter.
  #      "local"  (SHIPPED 2026-09-12) that MONTH's ratio-of-sums, falling back to the
  #               sub-season's. Matches the scale of the effort fill below.
  #      "pooled" the sub-season-wide ratio-of-sums (the behaviour through 2026-09-11).
  #      "zero"   assign zero catch (the pre-2026-07-13 behaviour; reintroduces the
  #               sparse-stratum sign instability in the thin boat PE).
  #    MEASURED, and it is the LARGER lever on the boat, which the 2026-09-11 note missed:
  #    with the month-local effort fill below, boat all-gear PE catch is 42,841 under
  #    "pooled" and 37,018 under "local", -13.6%. The imputed boat cells are in the SUMMER
  #    months and the sub-season-pooled boat CPUE is dominated by the high-CPUE winter, so
  #    "pooled" was multiplying summer effort by a winter-inflated rate. The shore is
  #    almost unmoved (29,705 -> 29,737), so this is a boat correction. The shipped PE
  #    port total is 85,076, +17.8% on the historical 72,224, NOT the +26% reported on
  #    2026-09-11: that figure mixed a month-local effort fill with a season-pooled CPUE
  #    and so double-counted the seasonal gradient. The full decomposition, 2024-25:
  #      72,224  effort "zero",           CPUE "pooled"   (through 2026-09-11)
  #      90,861  effort "local_day_type", CPUE "pooled"   (+18,637 from the effort fill)
  #      85,076  effort "local_day_type", CPUE "local"    (-5,785 from the CPUE fill)
  pe_empty_stratum  = "local",        # "local" | "pooled" | "zero"
  #
  # 2. THE EFFORT OF A CELL WITH NO SAMPLED DAY (2026-08-25; default changed 2026-09-12).
  #      "local_day_type" (SHIPPED 2026-09-12, Matt) the same day type in the same MONTH,
  #               falling back to the same day type sub-season-wide and then to the
  #               sub-season mean. Local, so a February cell is filled at February rates
  #               rather than at a mean the summer dominates.
  #      "day_type" that sub-season's day-type mean. A sub-season spans a 20-fold seasonal
  #               swing, so this overfills a thin winter week and underfills a summer one.
  #      "zero"   the pre-2026-09-12 default: the cell contributes NOTHING.
  #    WHY "zero" IS NO LONGER THE DEFAULT. It is not a neutral choice; it is an
  #    assumption that 15.6% of the shore's days and 16.6% of the boat's had no fishing,
  #    on days that are disproportionately weekend and holiday days carrying 1.7-2.3x
  #    weekday effort. And its error is a BIAS, which no SE can carry: under "zero" the
  #    component's interval is silent about the omission, while under a fill the
  #    imputation is priced (lever 3). Every run now reports pe_zeroed_effort_bias, the
  #    effort the zeroed cells WOULD carry, so choosing "zero" states its own cost.
  #    2024-25 PE port total at the shipped CPUE fill: 72,224 ("zero"), 81,160
  #    ("day_type"), 85,076 ("local_day_type", shipped). The effort totals are 45,175 /
  #    53,846 / 56,793: "zero" omits 20% of the season's effort.
  #    Re-measured against B70 on 2026-10-19 (campaign 1z.17) and D19 CLOSED 2026-10-20 (Matt:
  #    keep "local" for the CPUE fill); the ladder's R0 desk rung prints all three effort fills,
  #    so the comparison costs no MCMC.
  pe_empty_effort_stratum = "local_day_type",  # "local_day_type" | "day_type" | "zero"
  #
  # 3. WHAT AN UNSAMPLED OR SINGLETON CELL CONTRIBUTES TO THE SE (NEW 2026-09-12,
  #    CHANGE_REGISTER D21). The SE was sqrt(N^2 sd^2 / max(n,1)) with sd from the cell's
  #    own sampled days, and sd() of ONE observation is NA, replaced by 0. So a singleton
  #    cell contributed its full point estimate and no variance, and an IMPUTED cell did
  #    too: the shore all-gear effort SE was bit-identical (410) whether the fill added
  #    0, 6,240 or 7,947 effort units. Half of every component's reported effort had no
  #    uncertainty attached to it at all.
  #      "impute_aware" (SHIPPED) a singleton cell borrows its donor's spread with the
  #               divisor still 1 (the collapsed-stratum estimator standard for
  #               one-per-stratum designs: Hansen, Hurwitz & Madow 1953; Cochran 1977
  #               sec. 5A.12; Wolter 2007 ch. 2); an imputed cell carries the donor
  #               mean's own sampling variance PLUS a between-cell surrogate of one
  #               cell's worth of the donor's day-to-day spread, s^2 (1/n_donor + 1).
  #               Deliberately conservative: an imputed number should read wider than a
  #               measured one.
  #      "donor_mean_only" drops the between-cell term (s^2 / n_donor). The lower bound.
  #      "sampled_only"   the pre-2026-09-12 arithmetic, exactly. Kept so any earlier
  #               number stays reachable; every run reports effort_se_sampled_only
  #               alongside effort_se whatever this is set to.
  #    MEASURED on 2024-25 at the shipped fill, and the POINT ESTIMATE DOES NOT MOVE (all
  #    three settings give the same 85,076), so this lever is pure honesty about the
  #    interval: shore all-gear effort SE 410 -> 1,379 (1.5% -> 3.9% of the component),
  #    boat all-gear 573 -> 1,310 (5.5% -> 9.4%), shore pot-closure 238 -> 550, boat
  #    pot-closure 29 -> 79. "donor_mean_only" lands between (1,184 and 1,103 on the two
  #    all-gear components). Under the retired "zero" fill the same lever gives 1,099 and
  #    1,046, i.e. MOST of the understatement was never about imputation at all: it was
  #    the 37 and 34 singleton cells. The mean and the spread are
  #    borrowed from DIFFERENT donor levels on purpose (finest with any sampled day for
  #    the mean, finest with two or more for the spread), so this lever and lever 2 move
  #    independent things and the ladder can attribute them one at a time.
  #    NOT INCLUDED, and tracked separately as D22: the PE applies no finite-population
  #    correction anywhere. (Until B73, 2026-10-19, the PE catch had no SE at all; it has one
  #    now, pe_catch_variance().)
  pe_variance       = "impute_aware", # "impute_aware" | "donor_mean_only" | "sampled_only"
  # Which interviews the Point Estimator uses for the boat gear-per-group ratio.
  # "match_bss" (default) applies filter_incomplete_trips, matching the frame the BSS
  # learns R_G_boat from; "gear_only" is the pre-2026-09-02 behaviour, which kept an
  # interrupted trip's fully observed gear count. The two disagreed by 0.1% on the boat
  # (3.552 vs 3.550) and at most 0.7% on any component, so this is a consistency fix rather
  # than an accuracy one. See 03_R_functions/pe_gear_ratio_frame.R.
  pe_gear_ratio_arm = "match_bss",
  # min_fishing_time applies ONLY when a population's effort unit is time-denominated
  # (shore on crabber-hours / gear-hours). Under the gear-deployment unit (production for
  # both populations) hours are not in the likelihood, so the threshold only discarded
  # data (153 shore and 44 boat rows on 2024-25, mostly incomplete trips but also 18
  # shore and 14 boat complete/unlabelled trips of 0 to 0.4 h). The one guard that
  # remains under deployments is drop_unfished_zero_catch: a row with NO positive time in
  # hours_fished, crabber_hours or gear_hours AND zero catch is gear set and not yet
  # fished (pots still soaking), not a fished deployment, whatever completed_trip says.
  # Measured effect (reader, 2024-25): shore 3,597 -> 3,739 rows, complete-trip CPUE
  # 0.979 -> 0.976; boat 162 -> 184 rows, 3.26 -> 3.17; commercial/charter unchanged.
  # See apply_fishing_time_filters() in 03_R_functions/fetch_crab_data.R.
  min_fishing_time  = 0.5,            # min crabber-hours to keep an interview (TIME units only)
  drop_unfished_zero_catch = TRUE,    # deployment units: drop no-time AND zero-catch rows
  # Incomplete trips (soak-time gear not yet retrieved) read systematically low
  # (about -20% CPUE for pots/traps), biasing CPUE and hence the harvest estimate
  # low. TRUE excludes them from CPUE estimation (PE and BSS), keeping Complete +
  # NA; FALSE keeps all trips (pre-filter behavior). Missing trip_status is kept.
  filter_incomplete_trips = TRUE,

  # --- 2.8 The commercial census and the charter expansion -----------------
  # REVIEW ITEM 4 (2026-09-08, settled 2026-09-09): the commercial/charter tally is a census
  # on the days it was taken (47 of the 70 days of the 2024-25 window), and the samplers
  # are scheduled on the days the charter companies and the commercial vessels (fishing
  # as recreational) are confirmed to be operating, so the 23 days without a tally are
  # days with NO operation, not missed counts. census_expansion = "none" (shipped) makes
  # the component the exact sum over the tally days (7,884 crab on 2024-25) with the
  # unsampled days at zero; "day_type" is the 2026-09-08 expansion (unsampled days filled
  # with the sampled days' day-type mean, 11,753 on 2024-25, imputation SE 426), kept for
  # reproduction and for a season whose roster did not track operations.
  census_expansion = "none",
  # 2026-09-11 (Matt): the census-without-error statement applies to the COMMERCIAL boats.
  # The CHARTER vessels are not 100% sampled and need expansion, so the two populations now
  # have two estimators (03_R_functions/estimate_comm_charter.R):
  #   commercial  the tally is a census of the vessels; the component is the exact sum over
  #               the tally days. What is left is the per-vessel catch MEAN, a near-census
  #               sample mean (2024-25: 141 interviews on 164 vessel-trips, 86%, SE 123 =
  #               1.9%; 2025-26: 44 on 67, 66%, SE 146 = 5.5%), reported not carried.
  #   charter     an expansion over the charter TRIP frame (charter_frame below): trips x
  #               mean catch per interviewed trip, stratified by vessel, with the
  #               finite-population-corrected variance N^2 (1 - n/N) s^2 / n. 2024-25:
  #               34 trips, 20 interviewed (59%), 2,133 crab, SE 73 (3.4%).
  # census_uncertainty says which of those variances enters the port interval:
  #   "charter"  (shipped) the charter expansion only -- the commercial census is a constant
  #   "none"     neither (both reported in census_variance.csv)
  #   "sampling" all of it: the charter expansion, the commercial per-vessel mean, and the
  #              day-type imputation when census_expansion = "day_type" ("imputed_days" is
  #              still accepted as the 2026-09-08 name)
  census_uncertainty = "charter",
  # 2026-10-16 (A38, closes D44 by Matt's option (i)): HOW THE PORT TOTAL PAIRS ONE POPULATION'S FITS.
  # The pot-closure and all-gear fits of a population draw their turnover tau_bar around ONE prior
  # centre (the shore's derived I/E centre, 2.477 on 2024-25, log-SD floored at 0.10), so the
  # uncertainty they carry in it is one number; summing the two fits' draws paired at random treats
  # it as two independent ones and understates the port interval (D44: about +5% on the port SD on
  # the authoritative run; the mean of the sum is unchanged exactly). "comonotone" re-pairs each
  # listed population's components so that row j of every fit carries the same tau_bar quantile
  # (the largest component keeps its order, the others are re-indexed; bss_port_tau_coupling.R),
  # which is the bound a fully shared centre implies. "none" is the pairing every run before
  # 2026-10-16 used, bit for bit. Every run writes the port interval under both pairings to
  # port_tau_coupling.csv. The boat's two fits share the OSP/trailer calibration centre the same
  # way; add "private_boat" to the populations to pair them too (its pot-closure fit is small).
  port_tau_coupling             = "comonotone",
  port_tau_coupling_populations = "shore",
  # The charter trip roster (charter_trips.xlsx, 2024-25 on): the TRIP FRAME the charter
  # expansion runs on. charter_frame = "roster" (default) takes, per day, the larger of the
  # roster's sailed trips and the tally's charter column (the roster does not depend on a
  # sampler being in port: 8 of the 31 sailed Westport charter trips of 2024-25 fell on days
  # without a tally); "tally" uses the tally column alone, which reproduces the 2026-09-09
  # arithmetic (7,884 on 2024-25) and leaves the frame incomplete by construction. See
  # estimate_comm_charter.R.
  charter_frame       = "roster",
  # How the charter trips expand: "vessel" (shipped) strata by vessel, which matters because
  # the vessels differ (2024-25 Westport: Ultimate 70.2 crab/trip on 17 interviews, Outta
  # Line 30.7 on 3); "pooled" uses one charter mean for every trip (2,186, SE 118).
  charter_expansion = "vessel",

  # --- 2.9 The I/E streams: the day-length regression (time units only) and the I/E observation floors ---
  # The regression does NOT feed the shore turnover derivation (that reads the I/E time column
  # directly, section 2.2 above). Since 2026-09-29 (B55) it runs only when shore_effort_unit is a time
  # unit or day_length_diagnostics = TRUE: under gear-deployments no estimate reads it.
  day_length_diagnostics = FALSE,   # TRUE computes L_effective and civil twilight anyway (needs suncalc)
  use_ie_day_length = TRUE,
  ie_min_obs_for_regression = 5,
  # GR-8 (2026-07-13): minimum in-window I/E days required before the I/E likelihood is
  # allowed to bind, per component. Below this the stream is dropped and sigma_IE stays
  # prior-only (decoupled), removing the sparse-data sigma_IE funnel (only 2 in-window
  # I/E days in the shore ring-net / pot-closure fit). Set to 0 to always use whatever
  # I/E data exists. The sigma_IE prior itself is left as exponential(5) on purpose;
  # tightening it would push the shore all-gear sigma_IE (~1.07) down and force
  # possibly-unrepresentative I/E days to bind harder (see the shore-I/E diagnostic).
  ie_min_obs_shore = 3,   # shore components (both models)
  ie_min_obs_boat  = 2,   # boat components (both models since A37; boat I/E identifies tau)
  # A37 (2026-10-16, D35): the WBL boat I/E ingress counts (boat trips) as a turnover
  # observation on the boat fits, predicted (lambda_E / R_G_boat) * tau. The gear track has
  # read them since GR-7 Phase 1; the pooled track reads them since A37, so both tracks
  # follow this one key. IE_n = 0 is safe: 2024-25 has no WBL boat I/E day in the window and
  # 2025-26 one (2025-12-19), below ie_min_obs_boat, so on both seasons the fits are what
  # they were. It activates on its own as WBL boat I/E days accumulate.
  use_boat_ie      = TRUE,
  # Civil-twilight clamp. Binds only on the fallback rung and on the
  # day_length_civil_twilight diagnostic column.
  day_length_min_hours = 9.0,
  day_length_max_hours = 17.0,

  # --- 2.10 The effort covariate: NWS Small Craft Advisories on the private-boat all-gear
  #          effort process (ADOPTED 2026-09-27; CHANGE_REGISTER A30) --------------------
  # THE METHOD OF RECORD, Matt's decision after VALIDATION_CAMPAIGN Sections 1x, 1y and 1z:
  # the NWS Small-Craft-Advisory-or-higher day flag, nws_sca_any, enters the PRIVATE-BOAT
  # effort process of the ALL-GEAR sub-season as ONE season-constant term on the existing
  # K_open / X_open / B_open block (bss_opener_covariates.R; the Stan models are unchanged).
  # Nothing else: no shore term (not identified, +0.04 [-0.14, +0.21], and it doubles the
  # shore fits' divergences); not the bar-restriction tick (redundant with the archive on
  # sampled and held-out days alike); not the pot-closure sub-season (marine_hazard_gear_
  # regimes confines the term to "all_gear", so the pot-closure boat fit is covariate-free).
  #
  # EVIDENCE (2024-25). The coefficient in the boat all-gear fit is -1.16 [-1.45, -0.87], a
  # rate ratio of 0.31 on an advisory day; adequacy and the catch fit are unmoved; on held-out
  # weeks the term gains +18.9 nats on the OSP counts (3.9 paired SE) and +26.5 on both boat
  # effort streams together (2.9 SE). Under it the boat all-gear estimate is 47,319 against
  # 45,604 without (+3.8%) and the port about +1.6%; most of the change is in the winter
  # months, because the sampled boat days were advisory days more often than the unsampled
  # ones. STANDING CAVEATS: a boat term describes ALL private boats and the monthly crabbing
  # fraction cannot see a crab-specific response (D30); the winter effect is probably about
  # half the summer's (four-season desk screen, rate ratio 0.43 against 0.22), so the
  # season-constant term probably over-corrects the winter's months, while the SEASON TOTAL is
  # insensitive to that shape (the split rung M6: 47,290 against 47,319; D32).
  #
  # WHAT A RUN NEEDS. Any mode but "off" READS 04_input_files/nws_marine_hazards.xlsx and
  # STOPS if the archive does not cover the estimation window: rebuild it with
  # 04_input_files/build_nws_marine_hazards.R (network, run by hand; not part of
  # build_all_inputs.R) and commit it before a new season's run (NEW_SEASON_GUIDE.md).
  # The flag definition below is what an "advisory day" IS; change it and the term changes.
  marine_hazard_mode         = "manual",       # "off" | "auto" | "on" | "manual". "off" is the pre-2026-09-27 model.
  marine_hazard_manual_shore = character(0),   # no shore term
  marine_hazard_manual_boat  = "nws_sca_any",  # the adopted term (must be in marine_hazard_candidates_boat, 4.4b)
  # Which sub-season fits a selected term enters: "all_gear" only. c("pot_closure", "all_gear")
  # applies it to both, which is what the 2026-09-25/27 ladder rungs did (their runner sets
  # that itself; under it the pot-closure boat fit read 1,233 against 1,372).
  marine_hazard_gear_regimes = c("all_gear"),
  # the archive and the flag definition
  marine_hazard_file   = "nws_marine_hazards.xlsx",   # built by 04_input_files/build_nws_marine_hazards.R
  marine_hazard_sheet  = "data",
  marine_hazard_zones  = c(bar = "PZZ110", coastal = "PZZ156"),   # NAMED; "bar" and "coastal" feed the single-zone flags
  # SCA or higher. RB.Y / SW.Y / SI.Y are the pre-2019-12-03 rough-bar / seas / winds SCAs
  # (NWS SCN 19-83 merged them); GL.W / SR.W / SE.W / HF.W supersede an SCA.
  marine_hazard_codes  = c("SC.Y", "RB.Y", "SW.Y", "SI.Y", "GL.W", "SR.W", "SE.W", "HF.W"),
  # in effect at any moment between these local clock hours; c(0, 24) = any time that day.
  # 04:00-16:00 covers the launch decision and the counts; on 2023-11-18 to 2026-09-08 the
  # 04:00-16:00, all-day and 06:00-14:00 definitions fit the trailer counts about equally
  # (negative-binomial AIC within 4 of each other, all about 200 below the no-flag model)
  # and the 04:00-10:00 and 10:00-16:00 halves worse (by 8 and 11).
  marine_hazard_window = c(4, 16),
  marine_hazard_tz     = "America/Los_Angeles",

  # ============================================================================
  # 3. DIAGNOSTICS REPORTED BESIDE THE ESTIMATE
  # ----------------------------------------------------------------------------
  # All ON in production and none of them changes a number. Each writes a CSV or a
  # report section; each is tryCatch-wrapped in the drivers so a failing diagnostic
  # cannot abort a multi-hour fit. Turn one off only to save time on a scratch run.
  # ============================================================================

  # --- 3.1 Estimator-side diagnostics --------------------------------------
  # DIAGNOSTIC ONLY. The production estimator is unchanged (exclude, above); this
  # runs the fast design-based PE under four treatments of the incomplete trips and
  # reports what each would do, so the choice can be made on evidence rather than
  # argument. Output: sensitivity_incomplete_trips.csv + an on-page table.
  #
  #   exclude            drop them entirely from BOTH the CPUE estimate and the
  #                      gear-ratio estimates (R_G shore / gear-per-group boat).
  #                      This is what the pipeline does today.
  #   gear_only          drop their CATCH from the CPUE estimate but KEEP their gear
  #                      counts in the gear ratios. An interrupted trip's gear count
  #                      is fully observed; only its catch is truncated, so this is
  #                      the arm that answers "is option 2 already how the model
  #                      functions?" -- it is NOT: prep_bss_crab_*() derives intA
  #                      (the R_G / R_G_boat set) from the ALREADY-FILTERED interview
  #                      frame, so today an incomplete trip's gear count is discarded.
  #                      Note the PE and BSS currently DISAGREE on this: the boat PE's
  #                      gear_per_group is computed from the unfiltered interview set,
  #                      while the boat BSS learns R_G_boat from complete trips only.
  #   impute_mean_cpue   keep them, replacing their observed catch with (complete-trip
  #                      ratio-of-sums CPUE x their gear count). Expect ~0 movement:
  #                      at the pooled level a ratio-of-sums over the union returns the
  #                      complete-trip CPUE identically, so any movement is purely the
  #                      re-weighting of thin week x day-type strata toward the pooled
  #                      rate. Reported so that "no-op" is a measured result, not a claim.
  #   keep               no filter at all (the pre-v7.5 behavior).
  #
  # The diagnostic also reports the gear ratio (R_G shore / gear-per-group boat) under
  # each arm, since that -- not the CPUE -- is where the recovered interviews actually
  # bite, and a length-biased-sampling check (are intercepted trips gear-heavier?).
  diagnose_incomplete_trips = TRUE,
  incomplete_trip_arms      = c("exclude", "gear_only", "impute_mean_cpue", "keep"),
  # The pooled model's R_G prior (gear per crabber) is data-driven by default. To run
  # the R_G prior-sensitivity sweep (backlog T1.3 / critique 2), uncomment R_G_prior_mu
  # and set it to each of 1.0, ~1.28 (the empirical value), and 1.5 in turn, re-running
  # each; then compare the port totals. A tighter R_G_prior_sigma makes the prior bind
  # harder. Leave commented for production. (tau_shore/tau_boat above are the analogous
  # effort-expansion priors and are already live toggles.)
  # R_G_prior_mu    = 1.27,
  # R_G_prior_sigma = 0.3,

  # The boat catch is proportional to tau_boat (the boat deployment turnover) when tau
  # is prior-dominated, which it WAS on 2024-25 before the shared turnover (0 boat I/E days,
  # so the boat total rested on the tau_boat prior; since shared_tau with osp_scale_is_tau the
  # OSP days identify it and the projection is an upper bound). With
  # diagnose_tau_sensitivity = TRUE the gear driver PROJECTS the boat and port totals
  # across tau_sensitivity_grid in a single run (no refit), via
  # 03_R_functions/diagnose_tau_boat_sensitivity.R; it writes tau_boat_sensitivity.csv
  # plus an on-page table and states whether tau was prior-dominated (projection exact)
  # or not (projection = upper bound). (The exact multi-refit sweep,
  # 06_diagnostics/run_tau_sweep.R, is superseded and refuses to fit, B46.)
  # Default TRUE since the 2026-07-20 multi-refit sweep confirmed the projection
  # reproduces the exact result to ~0.2% (boat elasticity 1.00), so it is ~free.
  diagnose_tau_sensitivity = TRUE,
  # 2026-09-08: grid re-centred on the overlap calibration (was 0.9 to 1.8 around the
  # retired 1.2 centre). With shared_tau the boat turnover is data-identified, so the
  # projection is an UPPER bound on prior sensitivity and the diagnostic says so.
  tau_sensitivity_grid     = c(2.0, 2.4, 2.7, 3.0, 3.4),  # tau_boat_prior_mu values to project
  # Improvement 4/8 interaction: "opener" and "month_opener" stratify f by whether a
  # competing fishery was open that day (params$opener_f_dates, built by the driver from
  # opener_f_flag below). This exists because an opener EFFORT covariate and a constant f
  # actively fight each other: an MA2-halibut term makes lambda_E track the ~+32-trailer
  # halibut surge more faithfully, and a constant f then converts that surge into crab
  # effort at the same 30% rate as a closed-halibut day, which is exactly the boats we
  # know are NOT crabbing. If you switch on a boat opener covariate (below), pair it with
  # an opener-aware f or you make the bias worse, not better.
  opener_f_flag             = "ma2_halibut_open",   # opener used by the "opener" f strata
  # 2026-09-10: every workbook is BUILT from the per-season creel workbooks in
  # 04_input_files/raw/ by the builders next to them (build_all_inputs.R runs the set), and
  # every one now spans 2022-23 through 2025-26 (through 2026-09-08). Readers go through
  # read_input_workbook() (guess_max over the whole column, since early seasons leave some
  # columns blank). The effort workbook carries a qc_flag; rows with a flag in this vector
  # are held out of the counts (build_effort_combined.R lists the flags and their counts):
  effort_qc_drop    = "gear_count_from_interviews",   # Feb 2024 PFD stand-down: day totals recorded as counts; "none" keeps every row

  # --- 3.2 Fit-side diagnostics --------------------------------------------
  # Only the fit the ladder KEEPS reaches write_bss_diagnostics(), so on the 2026-09-04
  # run the biweekly and monthly rungs cost 174 minutes and left no p_loo, no Pareto k
  # and no coverage. That is the evidence a ladder exists to produce: all three rungs
  # PASSED the convergence gate, so the gate separated nothing and the adequacy
  # statistics were the only thing that could. With this on, each rung's row in
  # ar_escalation_log.csv carries them. Costs seconds to a minute per rung against a
  # multi-hour fit; only ever computed when the ladder has more than one rung.
  ar_rung_adequacy      = TRUE,

  # Three separate defects in the DIAGNOSTIC arithmetic have each forced a full multi-hour
  # re-fit to correct a file the fit itself was never wrong about. Saving the draw objects
  # the PPC reads makes such a fix a recomputation instead of a re-run. Tens of MB per fit
  # at full draws; save_ppc_draws_max thins if that is too much for a given run.
  # See 03_R_functions/save_bss_ppc_draws.R for what is and is not covered.
  save_ppc_draws        = TRUE,
  save_ppc_draws_max    = NULL,       # NULL keeps every draw, so recomputation is EXACT

  # --- 3.3 The other-fishery spillover diagnostic (pooled report only) -----
  # One consolidated daily OPEN/CLOSED calendar for Marine Area 2 finfish and coastal
  # razor-clam digs, read by 03_R_functions/prep_fishery_events.R and used by
  # diagnose_fishery_spillover.R to test whether crab effort/CPUE differs on those dates
  # (candidate day categories, like the crabbing holidays above). DIAGNOSTIC ONLY: it
  # reports associations and changes no estimate. Set the toggle FALSE to skip it.
  # razor_nearby_beaches are the beaches closest to Grays Harbor; note that in the
  # 2024-25 data Twin Harbors is open on every listed dig day, so the nearby flag
  # coincides with "any dig" that season (the report surfaces this overlap).
  # As of 2026-07-16 the combined sheet below is the ONLY source: the former per-fishery
  # workbooks (MA2-fishing-dates*.xlsx, razor-clam-dig-dates*.xlsx) are retired and
  # prep_fishery_events STOPS if this file is absent (no silent fallback).
  run_fishery_spillover_diag = TRUE,
  razor_nearby_beaches = c("Twin Harbors", "Copalis", "Mocrocks"),
  fishery_opener_dates_file = "fishery_opener_dates.xlsx", # consolidated daily calendar; required.
  fishery_opener_sheet      = "data",

  # ============================================================================
  # 4. LEVERS FOR SENSITIVITY AND EXPERIMENTS -- RARELY TOUCHED
  # ----------------------------------------------------------------------------
  # Nothing here is part of the method of record. Each is either an experiment lever
  # that bypasses a production mechanism, a feature that is built and deliberately off,
  # or a rejected alternative kept so it can be re-priced. THREE OF THESE FORCE A STAN
  # RECOMPILE when changed: razor_dig_mode, estimate_cpue_density, estimate_catch_zi.
  # If you are reading run_config.R to find out what the model does, you can stop here.
  # ============================================================================

  # --- 4.1 Per-fit overrides that bypass production routing ----------------
  # PRODUCTION VALUE IS NULL. Sets a fit's AR resolution exactly, bypassing both the
  # data-driven selector and ar_max_resolution. Scope it per population or per
  # population x sub-season: list(private_boat = "monthly"),
  # list(shore = list(all_gear = "weekly")).
  #
  # 2026-09-09 REFRAME. This began life as an experiment lever, and for one-off
  # experiments it still is one. But in the NEW-SEASON workflow it is the sanctioned
  # second half of the ladder: the ladder (ar_escalate) finds the finest resolution each
  # fit supports, and ar_force is how the user PINS a fit to a chosen rung while deciding,
  # including a rung FINER than the data-driven selector would pick, which the cap alone
  # cannot express (caps only coarsen). Once a season's resolutions are settled, move them
  # into ar_max_resolution and return this to NULL, so production reads from the cap and
  # the config self-documents; the two routes were proven to build byte-identical Stan
  # data on 2026-09-07. Keep the 2026-08-28 lesson in mind: a per-population entry reaches
  # BOTH sub-seasons of that population; scope per sub-season when you mean one.
  ar_force          = NULL,

  # Each driver merges its own params_model ON TOP of run_config, so params_model
  # WINS every key it sets, including all the per-fit sampler settings. Setting
  # bss_iter_default here therefore does NOTHING on a normal merge: the driver
  # overwrites it and the run looks like it complied. This named list is applied
  # AFTER the merge (03_R_functions/bss_sampler_override.R), accepts sampler keys
  # only, prints every change, and errors on anything else rather than dropping it.
  #   e.g. list(bss_iter_default = 5000, bss_warmup_default = 2500)
  # to give the gear track 2,500 post-warmup draws instead of its default 1,000.
  bss_sampler_override = NULL,

  # --- 4.2 The AR escalation ladder (opt-in; costs one extra fit per failed rung) ---
  # FALSE (default) = the historical behaviour above: one fit per component at the
  # resolution the coverage rule picks, capped by ar_max_resolution, and a failed
  # convergence gate falls straight back to the Point Estimator.
  #
  # TRUE = try-and-escalate. Each component STARTS AT DAILY (the finest rung, ignoring
  # ar_max_resolution) and is refit one rung coarser each time it fails the gate, and
  # STOPS at the first rung that passes. Every component therefore reports at the finest
  # resolution it can actually support, decided by that run's own sampler behaviour
  # rather than by caps hand-tuned from earlier runs. If no rung passes, the component
  # falls back to PE exactly as before. The per-attempt gate verdicts are written to
  # ar_escalation_log.csv and rendered on-page, so the ladder is auditable.
  #
  # COST, STATED PLAINLY. Every rung is a real multi-hour MCMC fit. On the 2024-25
  # config the shore pot-closure fit funnels at daily (~1,165 divergences) and the boat
  # diverged on ~100% of iterations at daily, so those two will burn one and up to three
  # extra fits respectively before settling where ar_max_resolution already puts them.
  # Expect roughly 2-3x the wall clock of a capped run (a 3-6 h run becomes 8-16 h).
  # That is the price of the guarantee; it is why this ships OFF and is a toggle.
  #
  # ar_escalate_ladder is finest-to-coarsest and may be shortened (e.g. drop "weekly")
  # to trade guarantee for runtime. ar_escalate_max_attempts caps the number of fits per
  # component regardless of ladder length.
  # ar_escalate accepts THREE shapes, so a season escalates only the components that need
  # it. Every rung is a real multi-hour fit, and two of the four components already have a
  # known answer (the shore pot closure funnelled at daily on Run 1 with 1,165 divergences;
  # the boat diverged on ~100% of iterations at daily), so escalating those from the top
  # burns known-bad fits to rediscover the caps.
  #
  #   FALSE / TRUE                    off / on for every fit
  #   c("shore")                      on for the named POPULATIONS only
  #   list(shore = "all_gear")        on for named population x sub-season pairs
  #
  # For 2024-25 the component that actually needs it is shore all-gear, so
  #   ar_escalate = list(shore = "all_gear")
  # is the cheap diagnostic setting and TRUE is the exhaustive one.
  ar_escalate             = FALSE,
  ar_escalate_ladder      = c("daily", "weekly", "biweekly", "monthly"),
  ar_escalate_max_attempts = 4,
  # ar_escalate_stop:
  #   "first_pass" (DEFAULT, and the behaviour that existed before this key) stop at the
  #      finest rung that passes the convergence gate and report it. This is the PRODUCTION
  #      rule agreed with the FW creel team: start at daily, and if a component cannot
  #      support daily, coarsen until it can. It costs one fit per failed rung and nothing
  #      extra when the first rung passes.
  #   "all_rungs" fit EVERY rung on the ladder, then report the one ar_escalate_select
  #      names. This is the DIAGNOSTIC mode, for honing in on the right resolution in a new
  #      season: it answers "how does the estimate depend on resolution" in ONE run and one
  #      output folder. It costs one fit per rung whether or not earlier rungs passed.
  #
  # ar_escalate_select, used only under "all_rungs":
  #   "first_pass"   report the FINEST rung that passed. Same answer as the production rule,
  #                  but with the whole ladder measured and logged alongside it.
  #   "narrowest_pi" among the rungs that passed, report the one with the narrowest RELATIVE
  #                  predictive interval (hi95 - lo95) / median.
  #
  # A WARNING ABOUT "narrowest_pi", because the instinct behind it is reasonable and the
  # data does not support it. On the 2026-08/09 private-boat 2x2, four cells on one track:
  #
  #     cell            catch    PI width   rel width   trailer coverage_50 (nominal 0.500)
  #     OFF x monthly  25,868      40,358      156.0%   0.538   calibrated
  #     ON  x monthly  31,008      47,671      153.7%   0.523   calibrated
  #     OFF x daily    37,359      54,769      146.6%   0.713   BROKEN
  #     ON  x daily    42,344      60,294      142.4%   0.744   BROKEN
  #
  # On RELATIVE width the two miscalibrated cells look the most precise, because a latent
  # process that absorbs observation noise reports a tighter interval than one that does
  # not. On ABSOLUTE width the calibrated cell wins, but only because catch and width are
  # nearly proportional here (the ratio is 0.64 in all four cells), so "narrowest absolute
  # interval" is close to "smallest estimate" and would systematically select the lowest
  # harvest number. Use precision to break a tie between rungs that are ALREADY adequate,
  # never to decide adequacy. That is why the default is "first_pass".
  #
  # WHAT THE GATE CANNOT SEE, stated because it bounds what this whole mechanism can do.
  # The ladder escalates on the CONVERGENCE gate, which asks whether a fit sampled. On the
  # 2026-08-31 production run every component passes it, including shore all-gear at daily,
  # so the production rule would change nothing this season. (That is exactly how it played
  # out: the 2026-09-04 ladder saw every rung pass the gate, adequacy alone separated them,
  # and weekly was adopted through ar_max_resolution rather than through this rule.) That same fit carries p_loo at
  # 35.2% of n_obs, 41 Pareto k above 0.7 and coverage_50 0.701 against a nominal 0.500,
  # all of which the gate is blind to and all of which model_adequacy.csv reports beside it.
  # If a future season wants the ladder to react to adequacy as well as to sampling, that is
  # a deliberate change to the gate, not a setting here.
  ar_escalate_stop        = "first_pass",
  ar_escalate_select      = "first_pass",
  # When escalating, should ar_max_resolution still apply as a floor on how FINE the
  # ladder may start? FALSE (default, and the point of the feature) starts at the top of
  # the ladder for every component. TRUE keeps the caps and escalates only from the
  # capped rung, which is the cheap variant: it costs no extra fits on a config whose
  # caps are already right, but it cannot discover that a cap is too coarse.
  ar_escalate_respect_cap = FALSE,

  # --- 4.3 Other-fishery opener effort covariates (BUILT, INERT) -----------
  # Generalizes the old razor-dig-only B3 term. Any opener in the consolidated calendar
  # can now enter the EFFORT model of either population as a log-additive day covariate
  # (X_open / B_open in both Stan models), with per-population candidate lists. The old
  # razor_dig_mode below still works and is implemented on top of this machinery, so a
  # razor-only run is mathematically identical to the previous B3 term.
  #
  #   "off"    no opener covariates (the historical default; K_open = 0). Posterior-
  #            identical to a pre-2026-08-25 run, and bit-identical for the gear-resolved
  #            model; the POOLED model is not bit-identical, because the retired `real B3`
  #            was an always-declared sampled dimension whose removal shifts the RNG
  #            stream. Judge a baseline run on medians and intervals within Monte Carlo
  #            error, not by diffing CSVs.
  #   "auto"   include a candidate only if the spillover diagnostic's day-type + month
  #            ADJUSTED effect on THAT population's effort series clears opener_auto_p
  #            after the multiplicity adjustment below, AND the term is identifiable in
  #            the fit's own window (>= opener_min_days days on each side).
  #   "manual" include exactly opener_manual_shore / opener_manual_boat.
  #
  # WHY THE MULTIPLICITY ADJUSTMENT IS NOT OPTIONAL. The diagnostic runs 8 effort tests
  # (4 openers x 2 populations); at a raw alpha of 0.05 about one false positive is
  # expected by chance, and the project already has a worked example of exactly that
  # failure: razor-dig -> shore effort came in at p = 0.045, was fitted as B3 in Run 3,
  # and delivered NO predictive gain (elpd_loo within 1 SE on every stream). Under the
  # default Benjamini-Hochberg adjustment over the 8 effort tests that term correctly
  # does NOT survive, while MA2 halibut -> boat trailers (p = 3.6e-06) does. Selecting on
  # a p-value from the same data that fits the term also inflates the coefficient
  # (post-selection / winner's-curse bias), so treat "auto" as a screen and confirm any
  # selected term against a covariate-free run's elpd_loo before citing it.
  #
  # READ THIS BEFORE SWITCHING ON A BOAT OPENER. Boat effort is a count of ALL private
  # boats, so an MA2-halibut term is legitimate there (it explains real variance in the
  # all-boat series) -- but the halibut boats it captures are not crabbing, and a
  # CONSTANT crabbing fraction f then converts that surge to crab effort at the same rate
  # as any other day. Fitting the surge better while multiplying it by a flat f makes the
  # boat catch MORE biased on those days, not less. Pair any boat opener covariate with
  # crab_fraction_strata = "opener" or "month_opener" (see the crab-fraction block).
  opener_covariate_mode = "off",     # "off" | "auto" | "manual"
  opener_candidates_shore = c("razor_nearby_dig"),
  opener_candidates_boat  = c("ma2_halibut_open", "ma2_salmon_open", "ma2_bottomfish_open"),
  opener_manual_shore   = character(0),
  opener_manual_boat    = character(0),
  opener_auto_p         = 0.05,      # threshold on the ADJUSTED p (see opener_auto_p_adjust)
  opener_auto_p_adjust  = "BH",      # "BH" | "bonferroni" | "none"  (over the 8 effort tests)
  opener_min_days       = 10,        # min days OPEN and min days CLOSED inside a fit's window
  # CPUE IS DELIBERATELY NOT OFFERED AN OPENER COVARIATE: all eight opener-vs-catch-rate
  # tests in the 2024-25 diagnostic came back null (p = 0.29 to 0.90). The screen above is
  # an EFFORT screen only.

  # --- 4.4 The razor-clam dig covariate (BUILT, INERT; forces a Stan recompile) ---

  # Retained compatibility switch, implemented as one column of the opener machinery
  # above. "no" = off (production default); "yes" = force razor_nearby_dig into the SHORE
  # effort model; "auto" = include it only if the adjusted shore-effort razor p clears
  # razor_dig_auto_p (RAW p, unadjusted -- the historical behaviour). Boat fits and
  # inactive runs get no razor column, so the term stays absent rather than decoupled.
  # Run 3 disqualified razor-dig B3 (no elpd gain); keep off unless deliberately
  # re-testing. Setting BOTH razor_dig_mode != "no" and a razor candidate under
  # opener_covariate_mode is de-duplicated (one column, no double counting).
  # RE-COMPILES the Stan model.
  razor_dig_mode   = "no",       # "no" | "yes" | "auto"
  razor_dig_auto_p = 0.05,     # auto-mode significance threshold (adjusted shore-effort p)

  # --- 4.4b Marine hazard effort covariates: the EXPERIMENT SURFACE behind section 2.10
  #          (the screen, the candidates, the bar tick's imputation, the season split) ----
  # The adopted term itself, its mode and its flag definition are METHOD keys and live in
  # section 2.10. This block keeps what the ladders vary: the candidate lists `auto` / `on`
  # consider, the screen's thresholds, the bar-restriction imputation, and the season-split
  # months. Nothing here changes a production run under the shipped `manual` mode except
  # marine_hazard_candidates_*: a manual term must be OFFERED (in its population's candidate
  # list) to be applied, which is why the shore list is empty (decision 2026-09-27).
  #
  # WHAT FOLLOWS is the design and the run history that led to 2.10.
  # Two day covariates for the EFFORT process, riding on the same K_open / X_open / B_open
  # block as the opener covariates above (one more column each; NEITHER Stan model changes,
  # and "off" builds the Stan data it built before this block existed):
  #
  #   nws_sca_any        an NWS Small Craft Advisory OR a gale / storm / hazardous-seas /
  #                      hurricane-force warning was in effect for the Grays Harbor Bar zone
  #                      (PZZ110) or the coastal waters zone off Westport (PZZ156) at any
  #                      moment of the local window below. From the NWS VTEC archive in
  #                      04_input_files/nws_marine_hazards.xlsx (Iowa Environmental Mesonet;
  #                      built by 04_input_files/build_nws_marine_hazards.R), so it is KNOWN
  #                      ON EVERY DAY, sampled or not, which is what a covariate on a daily
  #                      latent process needs. nws_sca_bar / nws_sca_coastal are the
  #                      single-zone variants; one NWS definition per population at most.
  #   bar_restriction    the samplers' "Bar Restrictions" tick (sampler_shifts.xlsx
  #                      special_conditions): a USCG closure of the bar to recreational
  #                      vessels (33 CFR 165.1325), which no NWS product records. OBSERVED
  #                      ON SAMPLED DAYS ONLY, from the day the option first appears on the
  #                      form (detected: 2023-11-18); on an unsampled day it is IMPUTED as an
  #                      expected value (bar_restriction_impute). The unsampled-day
  #                      contribution of this term therefore rests on the archived advisories
  #                      and on a plug-in approximation (bss_marine_hazard_covariates.R header),
  #                      not on an observation.
  #
  # WHY THESE ARE NOT THE WEATHER MODULE THAT WAS REMOVED (A29). That module screened
  # CONTINUOUS weather and tide and excluded them on its own evidence. An advisory is the
  # categorical product a skipper reads before deciding to go, issued for the bar the boats
  # cross. Offline screen on 2023-11-18 to 2026-09-08 (2026-09-25, negative-binomial GLM on
  # the 1,000 launch trailer counts after season, month and weekend/holiday): SCA-or-higher
  # in the 04:00-16:00 window, rate ratio 0.25 [0.21, 0.30]; the bar tick adds about 0.67
  # beyond every archived NWS product (the project note of the same date); on the 2,117
  # dock gear counts the SCA rate ratio is 0.74 [0.67, 0.82]. Within the single 2024-25
  # window, after day type and month, the screen below finds the boat effect (0.29) and
  # not the shore one (0.905, p 0.25). Whether either EARNS a term in the BSS is measured by
  # 06_diagnostics/run_marine_hazard_batch_2026-09-25.R (baseline / SCA / bar / both /
  # auto, paired effort-stream elpd against the baseline).
  # THAT LADDER RAN 2026-09-25/26 (VALIDATION_CAMPAIGN.md Section 1x). "off" is bit-identical
  # to the R4 render. Boat SCA: identified at 8 SE (B_open -1.16 [-1.45, -0.87], rate ratio
  # 0.31), adequacy and catch unmoved, +7.6 nats on the trailer stream at 1.46 paired SE, so
  # short of the +2 SE the rule asked for; boat all-gear +3.4 to +3.8%, port +1.4 to +1.6%
  # (UP: the sampled boat days were advisory days more often than the unsampled ones). Shore
  # SCA: not identified, doubles the shore fits' divergences; do not adopt. Bar tick beyond
  # the archive: 0.70 [0.49, 1.00], +0.3 nats; redundant with the archive for the model.
  # NOTHING ADOPTED under the pre-committed rule at that read (the mode shipped "off" until
  # 2026-09-27; section 2.10 now ships the adopted term). What decided it is the
  # unsampled-day interpolation, and its test is 06_diagnostics/run_marine_block_cv_2026-09-26.R
  # (B39). THAT RAN 2026-09-26 (Section 1y): on held-out weeks the boat SCA term gained +18.9
  # nats on the OSP counts (3.9 paired SE), +7.9 on the trailer counts (1.2 SE), +26.8 on both
  # together (2.9 SE); the bar tick added nothing beyond the archive. The clause as written
  # asked each stream separately and was under-powered for the trailer stream (its paired SE
  # is 6.6 nats, so it needed +13; C row). The winter, where the term moves the boat estimate most (+29% January), has
  # trailer counts only and is untested either way; the four-season trailer record, screened
  # on the desk (06_diagnostics/desk_sca_season_split_2026-09-27.R), puts the winter effect at
  # 0.43 against 0.22 for the rest, so a season-constant term probably over-corrects the winter
  # (D32; the season-split candidates and rung M6 were its test in a fit, B41). M6 RENDERED
  # 2026-09-27 (Section 1z): the winter coefficient -0.59 [-1.24, +0.06] is not identified
  # (rule 9 branch a), the rest coefficient -1.26 [-1.56, -0.95] is, the two differ at 1.8
  # independence-approximate SE, and the split leaves the boat total where the constant term
  # put it (47,290 against 47,319) while halving the winter months' correction (January +15%
  # against +29%). Matt's decision (2026-09-27): the CONSTANT term, boat all-gear only, the
  # keys below. The pot-closure boat fit under the constant term (M2: 1,233 against M1's
  # 1,372, the coefficient -0.85 [-1.32, -0.38]) is NOT adopted: marine_hazard_gear_regimes.
  #
  #   "off"     nothing is read; no covariate (production until 2026-09-27; now the
  #             pre-adoption model, the marine ladder's M1).
  #   "auto"    each candidate enters a population's effort model only if its quasi-Poisson
  #             day-type + month adjusted effect on THAT population's sampled daily counts
  #             clears marine_hazard_auto_p after the multiplicity adjustment over the
  #             marine family (every candidate x population offered; 3 tests as shipped),
  #             AND it is identifiable in the fit's window (opener_min_days each side).
  #             A screen, not a verdict (see bss_opener_covariates.R): confirm against the
  #             batch runner's paired elpd before citing a selected term.
  #   "on"      every candidate enters, no screen (the toggle).
  #   "manual"  exactly marine_hazard_manual_shore / marine_hazard_manual_boat.
  # Any mode but "off" STOPS on a missing archive, or one that does not cover the
  # estimation window, rather than running without the covariate that was asked for.
  #
  # TWO THINGS TO HOLD when a BOAT term is on. (1) Boat effort is ALL private boats: if
  # crabbing boats respond to an advisory differently from the finfish boats (a bay crabber
  # does not cross the bar; a salmon boat must), the crabbing fraction f differs on those
  # days and the monthly f cannot see it; not measured (CHANGE_REGISTER D30). (2) A
  # covariate on the daily process changes the interpolation across the unsampled days,
  # which is the part observation-level LOO cannot test (D31); the block cross-validation
  # that can is B39, run 2026-09-26 (Section 1y), and it could see the spring-to-autumn
  # weeks and not the winter ones (D32).
  # THE METHOD KEYS (marine_hazard_mode, _manual_shore, _manual_boat, _gear_regimes, and the
  # flag definition) live in section 2.10. What stays here is the experiment surface:
  marine_hazard_candidates_shore = character(0),   # decision 2026-09-27: no marine term is offered to the shore, in any mode
  marine_hazard_candidates_boat  = c("nws_sca_any", "bar_restriction"),   # what "auto" / "on" would consider; "manual" (2.10) names its term
  marine_hazard_auto_p           = 0.05,      # threshold on the ADJUSTED p
  marine_hazard_auto_p_adjust    = "BH",      # "BH" | "bonferroni" | "none" (over the marine family)
  # B41 (2026-09-27, for D32): the any-zone flag is also offered SPLIT BY SEASON as two further
  # candidates, nws_sca_any_winter (days in these months) and nws_sca_any_rest (every other
  # day); they sum to nws_sca_any and count as ONE NWS definition. Offered, not in the candidate
  # lists above, so `auto` is unchanged; the ladder's M6 rung names them under `manual`.
  # December to February: the part of the all-gear window the OSP counts do not cover, so the
  # "rest" coefficient is the one the block cross-validation can test, and both terms keep
  # some 50 flagged days in the 2024-25 window. SEASON-DERIVED in the sense that a season whose
  # storms run into March may want c(12, 1, 2, 3); read the flag counts the prep prints. If the
  # pair is ever on in production: opener_design_matrix() drops a column with fewer than
  # opener_min_days flagged days in a fit's window, after which that window's winter advisory
  # days are scored as ordinary days under the rest term (intended in the pot-closure window,
  # silent in a calm winter), so read the "Effort day covariates" line the prep prints.
  marine_hazard_winter_months    = c(12, 1, 2),
  # bar_restriction on unsampled days: "nws" = the expected value from a logistic regression
  # of the observed tick on the bar-zone SCA, the coastal SCA and a winter (Oct-Mar)
  # indicator, fitted on every observed day in the shifts workbook (falls back to "mean"
  # with a note if it cannot be fitted); "mean" = the window's observed rate.
  bar_restriction_impute      = "nws",        # "nws" | "mean"
  bar_restriction_field_start = NULL,         # NULL = detect the option's first appearance on the form

  # --- 4.5 Structural alternatives, tried and not kept ---------------------
  # B2_C (holiday CPUE effect, analogous to the effort B2) is ALWAYS on now (effort had
  # weekend + holiday terms, CPUE previously had only weekend). estimate_cpue_density adds
  # an OPTIONAL same-day-effort density-dependence term (gamma_C) to CPUE; it couples the
  # CPUE and effort processes, so it is OFF by default and should be validated on a test
  # fit first. RE-COMPILES the Stan model.
  estimate_cpue_density = FALSE,
  # --- Model-specific toggles (centralized here; each is read only by its own
  #     model and ignored by the other, so they are safe to keep in one list) --
  collapse_mu_hier           = FALSE, # (pooled) force the level-hierarchy collapse on a fit
                                       #   with MORE than one section (POOL-4 lever). Since T2.5
                                       #   (2026-09-29) the pooled Stan collapses it by itself when
                                       #   S == 1, which is every production fit, so this changes
                                       #   nothing as shipped. Accepts a per-population named list,
                                       #   e.g. list(private_boat = TRUE).
  # >>> THE ONE KEY IN THIS SECTION THAT IS PART OF THE METHOD OF RECORD (A31, ADOPTED). It sits
  # >>> here beside collapse_mu_hier, its older sibling, and is NOT a rejected alternative.
  # A31 / T2.5 (2026-09-29; D33): with ONE section the level hierarchy
  # mu = mu_mu + sigma_mu * eps_mu is unidentified (only the sum enters the likelihood), and
  # its funnels are what the shore all-gear divergences sat on. "both" collapses the effort
  # AND the CPUE level (mu = mu_mu) on every S == 1 fit, the gear-resolved model's structure
  # since v6.0; "effort" collapses the effort level only; "none" restores the pre-A31 pooled
  # model exactly (to price the change or reproduce an earlier run). "both" ships because
  # "effort" alone left the CPUE funnel: the shore all-gear fit at the shipped init_r = 0.5
  # was 4.7% divergent under "effort" and 0.07% under "both" (CHANGE_REGISTER A31 has the
  # table, and the one cost: a short pot-closure fit's CPUE level can mix slowly at a rare seed
  # without moving its total). Stan data, so changing it recompiles nothing.
  mu_hier_collapse_single    = "both",     # (pooled) "both" | "effort" | "none"
  estimate_B1_C              = TRUE,   # (gear-resolved) weekend/holiday CPUE effect B1_C.
                                       #   TRUE matches the pooled model; FALSE drops B1_C
                                       #   from the likelihood (v5.4 behavior).

  # ============================================================================
  # 5. GEAR-RESOLVED MODEL ONLY
  # ----------------------------------------------------------------------------
  # Read by crab_bss_gear_resolved.stan and its driver; the pooled model ignores every
  # key in this section. The gear-resolved track is the CROSS-CHECK, not the headline
  # estimator. Its render of this file as shipped is B101's cross-check
  # (05_output/20261209/gear-type-CPUE-model-2024-25-223741), 84,906, -0.14% against the
  # authoritative pooled run at the port. Before it: -0.29% (B99), -0.35% (B89), -0.25% (B70), -0.27% (B67), -0.03% (B65),
  # and -0.53% when D3 and D6 were adopted (A32, 2026-10-02: the authoritative batch's stage D6,
  # 05_output/20260930/gear-type-CPUE-model-2024-25-AB-D6-gear-matched-zi); before that -1.44%
  # (stage A's gear render) and -1.29% (B50, 2026-09-28).
  # ============================================================================
  gear_resolved_G            = FALSE, # (gear-resolved) GR-7 Phase 1. FALSE = production G = 1
                                       #   (gear split by PE apportionment). TRUE turns on genuine
                                       #   per-gear CPUE for SHORE fits (Option A1): only single-gear
                                       #   interviews feed a gear-specific CPUE, multi-gear trips form
                                       #   "Mixed", effort is split across gears by the pi_gear shares.
                                       #   Boat stays G = 1 (Pot-dominated; Phase 0). Changes shore
                                       #   inference, so validate by run. See
                                       #   07_documentation/development_notes/GR-7-per-gear-CPUE-design.md
  gear_share_dirichlet       = FALSE, # (gear-resolved) GR-7 Phase 2. FALSE = the gear split is the
                                       #   fixed pi_gear point estimate (Phase 1; output unchanged).
                                       #   TRUE replaces it with a Dirichlet posterior
                                       #   pi_gear ~ Dirichlet(alpha0_gear + weighted interview counts)
                                       #   per period x day_type, so share-sampling uncertainty widens
                                       #   the per-gear catch total C_sum_gear (C_sum is untouched).
                                       #   Requires gear_resolved_G = TRUE; inert (forced off) at G = 1.
  alpha0_gear                = 1.0,    # (gear-resolved) GR-7 Phase 2 Dirichlet concentration floor.
                                       #   1.0 = a flat (uniform) prior added to the counts; smaller
                                       #   (e.g. 0.5) lets sparsely-sampled period x day_type cells
                                       #   concentrate more on their observed gear, larger regularizes
                                       #   toward an even split. Only used when gear_share_dirichlet.
  # --- D3 (2026-09-13): the gear track's AR PERIOD, which is the lever the cap is not ----
  # Production ships ar_adaptive = FALSE, so the gear-resolved driver passes
  # fixed_resolution = ss$period_bss and ar_max_resolution$gear_resolved is DORMANT. Until
  # 2026-09-13 period_bss was a literal inside build_subseasons.R with no configuration
  # surface, so CHANGE_REGISTER D3 ("the gear track's shore cap is still monthly") named a
  # key that does nothing. These were the real values, and until A32 (2026-10-02) they
  # shipped at exactly the literals they replaced, so every committed gear run before it is
  # reproduced byte for byte by the flat form.
  #
  # (The 2026-09-13 state, kept for the record; D3 CLOSED 2026-10-02, A32, below.) D3 WAS
  # OPEN. The pooled shore all-gear fit is at WEEKLY; this track was at MONTHLY, which
  # is most of the -1.39% cross-track gap (at a common monthly resolution the two tracks
  # agree to 0.08%, the strongest agreement the cross-check has produced). Do NOT copy the
  # pooled value across on the strength of symmetry alone, but note that the reason usually
  # given for NOT copying it is WRONG under the shipped configuration. CHANGE_REGISTER D3
  # and adoption-review-2026-09-08.md both say the gear shore fits carry per-gear CPUE at
  # "G = 5", so their likelihood is thinner per gear type and they may need a coarser
  # period. gear_resolved_G ships FALSE, and prep_bss_crab_gear then collapses the
  # Stan-facing gear dimension and prints "4 gear types qualify; G = 1 this run". Measured
  # 2026-09-13 on the real 2024-25 shore all-gear data: G = 1, and the committed 20260911
  # R5 render was fitted the same way. So the two tracks fit the SAME latent dimension,
  # P_n x S, the count in the claim is wrong as well as its consequence (four gear types
  # qualify, not five), and the caution only becomes true if gear_resolved_G is turned on,
  # which is GR-7 Phase 2 and a different decision. The run that settles D3 is
  # 06_diagnostics/run_gear_ar_zi_2026-09-13.R, which ladders this key and reports adequacy
  # per rung. Recognized values: "daily", "weekly", "biweekly", "month"/"monthly".
  # TWO SHAPES, and since A32 the per-population one ships (the flat one until then). 2026-09-14: the first D3 ladder proved the flat
  # form cannot answer the question, because period_bss belongs to the SUB-SEASON and a
  # sub-season holds BOTH populations, so moving it moved the boat all-gear fit as well
  # (+18.1% monthly to weekly, against +3.3% for the shore). The pooled track fits shore
  # all-gear at WEEKLY and boat all-gear at MONTHLY via its per-population cap; the gear
  # track had no way to express that. Per-population form, resolved by
  # 03_R_functions/bss_gear_period.R in the gear driver.
  #
  # 2026-10-02: ADOPTED (D3, with D6; CHANGE_REGISTER A32, VALIDATION_CAMPAIGN 1z.10). The
  # shore at the pooled caps, the boat at the periods the flat form gave it, so exactly one
  # fit moves against the old gear track (shore all-gear, monthly to weekly). The evidence is
  # the authoritative batch (06_diagnostics/run_authoritative_batch_2026-09-29.R):
  #   * ALONE, at the shipped bss_seed (20260619), it TRAPPED a chain in the shore all-gear
  #     fit (chain 1: 1,546 of 2,000 draws divergent, R-hat 2.2 on mu_mu_C and the weekly
  #     omega_C, divergences at high phi_C), so that fit fell back to its PE. At seed
  #     20260620 (D3R) every gate passed. Renders are reproducible (B38), so adopting it
  #     alone would have reproduced the failure in every cross-check.
  #   * WITH the gear-track zero-inflated catch (catch_zi_tracks, section 2, D6) it passed
  #     at BOTH seeds: 4 and 10 divergent draws of 8,000, R-hat <= 1.0002, no stuck chain.
  #   * Two seeds per configuration is thin evidence. If a new season's gear shore all-gear
  #     fit traps a chain at weekly, that is this item reopening, not bad luck.
  # The flat form (list(all_gear = "month", pot_closure = "biweekly")) is the gear track
  # before 2026-10-02 and reproduces 05_output/20260930/gear-type-CPUE-model-2024-25.
  gear_period_bss            = list(shore        = list(all_gear = "weekly", pot_closure = "biweekly"),
                                    private_boat = list(all_gear = "month",  pot_closure = "biweekly")),

  ar_adaptive                = FALSE,  # (gear-resolved) FALSE preserves the fixed periods
                                       #   from gear_period_bss (above, per population since
                                       #   A32) EXACTLY. TRUE hands AR choice to the data-driven
                                       #   selector; that is inference-changing, so validate first.
  loo_effort_unit_comparison = FALSE   # (gear-resolved) TRUE restricts interviews to the common
                                       #   valid-denominator subset for a legitimate cross-unit
                                       #   elpd_loo comparison. FALSE for a production run of the
                                       #   chosen unit (the comparison is done).
  # (use_boat_ie moved to section 2.9 on 2026-10-16, A37: both tracks read it now.)
)

# 2026-11-27 (B90): a key set twice is decided silently by its FIRST copy (`run_config$key` returns
# the first match), so a window block pasted with its own run_tag under the one in section 1.1 would
# file a 2025-26 run under the 2024-25 tag, and a second copy of any other key would simply not apply.
# Stop instead. A file with each key once is unaffected.
if (anyDuplicated(names(run_config))) {
  stop("run_config.R sets a key more than once: ",
       paste(unique(names(run_config)[duplicated(names(run_config))]), collapse = ", "),
       ". Keep one copy of each key (run_tag lives in section 1.1).", call. = FALSE)
}

# =========================================================================== #
