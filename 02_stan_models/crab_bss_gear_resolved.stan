// -----------------------------------------------------------------------------
// Part of Coastal-Rec-Crab-BSS: recreational Dungeness crab creel estimation
// for Grays Harbor / Westport (WDFW).
// Copyright (C) 2024-2026 Washington Department of Fish and Wildlife.
//
// Adapted from CreelEstimates, the WDFW freshwater creel estimation framework:
//   https://github.com/dfw-wa/CreelEstimates   (licensed GPL-3.0).
// Substantial portions of the methodology, structure, and R/Stan code originate
// in CreelEstimates and remain (C) their authors under GPL-3.0; changes for
// recreational crab are by WDFW.
//
// This program is free software: you can redistribute it and/or modify it under
// the terms of the GNU General Public License, version 3, as published by the Free
// Software Foundation. It is distributed WITHOUT ANY WARRANTY; without even the
// implied
// warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
// General Public License for more details. You should have received a copy of
// the GNU General Public License along with this program (see the LICENSE file);
// if not, see <https://www.gnu.org/licenses/>.
// -----------------------------------------------------------------------------
// =============================================================================
// Gear-Resolved CPUE Crab Creel Model - Configurable Effort Units
// (crab_bss_gear_resolved.stan)
//
// CPUE STRUCTURE: the model is WRITTEN for one CPUE process per gear type.
//   mu_C is a [G, S] matrix and each gear g carries its own hierarchical mean
//   mu_mu_C[g]; the AR(1) deviations omega_C run over G*S with a Cholesky
//   correlation across the gear-by-section blocks, and the interview catch
//   likelihood is indexed by each interview's gear type (gear_IntC).
//
//   AS CURRENTLY DRIVEN, HOWEVER, G = 1 AND THIS MACHINERY IS INERT: the model
//   behaves as a pooled-CPUE model with a gear dimension of length one, and
//   gear-type catch is apportioned after the fact by the R driver's point
//   estimator rather than carrying posterior uncertainty. See the
//   "G (GEAR DIMENSION)" block below before changing G.
//
// BOAT EFFORT STATE VARIABLE
//   lambda_E represents GEAR IN THE WATER (shore: crabbers, via R_G; boats: gear,
//   via R_G_boat). Trailer obs: T_I ~ neg_binomial_2(lambda_E / R_G_boat, r_E),
//   so lambda_E / R_G_boat is the number of boat groups present.
//
//   HISTORY: an earlier formulation expanded boat effort as crabber-hours with a
//   civil-twilight day length, which was a unit mismatch. It was replaced by
//   gear-hours with L = 24 (gear assumed to soak continuously). That is ALSO
//   wrong, for a different reason: see the F2 block below. Boat effort is now
//   measured in gear DEPLOYMENTS and L is the turnover tau, not 24 hours.
//
// F2: BOAT EFFORT IS MEASURED IN GEAR DEPLOYMENTS, NOT GEAR-HOURS
//   The 2024-25 interviews show that boat catch is NOT linear in soak time:
//   binned by hours-per-gear, crab per gear-HOUR falls 43x (2.88 -> 0.068) while
//   crab per GEAR per trip rises only 1.8x across a 64x soak range. A log-log fit
//   over 1,532 interviews gives crab_per_gear ~ h^0.133, i.e. pots saturate and
//   soak time is nearly irrelevant. Modelling c ~ NB2(lambda_C * gear_hours)
//   therefore forces a 43x gradient onto one constant, and with r_C ~ 0.8 the NB2
//   behaves multiplicatively and drags lambda_C toward mean-of-ratios. The
//   2026-07-09 run inflated boat catch to 155,038 versus ~90,700 from two
//   independent soak-free expansions.
//
//   The model now uses, for boats:
//     h[a]  = number_of_gear      (deployments in that interview)
//     L[d]  = tau                 (deployment turnover: trips per present group
//                                  per day; a PARAMETER with a lognormal prior,
//                                  identified by boat I/E ingress counts when
//                                  available)
//     E     = lambda_E * tau      (gear deployments per day)
//     lambda_C = crab per gear deployment  (stable: 4.0-7.6 across all soaks)
//
//   Shore now MATCHES, since v7.7 / POOL-7: lambda_E = crabbers observed through R_G,
//   h = number_of_gear, L = tau_shore, a dimensionless turnover (2.477 derived on 2024-25),
//   estimated as a parameter. No day length appears in the production expansion.
//   (This block said "Shore is unchanged: crabber-hours, L = the I/E derived EFFECTIVE day
//   length in hours" until 2026-09-12. It is the block this file's header and
//   02_stan_models/README.md send readers to for the effort-unit rationale, so the stale
//   version was the first thing a reader met.)
//
// G (GEAR DIMENSION) -- READ THIS BEFORE USING THIS MODEL
//   The structure supports G > 1 (per-gear mu_C, per-gear mu_mu_C, AR over G*S,
//   gear_IntC indexing). GR-7 Phase 1 (2026-07-20, VALIDATED) wires this up as Option A1:
//     * EFFORT is a SINGLE process (one level per section: mu_E is [1,S], omega_E
//       runs over S), split across gears by the DATA offset O[d,s,g] = pi_gear
//       share (columns sum to 1 over g). The effort observations Gear_I / T_I / IE
//       are therefore modelled against the TOTAL, sum_g lambda_E[.,g] = the level.
//     * CPUE is PER GEAR (mu_C[g], omega_C over G*S), identified by each gear's
//       single-gear interviews via gear_IntC. O is NOT applied to lambda_C (the
//       share belongs to effort only; applying it to both would square it).
//   Per-gear catch = level * pi_gear[g] * E_scale * L * lambda_C[g], and
//   sum_g C_sum_gear == C_sum by construction. Because G*S == S at G = 1, ALL of
//   the effort restructuring is behavior-neutral for the G = 1 production path;
//   the driver only raises G (shore, via gear_resolved_G) once pi_gear feeds O.
//   r_C and sigma_eps_C stay shared scalars across gears (a Phase 1 choice; a
//   per-gear overdispersion is a later refinement).
//
//   GR-7 Phase 2 (2026-07-20, gear_share_dirichlet toggle) adds share-sampling
//   uncertainty on the gear split. Phase 1 treats the effort share O[d,s,g] as a
//   fixed DATA offset (a point estimate of pi_gear from interview counts). Phase 2
//   optionally replaces it with a PARAMETER pi_gear ~ Dirichlet(alpha0_gear +
//   n_weighted_gear) per (BSS period, day_type), so the fact that the shares are
//   themselves estimated from finite interview counts flows into the per-gear catch
//   total C_sum_gear. pi_gear enters NO likelihood term (the effort observations sum
//   over gear, and O's columns sum to 1 over gear), so its posterior is exactly that
//   Dirichlet: it neither pulls on the effort/CPUE parameters nor changes C_sum; it
//   only widens the split of that total across gears. gear_share_dirichlet = 0
//   (default) restores the fixed-offset Phase 1 behavior with byte-identical output,
//   and the R driver forces it to 0 whenever G = 1, where a 1-simplex is degenerate.
//
// 2026-09-08 (review item 1B): the crabbing fraction f becomes DYNAMIC under
//   crab_fraction_dynamic = 1 (a logit random walk across chronological strata, observed
//   per day by the sampler boat contacts and by OSP's crabbing-only column through
//   f x (1 - combo_c)); the Phase 3 / improvement 8 construction stays, gated on
//   crab_fraction_dynamic = 0, as the control. Mirrors crab_bss_pooled.stan exactly.
//
// Holiday effect B2 separates holiday effort from regular weekends.
// Effort: log(lambda_E) = mu + omega + B1*weekend + B2*holiday
//
// PORTED FROM THE POOLED MODEL (parity work):
//   B1.3  Non-centered AR(1) initial state. omega_*_0 = stationary_SD * raw with
//         raw ~ std_normal(), replacing the centered
//         omega_*_0 ~ normal(0, sqrt(sigma_eps^2 / (1 - phi^2))). Reproduces the
//         same prior exactly while removing the funnel. Inference-preserving.
//
//   B1.5  Effort-count overdispersion marginalized to neg_binomial_2. The former
//         Poisson-Gamma mixture (per-observation latent eps_E_H_obs ~
//         Gamma(r_E, r_E)) is integrated out analytically, giving identical mean
//         and variance with r_E = 1 / sigma_r_E^2 unchanged. Removes n_effort_obs
//         latent parameters and their funnel. n_effort_obs is retained in the
//         data block for R-interface compatibility only; it is unused here.
//
//   B1.8  C_expected_sum: deterministic expected-catch total. The scale-aware
//         convergence gate (03_R_functions/bss_convergence_gate.R) tests whether
//         divergent draws move this total, so it must not carry the Poisson
//         predictive noise that C_sum does.
//
//   log_lik_gear / log_lik_trailer / log_lik_catch: pointwise log-likelihood for
//         PSIS-LOO (loo package) and Pareto-k influence diagnostics. Empty when a
//         stream is absent (trailer for shore, gear for the boat).
// =============================================================================

data {
  int<lower=1> D;
  int<lower=1> G;
  int<lower=1> S;
  int<lower=1> P_n;
  array[D] int<lower=1> period;
  vector<lower=0,upper=1>[D] w;
  vector<lower=0,upper=1>[D] holiday;
  // A36 (2026-10-16): the Saturday/Sunday split of the weekend EFFORT effect, mirroring
  // crab_bss_pooled.stan (the comment there). sunday_split = 1 adds the Sunday increment B1_sun
  // to the shared effort level; sunday[d] is the calendar Sunday. sunday_split = 0 is bit-identical.
  int<lower=0,upper=1> sunday_split;
  vector<lower=0,upper=1>[D] sunday;

  // improvement 4 (2026-08-25): OTHER-FISHERY OPENER EFFORT COVARIATES, mirroring
  // crab_bss_pooled.stan. K_open = 0 reproduces the pre-2026-08-25 effort process
  // EXACTLY (no parameter, no term). The gear-resolved effort mean is a single shared
  // level split across gears by O, so the opener covariates attach to that shared
  // level, not per gear.
  int<lower=0> K_open;
  // Passed FLAT (column-major, length D * K_open) rather than as a matrix, so the data
  // block never contains a zero-extent container: rstan marshals a zero-length vector
  // reliably (the same pattern the empty effort streams already use), whereas a D x 0
  // matrix is an unnecessary edge case. Rebuilt as a matrix in transformed data.
  vector[D * K_open] X_open_flat;

  // 5b/F2: the per-day effort expansion factor L.
  //   shore: effective day length in HOURS (I/E-derived L_mu).
  //   boat : tau, the deployment TURNOVER (dimensionless), prior-centred on
  //          L_data and identified by boat I/E ingress counts when present.
  // When estimate_L = 1, L is a PARAMETER with a lognormal prior centred on
  // L_data with log-scale SD L_prior_sigma, so its uncertainty propagates into
  // the posterior instead of being asserted as known.
  vector<lower=0>[D] L_data;
  int<lower=0, upper=1> estimate_L;
  // ---------------------------------------------------------------------------
  // improvement 2.1 (2026-08-27): SHARED TURNOVER.
  //
  // shared_tau = 0 (the RETIRED per-day form; production ships 1 since 2026-09-01) keeps
  // the historical parameterization exactly: L is D
  // INDEPENDENT per-day draws, L[d] = L_data[d] * exp(L_prior_sigma[d] * L_raw[d]), each
  // anchored on its own prior centre with nothing pooling information across days.
  //
  // That is a real limitation, not a stylistic one, and the 2026-08-26 ladder measured it.
  // Because no shared parameter exists, an observation stream covering a SUBSET of days
  // cannot move the season-level turnover no matter how large it is:
  //   * shore, 4 in-window I/E days out of 289 -> season median L 1.6998 against a prior
  //     centre of 1.7000. The 2026-08-25 claim that the fixed I/E stream would inform
  //     tau_shore was retracted on this evidence.
  //   * boat, 148 OSP days out of 289 under the production osp_scale_is_tau = 1 -> median
  //     1.201 against a prior centre of 1.200, only 26 days narrowing below 90% of prior
  //     width, while the OSP/trailer overlap calibration puts the real turnover at 2.0-3.0
  //     and the Phase-1 free kappa_OSP sat at 3.15. That ~2.5x conflict is absorbed by the
  //     OSP overdispersion (r_OSP ~ 1.6) instead of moving L, and shows up independently as
  //     a boat trailer PIT mean of 0.42 against a nominal 0.50.
  // Since osp_scale_is_tau roughly DOUBLES the private-boat harvest, the size of that
  // doubling is currently set by the tau prior rather than by the OSP data.
  //
  // shared_tau = 1 replaces the D anchors with ONE estimated level:
  //     L[d] = tau_bar * exp(shared_tau_sigma * L_raw[d])
  //     tau_bar ~ lognormal(log(shared_tau_prior_mu), shared_tau_prior_sigma)
  // so every observed day informs one common turnover, and shared_tau_sigma carries the
  // day-to-day spread. shared_tau_sigma is DATA, not a parameter: the question this is meant
  // to answer is where the shared LEVEL goes, and estimating the spread at the same time
  // makes the two trade off against each other on a series where most days are unobserved.
  // Estimating it is a deliberate later step, not a default.
  //
  // Only meaningful when L is a TURNOVER. Under a time-denominated shore unit L_data is the
  // per-day L_effective regression and a single shared level would discard real day-to-day
  // structure; the R side refuses to set shared_tau = 1 in that case.
  int<lower=0, upper=1> shared_tau;
  real<lower=0> shared_tau_prior_mu;      // prior centre for tau_bar (= the old L_data level)
  real<lower=0> shared_tau_prior_sigma;   // log-scale SD of that prior
  real<lower=0> shared_tau_sigma;         // fixed day-to-day log-scale spread around tau_bar
  // D57 (B98, 2026-12-09): whether the day deviation around the shared level has MEAN ONE.
  //   0  L[d] = tau_bar * exp(shared_tau_sigma * L_raw[d]): tau_bar is the MEDIAN day's turnover and
  //      a day no observation reaches has expectation tau_bar * exp(shared_tau_sigma^2 / 2), so the
  //      season's effort sits above tau_bar by that factor (1.1% at 0.15, 6.3% at 0.35; measured on
  //      the authoritative fits at 1.011, the mechanism D49 found for the per-day draws). The model
  //      of every render before this switch, bit for bit.
  //   1  L[d] = tau_bar * exp(shared_tau_sigma * L_raw[d] - shared_tau_sigma^2 / 2): tau_bar is the
  //      MEAN day's turnover, which is what both prior centres are (a ratio of pooled sums), and the
  //      day spread widens a day's interval without moving the season's level.
  // Read only under shared_tau = 1; the retired per-day form (shared_tau = 0) is untouched.
  int<lower=0, upper=1> tau_day_mean_one;

  // P1: does the effort expansion count CRABBERS (lambda_E, scale 0) or GEAR
  // (lambda_E * R_G, scale 1)? The gear counts identify lambda_E as crabbers for
  // shore (Gear_I ~ NB2(lambda_E * R_G, r_E)), and as gear for the boat. So:
  //   shore + h = crabber-hours     -> effort_scale_gear = 0, L = hours
  //   shore + h = gear-hours        -> effort_scale_gear = 1, L = hours
  //   shore + h = gear-deployments  -> effort_scale_gear = 1, L = tau_shore
  //   boat  + h = gear-deployments  -> effort_scale_gear = 0, L = tau_boat
  // E and the catch expansion are multiplied by E_scale so that E always carries
  // the same unit as h. The catch LIKELIHOOD is untouched, which is what makes an
  // elpd_loo comparison across effort units valid: same c[a], different h[a].
  int<lower=0, upper=1> effort_scale_gear;
  vector<lower=0>[D] L_prior_sigma;

  // 5b / F2: ingress/egress observations, a SECOND observation stream on effort.
  // The observed quantity and its predicted mean depend on the population:
  //
  //   shore (ie_group_scale = 0): IE_obs = crabber-hours on day_IE[i].
  //       predicted = lambda_E * L, with lambda_E = crabbers and L = effective
  //       day length in hours.
  //
  //   boat  (ie_group_scale = 1): IE_obs = boat trips (ingress count) on day.
  //       predicted = (lambda_E / R_G_boat) * L, with lambda_E = gear in the
  //       water, lambda_E / R_G_boat = boat groups present, and L = tau, the
  //       deployment turnover (trips per present group per day).
  //
  // Either way the stream identifies L jointly with effort. IE_n = 0 is fine
  // (sigma_IE keeps its unconditional prior; see the B1.6 note below).
  int<lower=0> IE_n;
  array[IE_n] int<lower=1> day_IE;
  array[IE_n] int<lower=1> section_IE;
  vector<lower=0>[IE_n] IE_obs;
  int<lower=0, upper=1> ie_group_scale;

  // GR-7 A1/Phase 2: the fixed gear-share effort offset (columns sum to 1 over g;
  // all-ones at G = 1). Phase 1 used this DIRECTLY as O. Phase 2 renames it O_data
  // and lets the Stan symbol O be either this fixed offset (gear_share_dirichlet = 0)
  // or a Dirichlet posterior draw (= 1); see the transformed-parameters block.
  array[D,S,G] real<lower=0> O_data;

  // --- GR-7 Phase 2: optional Dirichlet gear-share uncertainty ----------------
  // gear_share_dirichlet toggles whether the per-(period, day_type) gear shares are
  // (0) the fixed O_data offset, reproducing Phase 1 exactly, or (1) a Dirichlet
  // posterior pi_gear ~ Dirichlet(alpha0_gear + n_weighted_gear), so the sampling
  // uncertainty in the shares propagates into the per-gear catch total C_sum_gear.
  // n_weighted_gear holds the (possibly fractional) weighted interview counts per
  // period x day_type x gear; alpha0_gear is the Dirichlet concentration floor that
  // keeps unobserved cells proper. Off by default; the driver forces 0 when G = 1.
  int<lower=0, upper=1> gear_share_dirichlet;
  int<lower=1> n_day_types;
  array[D] int<lower=1, upper=n_day_types> day_type_idx;
  array[P_n, n_day_types, G] real<lower=0> n_weighted_gear;
  real<lower=0> alpha0_gear;

  // Total effort observations (Gear_n + T_n). Each gets one eps_E_H_obs.
  int<lower=0> n_effort_obs;

  int<lower=0> Gear_n;
  array[Gear_n] int<lower=1> day_Gear;
  array[Gear_n] int<lower=1> section_Gear;
  array[Gear_n] int<lower=0> Gear_I;

  int<lower=0> T_n;
  array[T_n] int<lower=1> day_T;
  array[T_n] int<lower=1> section_T;
  array[T_n] int<lower=0> T_I;

  // 2026-10-18 (A39, the per-day effort effect; D45): a per-SAMPLED-DAY deviation shared by the
  // day's repeat counts, the same term as crab_bss_pooled.stan (the comment there). With
  // effort_day_effect = 1 every count's expectation is multiplied by
  // exp(sigma_uE * uE_raw[day] - sigma_uE^2 / 2), mean ONE across days, one uE per sampled day
  // (n_Eday of them, indexed by Eday_Gear / Eday_T), so the day-level deviation is absorbed by uE
  // and r_E describes the within-day spread. Zero-size when off, and the OFF multiplier is the
  // literal 1.0, so the OFF path is bit-identical.
  int<lower=0, upper=1> effort_day_effect;
  int<lower=0> n_Eday;
  array[Gear_n] int<lower=1> Eday_Gear;
  array[T_n] int<lower=1> Eday_T;
  real<lower=0> value_normal_sigma_uE;
  // D55 (B86, 2026-11-25): 1 = a sampled TRAILER day with no OSP count carries its fitted day deviation
  // into the reported effort and catch, as a shore day with gear counts does; 0 (ships) = every boat day
  // reports the level, as since A39. Read only in transformed data (eday_of_day); 0 is bit-identical.
  int<lower=0, upper=1> boat_day_carry;

  // --- Phase 1b: OSP boat-count observations (second boat effort stream) ---
  // OSP_I is the DAILY BOAT TOTAL (all private boats) on OSP-sampled days. It
  // observes the same latent effort (sum_g lambda_E) as the trailer stream, via a
  // scale coefficient kappa_OSP (~ the OSP/trailer overlap ratio). Empty (OSP_n = 0)
  // for shore fits and when use_osp_boat_counts = FALSE.
  int<lower=0> OSP_n;
  array[OSP_n] int<lower=1> day_OSP;
  array[OSP_n] int<lower=1> section_OSP;
  array[OSP_n] int<lower=0> OSP_I;

  int<lower=0> Crab_n;
  array[Crab_n] int<lower=1> day_Crab;
  array[Crab_n] int<lower=1> section_Crab;
  array[Crab_n] int<lower=0> Crab_I;
  real<lower=0,upper=1> p_I_crab;

  int<lower=0> IntC;
  array[IntC] int<lower=1> day_IntC;
  array[IntC] int<lower=1> gear_IntC;
  array[IntC] int<lower=1> section_IntC;
  array[IntC] int<lower=0> c;
  vector<lower=0>[IntC] h;

  // --- D6 (2026-09-13): ZERO-INFLATED INTERVIEW CATCH, ported from the pooled model ---
  // The pooled model has carried this since 2026-09-02; the gear track did not, so the two
  // tracks differed in the shore catch likelihood by construction (CHANGE_REGISTER D6). The
  // port is deliberately LINE-FOR-LINE with crab_bss_pooled.stan: same flag, same Beta prior
  // parameters, same log_mix branch, same zi_scale on the season total. Anything else would
  // make a cross-track difference impossible to attribute.
  //
  // zi_catch = 1 replaces the catch pmf with a two-component mixture: with probability
  // theta_C the interview is a structural zero, otherwise it is NB2 as before. theta_C is
  // declared vector<lower=0,upper=1>[zi_catch], so at zi_catch = 0 it is ZERO-SIZE and the
  // unconstrained parameter vector is unchanged from the pre-D6 model. That is what makes an
  // OFF run bit-identical rather than merely similar, and the driver PROVES it against the
  // committed 20260911 R5 cross-check rather than asserting it.
  //
  // MEASURED 2026-09-13, before this edit was committed. The real 2024-25 shore all-gear
  // stan_data (D = 289, IntC = 1651, G = 1, zi_catch = 0) was sampled twice at seed
  // 20260619, 2 chains x 300 iterations, once with the pre-edit model and once with this
  // one. The draw matrices are BIT-IDENTICAL on all 4,950 shared columns; the only new
  // columns are theta_C_out and zi_scale. That is the empirical half of the argument; the
  // structural half is that a zero-size parameter consumes no element of the unconstrained
  // vector and no initialization draw.
  //
  // IT SHIPS OFF FOR THIS TRACK. prep_bss_crab_gear.R gates it on params$catch_zi_tracks,
  // which ships as "pooled", so estimate_catch_zi = TRUE does NOT silently change the gear
  // track when this edit lands. Before the port, that key was read by the pooled prep and
  // IGNORED here, which is its own small defect: the configuration said zero-inflation was
  // on and this model did not do it.
  int<lower=0, upper=1> zi_catch;
  real<lower=0> zi_catch_prior_a;         // Beta(a, b) prior on theta_C
  real<lower=0> zi_catch_prior_b;

  int<lower=0> IntA_gear;
  array[IntA_gear] int<lower=0> Gear_A;
  array[IntA_gear] int<lower=1> A_A_gear;

  int<lower=0> IntA_trailer;
  array[IntA_trailer] int<lower=1> Gear_A_boat;  // number of gear per boat group (replaces T_A_int, A_A_trailer)

  real value_cauchyDF_sigma_eps_E;
  real value_cauchyDF_sigma_eps_C;
  real value_cauchyDF_sigma_r_E;
  real value_cauchyDF_sigma_r_C;
  real value_betashape_phi_E_scaled;
  real value_betashape_phi_C_scaled;
  real value_normal_sigma_B1;
  real value_normal_sigma_B2;
  real value_normal_sigma_B1_C;
  real value_normal_sigma_B1_sun; // A36: the Sunday increment's prior scale (sunday_prior_sd)
  real value_normal_sigma_B_open; // improvement 4: opener effort-covariate prior scale
  // B1.9 parity: switch the weekend CPUE effect on (1) or off (0). When 0, B1_C
  // is still sampled from its prior but drops out of the likelihood, so
  // log_lik_catch is that of the reduced model and elpd_loo is directly
  // comparable across a use_B1_C = 1 vs 0 pair of runs.
  int<lower=0, upper=1> use_B1_C;
  real value_normal_mu_mu_C;
  real value_normal_sigma_mu_C;
  real value_normal_mu_mu_E;
  real value_normal_sigma_mu_E;
  real value_cauchyDF_sigma_mu_C;
  real value_cauchyDF_sigma_mu_E;

  // --- Data-driven priors (2026-09-28, B46: the pooled model's R_G prior) ---
  real<lower=0> R_G_prior_mu;
  real<lower=0> R_G_prior_sigma;

  // Phase 1b: kappa_OSP (OSP-to-trailer scale) lognormal prior, centered on the
  // OSP/trailer overlap ratio (~3) measured by diagnose_osp_trailer_overlap().
  real<lower=0> osp_scale_prior_mu;
  real<lower=0> osp_scale_prior_sigma;

  // Phase 2: crabbing fraction f (boat only). apply_crab_fraction = 0 pins f = 1
  // (behavior-neutral: shore, or use_crab_fraction = FALSE). When estimate = 1, f is a
  // Beta(alpha0, beta0) parameter (prior centered on the set value) optionally updated by
  // the I/E crab-vs-total classification (n_crab of n_total); when estimate = 0, f is
  // pinned to crab_fraction_value. f enters ONLY generated quantities, scaling boat
  // effort and catch, so it never perturbs the effort/CPUE sampling.
  int<lower=0,upper=1> apply_crab_fraction;
  int<lower=0,upper=1> crab_fraction_estimate;
  // Phase 3: f is per STRATUM (n_f_strata; = 1 reproduces the Phase 2 scalar).
  // f_stratum[d] maps each day to its stratum (month / day_type / none).
  int<lower=1> n_f_strata;
  array[D] int<lower=1,upper=n_f_strata> f_stratum;
  vector<lower=0,upper=1>[n_f_strata] crab_fraction_value;
  vector<lower=0>[n_f_strata] crab_fraction_alpha0;
  vector<lower=0>[n_f_strata] crab_fraction_beta0;
  array[n_f_strata] int<lower=0> crab_fraction_n_total;
  array[n_f_strata] int<lower=0> crab_fraction_n_crab;
  // improvement 8 (2026-08-25): OSP crab-ONLY counts as a HARD LOWER BOUND on f.
  // OSP cannot see combo trips (crab + another fishery is labelled by the other
  // fishery), so its crab-only share bounds f from below rather than estimating it:
  //     f_lower[k] ~ Beta(1,1),  osp_f_n_crab[k] ~ Binomial(osp_f_n_total[k], f_lower[k])
  //     f[k]       = f_lower[k] + (1 - f_lower[k]) * theta[k]
  // With osp_crab_lower = 0, or in a stratum with no OSP classification, f_lower[k] = 0
  // and f[k] = theta[k], reproducing Phase 2/3 exactly. See the pooled model for the
  // full note; the two models carry identical f machinery on purpose.
  int<lower=0,upper=1> osp_crab_lower;
  // Per-stratum totals: used ONLY as the has-data flag and for reporting. The
  // likelihood below is per DAY, not on these sums -- see the next paragraph.
  array[n_f_strata] int<lower=0> osp_f_n_total;
  array[n_f_strata] int<lower=0> osp_f_n_crab;
  // WHY PER-DAY AND WHY BETA-BINOMIAL. A Binomial on the stratum SUM would treat
  // every boat-day as an independent Bernoulli trial: summing ~150 operating days at
  // ~50 boats gives n ~ 7,500 and an f_lower posterior SD near 0.005, which is not
  // remotely supported by ~150 correlated daily observations. The crab share moves
  // day to day with weather, tide and which other fishery is open, so the honest
  // model is one observation PER DAY with an estimated overdispersion:
  //     osp_f_crab[i] ~ beta_binomial(osp_f_total[i], f_lower*kappa, (1-f_lower)*kappa)
  // kappa is identified by the spread of the daily shares (large kappa -> binomial,
  // small kappa -> strongly overdispersed), so the bound's precision is measured
  // rather than assumed. This matters because f multiplies the boat total linearly
  // and the bound is HARD: an over-precise f_lower would force f up with unearned
  // confidence.
  int<lower=0> OSPF_n;
  array[OSPF_n] int<lower=1,upper=n_f_strata> osp_f_stratum;
  array[OSPF_n] int<lower=0> osp_f_total;
  array[OSPF_n] int<lower=0> osp_f_crab;
  real<lower=0> osp_f_kappa_prior_mu;
  // REVIEW ITEM 1B (2026-09-08): THE DYNAMIC CRABBING FRACTION. Same construction as
  // crab_bss_pooled.stan (see its data block for the full account): under
  // crab_fraction_dynamic = 1, logit f follows a random walk across the strata in
  // chronological order (f_walk_prev / f_walk_gap encode the order and its chains;
  // anchored strata start a chain on the N(f_level_mu, f_level_sd) level prior; the step
  // SD sigma_f is half-normal(f_walk_sd_prior); f_walk_df > 0 gives Student-t steps),
  // observed per DAY by the sampler boat contacts (cfi_*: every private boat approached,
  // crabbing or not, combo trips counted as crabbing; beta-binomial with concentration
  // kappa_I) and by OSP's crabbing-only column through f x (1 - c[k]), c the combo-trip
  // share among crabbing boats. 2026-09-09: c is OBSERVED from the contacts' trip types
  // (combo of the typed crabbing boats per day, cfc_*) and carries its own per-stratum
  // logit walk (same order and innovations as f, its own step SD sigma_c), live when
  // combo_dynamic = 1. Both denominators are observed boat counts, so f stays out of the
  // effort and CPUE likelihoods. The Phase 3 / improvement 8 construction above stays as
  // the control.
  int<lower=0,upper=1> crab_fraction_dynamic;
  array[n_f_strata] int<lower=0> f_walk_prev;     // predecessor stratum (must be < k); 0 = anchored
  vector<lower=0>[n_f_strata] f_walk_gap;   // months to the predecessor (1 = adjacent)
  real f_level_mu;                          // logit-scale prior mean of an anchored stratum
  real<lower=0> f_level_sd;                 // and its SD (weak: the level is learned)
  real<lower=0> f_walk_sd_prior;            // half-normal scale of sigma_f
  real f_walk_df;                           // > 0: Student-t innovations; <= 0: Gaussian
  int<lower=0> CFI_n;                       // sampler-contact days
  array[CFI_n] int<lower=1,upper=n_f_strata> cfi_stratum;
  array[CFI_n] int<lower=0> cfi_total;
  array[CFI_n] int<lower=0> cfi_crab;
  real<lower=0> cfi_kappa_prior_mu;         // lognormal centre of kappa_I
  // the combo-trip share c (2026-09-09): a per-stratum logit walk when combo_dynamic = 1
  int<lower=0,upper=1> combo_dynamic;
  real c_level_mu;                          // logit-scale prior mean of an anchored stratum's c
  real<lower=0> c_level_sd;
  real<lower=0> c_walk_sd_prior;            // half-normal scale of sigma_c
  int<lower=0> CFC_n;                       // contact days with typed crabbing boats
  array[CFC_n] int<lower=1,upper=n_f_strata> cfc_stratum;
  array[CFC_n] int<lower=0> cfc_crab;             // typed crabbing boats that day
  array[CFC_n] int<lower=0> cfc_combo;            // of which combo trips
  real<lower=0> cfc_kappa_prior_mu;         // lognormal centre of kappa_C
  // Phase 3: OSP-informs-tau toggle. 0 keeps the free kappa_OSP scale (Phase 1); 1 makes the
  // OSP mean use L (= tau_boat) as the turnover, so the dense OSP series identifies the boat
  // turnover. PRODUCTION SHIPS 1, adopted 2026-09-01; this comment said "0 (default)" and
  // "validate by run before using" until 2026-09-12, both of which were retired by that
  // adoption. Under 1, kappa_OSP drops out of the likelihood entirely while still being
  // sampled from its prior and reported as kappa_OSP_out, so read that column as a
  // prior draw, not an estimate. The kappa_OSP (~2.7) vs tau_boat tension the dev note
  // records is against the RETIRED 1.2 centre; the calibration centre is ~2.98, and the
  // note that the conflict was being absorbed by r_OSP rather than by L still stands.
  int<lower=0,upper=1> osp_scale_is_tau;

  // D40 (2026-10-04): THE CRABBING SHARE VARIES WITH THE DAY'S BOAT VOLUME, WITHIN A MONTH.
  // f_volume = 1 (only with the dynamic f) gives each day its own share,
  //     logit f_d = eta_f[k] + beta_fvol * x_d,   x_d = log(day's boat volume) - fvol_centre[k],
  // so eta_f[k] is the share at the stratum's central volume. The classification streams
  // use OBSERVED volumes (OSP's daily total, else the day's mean trailer count times its
  // turnover centre: the R side builds cfi_x and osp_f_x), so f stays out of the effort and
  // CPUE likelihoods. The totals use the model's own daily volume on every day,
  // (lambda_E / R_G_boat) * L, which is the OSP stream's mean, so a month's share as the
  // totals apply it is BOAT-WEIGHTED, which is what multiplying each day's effort by f
  // requires. Without the term the per-day beta-binomial caps a busy day's weight near
  // kappa and fits close to the AVERAGE day's share, and OSP's share falls on busy days
  // (CHANGE_REGISTER D40: the likelihood's share 1.4x to 1.6x the boat-weighted one in
  // June to September 2025). f_volume = 0 leaves every quantity below bit-identical.
  int<lower=0,upper=1> f_volume;
  real<lower=0> fvol_beta_prior_sd;          // normal(0, sd) on beta_fvol (logit per log unit)
  vector[n_f_strata] fvol_centre;            // per-stratum centre of log daily boat volume
  vector[CFI_n] cfi_x;                       // contact day's log volume minus its centre (0 if unknown)
  vector[OSPF_n] osp_f_x;                    // OSP day's log total minus its centre
}

transformed data {
  // P2: with G * S == 1 the hierarchical mean layer is NOT IDENTIFIED.
  //   mu_E[1,1] = mu_mu_E[1] + sigma_mu_E * eps_mu_E[1,1]
  // has a single element, so only the SUM enters the likelihood: mu_mu_E and
  // sigma_mu_E * eps_mu_E trade off exactly. That is a textbook funnel, and it
  // showed up in the divergence localization of every fit (sigma_mu_E SMD 0.16
  // to -0.15) with sigma_mu_E's posterior equal to its half-Cauchy prior
  // (median ~1.1, hi95 ~7.5). Collapsing the layer removes a redundant funnel at
  // zero inferential cost: with one gear and one section there is nothing to pool.
  // GR-7 A1: both mu-hierarchies pool over SECTIONS within a level/gear (mu_mu_E is
  // one shared level; mu_mu_C is per gear). With one section the layer is a redundant
  // funnel at ANY G, so collapse it on (S > 1) for both. Per-gear CPUE variation lives
  // in mu_mu_C[g], not in this section layer. At G = 1 this equals the original
  // use_mu_hier = (G*S > 1) = (S > 1), so the production path is unchanged; it also
  // avoids the per-gear funnel the original (G*S > 1) form would switch on at G>1,S=1.
  int<lower=0, upper=1> use_mu_hier_E = (S > 1) ? 1 : 0;
  int<lower=0, upper=1> use_mu_hier_C = (S > 1) ? 1 : 0;

  // improvement 4: rebuild the opener design matrix from the flat vector.
  matrix[D, K_open] X_open;
  // review item 1B: which of the two f constructions is live. Both are 0 when f is pinned
  // or off, so every f parameter is zero-size and the unconstrained parameter vector is
  // unchanged (the fixed-seed reproduction test of behaviour-neutrality).
  int n_f_dyn = crab_fraction_estimate * crab_fraction_dynamic;
  int n_uE = (effort_day_effect == 1) ? n_Eday : 0;   // A39: the day effects, zero-size when off
  // A39: the sampled-day index of each day for the GEAR counts (0 when the day has none), so the
  // generated quantities can carry the fitted day deviation on the shore's sampled days. Built from
  // the gear counts only: on the boat the day's level is pinned by OSP's every-boat total, so the
  // trailer counts' shared deviation is a snapshot nuisance and the reported boat effort keeps the level.
  array[D] int eday_of_day;
  for (d in 1:D) eday_of_day[d] = 0;
  for (i in 1:Gear_n) eday_of_day[day_Gear[i]] = Eday_Gear[i];
  // D55 (B86, 2026-11-25): A39's premise holds on an OSP day (OSP's count sets that day's L[d]) and not on
  // a trailer day without one: on the 51 days of 2024-25 with both counts the trailer deviation predicts
  // OSP's boat total with slope 0.93 [0.73, 1.12], so it is boat effort, not snapshot. Under
  // boat_day_carry = 1 such a day carries it; an OSP day does not, or its boats would count twice.
  if (boat_day_carry == 1 && effort_day_effect == 1) {
    array[D] int osp_on_day = rep_array(0, D);
    for (i in 1:OSP_n) osp_on_day[day_OSP[i]] = 1;
    for (i in 1:T_n)
      if (eday_of_day[day_T[i]] == 0 && osp_on_day[day_T[i]] == 0) eday_of_day[day_T[i]] = Eday_T[i];
  }
  int n_f_leg = crab_fraction_estimate * (1 - crab_fraction_dynamic);
  int n_c_dyn = n_f_dyn * combo_dynamic;   // 2026-09-09: the combo-share walk is live
  int n_fvol = n_f_dyn * f_volume;         // D40: the day-level volume term is live
  for (k in 1:K_open)
    for (d in 1:D)
      X_open[d, k] = X_open_flat[(k - 1) * D + d];
  // The walk is evaluated in stratum order, so a predecessor must already be resolved.
  for (k in 1:n_f_strata)
    if (f_walk_prev[k] >= k)
      reject("f_walk_prev[", k, "] = ", f_walk_prev[k], ": a stratum's predecessor must precede it");
  // 2026-09-28 (B46): on the dynamic-f path the OSP crab-only share observes f * (1 - c). With
  // the combo walk OFF, c is 0 and the share would be fitted AS f, the wiring CLAUDE.md forbids
  // (it is a lower bound: OSP counts combo trips under their other fishery). crab_fraction.R
  // switches the combo walk on whenever the stream is on; this refuses any data list that does not.
  if (osp_crab_lower == 1 && n_f_dyn == 1 && n_c_dyn == 0 && OSPF_n > 0)
    reject("osp_crab_lower = 1 with a dynamic f requires combo_dynamic = 1: without the combo-share walk the OSP crab-only share would be fitted as f itself");
}

parameters {
  // D6: structural-zero probability for the interview catch likelihood. Zero-size unless
  // zi_catch = 1, so the OFF path is bit-identical (see the data block). Declared FIRST,
  // as in crab_bss_pooled.stan, so the two models' parameter blocks stay comparable.
  vector<lower=0, upper=1>[zi_catch] theta_C;
  real B1;
  real B2;
  vector[sunday_split] B1_sun;   // A36: the Sunday increment on the weekend EFFORT effect; zero-size when off
  vector[n_uE] uE_raw;                       // A39: the per-sampled-day effort deviations (non-centred); zero-size when off
  array[effort_day_effect] real<lower=0> sigma_uE; // A39: their SD; zero-size when off
  vector[K_open] B_open;   // improvement 4: opener effort covariates (length 0 when unused)
  real B1_C;   // B1.9 parity: weekend/holiday effect on CPUE (pooled model L244)

  // 5b: non-centered lognormal deviation for L. Size 0 when estimate_L = 0, so
  // the boat fits carry no extra parameters at all.
  vector[D * estimate_L] L_raw;
  // improvement 2.1: the shared level. Size 0 when shared_tau = 0, so the unconstrained
  // parameter vector, and therefore a fixed-seed run, is UNCHANGED when the feature is off.
  // Same zero-size-when-unused pattern as osp_f_kappa / f_lower_param.
  vector<lower=0>[shared_tau] tau_bar;

  // 5b: lognormal SD of the I/E crabber-hour observations.
  real<lower=0> sigma_IE;
  real<lower=0> sigma_eps_E;
  cholesky_factor_corr[S] Lcorr_E;                 // GR-7 A1: effort AR over S (one shared level)
  real<lower=0> sigma_r_E;
  real<lower=0,upper=1> phi_E_scaled;
  matrix[P_n-1, S] eps_E;                          // GR-7 A1: over S, not G*S
  matrix[1,S] omega_E_0_raw;   // B1.3: non-centered AR(1) initial state (raw); one level
  array[1] real mu_mu_E;             // GR-7 A1: single shared effort level (was [G])
  real<lower=0> sigma_mu_E;
  matrix[1 * use_mu_hier_E, S] eps_mu_E;   // effort hierarchy pools across sections only

  // B1.5: eps_E_H_obs[n_effort_obs] removed. The effort-count overdispersion is
  //       now marginalized into neg_binomial_2 in the model block, so the per-
  //       observation latent effects (and their funnel) no longer exist as
  //       parameters. n_effort_obs is retained in the data block only for
  //       R-interface compatibility; it is no longer referenced here.

  real<lower=0> R_G;
  real<lower=0> R_G_boat;  // gear per boat group (replaces R_T)
  real<lower=0> kappa_OSP;    // Phase 1b: OSP-to-trailer scale (within-day boat turnover)
  real<lower=0> sigma_r_OSP;  // Phase 1b: OSP observation overdispersion (own r)
  // Phase 3: per-stratum crabbing fraction. Length 0 when pinned/off (f_crab is then data).
  // improvement 8: this is now theta, the share of the NOT-crab-labelled boats that were
  // also crabbing, not f itself. With no OSP lower bound they coincide (f = theta).
  // review item 1B: also length 0 under the dynamic f (n_f_leg = 0).
  vector<lower=0,upper=1>[n_f_strata * n_f_leg] f_theta;
  // improvement 8: the OSP-observed crab-only share, the hard lower bound on f.
  vector<lower=0,upper=1>[n_f_strata * osp_crab_lower * (1 - crab_fraction_dynamic)] f_lower_param;
  // review item 1B: the dynamic f. Non-centred innovations of the logit random walk, its
  // step SD, the contact-stream concentration, and the combo-trip share (the last only
  // when the OSP crabbing-only stream is on). All zero-size unless n_f_dyn = 1.
  vector[n_f_strata * n_f_dyn] z_f;
  vector<lower=0>[n_f_dyn] sigma_f;
  vector<lower=0>[n_f_dyn] cfi_kappa;
  // 2026-09-09: the combo-share walk (per stratum), its step SD and its concentration.
  vector[n_f_strata * n_c_dyn] z_c;
  vector<lower=0>[n_c_dyn] sigma_c;
  vector<lower=0>[n_c_dyn] cfc_kappa;
  // Beta-binomial concentration for the DAILY OSP crab-only shares. Declared with
  // SIZE ZERO when the bound is off, not as an unconditional scalar. The house pattern
  // (kappa_OSP, R_G_boat, sigma_IE) is "proper prior unconditionally", but that pattern
  // exists to stop an unused parameter becoming an IMPROPER flat direction -- and a
  // zero-size parameter has no direction to make proper. Keeping it zero-size means the
  // unconstrained parameter vector is UNCHANGED when the feature is off, which preserves
  // the fixed-seed RNG stream and lets a default-config run reproduce a pre-2026-08-25
  // run bit for bit. That exact reproduction is the sharpest available test that this
  // patch is behaviour-neutral where it claims to be, and it is worth more than the
  // symmetry with the older parameters.
  vector<lower=0>[osp_crab_lower] osp_f_kappa;
  // D40: the within-stratum slope of logit f on log daily boat volume. Zero-size when off.
  vector[n_fvol] beta_fvol;

  real<lower=0> sigma_eps_C;
  cholesky_factor_corr[G*S] Lcorr_C;
  real<lower=0,upper=1> phi_C_scaled;
  real<lower=0> sigma_r_C;
  matrix[P_n-1, G*S] eps_C;
  matrix[G,S] omega_C_0_raw;   // B1.3: non-centered AR(1) initial state (raw)
  array[G] real mu_mu_C;
  real<lower=0> sigma_mu_C;
  matrix[G * use_mu_hier_C, S] eps_mu_C;   // per-gear CPUE hierarchy; 0 rows when G*S == 1

  // GR-7 Phase 2: Dirichlet gear shares, one simplex per (BSS period, day_type).
  // Zero rows (no parameters at all) when gear_share_dirichlet == 0, so the default
  // path is unchanged. When 1, indexed in the transformed block by each day's
  // period[d] and day_type_idx[d].
  array[P_n * gear_share_dirichlet, n_day_types] simplex[G] pi_gear;
}

transformed parameters {
  matrix[1,S] mu_E;             // GR-7 A1: single shared effort level (was [G,S])
  real<lower=-1,upper=1> phi_E;
  matrix[P_n, S] omega_E;       // GR-7 A1: effort AR over S (was G*S)
  matrix[1,S] omega_E_0;        // B1.3: scaled from omega_E_0_raw below; one level
  array[S] matrix<lower=0>[D,G] lambda_E_S;
  real<lower=0> r_E;
  real<lower=0> r_OSP;   // Phase 1b: OSP observation overdispersion

  matrix[G,S] mu_C;
  real<lower=-1,upper=1> phi_C;
  real<lower=0> r_C;
  vector<lower=0>[D] L;   // 5b: parameter when estimate_L = 1, else fixed = L_data
  real<lower=0> E_scale;  // P1: 1 (crabbers) or R_G (gear)
  vector<lower=0,upper=1>[n_f_strata] f_crab;   // Phase 3: per-stratum crabbing fraction
  vector<lower=0,upper=1>[n_f_strata] f_lower;  // improvement 8: OSP crab-only lower bound
  vector[n_f_strata] eta_f;                     // review item 1B: logit f under the walk (0 otherwise)
  vector[n_f_strata] eta_c;                     // 2026-09-09: logit c under its walk (0 otherwise)
  vector<lower=0,upper=1>[n_f_strata] combo_c;  // 2026-09-09: the combo-trip share per stratum (0 when off)
  matrix[P_n, G*S] omega_C;
  matrix[G,S] omega_C_0;        // B1.3: scaled from omega_C_0_raw below
  array[S] matrix<lower=0>[D,G] lambda_C_S;

  E_scale = (effort_scale_gear == 1) ? R_G : 1.0;

  // review item 1B: the logit random walk, resolved in stratum order (transformed data
  // guarantees f_walk_prev[k] < k). Anchored strata start a chain on the level prior.
  eta_f = rep_vector(0.0, n_f_strata);
  if (n_f_dyn == 1) {
    for (k in 1:n_f_strata) {
      if (f_walk_prev[k] == 0)
        eta_f[k] = f_level_mu + f_level_sd * z_f[k];
      else
        eta_f[k] = eta_f[f_walk_prev[k]] + sigma_f[1] * sqrt(f_walk_gap[k]) * z_f[k];
    }
  }
  // 2026-09-09: the combo share's walk, same order and chains as f's.
  eta_c = rep_vector(0.0, n_f_strata);
  combo_c = rep_vector(0.0, n_f_strata);
  if (n_c_dyn == 1) {
    for (k in 1:n_f_strata) {
      if (f_walk_prev[k] == 0)
        eta_c[k] = c_level_mu + c_level_sd * z_c[k];
      else
        eta_c[k] = eta_c[f_walk_prev[k]] + sigma_c[1] * sqrt(f_walk_gap[k]) * z_c[k];
      combo_c[k] = 1e-6 + (1 - 2e-6) * inv_logit(eta_c[k]);
    }
  }

  // Phase 3 + improvement 8 + review item 1B: resolve per-stratum f_crab. Dynamic:
  // f = inv_logit(eta_f), kept 1e-6 inside (0, 1) so the beta-binomial shapes stay
  // positive; f_lower is then the IMPLIED crab-only share f x (1 - combo_c) when the OSP
  // stream is on. Legacy: f = f_lower + (1-f_lower)*theta, so f can never fall below the
  // crab-only share OSP directly observed; f_lower = 0 whenever the bound is off or the
  // stratum carries no OSP classification, giving f = theta (Phase 2/3 behaviour).
  // apply = 0 -> 1 (shore / off); estimate = 0 -> the pinned set values.
  for (k in 1:n_f_strata) {
    if (n_f_dyn == 1) {
      f_crab[k]  = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[k]);
      // the IMPLIED crab-only share f(1 - c): what OSP's crabbing-only column should read
      f_lower[k] = (n_c_dyn == 1) ? f_crab[k] * (1 - combo_c[k]) : 0.0;
    } else {
      if (osp_crab_lower == 1 && crab_fraction_dynamic == 0 && osp_f_n_total[k] > 0)
        f_lower[k] = f_lower_param[k];
      else
        f_lower[k] = 0.0;

      if (apply_crab_fraction == 0)         f_crab[k] = 1.0;
      else if (crab_fraction_estimate == 1) f_crab[k] = f_lower[k] + (1 - f_lower[k]) * f_theta[k];
      else                                  f_crab[k] = crab_fraction_value[k];
    }
  }

  r_E = 1 / square(sigma_r_E);
  r_OSP = 1 / square(sigma_r_OSP);   // Phase 1b
  r_C = 1 / square(sigma_r_C);
  phi_E = (phi_E_scaled * 2) - 1;
  phi_C = (phi_C_scaled * 2) - 1;

  // 5b: L ~ lognormal(log(L_data), L_prior_sigma), non-centered. Identical in
  // distribution to the centered form, without the funnel.
  if (estimate_L == 1) {
    if (shared_tau == 1) {
      // improvement 2.1: one estimated level, per-day deviations around it.
      // D57 (B98): with tau_day_mean_one the deviation has mean one. The other branch is the
      // expression every earlier render used, kept as written so that 0 is bit-identical.
      if (tau_day_mean_one == 1) {
        for (d in 1:D) {
          L[d] = tau_bar[1] * exp(shared_tau_sigma * L_raw[d] - 0.5 * square(shared_tau_sigma));
        }
      } else {
        for (d in 1:D) {
          L[d] = tau_bar[1] * exp(shared_tau_sigma * L_raw[d]);
        }
      }
    } else {
      for (d in 1:D) {
        L[d] = L_data[d] * exp(L_prior_sigma[d] * L_raw[d]);
      }
    }
  } else {
    L = L_data;
  }

  // B1.3: non-centered AR(1) initial state. omega_*_0 = stationary SD x raw,
  //       reproducing normal(0, sqrt(sigma_eps^2 / (1 - phi^2))) exactly while
  //       removing the centered funnel. Inference-preserving.
  omega_E_0 = sqrt(square(sigma_eps_E) / (1 - square(phi_E))) * omega_E_0_raw;
  omega_C_0 = sqrt(square(sigma_eps_C) / (1 - square(phi_C))) * omega_C_0_raw;

  omega_E[1,] = to_row_vector(omega_E_0);
  omega_C[1,] = to_row_vector(omega_C_0);
  for (p in 2:P_n) {
    omega_E[p,] = to_row_vector(phi_E * to_vector(omega_E[p-1,]) +
      diag_pre_multiply(rep_vector(sigma_eps_E, S), Lcorr_E) * to_vector(eps_E[p-1,]));
    omega_C[p,] = to_row_vector(phi_C * to_vector(omega_C[p-1,]) +
      diag_pre_multiply(rep_vector(sigma_eps_C, G*S), Lcorr_C) * to_vector(eps_C[p-1,]));
  }

  // GR-7 A1: effort mean is a SINGLE shared level (index 1); P2 hierarchy pools
  // across sections only (use_mu_hier_E). Collapsed when S == 1.
  for (s in 1:S) {
    if (use_mu_hier_E == 1)
      mu_E[1,s] = mu_mu_E[1] + eps_mu_E[1,s] * sigma_mu_E;
    else
      mu_E[1,s] = mu_mu_E[1];
  }
  // CPUE mean is PER GEAR; its hierarchy pools across the G*S gear-by-section cells.
  for (g in 1:G) {
    for (s in 1:S) {
      if (use_mu_hier_C == 1)
        mu_C[g,s] = mu_mu_C[g] + eps_mu_C[g,s] * sigma_mu_C;
      else
        mu_C[g,s] = mu_mu_C[g];
    }
  }
  // GR-7 Phase 2: resolve the effort-share offset O actually used this draw.
  //  * gear_share_dirichlet == 0 (default): O = O_data, the fixed offset. Output is
  //    byte-identical to the pre-Phase-2 model, where O was passed as data.
  //  * gear_share_dirichlet == 1: O = the Dirichlet pi_gear draw, broadcast across
  //    days by (period[d], day_type_idx[d]) and held constant across sections, which
  //    matches how the R driver builds O_data. pi_gear enters no likelihood, so its
  //    posterior is the Dirichlet(alpha0_gear + counts) prior and its uncertainty
  //    reaches only the generated-quantity gear split (C_sum_gear), not C_sum or any
  //    parameter.
  //  O is declared LOCAL (inside this block) so it is not stored in the fit object:
  //  it is redundant with the saved pi_gear, and keeping it local leaves the
  //  default-path fit unchanged.
  {
    array[D,S,G] real O;
    if (gear_share_dirichlet == 1) {
      for (d in 1:D)
        for (s in 1:S)
          for (g in 1:G)
            O[d,s,g] = pi_gear[period[d], day_type_idx[d], g];
    } else {
      O = O_data;
    }
    for (d in 1:D) {
      for (s in 1:S) {
        // ONE effort level for this day/section (omega_E is indexed over S).
        // improvement 4: opener effort covariates on the shared effort level. K_open = 0
        // drops the term entirely, so the default path is byte-identical.
        real log_level_E = mu_E[1,s] + omega_E[period[d], s] + B1 * w[d] + B2 * holiday[d]
          + (sunday_split == 1 ? B1_sun[1] * sunday[d] : 0.0)   // A36: the Sunday increment
          + (K_open > 0 ? dot_product(X_open[d], B_open) : 0.0);
        for (g in 1:G) {
          // Effort split across gears by the O share (columns sum to 1 over g; O == 1 at G = 1).
          lambda_E_S[s][d,g] = exp(log_level_E) * O[d,s,g];
          // Per-gear CPUE; O is NOT applied here (the gear share belongs to effort only).
          lambda_C_S[s][d,g] = exp(mu_C[g,s] +
            to_matrix(omega_C[period[d],], G, S)[g,s]
            + use_B1_C * B1_C * w[d]);
        }
      }
    }
  }
}

model {
  sigma_eps_E ~ cauchy(0, value_cauchyDF_sigma_eps_E);
  sigma_eps_C ~ cauchy(0, value_cauchyDF_sigma_eps_C);
  Lcorr_E ~ lkj_corr_cholesky(1);
  Lcorr_C ~ lkj_corr_cholesky(1);
  phi_E_scaled ~ beta(value_betashape_phi_E_scaled, value_betashape_phi_E_scaled);
  phi_C_scaled ~ beta(value_betashape_phi_C_scaled, value_betashape_phi_C_scaled);
  sigma_r_E ~ cauchy(0, value_cauchyDF_sigma_r_E);
  sigma_r_OSP ~ cauchy(0, value_cauchyDF_sigma_r_E);   // Phase 1b: OSP overdispersion
  sigma_r_C ~ cauchy(0, value_cauchyDF_sigma_r_C);
  // Proper half-Cauchy priors, UNCONDITIONAL. When use_mu_hier == 0 these enter
  // no likelihood term, so they sample their prior; they are bounded below at 0
  // and their prior is proper, so unlike R_G_boat they cannot run away. They no
  // longer multiply anything, so the funnel is gone.
  sigma_mu_E ~ cauchy(0, value_cauchyDF_sigma_mu_E);
  sigma_mu_C ~ cauchy(0, value_cauchyDF_sigma_mu_C);
  B1 ~ normal(0, value_normal_sigma_B1);
  B2 ~ normal(0, value_normal_sigma_B2);
  if (sunday_split == 1) B1_sun[1] ~ normal(0, value_normal_sigma_B1_sun);   // A36
  if (effort_day_effect == 1) {   // A39: one deviation per sampled day, partially pooled
    uE_raw ~ std_normal();
    sigma_uE[1] ~ normal(0, value_normal_sigma_uE);
  }
  B_open ~ normal(0, value_normal_sigma_B_open);  // improvement 4: opener effort covariates
  // Proper prior regardless of use_B1_C. When use_B1_C = 0 this parameter does
  // not enter the likelihood, so it simply samples its prior.
  B1_C ~ normal(0, value_normal_sigma_B1_C);

  to_vector(eps_E) ~ std_normal();
  to_vector(eps_C) ~ std_normal();

  // 5b: prior on the non-centered L deviation. Vacuous when estimate_L = 0
  // (L_raw has length 0).
  if (estimate_L == 1) {
    L_raw ~ std_normal();
  }
  // improvement 2.1: proper prior on the shared level, and ONLY when it exists. Unlike the
  // decoupled-but-proper pattern used for kappa_OSP, a zero-size parameter has no direction
  // to make proper, and a sampling statement on a zero-length container buys nothing.
  if (shared_tau == 1)
    tau_bar[1] ~ lognormal(log(shared_tau_prior_mu), shared_tau_prior_sigma);

  // 5b / B1.6: sigma_IE gets a PROPER prior UNCONDITIONALLY. In the pooled model
  // this prior originally sat inside `if (IE_n > 0)`, so a fit with no I/E data
  // (the boat) left sigma_IE with neither prior nor likelihood: an improper flat
  // direction that drifted to ~1e307 and became the boat's dominant divergence
  // source. Do not move this inside the guard below.
  sigma_IE ~ exponential(5);

  if (IE_n > 0) {
    for (i in 1:IE_n) {
      // GR-7 A1: total effort across gears (= the shared level, since O sums to 1).
      real ie_pred = sum(lambda_E_S[section_IE[i]][day_IE[i], ]) * L[day_IE[i]];
      // Boat: lambda_E is GEAR; divide by R_G_boat to predict boat groups, so
      // groups * tau = trips, matching the ingress count that IE_obs holds.
      if (ie_group_scale == 1) ie_pred = ie_pred / R_G_boat;
      IE_obs[i] ~ lognormal(log(ie_pred), sigma_IE);
    }
  }

  // B46 (2026-09-28): centred on the season's own interview ratio (or the sensitivity
  // override), as crab_bss_pooled.stan; it was the 2024-25 literal lognormal(log(1.3), 0.3).
  R_G ~ lognormal(log(R_G_prior_mu), R_G_prior_sigma);

  // F1 (B1.10): R_G_boat gets a PROPER prior UNCONDITIONALLY. It previously sat
  // inside `if (T_n > 0 || IntA_trailer > 0)`. In a shore fit both are zero, so
  // R_G_boat had no prior and no likelihood (its T_I and Gear_A_boat loops run
  // zero iterations). Because it is declared real<lower=0>, Stan samples exp(z)
  // and adds the Jacobian +z to the log density, so the log posterior INCREASES
  // without bound as z -> inf: improper and divergent, not merely flat. The
  // sampler ran z to the numerical ceiling (R_G_boat ~ 1e307) and 97.6% of
  // shore transitions diverged. Pooled's analogous guard on R_T is harmless only
  // because R_T is <lower=0,upper=1>, where a flat prior is proper.
  // Do not move this inside a guard.
  R_G_boat ~ lognormal(log(4), 0.5);  // ~4 gear per group, with range ~2-8

  // Phase 1b: kappa_OSP proper prior UNCONDITIONALLY (proper even when OSP_n = 0,
  // like R_G_boat / sigma_IE), centered on the OSP/trailer overlap ratio.
  kappa_OSP ~ lognormal(log(osp_scale_prior_mu), osp_scale_prior_sigma);

  // Phase 2: crabbing fraction. Beta prior on f (centered on the set value) + optional
  // Binomial from the I/E crab-vs-total classification. Decoupled from effort/catch
  // sampling (f enters only generated quantities), so no identifiability interaction.
  if (n_f_leg == 1) {
    for (k in 1:n_f_strata) {
      // improvement 8: the Beta prior now sits on theta. With no OSP bound f = theta and
      // this IS the historical prior on f; in an OSP-informed stratum the R side hands
      // over the combo-share prior instead.
      f_theta[k] ~ beta(crab_fraction_alpha0[k], crab_fraction_beta0[k]);
      // Egress classification (combo trips INCLUDED), binding on f itself.
      if (crab_fraction_n_total[k] > 0)
        crab_fraction_n_crab[k] ~ binomial(crab_fraction_n_total[k], f_crab[k]);
    }
  }
  // review item 1B: the dynamic f. Innovations, step SD, contact concentration, and the
  // per-day contact stream. Every term is on OBSERVED boat counts, so f stays out of the
  // effort/CPUE likelihoods exactly as under the legacy construction.
  if (n_f_dyn == 1) {
    if (f_walk_df > 0) z_f ~ student_t(f_walk_df, 0, 1);
    else               z_f ~ std_normal();
    sigma_f[1]   ~ normal(0, f_walk_sd_prior);          // half-normal via <lower=0>
    cfi_kappa[1] ~ lognormal(log(cfi_kappa_prior_mu), 0.75);
    // D40: under the volume term each contact day observes its own day's share.
    if (n_fvol == 1) beta_fvol[1] ~ normal(0, fvol_beta_prior_sd);
    for (i in 1:CFI_n) {
      real p_cfi = f_crab[cfi_stratum[i]];
      if (n_fvol == 1)
        p_cfi = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[cfi_stratum[i]] + beta_fvol[1] * cfi_x[i]);
      cfi_crab[i] ~ beta_binomial(cfi_total[i], p_cfi * cfi_kappa[1], (1 - p_cfi) * cfi_kappa[1]);
    }
  }
  // 2026-09-09: the combo share's walk and its per-day observation (combo of the typed
  // crabbing boats); proper priors unconditionally within the branch.
  if (n_c_dyn == 1) {
    if (f_walk_df > 0) z_c ~ student_t(f_walk_df, 0, 1);
    else               z_c ~ std_normal();
    sigma_c[1]   ~ normal(0, c_walk_sd_prior);
    cfc_kappa[1] ~ lognormal(log(cfc_kappa_prior_mu), 0.75);
    for (i in 1:CFC_n)
      cfc_combo[i] ~ beta_binomial(cfc_crab[i],
                                   combo_c[cfc_stratum[i]] * cfc_kappa[1],
                                   (1 - combo_c[cfc_stratum[i]]) * cfc_kappa[1]);
  }
  // improvement 8: OSP crab-only stream. Binomial on the OBSERVED OSP daily totals, so f
  // stays out of the effort/CPUE likelihoods and the boat remains exactly linear in f.
  if (osp_crab_lower == 1) {
    osp_f_kappa[1] ~ lognormal(log(osp_f_kappa_prior_mu), 0.75);
    if (n_f_dyn == 1) {
      // review item 1B / 2026-09-09: OSP sees f x (1 - c[k]); the R side switches
      // combo_dynamic on whenever this stream is on, so combo_c is live here.
      for (i in 1:OSPF_n) {
        // D40: the day's own share under the volume term (x from OSP's own daily total)
        real f_osp = f_crab[osp_f_stratum[i]];
        real p_osp;
        if (n_fvol == 1)
          f_osp = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[osp_f_stratum[i]] + beta_fvol[1] * osp_f_x[i]);
        p_osp = f_osp * (1 - combo_c[osp_f_stratum[i]]);
        osp_f_crab[i] ~ beta_binomial(osp_f_total[i], p_osp * osp_f_kappa[1],
                                      (1 - p_osp) * osp_f_kappa[1]);
      }
    } else if (crab_fraction_dynamic == 0) {
      for (k in 1:n_f_strata) f_lower_param[k] ~ beta(1, 1);
      // One observation per OSP day. osp_f_stratum only ever points at strata that
      // cleared the minimum, so f_lower_param there is the live parameter (never the
      // pinned 0 that f_lower carries for data-free strata).
      for (i in 1:OSPF_n)
        osp_f_crab[i] ~ beta_binomial(osp_f_total[i],
                                      f_lower_param[osp_f_stratum[i]] * osp_f_kappa[1],
                                      (1 - f_lower_param[osp_f_stratum[i]]) * osp_f_kappa[1]);
    }
  }

  // GR-7 A1: effort has a SINGLE shared level (index 1); CPUE is per gear.
  mu_mu_E[1] ~ normal(value_normal_mu_mu_E, value_normal_sigma_mu_E);
  for (s in 1:S) {
    omega_E_0_raw[1,s] ~ std_normal();      // B1.3: prior on raw; omega_E_0 scaled in TP
    if (use_mu_hier_E == 1) eps_mu_E[1,s] ~ std_normal();
  }
  for (g in 1:G) {
    mu_mu_C[g] ~ normal(value_normal_mu_mu_C, value_normal_sigma_mu_C);
    for (s in 1:S) {
      omega_C_0_raw[g,s] ~ std_normal();
      if (use_mu_hier_C == 1) eps_mu_C[g,s] ~ std_normal();
    }
  }

  // GR-7 Phase 2: Dirichlet gear-share layer. Runs ONLY when toggled on (else
  // pi_gear has no rows). Because pi_gear appears in no likelihood term, this
  // statement IS its full conditional: each period x day_type share is
  // Dirichlet(alpha0_gear + n_weighted_gear), i.e. the interview counts shrunk
  // toward a flat alpha0_gear floor. The resulting share uncertainty enters the
  // fit only through O in the transformed block, widening C_sum_gear without
  // touching C_sum or the effort/CPUE parameters.
  if (gear_share_dirichlet == 1) {
    for (p in 1:P_n)
      for (dt in 1:n_day_types)
        pi_gear[p, dt] ~ dirichlet(rep_vector(alpha0_gear, G) + to_vector(n_weighted_gear[p, dt]));
  }

  // B1.5: effort-count overdispersion marginalized to neg_binomial_2. The prior
  //       form was Gear_I ~ Poisson(lambda * eps_E_H_obs * R_G) with
  //       eps_E_H_obs ~ Gamma(r_E, r_E); integrating out eps_E_H_obs gives
  //       neg_binomial_2(lambda * R_G, r_E) exactly (identical mean and variance).
  //       r_E = 1 / sigma_r_E^2 is unchanged, so the overdispersion is the same;
  //       only the per-observation latent eps parameters (and their funnel) are
  //       removed. The trailer keeps the gear-resolved / R_G_boat structure.

  // --- Gear counts: total gear across gear types = sum_g lambda_E[.,g] (GR-7 A1) ---
  for (i in 1:Gear_n) {
    Gear_I[i] ~ neg_binomial_2(
      sum(lambda_E_S[section_Gear[i]][day_Gear[i], ]) * R_G
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_Gear[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }

  // --- Trailer counts: lambda_E = gear in water; trailers = gear / R_G_boat = groups ---
  for (i in 1:T_n) {
    T_I[i] ~ neg_binomial_2(
      sum(lambda_E_S[section_T[i]][day_T[i], ]) / R_G_boat
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_T[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }

  // --- Phase 1b: OSP boat-count stream. OSP_I is the daily total of ALL private
  // boats = (boat groups present = sum_g lambda_E / R_G_boat) * kappa_OSP, with
  // kappa_OSP the within-day boat turnover (OSP/trailer overlap ratio). Own r_OSP.
  for (i in 1:OSP_n) {
    // Phase 3: osp_scale_is_tau = 1 uses L (tau_boat) as the turnover so OSP identifies
    // tau; 0 keeps the free kappa_OSP (Phase 1). See dev note (kappa_OSP ~2.7 vs tau ~1.2).
    OSP_I[i] ~ neg_binomial_2(
      (sum(lambda_E_S[section_OSP[i]][day_OSP[i], ]) / R_G_boat)
        * (osp_scale_is_tau == 1 ? L[day_OSP[i]] : kappa_OSP), r_OSP
    );
  }

  if (zi_catch == 1) theta_C[1] ~ beta(zi_catch_prior_a, zi_catch_prior_b);

  // --- Interview CPUE ---
  for (a in 1:IntC) {
    real mu_c = lambda_C_S[section_IntC[a]][day_IntC[a], gear_IntC[a]] * h[a];
    if (zi_catch == 1) {
      // D6: log_mix(t, x, y) = log(t*exp(x) + (1-t)*exp(y)); exp(0) = 1 is the structural zero.
      if (c[a] == 0)
        target += log_mix(theta_C[1], 0, neg_binomial_2_lpmf(0 | mu_c, r_C));
      else
        target += log1m(theta_C[1]) + neg_binomial_2_lpmf(c[a] | mu_c, r_C);
    } else {
      c[a] ~ neg_binomial_2(mu_c, r_C);
    }
  }

  for (a in 1:IntA_gear) {
    Gear_A[a] ~ poisson(A_A_gear[a] * R_G);
  }

  // --- Gear per boat group: learn R_G_boat from interview data ---
  for (a in 1:IntA_trailer) {
    Gear_A_boat[a] ~ poisson(R_G_boat);
  }
}

generated quantities {
  matrix[G*S, G*S] Omega_C;
  matrix[S, S] Omega_E;               // GR-7 A1: effort correlation is over S
  array[S] matrix<lower=0>[D,G] lambda_Ctot_S;
  array[S] matrix<lower=0>[D,G] C;
  array[S] matrix<lower=0>[D,G] E;
  real<lower=0> C_sum;
  real<lower=0> C_expected_sum;   // B1.8 gate: expected (deterministic) catch sum
  real<lower=0> E_sum;
  real R_G_out;
  real R_G_boat_out;
  real kappa_OSP_out;     // Phase 1b: OSP-to-trailer scale
  vector[n_f_strata] f_crab_out;   // Phase 3: per-stratum crabbing fraction
  vector[n_f_strata] f_lower_out;  // improvement 8: OSP crab-only lower bound on f (item 1B: the implied crab-only share f(1-c))
  real osp_f_kappa_out;        // improvement 8: daily-share overdispersion of the OSP bound
  // D40: the volume slope, and each stratum's share as the totals apply it (boat-weighted:
  // sum_d V_d f_d / sum_d V_d). Zero-size when the term is off.
  vector[n_fvol] beta_fvol_out;
  vector[n_f_strata * n_fvol] f_crab_bw_out;
  real sigma_f_out;            // review item 1B: step SD of the logit-f walk (0 when the dynamic f is off)
  real cfi_kappa_out;          // review item 1B: contact-stream concentration (0 when off)
  vector[n_f_strata] combo_c_out;   // 2026-09-09: the combo-trip share per stratum (0 when its walk is off)
  real sigma_c_out;                 // 2026-09-09: step SD of the logit-c walk (0 when off)
  real cfc_kappa_out;               // 2026-09-09: combo-stream concentration (0 when off)
  vector[K_open] B_open_out;       // improvement 4 (labels travel out of band; see the driver)
  real sigma_IE_out;      // 5b: exposed for diagnostics (pooled parity)
  vector[sunday_split] B1_sun_out;   // A36: the Sunday increment, zero-size when the split is off
  vector[effort_day_effect] sigma_uE_out;   // A39: the day-effect SD, zero-size when off
  vector<lower=0>[D] L_out;   // 5b: realized day length per day
  real tau_bar_out;   // improvement 2.1: the shared turnover, or 0 when shared_tau = 0
  // D6: zero-inflation reporting, matching the pooled model. theta_C_out is 0.0 and
  // zi_scale is 1.0 when the feature is off, so both columns exist in every run and a
  // cross-track table never has to explain a missing field.
  real theta_C_out;
  real<lower=0, upper=1> zi_scale;

  // Option B: quantities the R driver extracts. With G = 1 (see the G note in the
  // header) the "gear" dimension has length 1 and these collapse to totals.
  //   C_total       expected daily catch, summed over sections and gear. Smooth
  //                 (no Poisson noise); used for daily trajectory plots.
  //   C_gear_pred   PREDICTIVE daily catch by gear (carries Poisson noise); used
  //                 for monthly and season totals so predictive uncertainty
  //                 propagates into the CIs.
  //   C_sum_gear    predictive season total by gear. sum(C_sum_gear) == C_sum.
  //   r_C_gear_out, sigma_eps_C_gear_out
  //                 this model has a single scalar r_C and sigma_eps_C, so these
  //                 are constant across g. They are emitted per-gear for driver
  //                 compatibility and become genuinely per-gear only under the
  //                 gear-resolved reconstruction (Option A).
  vector<lower=0>[D] C_total;
  matrix<lower=0>[D,G] C_gear_pred;
  vector<lower=0>[G] C_sum_gear;
  vector<lower=0>[G] r_C_gear_out;
  vector<lower=0>[G] sigma_eps_C_gear_out;

  // Pointwise log-likelihood for PSIS-LOO (loo package), one entry per obs in
  // each stream, mirroring the model-block likelihood terms exactly. Empty when
  // a stream is absent (log_lik_trailer for shore, log_lik_gear for the boat).
  vector[Gear_n] log_lik_gear;
  vector[T_n] log_lik_trailer;
  vector[OSP_n] log_lik_osp;   // Phase 1b
  vector[IntC] log_lik_catch;

  Omega_C = multiply_lower_tri_self_transpose(Lcorr_C);
  Omega_E = multiply_lower_tri_self_transpose(Lcorr_E);
  R_G_out = R_G;
  R_G_boat_out = R_G_boat;
  kappa_OSP_out = kappa_OSP;   // Phase 1b
  f_crab_out = f_crab;         // Phase 2
  f_lower_out = f_lower;
  osp_f_kappa_out = (osp_crab_lower == 1) ? osp_f_kappa[1] : 0.0;       // improvement 8
  if (n_fvol == 1) {
    vector[n_f_strata] bw_num = rep_vector(0.0, n_f_strata);
    vector[n_f_strata] bw_den = rep_vector(0.0, n_f_strata);
    beta_fvol_out[1] = beta_fvol[1];
    for (d in 1:D) {
      real vd = 0;
      real fd;
      for (s2 in 1:S) vd += sum(lambda_E_S[s2][d, ]) / R_G_boat;
      // D55 (B86): a day that carries its deviation has the level times its day factor as its volume;
      // the factor is the literal 1.0 on every other day, so with boat_day_carry = 0 nothing moves
      vd = fmax(vd * L[d] * ((effort_day_effect == 1 && eday_of_day[d] > 0) ? exp(sigma_uE[1] * uE_raw[eday_of_day[d]] - 0.5 * square(sigma_uE[1])) : 1.0), 1e-9);
      fd = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[f_stratum[d]] + beta_fvol[1] * (log(vd) - fvol_centre[f_stratum[d]]));
      bw_num[f_stratum[d]] += vd * fd;
      bw_den[f_stratum[d]] += vd;
    }
    for (k in 1:n_f_strata)
      f_crab_bw_out[k] = (bw_den[k] > 0) ? bw_num[k] / bw_den[k] : f_crab[k];
  }
  sigma_f_out   = (n_f_dyn == 1) ? sigma_f[1]   : 0.0;                  // review item 1B
  cfi_kappa_out = (n_f_dyn == 1) ? cfi_kappa[1] : 0.0;
  combo_c_out   = combo_c;                                                // 2026-09-09 (zeros when off)
  sigma_c_out   = (n_c_dyn == 1) ? sigma_c[1]   : 0.0;
  cfc_kappa_out = (n_c_dyn == 1) ? cfc_kappa[1] : 0.0;
  B_open_out = B_open;         // improvement 4
  sigma_IE_out = sigma_IE;
  if (sunday_split == 1) B1_sun_out[1] = B1_sun[1];   // A36
  if (effort_day_effect == 1) sigma_uE_out[1] = sigma_uE[1];   // A39
  L_out = L;
  if (shared_tau == 1) tau_bar_out = tau_bar[1];
  else                 tau_bar_out = 0.0;

  // Mirror the model-block likelihood terms exactly (Gear_I, T_I, c).
  for (i in 1:Gear_n) {
    log_lik_gear[i] = neg_binomial_2_lpmf(
      Gear_I[i] | sum(lambda_E_S[section_Gear[i]][day_Gear[i], ]) * R_G
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_Gear[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }
  for (i in 1:T_n) {
    log_lik_trailer[i] = neg_binomial_2_lpmf(
      T_I[i] | sum(lambda_E_S[section_T[i]][day_T[i], ]) / R_G_boat
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_T[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }
  for (i in 1:OSP_n) {   // Phase 1b
    log_lik_osp[i] = neg_binomial_2_lpmf(
      OSP_I[i] | (sum(lambda_E_S[section_OSP[i]][day_OSP[i], ]) / R_G_boat)
        * (osp_scale_is_tau == 1 ? L[day_OSP[i]] : kappa_OSP), r_OSP
    );
  }
  for (a in 1:IntC) {
    real mu_c_gq = lambda_C_S[section_IntC[a]][day_IntC[a], gear_IntC[a]] * h[a];
    if (zi_catch == 1) {
      if (c[a] == 0) log_lik_catch[a] = log_mix(theta_C[1], 0, neg_binomial_2_lpmf(0 | mu_c_gq, r_C));
      else           log_lik_catch[a] = log1m(theta_C[1]) + neg_binomial_2_lpmf(c[a] | mu_c_gq, r_C);
    } else {
      log_lik_catch[a] = neg_binomial_2_lpmf(c[a] | mu_c_gq, r_C);
    }
  }
  if (zi_catch == 1) { theta_C_out = theta_C[1]; zi_scale = 1 - theta_C[1]; }
  else               { theta_C_out = 0.0;         zi_scale = 1.0; }

  C_sum = 0;
  C_expected_sum = 0;
  E_sum = 0;
  C_total     = rep_vector(0, D);
  C_gear_pred = rep_matrix(0, D, G);
  C_sum_gear  = rep_vector(0, G);
  r_C_gear_out         = rep_vector(r_C, G);
  sigma_eps_C_gear_out = rep_vector(sigma_eps_C, G);

  for (g in 1:G) {
    for (d in 1:D) {
      // D40: the day's own share under the volume term, from the model's daily boat volume
      // (the OSP stream's mean); the stratum's share otherwise, bit-identical to before.
      // A39: on a day with gear counts the reported effort and catch carry the fitted day deviation
      // (mean one across days, so an unsampled day's expectation is the level); the literal 1.0 when off,
      // and on every boat day (eday_of_day is built from the gear counts, and under D55's boat_day_carry = 1 also from the sampled
      // trailer days without an OSP count). Computed before the share, which takes the carried volume (B86).
      real df = (effort_day_effect == 1 && eday_of_day[d] > 0)
                ? exp(sigma_uE[1] * uE_raw[eday_of_day[d]] - 0.5 * square(sigma_uE[1])) : 1.0;
      real fd = f_crab[f_stratum[d]];
      if (n_fvol == 1) {
        real vd = 0;
        for (s2 in 1:S) vd += sum(lambda_E_S[s2][d, ]) / R_G_boat;
        vd = fmax(vd * L[d] * df, 1e-9);   // D55 (B86): df is 1.0 unless the day carries its deviation
        fd = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[f_stratum[d]] + beta_fvol[1] * (log(vd) - fvol_centre[f_stratum[d]]));
      }
      for (s in 1:S) {
        // P1: E_scale converts lambda_E to the unit of h (see effort_scale_gear).
        // D6: zi_scale = 1 - theta_C, and 1.0 when the feature is off. The NB2 component
        // rises to absorb the zeros theta_C removed, so without this the season total would
        // inflate by 1 / (1 - theta_C) purely as an artefact of turning ZI on.
        lambda_Ctot_S[s][d,g] = lambda_E_S[s][d,g] * E_scale * L[d] * lambda_C_S[s][d,g] * fd * zi_scale * df;
        C_expected_sum = C_expected_sum + lambda_Ctot_S[s][d,g];
        C_total[d] = C_total[d] + lambda_Ctot_S[s][d,g];
        if (lambda_Ctot_S[s][d,g] < 1e9) {
          C[s][d,g] = poisson_rng(lambda_Ctot_S[s][d,g]);
        } else {
          C[s][d,g] = lambda_Ctot_S[s][d,g];
        }
        C_sum = C_sum + C[s][d,g];
        C_gear_pred[d,g] = C_gear_pred[d,g] + C[s][d,g];
        C_sum_gear[g]    = C_sum_gear[g] + C[s][d,g];
        E[s][d,g] = lambda_E_S[s][d,g] * E_scale * L[d] * fd * df;
        E_sum = E_sum + E[s][d,g];
      }
    }
  }
}
