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
// Pooled CPUE Crab Creel Model
// Adaptive-resolution AR(1) + CPUE Day-Type Effect + L_effective Uncertainty
//
// The AR(1) processes for effort and CPUE evolve over P_n temporal periods.
// The R preprocessing selects the resolution (daily, weekly, biweekly, or monthly)
// based on data density for each population × sub-season, then sets:
//   P_n = number of AR periods (= D for daily, ~D/7 for weekly, etc.)
//   period[d] = mapping from each day to its AR period index
//
// When P_n = D and period[d] = d, this is equivalent to a daily AR(1).
// When P_n = n_months and period maps days to months, it behaves as
// a monthly AR(1). The Stan code is identical in both cases.
//
// Additional features:
//   - B1_C: weekend CPUE effect
//   - L_effective / turnover tau as a parameter with lognormal prior
//   - Data-driven R_G prior from interview data
//   - R_G_boat (gear per boat group) with a lognormal prior (POOL-1)
//   - effort_scale_gear: E carries the unit of h (P1 / POOL-3)
//   - Sparse overdispersion (observation-indexed)
//   - I/E direct effort integration
//   - Dual reporting: expected catch + predictive draws
//
// v7.6 (POOL-1 + POOL-3, 2026-07-10): the BOAT is moved onto the gear-deployment
//   scale, matching crab_bss_gear_resolved.stan. R_T is replaced by R_G_boat with
//   trailer counts T_I ~ neg_binomial_2(lambda_E / R_G_boat, r_E) and interviews
//   Gear_A_boat ~ poisson(R_G_boat), so lambda_E is GEAR (not groups). effort_scale_gear
//   / E_scale generalize E = lambda_E * E_scale * L; the driver sends h = number_of_gear
//   and L = tau_boat for the boat. This removes the POOL-1 (R_T pinned at 1) and
//   POOL-3 (flat L = 24 gear-hours) defects; the boat number moves and must be
//   confirmed by a run. (This entry used to end "Shore is unchanged (crabber-hours,
//   E_scale = 1)", which was the only statement about the shore unit in this header and was
//   retired by v7.7 below; corrected 2026-09-12.)
//
// v7.7 (POOL-7, 2026-07-11): THE SHORE MOVES TOO, so both populations run on
//   gear-deployments. Shore h = number_of_gear, E_scale = R_G, and L = tau_shore, a
//   dimensionless turnover (2.477 derived from the I/E time column on 2024-25). No day
//   length appears in the production expansion; L_effective in hours is a diagnostic.
//
// v6.6 (B1.3): the AR(1) initial states omega_E_0 / omega_C_0 are non-centered
//   (omega_*_0 = stationary SD x raw) to remove the centered funnel that drove
//   the boat divergences (~98% of iterations). The implied prior is unchanged,
//   so the posterior is the same; only the sampling geometry improves.
//
// v6.7 (B1.5): the per-observation effort overdispersion is marginalized. The
//   gamma-Poisson form Poisson(lambda * eps_E_H_obs * R) with
//   eps_E_H_obs ~ Gamma(r_E, r_E) is replaced by its exact marginal,
//   neg_binomial_2(lambda * R, r_E), for both gear and trailer counts. This
//   removes the n_effort_obs latent eps_E_H_obs parameters, a centered
//   high-dimensional funnel (neck at large r_E / small sigma_r) that survived
//   the B1.3 non-centering and produced the residual shore divergences. The
//   marginalization is exact (gamma-Poisson == negative binomial), so the
//   posterior over every reported quantity is unchanged; only nuisance
//   parameters and the funnel are removed. The interview catch likelihood
//   already used neg_binomial_2(.., r_C); the effort counts now match it.
//
// v6.8 (B1.6): sigma_IE is given a proper prior unconditionally. Previously the
//   prior sat inside if (IE_n > 0), so for a fit with no I/E data (the boat)
//   sigma_IE had no prior and no likelihood, an improper flat direction that
//   drifted to ~1e307 and was the boat's dominant divergence source. sigma_IE
//   is decoupled from effort and catch, so this is inference-preserving for the
//   reported quantities; it only makes the posterior proper.
//
// v6.9 (B1.7) ATTEMPTED AND REVERTED (2026-06-21). Collapsing the single-cell
//   hierarchical scale (removing sigma_mu_E / eps_mu_E and the C counterparts so
//   mu_E = mu_mu_E) cleared the boat funnel in offline diagnosis, but in the
//   production run it made the shore all-gear fit hang. That fit is a daily AR
//   over 289 days with ~50% of days unobserved; removing the level term that was
//   decoupled from the AR forced the overall level to reconcile directly against
//   the high-dimensional AR process, a long thin ridge the sampler traverses with
//   maximal-length trajectories (max_treedepth saturation, ~2^14 leapfrog steps
//   per iteration). shore ring-net (76 days, denser) completed in ~8 min; shore
//   all-gear did not finish in 24 h, whereas v6.8 completed it with treedepth 0%.
//   The hierarchy is restored (this file is back to the v6.8 structure). The boat
//   stays on PE; the durable fix is a more informative boat effort series, not
//   parameter surgery. See documentation Section 14.
//
// 2026-09-29 (T2.5, D33): the collapse is now AUTOMATIC with one section (S == 1),
//   exactly as the gear-resolved model's P2 has done since v6.0. What changed since
//   B1.7: every shore fit is on a coarse AR (weekly all-gear, biweekly pot closure,
//   2026-09-07), so there is no 289-day daily ridge for the level to reconcile
//   against, and the gear track fits the same data with the layer collapsed. The
//   eps_mu_* matrices are zero-size when collapsed; sigma_mu_* stay, prior-only.
//
// 2026-09-08 (review item 1B): the crabbing fraction f becomes DYNAMIC. Under
//   crab_fraction_dynamic = 1, logit f follows a random walk across the strata in
//   chronological order (non-centred, learned step SD, optional Student-t steps for the
//   seasonal regime jumps), observed per DAY by the sampler boat contacts (every private
//   boat approached, crabbing or not; beta-binomial) and, when OSP's crabbing-only column
//   is present, by the OSP counts through f x (1 - combo_c). The Phase 3 / improvement 8
//   construction stays in the file, gated on crab_fraction_dynamic = 0, as the control.
//   f still enters generated quantities only, so effort and CPUE are untouched by it.
// =============================================================================

data {
  int<lower=1> D;                        // Number of days in sub-season
  int<lower=1> G;                        // Number of gear groups (1 in pooled)
  int<lower=1> S;                        // Number of sections (1)
  int<lower=1> P_n;                      // Number of AR periods
  array[D] int<lower=1> period;               // Day-to-period mapping
  vector<lower=0,upper=1>[D] w;          // Weekend indicator
  vector<lower=0,upper=1>[D] holiday;    // Holiday indicator
  // A36 (2026-10-16): THE SATURDAY/SUNDAY SPLIT OF THE WEEKEND EFFORT EFFECT. sunday_split = 1
  // adds a Sunday increment B1_sun to the EFFORT process, so the day-type multiplier is 1 on a
  // weekday, exp(B1) on a Saturday, exp(B1 + B1_sun) on a Sunday, and exp(B2) more on a holiday
  // on top of whichever day it fell on. sunday[d] is the CALENDAR Sunday (the R prep's
  // day_type_num_sunday): a Sunday holiday carries w, sunday and holiday, and days_wkend does not
  // move it. The CPUE process keeps its pooled weekend effect (B1_C on w). The reason it exists:
  // Sunday is sampled on 10 of 196 boat days and 4 of 145 shore days in the 2024-25 all-gear
  // window, so a pooled weekend effect is Saturday's effect applied to every Sunday with
  // Saturday's precision; the increment lets the Sundays that were counted (the OSP totals on
  // 27 of them for the boat) say how far Sunday sits from Saturday, and carries the uncertainty
  // where they were not. sunday_split = 0 is bit-identical to the model without it (B1_sun is
  // zero-size, so the unconstrained parameter vector is unchanged).
  int<lower=0,upper=1> sunday_split;
  vector<lower=0,upper=1>[D] sunday;
  // improvement 4 (2026-08-25): OTHER-FISHERY OPENER EFFORT COVARIATES.
  // Generalizes the single razor-dig indicator into a K_open-column design matrix on
  // the EFFORT process, so any opener (razor dig, MA2 halibut / salmon / bottomfish)
  // can enter either population's effort model. A razor-only run with K_open = 1 is
  // mathematically identical to the retired B3 * razor[d] term.
  //
  // ON "IDENTICAL", PRECISELY. At K_open = 0 the term drops out and no B_open parameter
  // exists, so the POSTERIOR over every reported quantity is unchanged. It is NOT
  // bit-identical to a pre-2026-08-25 pooled run: the retired `real B3` was declared
  // unconditionally with a proper prior and, when razor was all zeros, entered no
  // likelihood -- a genuine sampled dimension that is now gone. Removing it changes the
  // HMC trajectories and the RNG stream, so a fixed-seed rerun will not diff to zero
  // against Run 6. Judge a baseline-reproduction run on medians and intervals within
  // Monte Carlo error, not by comparing CSVs byte for byte. (The gear-resolved model
  // never carried B3, and every parameter this patch adds there is zero-size at the
  // default settings, so IT is bit-identical and is the sharp canary for this batch --
  // which is why crab_bss_gear_resolved.stan's osp_f_kappa is declared as a
  // size-zero-when-off vector rather than an unconditional scalar.)
  // The driver owns column selection (manual, or automatic on the spillover diagnostic's
  // multiplicity-adjusted p-values) and passes the column labels back out of band.
  // CPUE deliberately gets no opener covariate: every opener-vs-catch-rate test in the
  // 2024-25 diagnostic was null.
  int<lower=0> K_open;
  // Passed FLAT (column-major, length D * K_open) rather than as a matrix, so the data
  // block never contains a zero-extent container: rstan marshals a zero-length vector
  // reliably (the same pattern the empty effort streams already use), whereas a D x 0
  // matrix is an unnecessary edge case. Rebuilt as a matrix in transformed data.
  vector[D * K_open] X_open_flat;
  array[D,S,G] real<lower=0> O;               // Open/closed

  // POOL-4: mu-hierarchy collapse lever. Since T2.5 (2026-09-29) the hierarchy is
  // collapsed automatically whenever S == 1 (every production fit; see transformed data),
  // so this lever only matters for a fit with S > 1, where 1 forces mu = mu_mu. Exposed as
  // data so it can be set per fit from the driver (params$collapse_mu_hier).
  int<lower=0,upper=1> collapse_mu_hier;
  // A31 (2026-09-29): which single-section (S == 1) level hierarchies are collapsed.
  // 0 = none (the pre-A31 model exactly), 1 = the EFFORT level only (the sigma_mu_E funnel of
  // D33), 2 = effort and CPUE. Set from run_config$mu_hier_collapse_single, so the change can be
  // priced and reversed without editing this file. With S > 1 both hierarchies pool as before.
  int<lower=0,upper=2> mu_hier_collapse_single;

  // --- Day length / effort expansion factor L ---
  //   shore: since v7.7 the gear-deployment TURNOVER tau_shore (dimensionless), prior-centred
  //         on the I/E-derived value; it was an effective day length in hours before v7.7 (D42).
  //   boat (POOL-3): tau, the gear-deployment TURNOVER (dimensionless), a
  //         PARAMETER (estimate_L = 1) prior-centred on L_data with log-scale SD
  //         L_prior_sigma, replacing the old flat L = 24 h.
  vector<lower=0>[D] L_data;
  int<lower=0,upper=1> estimate_L;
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
  vector<lower=0>[D] L_prior_sigma;

  // P1 (POOL-3): does the effort expansion count CRABBERS (lambda_E, scale 0) or
  // GEAR (lambda_E * R_G, scale 1)? Shore crabber-hours and the boat (lambda_E is
  // already gear, via R_G_boat) use 0; the shore gear-hours / gear-deployments
  // options use 1. E and the catch expansion are multiplied by E_scale so E always
  // carries the same unit as the CPUE denominator h.
  int<lower=0, upper=1> effort_scale_gear;

  // --- Effort observations (sparse overdispersion) ---
  int<lower=0> n_effort_obs;

  int<lower=0> Gear_n;
  array[Gear_n] int<lower=1> day_Gear;
  array[Gear_n] int<lower=1> section_Gear;
  array[Gear_n] int<lower=0> Gear_I;

  int<lower=0> T_n;
  array[T_n] int<lower=1> day_T;
  array[T_n] int<lower=1> section_T;
  array[T_n] int<lower=0> T_I;

  // 2026-10-18 (D45 experiment lever, CHANGE_REGISTER B68): a per-SAMPLED-DAY effect shared by
  // the day's repeat counts. Float 20 takes three counts on most two-sampler days and they are
  // near-replicates (intraclass correlation 0.83 on 2024-25), while the likelihood below treats
  // each count as an independent draw about the day's level. With effort_day_effect = 1 every
  // count's expectation is multiplied by exp(sigma_uE * uE_raw[day] - sigma_uE^2 / 2), one uE per
  // sampled day (n_Eday of them, indexed by Eday_Gear / Eday_T), so the day-level deviation is
  // absorbed by uE and r_E describes the within-day spread. The factor has mean ONE across days,
  // so lambda_E stays the expected count level and an unsampled day's expected effort is the
  // level; the first cut (the same day) lacked the - sigma_uE^2 / 2 and read the shore all-gear
  // effort 5.8% low for that reason alone (campaign 1z.14). On a day with gear counts the
  // generated quantities carry the fitted deviation (eday_of_day, transformed data). Zero-size
  // when off, and the OFF multiplier is the literal 1.0, so the OFF path is bit-identical (the
  // pooled track only; the gear program is unchanged).
  int<lower=0, upper=1> effort_day_effect;
  int<lower=0> n_Eday;
  array[Gear_n] int<lower=1> Eday_Gear;
  array[T_n] int<lower=1> Eday_T;
  real<lower=0> value_normal_sigma_uE;
  // D55 (B86, 2026-11-25): 1 = a sampled TRAILER day with no OSP count carries its fitted day deviation
  // into the reported effort and catch, as a shore day with gear counts does; 0 (ships) = every boat day
  // reports the level, as since A39. Read only in transformed data (eday_of_day); 0 is bit-identical.
  int<lower=0, upper=1> boat_day_carry;

  // --- Phase 1: OSP boat-count observations (second boat effort stream) ---
  // OSP_I is the DAILY BOAT TOTAL (all private boats) on OSP-sampled days. It
  // observes the same latent lambda_E as the trailer stream, via a scale
  // coefficient kappa_OSP (~ the OSP/trailer overlap ratio). Empty (OSP_n = 0)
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

  // --- Interview CPUE ---
  int<lower=0> IntC;
  array[IntC] int<lower=1> day_IntC;
  array[IntC] int<lower=1> gear_IntC;
  array[IntC] int<lower=1> section_IntC;
  array[IntC] int<lower=0> c;
  vector<lower=0>[IntC] h;

  // --- Zero-inflated catch likelihood (2026-09-02; ADOPTED 2026-09-07, ON for shore) ---
  // WHY IT EXISTS. The 2026-09-01 validation batch scored the PPC zero bin as the observed
  // zero COUNT against the model's own expected count over ALL interviews, with a
  // Poisson-binomial SD. Every BOAT stream sat inside |z| = 2.3. The two SHORE CATCH
  // streams did not: shore all-gear 676 observed zeros against 605.4 expected (z = +3.8,
  // n = 1,649) and shore pot closure 146 against 118.5 (z = +2.9, n = 627). Same direction,
  // two independent fits, so the NB2 places too little mass at zero on the shore catch
  // stream specifically. Tier 3 of the backlog makes prototyping ZINB conditional on exactly
  // this read, and the 2026-09-01 batch is the first time the read existed.
  //
  // zi_catch = 1 replaces the catch pmf with a two-component mixture: with probability
  // theta_C the interview is a structural zero, otherwise it is NB2 as before. theta_C is
  // declared vector<lower=0,upper=1>[zi_catch], so at zi_catch = 0 it is ZERO-SIZE and the
  // unconstrained parameter vector is unchanged from the pre-2026-09-02 model. That is the
  // same guard pattern shared_tau and f_lower use, and it is what makes an OFF run
  // bit-identical rather than merely similar.
  //
  // IT IS SET PER FIT, NOT PER RUN. prep_bss_crab_pooled.R turns it on only for populations
  // named in params$catch_zi_populations (default "shore"), so a single run carries the
  // shore fits as treatment and the boat fits as an untouched negative control.
  int<lower=0, upper=1> zi_catch;
  real<lower=0> zi_catch_prior_a;         // Beta(a, b) prior on theta_C
  real<lower=0> zi_catch_prior_b;

  // --- Gear-per-crabber interviews ---
  int<lower=0> IntA_gear;
  array[IntA_gear] int<lower=0> Gear_A;
  array[IntA_gear] int<lower=1> A_A_gear;

  // --- Gear-per-boat-group interviews (POOL-1) ---
  // Replaces T_A_int / A_A_trailer. The model learns R_G_boat (mean gear deployed
  // per boat group) directly from observed number_of_gear via
  // Gear_A_boat[a] ~ poisson(R_G_boat), mirroring crab_bss_gear_resolved.stan.
  int<lower=0> IntA_trailer;
  array[IntA_trailer] int<lower=1> Gear_A_boat;

  // --- I/E direct effort observations ---
  int<lower=0> IE_n;
  array[IE_n] int<lower=1> day_IE;
  array[IE_n] int<lower=1> section_IE;
  vector<lower=0>[IE_n] IE_crabber_hours;
  // A37 (2026-10-16, D35): which population the I/E stream belongs to, as in
  // crab_bss_gear_resolved.stan. 0 (shore): IE_crabber_hours holds the observation the effort
  // unit names (crabber arrivals under gear-deployments), predicted lambda_E * L. 1 (boat): it
  // holds WBL boat trips, predicted (lambda_E / R_G_boat) * L, lambda_E being gear in the
  // water, lambda_E / R_G_boat the boat groups present and L = tau the deployment turnover.
  // IE_n = 0 (every 2024-25 boat fit) leaves the fit exactly as before.
  int<lower=0,upper=1> ie_group_scale;

  // --- Hyperparameters ---
  real value_cauchyDF_sigma_eps_E;
  real value_cauchyDF_sigma_eps_C;
  real value_cauchyDF_sigma_r_E;
  real value_cauchyDF_sigma_r_C;
  real value_betashape_phi_E_scaled;
  real value_betashape_phi_C_scaled;
  real value_normal_sigma_B1;
  real value_normal_sigma_B2;
  real value_normal_sigma_B1_C;
  real value_normal_sigma_B2_C;   // item 6a: holiday CPUE effect (B2_C) prior scale
  real value_normal_sigma_B1_sun; // A36: the Sunday increment's prior scale (sunday_prior_sd)
  real value_normal_sigma_B_open; // improvement 4: opener effort-covariate prior scale
  // item 6b: same-day-effort CPUE density-dependence (OFF by default). estimate_cpue_density
  // toggles the gamma_C term; log_E_ref centers the log-effort covariate (per fit, = the
  // effort level prior mu_E) so gamma_C does not soak up the CPUE intercept.
  int<lower=0,upper=1> estimate_cpue_density;
  real log_E_ref;
  real value_normal_mu_mu_C;
  real value_normal_sigma_mu_C;
  real value_normal_mu_mu_E;
  real value_normal_sigma_mu_E;
  real value_cauchyDF_sigma_mu_C;
  real value_cauchyDF_sigma_mu_E;

  // --- Data-driven priors ---
  real<lower=0> R_G_prior_mu;
  real<lower=0> R_G_prior_sigma;
  // POOL-1: R_T_alpha / R_T_beta removed. R_G_boat now carries a fixed lognormal
  // prior (see model block), matching crab_bss_gear_resolved.stan.

  // Phase 1: kappa_OSP (OSP-to-trailer scale) lognormal prior, centered on the
  // OSP/trailer overlap ratio (~3) measured by diagnose_osp_trailer_overlap().
  real<lower=0> osp_scale_prior_mu;
  real<lower=0> osp_scale_prior_sigma;

  // Phase 2: crabbing fraction f (boat only). apply_crab_fraction = 0 pins f = 1
  // (behavior-neutral: shore, or use_crab_fraction = FALSE). When estimate = 1, f is a
  // Beta(alpha0, beta0) parameter (prior centered on the set value) optionally updated by
  // the I/E crab-vs-total classification (n_crab of n_total); when estimate = 0, f is
  // pinned to crab_fraction_value (a hard set value). f enters ONLY generated quantities,
  // scaling boat effort and catch, so it never perturbs the effort/CPUE sampling.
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
  // improvement 8 (2026-08-25): OSP CRAB-ONLY COUNTS AS A LOWER BOUND ON f.
  // D42 (2026-10-18): the HARD-bound construction described in this paragraph is the LEGACY
  // path, live only when crab_fraction_dynamic = 0. The shipped model (the dynamic f of review
  // item 1B, with A33's stream on) uses the same per-day counts as a beta-binomial observation
  // of f(1 - c), c the combo-trip share, in the model block; f_lower_param is then zero-size.
  // OSP can report how many boats were labelled crabbing ONLY; it cannot see combo
  // trips (a boat crabbing AND fishing something else is labelled by the other
  // fishery), so the OSP crab-only share is a LOWER BOUND on f, never an estimate of
  // it. The bound is imposed by construction:
  //     f_lower[k] ~ Beta(1,1),  osp_f_n_crab[k] ~ Binomial(osp_f_n_total[k], f_lower[k])
  //     f[k]       = f_lower[k] + (1 - f_lower[k]) * theta[k]
  // theta[k] is the share of the NOT-crab-labelled boats that were also crabbing. With
  // osp_crab_lower = 0, or in a stratum with no OSP classification, f_lower[k] is pinned
  // to 0 and f[k] = theta[k], which reproduces the Phase 2/3 scalar/stratum f EXACTLY
  // (the R side then sets crab_fraction_alpha0/beta0 to the ordinary f prior rather than
  // the combo prior, so the degradation is exact, not approximate).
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
  // and on the legacy path the bound is HARD: an over-precise f_lower would force f up with
  // unearned confidence. Under the dynamic f the same kappa prices the f(1 - c) observation.
  int<lower=0> OSPF_n;
  array[OSPF_n] int<lower=1,upper=n_f_strata> osp_f_stratum;
  array[OSPF_n] int<lower=0> osp_f_total;
  array[OSPF_n] int<lower=0> osp_f_crab;
  real<lower=0> osp_f_kappa_prior_mu;
  // REVIEW ITEM 1B (2026-09-08): THE DYNAMIC CRABBING FRACTION.
  // crab_fraction_dynamic = 1 replaces the per-stratum Beta/Binomial construction above
  // (kept, gated, as the Phase A control) with a random walk on the LOG-ODDS of f across
  // the strata in chronological order:
  //     eta[k] = f_level_mu + f_level_sd * z[k]                        if f_walk_prev[k] == 0
  //     eta[k] = eta[f_walk_prev[k]] + sigma_f * sqrt(f_walk_gap[k]) * z[k]   otherwise
  //     f[k]   = inv_logit(eta[k]),   z ~ N(0,1) or Student-t(f_walk_df),   sigma_f ~ half-N
  // "This month's crabbing share is probably close to last month's": a month with five
  // contacts borrows from its neighbours instead of falling back to a guess, and sigma_f
  // (how far consecutive months actually move) is learned from the well-sampled months.
  // Student-t innovations (f_walk_df > 0) let the two regime jumps of a season (into and
  // out of the winter, when the other fisheries close) through without loosening every
  // quiet step; f_walk_df <= 0 gives the Gaussian walk. f_walk_prev encodes the walk
  // order and its chains (month strata: k-1; month x day-type: the same day type's
  // previous month; day_type / opener alone: 0, every stratum anchored on the level
  // prior). f_walk_gap is the number of months to the predecessor (1 = adjacent), so a
  // window with a gap takes a proportionally wider step.
  //
  // TWO CLASSIFICATION STREAMS, PER DAY, BOTH BETA-BINOMIAL. The sampler CONTACTS (every
  // private boat approached at the launch, crabbing or not; a combo trip counts as
  // crabbing because the sampler saw the crab gear) observe f itself:
  //     cfi_crab[i] ~ beta_binomial(cfi_total[i], f[k(i)] * kappa_I, (1 - f[k(i)]) * kappa_I)
  // OSP's crabbing-ONLY column labels a combo trip by the other fishery, so it observes
  // f x (1 - c), with c the combo-trip share among crabbing boats:
  //     osp_f_crab[j] ~ beta_binomial(osp_f_total[j], p_j * kappa_O, (1 - p_j) * kappa_O),
  //     p_j = f[k(j)] * (1 - c[k(j)])
  // THE COMBO SHARE c IS OBSERVED (2026-09-09). The interview workbook now carries the
  // TRIP TYPE of every contacted boat (crab only / <fishery> & crab / finfish only / non
  // fishing), so the combo count among a day's typed crabbing boats is a direct
  // observation of c, per day and per stratum:
  //     cfc_combo[i] ~ beta_binomial(cfc_crab[i], c[k(i)] * kappa_C, (1 - c[k(i)]) * kappa_C)
  // c[k] gets the same logit random walk as f (its own step SD sigma_c, the same walk
  // order and innovations), because the combo share is as seasonal as f itself: none in
  // winter, when no other fishery is open, and half or more of the crabbing boats in the
  // salmon and bottomfish months. With the contacts typed, OSP's crab-only count is no
  // longer needed to identify anything; when it arrives it is a second observation of
  // f(1 - c) that checks the contacts against an all-day count. Both denominators are
  // OBSERVED boat counts, never the latent effort, so f stays out of the effort and CPUE
  // likelihoods: the joint posterior factorizes and the boat total remains linear in f.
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
  // (the R side sets it whenever typed contacts or an OSP crab-only stream exist)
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
  matrix[D, K_open] X_open;   // improvement 4: rebuilt from the flat opener design vector
  // review item 1B: which of the two f constructions is live. Both are 0 when f is pinned
  // or off, so every f parameter below is zero-size and the unconstrained parameter
  // vector is unchanged (the fixed-seed reproduction test of behaviour-neutrality).
  int n_f_dyn = crab_fraction_estimate * crab_fraction_dynamic;
  int n_uE = (effort_day_effect == 1) ? n_Eday : 0;   // D45 lever: the day effects, zero-size when off
  // D45 lever: the sampled-day index of each day for the GEAR counts (0 when the day has none), so the
  // generated quantities can carry the fitted day deviation on the shore's sampled days. Built from the
  // gear counts only: on the boat the day's level is pinned by OSP's every-boat total, so the trailer
  // counts' shared deviation is a snapshot nuisance and the reported boat effort keeps the level.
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
  // T2.5 (2026-09-29, D33): the single-cell level hierarchy is COLLAPSED whenever there is
  // one section. With S == 1, mu_E[g,1] = mu_mu_E[g] + eps_mu_E[g,1] * sigma_mu_E has one
  // element per level, so only the SUM enters the likelihood: mu_mu_E and
  // sigma_mu_E * eps_mu_E trade off exactly, sigma_mu_E follows its half-Cauchy prior, and
  // the product is the funnel the shore all-gear fit's divergences sat on (4.07% on the
  // authoritative run; one container render left a chain stuck in it and failed the gate).
  // The level is then mu_mu_E alone, on its normal(value_normal_mu_mu_E, 2) prior, and
  // eps_mu_E / eps_mu_C are zero-size. sigma_mu_E / sigma_mu_C keep their proper priors and
  // enter nothing, so they report their PRIOR (flagged by bss_decoupled_reasons()). This is
  // the gear-resolved model's P2 structure, which has fitted the same data cleanly
  // (0.14% divergences on its 2026-09-28 shore all-gear fit). With S > 1 the hierarchy pools
  // across sections as before, and collapse_mu_hier = 1 still forces the collapse there.
  // (The 2026-06-21 B1.7 collapse hung a DAILY-AR shore fit; that fit is weekly since
  // 2026-09-07, and the container validation of this change is CHANGE_REGISTER A31.)
  int<lower=0, upper=1> use_mu_hier_E = (collapse_mu_hier == 0 && (S > 1 || mu_hier_collapse_single == 0)) ? 1 : 0;
  int<lower=0, upper=1> use_mu_hier_C = (collapse_mu_hier == 0 && (S > 1 || mu_hier_collapse_single < 2)) ? 1 : 0;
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
  // Structural-zero probability for the interview catch likelihood. Zero-size unless
  // zi_catch = 1, so the OFF path is bit-identical (see the data block).
  vector<lower=0, upper=1>[zi_catch] theta_C;
  // D45 lever (2026-10-18): the per-sampled-day effort effects, non-centred; zero-size when off.
  vector[n_uE] uE_raw;
  array[effort_day_effect] real<lower=0> sigma_uE;
  real B1;
  real B2;
  real B1_C;
  real B2_C;      // item 6a: holiday CPUE effect (symmetric to B2 on effort)
  vector[sunday_split] B1_sun;   // A36: the Sunday increment on the weekend EFFORT effect; zero-size when off
  vector[K_open] B_open;   // improvement 4: opener effort covariates (length 0 when unused)
  real gamma_C;   // item 6b: same-day-effort CPUE density effect (inert when estimate_cpue_density = 0)

  real<lower=0> sigma_eps_E;
  cholesky_factor_corr[G*S] Lcorr_E;
  real<lower=0> sigma_r_E;
  real<lower=0,upper=1> phi_E_scaled;
  matrix[P_n-1, G*S] eps_E;
  matrix[G,S] omega_E_0_raw;   // B1.3: non-centered AR(1) initial state (raw)
  array[G] real mu_mu_E;
  real<lower=0> sigma_mu_E;
  matrix[G * use_mu_hier_E, S] eps_mu_E;   // T2.5: zero rows when the effort hierarchy is collapsed

  // B1.5: eps_E_H_obs[n_effort_obs] removed. The effort-count overdispersion is
  //       now marginalized into neg_binomial_2 in the model block, so the per-
  //       observation latent effects (and their funnel) no longer exist as
  //       parameters. n_effort_obs is retained in the data block only for
  //       R-interface compatibility; it is no longer referenced.

  real<lower=0> R_G;
  real<lower=0> R_G_boat;   // POOL-1: gear per boat group (replaces R_T)
  real<lower=0> kappa_OSP;    // Phase 1: OSP-to-trailer scale (within-day boat turnover)
  real<lower=0> sigma_r_OSP;  // Phase 1: OSP observation overdispersion (own r)
  // Phase 3: per-stratum crabbing fraction. Length 0 when pinned/off (f_crab is then data).
  // improvement 8: this is now theta, the share of the NOT-crab-labelled boats that were
  // also crabbing, not f itself. With no OSP lower bound they coincide (f = theta).
  // review item 1B: also length 0 under the dynamic f (n_f_leg = 0).
  vector<lower=0,upper=1>[n_f_strata * n_f_leg] f_theta;
  // improvement 8: the OSP-observed crab-only share, the hard lower bound on f on the LEGACY
  // (non-dynamic) path only; zero-size under the shipped dynamic f (D42).
  vector<lower=0,upper=1>[n_f_strata * osp_crab_lower * (1 - crab_fraction_dynamic)] f_lower_param;
  // review item 1B: the dynamic f. Non-centred innovations of the logit random walk, its
  // step SD, the contact-stream concentration, and the combo-trip share (the last only
  // when the OSP crabbing-only stream is on). All zero-size unless n_f_dyn = 1.
  vector[n_f_strata * n_f_dyn] z_f;
  vector<lower=0>[n_f_dyn] sigma_f;
  vector<lower=0>[n_f_dyn] cfi_kappa;
  // 2026-09-09: the combo-share walk (per stratum), its step SD and its concentration.
  // Zero-size unless n_c_dyn = 1; replaces the 2026-09-08 scalar combo_c ~ Beta.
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

  real<lower=0> sigma_IE;

  real<lower=0> sigma_eps_C;
  cholesky_factor_corr[G*S] Lcorr_C;
  real<lower=0,upper=1> phi_C_scaled;
  real<lower=0> sigma_r_C;
  matrix[P_n-1, G*S] eps_C;
  matrix[G,S] omega_C_0_raw;   // B1.3: non-centered AR(1) initial state (raw)
  array[G] real mu_mu_C;
  real<lower=0> sigma_mu_C;
  matrix[G * use_mu_hier_C, S] eps_mu_C;   // T2.5: zero rows when the CPUE hierarchy is collapsed

  vector[D * estimate_L] L_raw;
  // improvement 2.1: the shared level. Size 0 when shared_tau = 0, so the unconstrained
  // parameter vector, and therefore a fixed-seed run, is UNCHANGED when the feature is off.
  // Same zero-size-when-unused pattern as osp_f_kappa / f_lower_param.
  vector<lower=0>[shared_tau] tau_bar;
}

transformed parameters {
  matrix[G,S] mu_E;
  real<lower=-1,upper=1> phi_E;
  matrix[P_n, G*S] omega_E;
  matrix[G,S] omega_E_0;
  array[S] matrix<lower=0>[D,G] lambda_E_S;
  real<lower=0> r_E;
  real<lower=0> r_OSP;   // Phase 1: OSP observation overdispersion

  matrix[G,S] mu_C;
  real<lower=-1,upper=1> phi_C;
  real<lower=0> r_C;
  matrix[P_n, G*S] omega_C;
  matrix[G,S] omega_C_0;
  array[S] matrix<lower=0>[D,G] lambda_C_S;

  vector<lower=0>[D] L;
  real<lower=0> E_scale;   // P1/POOL-3: 1 (crabbers) or R_G (gear); see effort_scale_gear
  vector<lower=0,upper=1>[n_f_strata] f_crab;   // Phase 3: per-stratum crabbing fraction
  vector<lower=0,upper=1>[n_f_strata] f_lower;  // improvement 8: the OSP crab-only share: the hard bound on the legacy path, the implied f(1 - c) under the dynamic f
  vector[n_f_strata] eta_f;                     // review item 1B: logit f under the walk (0 otherwise)
  vector[n_f_strata] eta_c;                     // 2026-09-09: logit c under its walk (0 otherwise)
  vector<lower=0,upper=1>[n_f_strata] combo_c;  // 2026-09-09: the combo-trip share per stratum (0 when off)

  // P1/POOL-3: convert lambda_E into the unit of the CPUE denominator h. For the
  // boat, lambda_E is already gear (via R_G_boat) so effort_scale_gear = 0 and
  // E_scale = 1; for shore crabber-hours it is also 0. E = lambda_E * E_scale * L.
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

  // Phase 3 + improvement 8 + review item 1B: resolve per-stratum f_crab.
  //   apply = 0                  -> f = 1 (shore, or the feature off)
  //   estimate = 1, dynamic = 1  -> f = inv_logit(eta_f), kept 1e-6 inside (0, 1) so the
  //                                 beta-binomial shape parameters stay strictly positive
  //                                 when the walk wanders far out; f_lower is then the
  //                                 IMPLIED crab-only share f x (1 - combo_c) when the OSP
  //                                 stream is on, 0 otherwise
  //   estimate = 1, dynamic = 0  -> f = f_lower + (1 - f_lower) * theta, so f can never
  //                                 fall below the crab-only share OSP directly observed
  //   estimate = 0               -> the pinned set values (sensitivity lever)
  // Under the legacy construction f_lower is 0 whenever the OSP bound is off or that
  // stratum carries no OSP classification, in which case f = theta exactly (Phase 2/3).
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

  // --- Compute L ---
  if (estimate_L == 1) {
    if (shared_tau == 1) {
      // improvement 2.1: one estimated level, per-day deviations around it.
      // D57 (B98): with tau_day_mean_one the deviation has mean one. The other branch is the
      // expression every earlier render used, kept as written so that 0 is bit-identical.
      if (tau_day_mean_one == 1) {
        for (d in 1:D)
          L[d] = tau_bar[1] * exp(shared_tau_sigma * L_raw[d] - 0.5 * square(shared_tau_sigma));
      } else {
        for (d in 1:D)
          L[d] = tau_bar[1] * exp(shared_tau_sigma * L_raw[d]);
      }
    } else {
      for (d in 1:D)
        L[d] = L_data[d] * exp(L_prior_sigma[d] * L_raw[d]);
    }
  } else {
    L = L_data;
  }

  r_E = 1 / square(sigma_r_E);
  r_OSP = 1 / square(sigma_r_OSP);   // Phase 1
  r_C = 1 / square(sigma_r_C);
  phi_E = (phi_E_scaled * 2) - 1;
  phi_C = (phi_C_scaled * 2) - 1;

  // --- B1.3: non-centered AR(1) initial state. omega_*_0 = stationary SD x raw,
  //     which reproduces the original normal(0, sqrt(sigma_eps^2/(1-phi^2)))
  //     prior but moves the sigma_eps/phi-dependent scale into a deterministic
  //     transform. This removes the centered funnel that produced near-total
  //     boat divergences (treedepth 0; adapt_delta 0.99 could not fix it). ---
  omega_E_0 = sqrt(square(sigma_eps_E) / (1 - square(phi_E))) * omega_E_0_raw;
  omega_C_0 = sqrt(square(sigma_eps_C) / (1 - square(phi_C))) * omega_C_0_raw;

  // --- AR(1) over P_n periods ---
  omega_E[1,] = to_row_vector(omega_E_0);
  omega_C[1,] = to_row_vector(omega_C_0);
  for (p in 2:P_n) {
    omega_E[p,] = to_row_vector(phi_E * to_vector(omega_E[p-1,]) +
      diag_pre_multiply(rep_vector(sigma_eps_E, G*S), Lcorr_E) * to_vector(eps_E[p-1,]));
    omega_C[p,] = to_row_vector(phi_C * to_vector(omega_C[p-1,]) +
      diag_pre_multiply(rep_vector(sigma_eps_C, G*S), Lcorr_C) * to_vector(eps_C[p-1,]));
  }

  for (g in 1:G) {
    for (s in 1:S) {
      // T2.5 (2026-09-29): collapsed per level on S == 1 fits (use_mu_hier_E / _C, transformed data), and
      // wherever the POOL-4 lever collapse_mu_hier == 1 asks for it. sigma_mu_* keep their
      // priors (below) but enter no likelihood, so they are proper and decoupled (like
      // sigma_IE at IE_n = 0), not a funnel; eps_mu_* are zero-size.
      mu_E[g,s] = (use_mu_hier_E == 1) ? mu_mu_E[g] + eps_mu_E[g,s] * sigma_mu_E : mu_mu_E[g];
      mu_C[g,s] = (use_mu_hier_C == 1) ? mu_mu_C[g] + eps_mu_C[g,s] * sigma_mu_C : mu_mu_C[g];
    }
    for (d in 1:D) {
      for (s in 1:S) {
        // Effort: AR deviation (at period resolution) + weekend + holiday + any opener
        //   covariates (improvement 4). With K_open = 0 the opener term is absent and this
        //   is byte-identical to the pre-2026-08-25 effort process.
        lambda_E_S[s][d,g] = exp(mu_E[g,s] +
          to_matrix(omega_E[period[d],], G, S)[g,s] + B1 * w[d] + B2 * holiday[d] +
          (sunday_split == 1 ? B1_sun[1] * sunday[d] : 0.0) +   // A36: the Sunday increment
          (K_open > 0 ? dot_product(X_open[d], B_open) : 0.0)) * O[d,s,g];
        // CPUE: AR deviation + weekend + holiday (B2_C, item 6a) + optional same-day-effort
        //   density-dependence (gamma_C, item 6b; only when estimate_cpue_density = 1). The
        //   density covariate is the same day's effort intensity lambda_E_S (assigned just
        //   above), centered at log_E_ref. In the pooled model O = 1, so log(lambda_E_S) is finite.
        lambda_C_S[s][d,g] = exp(mu_C[g,s] +
          to_matrix(omega_C[period[d],], G, S)[g,s] + B1_C * w[d] + B2_C * holiday[d] +
          (estimate_cpue_density == 1 ? gamma_C * (log(lambda_E_S[s][d,g]) - log_E_ref) : 0.0)) * O[d,s,g];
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
  sigma_r_OSP ~ cauchy(0, value_cauchyDF_sigma_r_E);   // Phase 1: OSP overdispersion
  if (effort_day_effect == 1) {   // D45 lever: one deviation per sampled day, partially pooled
    uE_raw ~ std_normal();
    sigma_uE[1] ~ normal(0, value_normal_sigma_uE);
  }
  sigma_r_C ~ cauchy(0, value_cauchyDF_sigma_r_C);
  sigma_mu_E ~ cauchy(0, value_cauchyDF_sigma_mu_E);
  sigma_mu_C ~ cauchy(0, value_cauchyDF_sigma_mu_C);
  B1 ~ normal(0, value_normal_sigma_B1);
  B2 ~ normal(0, value_normal_sigma_B2);
  B1_C ~ normal(0, value_normal_sigma_B1_C);
  B2_C ~ normal(0, value_normal_sigma_B2_C);   // item 6a: holiday CPUE effect
  if (sunday_split == 1) B1_sun[1] ~ normal(0, value_normal_sigma_B1_sun);   // A36
  B_open ~ normal(0, value_normal_sigma_B_open);  // improvement 4: opener effort covariates
  gamma_C ~ normal(0, 1);   // item 6b: proper prior; enters the likelihood only when estimate_cpue_density = 1

  to_vector(eps_E) ~ std_normal();
  to_vector(eps_C) ~ std_normal();

  // R_G (shore gear-per-crabber) keeps its data-driven lognormal prior
  // unconditionally. In a boat fit R_G enters no likelihood term (Gear_n = 0,
  // IntA_gear = 0, and effort_scale_gear = 0 so E_scale = 1), so it simply samples
  // its prior; the prior is proper and scale-matched, so it is harmless.
  R_G ~ lognormal(log(R_G_prior_mu), R_G_prior_sigma);

  // F1 / POOL-1: R_G_boat (gear per boat group) gets a PROPER prior UNCONDITIONALLY;
  // it replaces R_T. Because R_G_boat is declared real<lower=0>, an unguarded flat
  // prior would be IMPROPER (Stan samples exp(z) with a +z Jacobian, so the log
  // density rises without bound as z -> inf; that is the run-away bug F1 fixed for
  // gear-resolved). A lognormal is proper. In a shore fit R_G_boat enters no
  // likelihood (T_n = 0, IntA_trailer = 0) and simply samples this prior. Do NOT
  // move it inside a guard.
  R_G_boat ~ lognormal(log(4), 0.5);   // ~4 gear per group, range ~2-8

  // Phase 1: kappa_OSP proper prior UNCONDITIONALLY (proper even when OSP_n = 0,
  // like R_G_boat / sigma_IE), centered on the OSP/trailer overlap ratio.
  kappa_OSP ~ lognormal(log(osp_scale_prior_mu), osp_scale_prior_sigma);

  // Phase 2: crabbing fraction. Beta prior on f (centered on the set value) + optional
  // Binomial from the I/E crab-vs-total classification. Decoupled from effort/catch
  // sampling (f enters only generated quantities), so no identifiability interaction.
  if (n_f_leg == 1) {
    for (k in 1:n_f_strata) {
      // improvement 8: the Beta prior now sits on theta. In a stratum with no OSP bound
      // f_lower = 0 so f = theta and this IS the historical prior on f; in an
      // OSP-informed stratum the R side hands over the combo-share prior instead.
      f_theta[k] ~ beta(crab_fraction_alpha0[k], crab_fraction_beta0[k]);
      // WPT/WBL egress classification: boats seen crabbing (combo trips INCLUDED) out of
      // boats classified. This binds on f itself, so it is what pins theta once the OSP
      // bound is in play, and what carries f alone when OSP is not in port.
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
    // One observation per contact day. With a handful of boats per day the beta-binomial
    // is close to binomial and kappa_I rests near its prior; it matters on the busy days
    // (20+ contacts), where one weather-driven fleet is not 20 independent trials.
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
  // crabbing boats). Proper priors unconditionally within the branch: a stratum with no
  // typed contact still has a c, carried by the walk from its neighbours or, with no data
  // anywhere, by the level prior (the OSP-only case, where c is the soft bound's width).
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
  // improvement 8 / A33: the OSP crab-only stream. Since B48 a BETA-BINOMIAL on the boats OSP
  // SAMPLED that day (n = the day's rate x its total, the minimum-rate schedule as the fallback),
  // observing f(1 - c) under the dynamic f; the hard lower bound further down is the LEGACY f
  // construction only (D42). It sits outside the effort/CPUE likelihoods,
  // so f stays entirely out of the effort/CPUE likelihoods: the boat remains exactly
  // linear in f and the model CPUE remains invariant (the validated Phase 2/3 property).
  // Proper prior unconditionally, so an unused f_lower_param is decoupled-but-proper,
  // exactly like sigma_IE at IE_n = 0.
  if (osp_crab_lower == 1) {
    osp_f_kappa[1] ~ lognormal(log(osp_f_kappa_prior_mu), 0.75);
    if (n_f_dyn == 1) {
      // review item 1B / 2026-09-09: OSP sees f x (1 - c[k]). The R side switches
      // combo_dynamic on whenever this stream is on, so combo_c is live here; with typed
      // contacts in the stratum c is data, otherwise the OSP share is a soft lower bound
      // on f whose width is c's walk prior.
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

  if (estimate_L == 1) {
    L_raw ~ std_normal();
  }
  // improvement 2.1: proper prior on the shared level, and ONLY when it exists. Unlike the
  // decoupled-but-proper pattern used for kappa_OSP, a zero-size parameter has no direction
  // to make proper, and a sampling statement on a zero-length container buys nothing.
  if (shared_tau == 1)
    tau_bar[1] ~ lognormal(log(shared_tau_prior_mu), shared_tau_prior_sigma);

  for (g in 1:G) {
    mu_mu_E[g] ~ normal(value_normal_mu_mu_E, value_normal_sigma_mu_E);
    mu_mu_C[g] ~ normal(value_normal_mu_mu_C, value_normal_sigma_mu_C);
    for (s in 1:S) {
      omega_E_0_raw[g,s] ~ std_normal();   // B1.3: prior on raw; omega_*_0 scaled in TP
      omega_C_0_raw[g,s] ~ std_normal();
      if (use_mu_hier_E == 1) eps_mu_E[g,s] ~ std_normal();   // T2.5: zero-size when collapsed
      if (use_mu_hier_C == 1) eps_mu_C[g,s] ~ std_normal();
    }
  }

  // B1.5: effort-count overdispersion marginalized to neg_binomial_2. The
  //       previous form was Gear_I ~ Poisson(lambda * eps_E_H_obs * R_G) with
  //       eps_E_H_obs ~ Gamma(r_E, r_E); integrating out eps_E_H_obs gives
  //       neg_binomial_2(lambda * R_G, r_E) exactly (mean lambda*R_G, variance
  //       lambda*R_G + (lambda*R_G)^2 / r_E). r_E = 1 / sigma_r_E^2 is
  //       unchanged, so the overdispersion is identical; only the latent per-
  //       observation eps parameters (and their centered funnel) are removed.
  for (i in 1:Gear_n) {
    Gear_I[i] ~ neg_binomial_2(
      lambda_E_S[section_Gear[i]][day_Gear[i], 1] * R_G
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_Gear[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }

  // POOL-1: trailer counts. lambda_E is gear in the water; trailers = groups =
  //         lambda_E / R_G_boat. (Was lambda_E * R_T, which pinned R_T at ~1 and
  //         left lambda_E in group units mismatched to gear-hours h.)
  for (i in 1:T_n) {
    T_I[i] ~ neg_binomial_2(
      lambda_E_S[section_T[i]][day_T[i], G] / R_G_boat
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_T[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }

  // Phase 1: OSP boat-count stream. OSP_I is the daily total of ALL private boats,
  // = (crab boats present = lambda_E / R_G_boat) * kappa_OSP, where kappa_OSP is the
  // within-day boat turnover (OSP/trailer overlap ratio). Own overdispersion r_OSP.
  for (i in 1:OSP_n) {
    // Phase 3: osp_scale_is_tau = 1 uses L (tau_boat) as the turnover so OSP identifies
    // tau; 0 keeps the free kappa_OSP (Phase 1). See dev note (kappa_OSP ~2.7 vs tau ~1.2).
    OSP_I[i] ~ neg_binomial_2(
      (lambda_E_S[section_OSP[i]][day_OSP[i], G] / R_G_boat)
        * (osp_scale_is_tau == 1 ? L[day_OSP[i]] : kappa_OSP), r_OSP
    );
  }

  if (zi_catch == 1) theta_C[1] ~ beta(zi_catch_prior_a, zi_catch_prior_b);

  for (a in 1:IntC) {
    real mu_c = lambda_C_S[section_IntC[a]][day_IntC[a], gear_IntC[a]] * h[a];
    if (zi_catch == 1) {
      // log_mix(t, x, y) = log(t*exp(x) + (1-t)*exp(y)); exp(0) = 1 is the structural zero.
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

  // POOL-1: learn R_G_boat (mean gear per boat group) from interview data. Was
  //         T_A_int[a] ~ bernoulli(R_T) on a vector of literal ones, which pinned
  //         R_T at 1.00 and made the trailer expansion degenerate.
  for (a in 1:IntA_trailer) {
    Gear_A_boat[a] ~ poisson(R_G_boat);
  }

  // B1.6: sigma_IE gets a proper prior unconditionally. When IE_n = 0 (the boat
  //       has no I/E observations) the old code left sigma_IE with no prior and
  //       no likelihood: an improper flat direction that drifted to ~1e307 and
  //       was the boat's dominant divergence source (the divergence diagnostic
  //       found sigma_IE at the floating-point ceiling for the boat). sigma_IE
  //       is decoupled from effort and catch, so this is inference-preserving
  //       for E and C; it only makes the posterior proper and the sampler sane.
  sigma_IE ~ exponential(5);
  if (IE_n > 0) {
    for (i in 1:IE_n) {
      real ie_pred = lambda_E_S[section_IE[i]][day_IE[i], 1] * L[day_IE[i]];
      // A37 (D35): a boat I/E observation is boat TRIPS, so lambda_E (gear) is divided by the
      // gear per boat group before the turnover multiplies it, as crab_bss_gear_resolved.stan does.
      if (ie_group_scale == 1) ie_pred = ie_pred / R_G_boat;
      IE_crabber_hours[i] ~ lognormal(log(ie_pred), sigma_IE);
    }
  }
}

generated quantities {
  matrix[G*S, G*S] Omega_C;
  matrix[G*S, G*S] Omega_E;

  // Zero-inflation reporting. theta_C_out is 0.0 when the feature is off, so the column
  // always exists and structural_params_*.csv does not gain and lose a row between runs;
  // model_diagnostics.R flags it decoupled in that case so a 0 is never read as an estimate.
  // zi_scale = 1 - theta_C is the multiplier the season total needs; see lambda_Ctot_S below.
  real theta_C_out;
  real<lower=0, upper=1> zi_scale;

  array[S] matrix<lower=0>[D,G] lambda_Ctot_S;
  array[S] matrix<lower=0>[D,G] C_expected;
  real<lower=0> C_expected_sum;

  array[S] matrix<lower=0>[D,G] C;
  real<lower=0> C_sum;

  array[S] matrix<lower=0>[D,G] E;
  real<lower=0> E_sum;

  real R_G_out;
  real R_G_boat_out;   // POOL-1: gear per boat group (replaces R_T reporting)
  real kappa_OSP_out;  // Phase 1: OSP-to-trailer scale
  vector[n_f_strata] f_crab_out;   // Phase 3: per-stratum crabbing fraction
  vector[n_f_strata] f_lower_out;  // improvement 8: the OSP crab-only share (legacy path: the hard bound on f; item 1B / shipped: the implied crab-only share f(1-c))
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
  real sigma_IE_out;
  real B1_C_out;
  real B2_C_out;       // item 6a
  vector[sunday_split] B1_sun_out;   // A36: the Sunday increment, zero-size when the split is off
  vector[K_open] B_open_out;   // improvement 4 (labels travel out of band, see the driver)
  real gamma_C_out;    // item 6b
  vector[D] L_out;
  real tau_bar_out;   // improvement 2.1: the shared turnover, or 0 when shared_tau = 0

  // Pointwise log-likelihood for PSIS-LOO (loo package) and Pareto-k influence
  // diagnostics, one entry per observation in each data stream. Enables the
  // project's primary model-selection tool (PSIS-LOO) on the pooled model, e.g.
  // comparing AR resolutions for the boat, and flags influential observations
  // (high Pareto-k) such as sparse-month interviews. Empty when a stream is
  // absent (e.g. log_lik_trailer for shore, log_lik_gear for the boat). Note:
  // these add a [draws x n_obs] matrix per stream to the fit; for the shore
  // all-gear fit (~3000 obs) that is a few hundred MB in memory. If that is a
  // constraint, gate these behind a data flag (available on request).
  vector[Gear_n] log_lik_gear;
  vector[T_n] log_lik_trailer;
  vector[effort_day_effect] sigma_uE_out;   // D45 lever: the day-effect SD, zero-size when off
  vector[OSP_n] log_lik_osp;   // Phase 1
  vector[IntC] log_lik_catch;

  Omega_C = multiply_lower_tri_self_transpose(Lcorr_C);
  Omega_E = multiply_lower_tri_self_transpose(Lcorr_E);
  R_G_out = R_G;
  R_G_boat_out = R_G_boat;
  kappa_OSP_out = kappa_OSP;   // Phase 1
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
      for (s2 in 1:S) vd += lambda_E_S[s2][d, G] / R_G_boat;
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
  sigma_IE_out = sigma_IE;
  B1_C_out = B1_C;
  B2_C_out = B2_C;
  if (sunday_split == 1) B1_sun_out[1] = B1_sun[1];   // A36
  B_open_out = B_open;
  gamma_C_out = gamma_C;
  L_out = L;
  if (shared_tau == 1) tau_bar_out = tau_bar[1];
  else                 tau_bar_out = 0.0;

  if (effort_day_effect == 1) sigma_uE_out[1] = sigma_uE[1];
  // Mirror the model-block likelihood terms exactly (lines for Gear_I, T_I, c).
  for (i in 1:Gear_n) {
    log_lik_gear[i] = neg_binomial_2_lpmf(
      Gear_I[i] | lambda_E_S[section_Gear[i]][day_Gear[i], 1] * R_G
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_Gear[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }
  for (i in 1:T_n) {
    log_lik_trailer[i] = neg_binomial_2_lpmf(
      T_I[i] | lambda_E_S[section_T[i]][day_T[i], G] / R_G_boat
        * (effort_day_effect == 1 ? exp(sigma_uE[1] * uE_raw[Eday_T[i]] - 0.5 * square(sigma_uE[1])) : 1.0), r_E
    );
  }
  for (i in 1:OSP_n) {   // Phase 1
    log_lik_osp[i] = neg_binomial_2_lpmf(
      OSP_I[i] | (lambda_E_S[section_OSP[i]][day_OSP[i], G] / R_G_boat)
        * (osp_scale_is_tau == 1 ? L[day_OSP[i]] : kappa_OSP), r_OSP
    );
  }
  for (a in 1:IntC) {
    real mu_c_gq = lambda_C_S[section_IntC[a]][day_IntC[a], gear_IntC[a]] * h[a];
    // MUST mirror the model block exactly. A log_lik computed under a different likelihood
    // from the one that was fitted makes every elpd_loo comparison meaningless, and an elpd
    // comparison is the whole basis on which this feature will be judged.
    if (zi_catch == 1) {
      if (c[a] == 0)
        log_lik_catch[a] = log_mix(theta_C[1], 0, neg_binomial_2_lpmf(0 | mu_c_gq, r_C));
      else
        log_lik_catch[a] = log1m(theta_C[1]) + neg_binomial_2_lpmf(c[a] | mu_c_gq, r_C);
    } else {
      log_lik_catch[a] = neg_binomial_2_lpmf(c[a] | mu_c_gq, r_C);
    }
  }

  if (zi_catch == 1) { theta_C_out = theta_C[1]; zi_scale = 1 - theta_C[1]; }
  else               { theta_C_out = 0.0;         zi_scale = 1.0; }

  C_sum = 0;
  C_expected_sum = 0;
  E_sum = 0;

  for (g in 1:G) {
    for (d in 1:D) {
      // D40: the day's own share under the volume term, from the model's daily boat volume
      // (the OSP stream's mean); the stratum's share otherwise, bit-identical to before.
      // D45 lever: on a day with gear counts the reported effort and catch carry the fitted day deviation
      // (mean one across days, so an unsampled day's expectation is the level); the literal 1.0 when off,
      // and on every boat day (eday_of_day is built from the gear counts, and under D55's boat_day_carry = 1 also from the sampled
      // trailer days without an OSP count). Computed before the share, which takes the carried volume (B86).
      real df = (effort_day_effect == 1 && eday_of_day[d] > 0)
                ? exp(sigma_uE[1] * uE_raw[eday_of_day[d]] - 0.5 * square(sigma_uE[1])) : 1.0;
      real fd = f_crab[f_stratum[d]];
      if (n_fvol == 1) {
        real vd = 0;
        for (s2 in 1:S) vd += lambda_E_S[s2][d, G] / R_G_boat;
        vd = fmax(vd * L[d] * df, 1e-9);   // D55 (B86): df is 1.0 unless the day carries its deviation
        fd = 1e-6 + (1 - 2e-6) * inv_logit(eta_f[f_stratum[d]] + beta_fvol[1] * (log(vd) - fvol_centre[f_stratum[d]]));
      }
      for (s in 1:S) {
        // P1/POOL-3: E_scale converts lambda_E to the unit of h (see effort_scale_gear).
        // ZERO INFLATION SCALES THE REPORTED TOTAL, and getting this wrong would silently
        // inflate the headline. Under the mixture the expected catch of an interview is
        // (1 - theta_C) * mu, not mu: theta_C is the probability the trip caught nothing for
        // a reason outside the CPUE process. lambda_C is fitted to the NON-inflated
        // component, so it rises to absorb the zeros theta_C removed. Reporting
        // lambda_C * effort unscaled would hand back a season total inflated by
        // 1 / (1 - theta_C) purely as an artefact of turning the feature on. zi_scale is
        // exactly 1.0 when the feature is off, so this is a no-op there.
        lambda_Ctot_S[s][d,g] = lambda_E_S[s][d,g] * E_scale * L[d] * lambda_C_S[s][d,g] * fd * zi_scale * df;
        C_expected[s][d,g] = lambda_Ctot_S[s][d,g];
        C_expected_sum = C_expected_sum + C_expected[s][d,g];

        if (lambda_Ctot_S[s][d,g] < 1e9) {
          C[s][d,g] = poisson_rng(lambda_Ctot_S[s][d,g]);
        } else {
          C[s][d,g] = lambda_Ctot_S[s][d,g];
        }
        C_sum = C_sum + C[s][d,g];

        E[s][d,g] = lambda_E_S[s][d,g] * E_scale * L[d] * fd * df;
        E_sum = E_sum + E[s][d,g];
      }
    }
  }
}
