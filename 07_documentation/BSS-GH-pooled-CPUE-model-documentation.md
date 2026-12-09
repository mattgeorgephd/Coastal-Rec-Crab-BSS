# Grays Harbor Recreational Dungeness Crab Harvest Estimation

## Method Version 2.0: Pooled CPUE Model

**Author:** Matthew George, Ph.D.
**Contact:** matthew.george@dfw.wa.gov
**Agency:** Washington Department of Fish and Wildlife (WDFW)
**Status:** Operational, **not published**. This is the internal method of record for estimating recreational Dungeness crab harvest at Westport / Grays Harbor. WDFW has released no estimate from this pipeline; "method of record" means the method the working model implements, and there is no external figure that a change here has to stay consistent with.
**Method version:** 2.0, adopted 2026-09-12; **last moved 2026-12-09: A44** (the day deviation around the shared turnover is mean-one, `tau_bar * exp(sigma z - sigma^2 / 2)`, so `tau_bar` is the mean day's turnover, with the day spread 0.15 on both populations; `shared_tau_day_mean_one = TRUE`, `shared_tau_sigma = 0.15`; Section 14.4; Matt's choice of (c) alone on reading B99; rendered as B101, the authoritative run, port 85,026 [71,539, 102,154], cross-check -0.14%, adopted by a rule written before its render; CHANGE_REGISTER A44, B101). **Before that, the same day: A43** (the same mean-one deviation with the day spread per population, 0.35 on the shore and 0.15 on the boat, `shared_tau_sigma = list(shore = 0.35, private_boat = 0.15)`; D57 closed on Matt's option (b) with (c); rendered as B99, the authoritative run for part of 2026-12-09, port 84,870 [71,408, 101,969], cross-check -0.29%, adopted by a rule written before either of its renders; its 0.35 was taken back by A44 because it bought nothing for a season and cost divergences; CHANGE_REGISTER A43, B98, B99). **Before that, 2026-11-26: A42** (a sampled trailer day without an OSP count carries its own fitted deviation into its reported effort and catch, with the crabbing share at the carried volume; `boat_day_effect_reporting = "carry_without_osp"`; Section 14.2; rendered as B89, the authoritative run until 2026-12-09, port 85,477 [72,037, 102,630], cross-check -0.35%, accepted by Matt as a one-time exception after two clauses of its rule failed on a false premise; CHANGE_REGISTER A42). **Before that, 2026-10-18: A39 (the per-day effort effect on both tracks, adopting the B68 lever; D45 closed; CHANGE_REGISTER A39), ADOPTED in `run_config.R`, RENDERED the same day (B69) with clause (4) of its rule failing on one fit; **2026-10-19: A40**, the identification floor (`effort_day_effect_min_repeat_days = 5`, Matt's option (a)), ADOPTED and RENDERED the same day (B70: every clause of the A40 rule met, the port 86,497 [72,869, 104,595]), accepted by Matt the same day as the authoritative run (it was that until 2026-11-26; B67 replaced); before that 2026-10-16: A35 (the holiday prior at normal(0, 0.5)), A36 (the Saturday/Sunday split of the weekend effort effect) and A37 (the pooled boat I/E path, inert on 2024-25), ADOPTED in `run_config.R`; RENDERED 2026-10-17 on the container (B67), where the A35/A36 rule (CHANGE_REGISTER A36) was met on every clause (port 86,113 [72,407, 103,557]); accepted by Matt 2026-10-18 as the then-authoritative run (86,113 [72,407, 103,557]); every shore figure moved with the Sunday split (Section 14.2). Each figure in this document names its run, and the box below says where the current ones live; and A38, the same day: the two shore fits' draws paired comonotonically in `tau_bar` before the port sum (Section 16; the interval only, in the same render)** Before that, 2026-10-04: A33, OSP's crab-only count switched on as an observation of the crabbing fraction on both tracks (`use_osp_crab_lower = TRUE`), and A34, the crabbing share varying with the day's boat volume so that the share the totals apply is boat-weighted (`crab_fraction_volume = TRUE`, D40; Section 14.3); RENDERED 2026-10-04 (B65): the authoritative run was then 87,932 [75,193, 105,271], cross-check -0.03%. Figures elsewhere in this document that predate it are the 2026-09-28/29 model's, which carried neither.** Before that it last moved 2026-09-29 (the pooled model; on 2026-10-02 the gear cross-check was matched to it, A32). **The method of record was, at that date, the pooled model as of 2026-09-29** (A33 to A42 have moved it since): Method v2.0, the NWS Small-Craft-Advisory flag on the private-boat all-gear effort process (A30, 2026-09-27), and the 2026-09-28/29 changes (B44 to B51: unique interview ids, the Float 17-21 fill of unsampled shore counts, ISO-week strata, the gear track's data-driven `R_G` prior, the predictive catch from the fitted zero-inflated NB, OSP's sampled-boat n for the crab-only share (inert until the column arrives), and the initial-value radius `init_r = 0.5`), then **A31: the single-section level hierarchies collapsed** (T2.5, closing D33; Section 14.2, limitation 15) with B52 to B56 (the census clipped to the window, the turnover fallbacks, housekeeping, the day length only under a time unit, the report). The run `20260929/pooled-CPUE-2024-25-220449` (B61) was the first render at the A31 code with `init_r = 0.5` and the authoritative run until 2026-10-04; the shipped configuration reproduced it to the crab until A33 and A34 moved it. B57's render at 0.5 of the pre-A31 code failed its shore pot-closure gate and is not a reference. The code is versioned by date since 2026-07 (the development history); the driver still carries its last numbered tag, v7.9. Method v1.0 (frozen against pooled code v7.4) is archived at `archive/method-v1.0-pooled-CPUE.md`, with a table of the nine places the two methods differ.
**Reference season:** 2024-25, the development test season. The pipeline runs on any window: a full season, part of one, or a multi-season span.
**The authoritative run has moved seven times since this reference run.** **Since 2026-12-09 (B101)** it is `05_output/20261209/pooled-CPUE-2024-25-220016`, **85,026 [71,539, 102,154]**, B89's configuration with A44 (a mean-one day deviation around the shared turnover, the day spread 0.15 on both populations): against B89 the shore pot closure 9,264 to 9,151, the shore all-gear 31,130 to 30,804, the boat pot closure 1,354 to 1,344, the boat all-gear 34,405 to 34,214, the port -0.53% and the interval's half-width unchanged, its gear cross-check 84,906 (-0.14%); adopted by the A44 rule, written before its render (CHANGE_REGISTER A44, B101). Before that, **for part of 2026-12-09 (B99)** it was `05_output/20261209/pooled-CPUE-2024-25-090411`, **84,870 [71,408, 101,969]**, B89's configuration with A43 (the shore's day spread at 0.35 and a mean-one day deviation around the shared turnover): the shore pot closure 9,264 to 9,158, the shore all-gear 31,130 to 30,719, the boat pot closure 1,354 to 1,344, the boat all-gear 34,405 to 34,214, the port -0.71% and the interval's half-width unchanged, its gear cross-check 84,624 (-0.29%); adopted by the A43 rule, written before either of its renders (CHANGE_REGISTER A43, B99); Matt read it and chose the mean-one deviation alone. Before that, **from 2026-11-26 (B89)** it was `05_output/20261125/pooled-CPUE-2024-25-190951`, **85,477 [72,037, 102,630]**, B70's configuration with A42 (a sampled trailer day without an OSP count carries its own deviation): the pooled boat all-gear fit 35,462 to 34,405, everything else unchanged, its gear cross-check 85,179 (-0.35%); accepted by Matt as a one-time exception to its rule (CHANGE_REGISTER A42, B89). Before that, **since 2026-10-19 (B70)** it was `05_output/20261019/pooled-CPUE-2024-25`, **86,497 [72,869, 104,595]**, with A39 and A40 on top of A35 to A38: the per-day effort effect, on the two all-gear fits of each track and off, below its floor, on the pot-closure fits, moves the shore all-gear fit 30,804 to 31,130 and the boat all-gear 35,403 to 35,462, the pot-closure fits and the census unchanged, the half-width +1.8% and the shared boat turnover 3.16 to 2.97 in the posterior mean; rendered on the cloud container like B67, its gear cross-check 86,285 (-0.25%). Before that, **since 2026-10-18 (B67)**, it was `05_output/20261017/pooled-CPUE-2024-25`, **86,113 [72,407, 103,557]**, with A35 to A38: the Sunday split moves the shore all-gear fit 32,455 to 30,804 (a Sunday at 0.71 of a Saturday on four sampled Sundays), the boat all-gear 35,211 to 35,403, and A38 widens the port SD 4.8%; rendered on the cloud container (R 4.3.3, rstan 2.32.5), the first authoritative run not rendered on Matt's machine. Before that, **since 2026-10-04 (B65)**, it was `05_output/20261003/pooled-CPUE-2024-25`, **87,932 [75,193, 105,271]**, with A33 and A34: the shore and the census are unchanged and the boat all-gear fit falls 47,105 to 35,211 (-25.2%), so every shore figure here still holds and every boat all-gear figure here is the earlier model's; its gear cross-check is 87,903 (-0.03%). **Before that (2026-10-02, B61):** `05_output/20260929/pooled-CPUE-2024-25-220449`, 99,822 [82,090, 124,718], the same configuration rendered at the A31 code with `init_r = 0.5`; every component is within 0.02 posterior SD of the reference run's, so the figures this document quotes from it describe the method of record as it stands. Its gear cross-check is 99,294 (-0.53%) since D3 and D6 were adopted together on the gear track (2026-10-02, A32; limitation 10), and the boat all-gear resolution span, 99,822 at monthly to 106,380 at weekly, is quoted beside the total (limitation 10a). The box at the top of `PIPELINE_STATUS.md` is the place to quote from. **Reference run:** `05_output/20260928/pooled-CPUE-2024-25`, the method of record re-rendered at the current code (B44 to B49) by `run_estimation.R` with `model = "both"` on `run_config.R` as shipped (rendered and committed 2026-09-28 as `ff750c4`), port total 99,873 [82,414, 124,438], with its gear-resolved cross-check at 98,588 (-1.29%). It superseded `05_output/20260927/pooled-CPUE-canonical-2024-25` (96,118 [79,418, 120,558], committed `1d3409d`): the two share both boat fits byte for byte and differ in the shore fits (B45's Float 17-21 fill, +9.5% on the shore). **Section 1 carries the new run's figures. Sections deeper in this document that quote 96,118, or shore figures of 8,963 and 29,210, are the 2026-09-27 render's and say so where it matters; the boat figures are both runs'.** The box in `development_notes/PIPELINE_STATUS.md` says which run is authoritative.
**Convention:** no em dashes.

> ### THE NUMBERS IN THIS DOCUMENT, AND WHERE THE CURRENT ONES LIVE
>
> Every figure quoted here comes from the reference run named above, and it was the
> authoritative run when this document was written. **It may not be the authoritative run
> when you read it.** The authoritative run and its total live in exactly one place, the box
> at the top of `development_notes/PIPELINE_STATUS.md`. Check there before quoting a number
> from anywhere in this repository, including this file.
>
> Unlike Method v1.0, this document is **not frozen**. It describes the model that
> `run_config.R` ships. When an adopted change moves the method, this file moves with it and
> the change is logged in `development_notes/CHANGE_REGISTER.md`. The two
> `*-development-history.md` files are the backward-looking version logs.

---

## How to read this document

Three parts, and you probably want one of them.

- **Part I is for everyone**: what the estimate is, what data it rests on, how the pieces fit
  together, and what changed from Method v1.0. No equations.
- **Part II is for whoever runs it**: prerequisites, the step-by-step, how to tell whether a
  season's estimate is trustworthy, and what every output file is.
- **Part III is the technical reference**: the full generative specification, the
  design-based estimators, the gate, the priors, and the limitations. Equations, parameter
  names and file line references.

Terms are defined in the glossary (Section 22). Two that trip people up immediately:
**effort** here is measured in **gear-deployments**, not hours; and the **turnover** `tau` is
a dimensionless count of trips per gear slot per day, not a day length.

---

# PART I: FOR EVERYONE

## 1. What this method produces

One number with an interval, for a chosen window, broken into its parts.

For the 2024-25 season the reference run (2026-09-28, superseded as the authoritative run on 2026-10-02 by a
render within 0.02 posterior SD of it on every component, 99,822 [82,090, 124,718]) gives a **port total of 99,873 crab, 95% credible
interval [82,414, 124,438]**, assembled from five components:

| component | Bayesian estimate | design-based (PE) | PE relative to BSS | share of port |
|---|---:|---:|---:|---:|
| shore, pot closure | 9,467 | 9,126 | -3.6% | 9.5% |
| shore, all gear | 32,344 | 32,960 | +1.9% | 32.4% |
| private boat, pot closure | 1,372 | 1,192 | -13.1% | 1.4% |
| private boat, all gear | 47,319 | 36,941 | -21.9% | 47.4% |
| commercial + charter vessels | 8,538 | (the same; not modelled) | n/a | 8.5% |
| **port total** | **99,873 [82,414, 124,438]** | **88,758** | **-11.1%** | |

Three things about that table to get right straight away.

**It carries the boat effort covariate adopted 2026-09-27** (A30, Section 21a): the NWS
Small-Craft-Advisory day flag on the private-boat all-gear effort process moved that component
from 45,604 to **47,319** and the port from 94,376 (R4) to 96,118, **+1.85%**. **And it carries
the Float 17-21 fill (B45, 2026-09-28)**: a Float 20 count with no Float 17-21 count beside it
is now filled by the month's ratio instead of read as zero, which raised the shore gear count
9.0% and moved the shore from 38,173 to 41,811 (+9.5%) and the port from 96,118 to 99,873
(+3.9%); the boat fits did not move (byte-identical). The gear-resolved cross-check on the same
configuration reads 98,588, -1.29%, inside the 2% criterion (the reference run's; since A32 the cross-check reads 99,294, -0.53%, against the then-authoritative 99,822; on B89 it reads 85,179, -0.35%, against 85,477; on B99, 84,624, -0.29%, against 84,870; on the authoritative run, B101, 84,906, -0.14%, against 85,026). The box in
`development_notes/PIPELINE_STATUS.md` says which run is authoritative and carries the current
total; quote from there.

**The component medians sum to 99,040, not to 99,873.** That is correct and not a rounding
error: the port total is the median of the summed posterior draws, which is not the sum of
the component medians. Every interval in this document is a posterior quantile, so intervals
do not add either.

**Every percentage in this document is stated PE relative to BSS**, so a negative number
means the design-based estimate sits below the Bayesian one. The output file
`pe_vs_bss_comparison.csv` reports the opposite direction, BSS relative to PE, and since
2026-10-18 (D27) its columns say so: `bss_vs_pe_effort_pct` and `bss_vs_pe_catch_pct` (they
were `effort_diff_pct` and `catch_diff_pct`, unlabelled, in every run before). Check the
direction before quoting either.

Alongside the total, a run produces: monthly estimates, catch split by gear type, a
side-by-side design-based comparison for every component, per-fit convergence and adequacy
diagnostics, and the daily latent effort and catch-rate series with intervals.

## 2. The fishery and study area

Recreational Dungeness crab fishing at Westport and in the greater Grays Harbor area, taken
by three distinct groups of people who have to be estimated separately because they are
counted differently:

- **Shore crabbers** fish from the docks (Float 20 and Floats 17-21), the jetty and the
  beach, mostly with ring nets, snares and folding traps, and with pots once pots are legal.
- **Private boat crabbers** launch trailered boats at the Westport Boat Launch and Ocean
  Shores Boat Launch. Most private boat effort is pots.
- **Commercial and charter vessels** fish recreationally out of Westport before the coastal
  commercial season opens, and are counted vessel by vessel rather than modelled.

The season runs mid-September to mid-September. Pots are illegal from the season start until
Nov 30 and legal from Dec 1, which is a structural break in both effort and catch rate, and
the estimate is built on either side of it separately (Section 5).

## 3. The data streams

Seven streams reach the estimate, and one archived record enters as a covariate. The first
four streams are counts and interviews the creel program collects; the fifth is new in Method
v2.0; the last two are frames for the vessel component. The covariate (since 2026-09-27) is
the National Weather Service's own hazard decision for the waters the boats cross.

| stream | what it is | what it identifies |
|---|---|---|
| **Shore gear counts** | instantaneous counts of gear in the water at Float 20 and Floats 17-21, up to three per day. Float 20 is counted on every shore survey; Floats 17-21 only when a second sampler is on shift and free, so an unpaired Float 20 count takes round(R x its Float 20 count), R the month's ratio of time-paired counts (0.14 to 0.28 in 2024-25; `shore_f17_fill = "ratio"`, B45). The jetty and beach are interviewed but not counted | shore effort |
| **Boat trailer counts** | instantaneous counts of trailers in the censused launch lot | boat effort |
| **OSP daily port count** | the total number of private vessels returning to the Westport Boat Launch each day, supplied by the WDFW Ocean Sampling Program (OSP) | boat effort, and the within-day boat turnover |
| **Interviews** | creel samplers' completed-trip interviews: gear count, hours, catch by species and fate, trip type | catch per unit effort, the gear-per-group ratios, and the crabbing fraction |
| **Ingress / egress (I/E) surveys** | timed arrival and departure counts at the dock, with the hour recorded | the shore turnover and the shore I/E observation stream (the effective day length only under a time-denominated unit, B55) |
| **Commercial / charter vessel tally** | the daily count of commercial and charter vessels landing, on the days a sampler was present | the commercial census |
| **Charter trip roster** | every charter trip, marked interviewed / missed / cancelled | the frame the charter component is expanded over |
| **NWS marine hazard archive** (covariate, not a stream) | every Small Craft Advisory, gale, storm, hazardous-seas and hurricane-force product issued for the Grays Harbor Bar (PZZ110) and the coastal waters off Westport (PZZ156), from the archived VTEC record (`04_input_files/nws_marine_hazards.xlsx`), reduced to a flag per day: an advisory or higher in effect at any moment of 04:00 to 16:00 local | which days of the boat all-gear window were advisory days, sampled or not; the term on the boat effort process (Section 14.2) |

**The OSP stream is the reason Method v2.0 exists, and both halves are now delivered.** OSP
provides, per day, (a) the total number of vessels returning and (b) the number of the boats it
sampled that were **crabbing only**. **(a) is in hand** and is what the boat effort model runs
on. **(b) was delivered on 2026-10-02** (`WPTPrivateCrabOnly`, 253 classified days; B64) and is
**on since 2026-10-04** (A33, first rendered in B65). It came without the day's sampling
rate, so its binomial n is OSP's minimum-rate schedule on every day (`osp_sampling_rates.xlsx`,
B48); the day's actual rate is still worth asking for (D2). The same delivery's
`WPTPrivateCrabAlso` is NOT used: it is counted from the free-text notes of OSP's sampling form,
not a menu item, so it was not consistently sampled. Note carefully what (b) is: it
deliberately excludes combo trips that crabbed alongside another fishery, so it is a **lower
bound** on the vessels that did any crabbing, not the crabbing fraction itself. The model
reads it as an observation of `f(1 - c)`, never of `f` (Section 14.3); do not wire the
crab-only column in as if it were `f`. (a) is itself partial for 2025-26: `WBL_boat_counts.xlsx` holds 23 OSP
days, 17 Sep to 18 Oct 2025 (14 paired with trailer counts), and the rest of that season is
awaited, so until it arrives a 2025-26 run's shared turnover calibration rests on autumn-only
overlap.

**The interview stream is what makes the crabbing fraction possible.** Every private boat a
sampler contacted at a launch site is recorded with whether it was crabbing and what kind of
trip it was. On 2024-25 that is **300 boats on 107 days, of which 143 were crabbing (a raw
share of 0.477)**, and of the 300, **100 crab-only, 43 combo, 107 another fishery, 50 not
fishing**. Those contacts are what the monthly crabbing fraction is fitted to. Method v1.0
had no such data and used a flat 0.30.

## 4. How the estimate is built

Two estimators run on the same data, and the estimate is the fusion of them, decided per fit.

**The Point Estimator (PE)** is a classical stratified expansion. Sampled days are averaged
within a (stat-week x day-type) stratum and expanded to that stratum's calendar days; catch
comes from the stratum's ratio-of-sums catch rate. It is fast, transparent, makes no
assumption about how effort evolves in time, and it is what a component reports when its
Bayesian fit is not trustworthy.

**The Bayesian state-space model (BSS)** treats daily effort and daily catch rate as latent
quantities evolving smoothly through an AR(1) process, observed through the count and
interview streams. It fills the unsampled days from the temporal structure rather than from a
stratum mean, propagates every uncertainty into the interval, and can use streams the PE
cannot (the OSP counts, the I/E surveys, the sampler contacts).

**The convergence gate decides between them, per fit, on pre-set criteria** (Section 17). A
fit reports its Bayesian posterior only if the sampler demonstrably worked: R-hat below 1.01,
effective sample size above 400, divergent transitions below 5% of draws, and a
divergence-impact test showing that the divergences do not move the answer. Otherwise that
component reports its PE point. In the reference run **all four fits passed and no component
fell back**.

The two are always reported side by side, which is the single most useful validation in the
pipeline: they share almost no machinery, so where they agree, both are more credible. On the
reference run the shore all-gear components agree to **1.3% on effort and 1.9% on catch**,
which is the strongest cross-estimator agreement the project has produced. On the reference run the boat did not
agree as well (-21.9% under the method of record then, -18.8% before the boat term moved the BSS
and not the PE). Since A33 and A34 moved the boat BSS it does: on B89 the boat all-gear PE catch is
7.4% above the BSS and the shore all-gear's 5.9% above, each inside its PE's SE (Section 20,
limitation 4).

## 5. The three population components and the sub-seasons

**Three populations, estimated independently and summed.** Shore and private boat each get a
PE and a BSS fit. The commercial/charter component is **not modelled**: it is a vessel-by-
vessel census plus an expansion (Section 16), with no fit and no per-population output file.
That asymmetry is intentional; it reflects that those vessels are enumerated, not sampled.

**Two sub-seasons, fit separately, split at the pot-open date.** A pot-closure sub-season
(non-pot gear only) and an all-gear sub-season. The split exists because pots becoming legal
is a structural break that one latent process should not bridge, and totals sum across it.
For 2024-25: pot closure Sep 16 to Nov 30 (76 days) and all gear Dec 1 to Sep 15 (289 days).

One naming quirk to know: the pot-closure sub-season's internal key is `ring_net_only`, kept
for output-filename continuity, and it is displayed as "Pot closure".

**A window may span several seasons.** `pot_closures` takes one closure per season and the
report adds season-level totals. Nothing is shared across seasons except the pooled shore
turnover derivation (D24) and the config priors; each sub-season is an independent fit.

## 6. What changed from Method v1.0, and what each change was worth

Method v1.0's total for 2024-25, now superseded, was 72,027 [53,018, 101,364]. Method v2.0's was 94,376
[77,566, 118,602] when it was adopted on 2026-09-12: **+31.0% on the median, with the interval
tightening from 67% of the median to 43%**, and the PE-vs-BSS port gap closing from 37% to 10%.
One change has moved the method since, the boat advisory-day term (2026-09-27, Section 21a):
**96,118 [79,418, 120,558]**, +1,742 (+1.85%), all of it on the boat all-gear component, the
interval still 43% of the median and the PE gap 11.5% (the term moved the BSS, not the PE).
Then a data correction, not a method change (2026-09-28, B45): an unsampled Float 17-21 count
filled by the month's ratio instead of read as zero, **99,873 [82,414, 124,438]**, +3,755
(+3.9%), all of it the shore, the interval 42% of the median and the PE gap 11.1%. Then A31,
the single-section level collapse (2026-09-29), a model change that moved the sampler, not the
answer: **99,822 [82,090, 124,718]**, every component within 0.02 posterior SD (B61).

That is a large move and it was not accepted on faith. It was produced by an **improvement
ladder**: a sequence of runs in which each change is switched on alone, against the same
data, so its effect is measured rather than argued. The four movers sum to the whole within
**24 crab**:

| change | effect on the port | what it replaced |
|---|---:|---|
| the dynamic monthly crabbing fraction `f` | **+11,963** | a flat `f = 0.30` |
| the shore turnover, derived from the I/E `time` column | **+10,327** | `tau_shore` fixed at 1.7 |
| the boat turnover, recentred on the OSP/trailer calibration | **+2,621** | `tau_boat` fixed at 1.2 |
| the census split: a commercial census plus a charter expansion | **-3,283** | one day-type census expansion |

**The crabbing fraction is the largest mover and the best supported.** The retired flat 0.30
was wrong by roughly 3x in the winter months (December to February; they carry about 4,700 of
the boat's 47,000 on the 2026-09-28 reference run, and May to August about 36,000; on B89 about 4,350 of the boat all-gear fit's 34,400, and May to August about 24,200: an earlier version
of this sentence said the winter months carry most of the boat catch, which is wrong). Fitted
monthly, with the sampler contacts observing it:

| month | contacts | raw share | fitted `f` | | month | contacts | raw share | fitted `f` |
|---|---:|---:|---:|---|---|---:|---:|---:|
| 2024-12 | 31 | 0.97 | 0.92 | | 2025-05 | 17 | 0.47 | 0.51 |
| 2025-01 | 26 | 0.89 | 0.89 | | 2025-06 | 13 | 0.46 | 0.47 |
| 2025-02 | **5** | 1.00 | **0.87** | | 2025-07 | 17 | 0.47 | 0.42 |
| 2025-03 | 13 | 0.69 | 0.75 | | 2025-08 | 44 | 0.27 | 0.30 |
| 2025-04 | 26 | 0.62 | 0.62 | | 2025-09 | 29 | 0.14 | 0.20 |

Every informed month (20 or more contacts) tracks its own raw share within 0.06. The five
thin months carry visibly wider intervals (mean width 0.360 against 0.249). February is the
clearest demonstration that the walk is doing the right thing: 5 contacts, all 5 crabbing,
and it reports 0.87 rather than 1.00, shrinking toward January (0.89) and March (0.75),
where the retired Beta(6,14) prior would have dragged it toward 0.30.

**And `f` was proved to enter in exactly one place.** A control rung re-ran the model with
the `f` block rolled back and nothing else changed. Over 1,957 shared boat parameters the
largest standardised difference was 3.20, with 2 rows above 3 (0.10%): `f` enters the boat
generated quantities and touches neither the effort nor the CPUE posterior. The boat total is
therefore exactly linear in `f`, which is what makes the +11,963 attributable.

**Two design guarantees were measured in the same ladder rather than assumed.** The shore
components are bit-identical across the rungs that change only boat quantities (6,270 shared
parameter rows at full precision), and the boat components are bit-identical across the rung
that changes only the shore turnover (4,170 rows). A change that should not reach a component
demonstrably does not.

**The cross-check held.** The gear-resolved model, an independent implementation with a
per-gear CPUE structure, read 93,274 on the same configuration: **-1.17%**, inside the
pre-set 2% criterion. The shared turnover agreed to 0.02% and the monthly `f` to 0.002 across
the two parameterizations.

## 7. Where this method is valid

**It is valid for the fishery it was built on**: recreational Dungeness crab at Westport and
Grays Harbor, with the current sampling design (instantaneous gear and trailer counts,
completed-trip interviews at the launch and dock sites, an I/E survey with the hour recorded,
a vessel tally, a charter roster, and the OSP port count).

**It is not a general creel estimator you can point at another fishery.** Four things are
specific:

1. **The effort unit is gear-deployments.** Catch is sub-linear in soak time for pot and trap
   gear, so time-denominated units fail the pipeline's own linearity test. A fishery whose
   catch is linear in time needs a different unit and a different `L`.
2. **The turnover structure assumes gear slots turn over within a day.** That is what `tau`
   is, and it is estimated from the I/E and OSP series. A fishery without that structure has
   no `tau`.
3. **The crabbing fraction exists because boat counts are all-boat counts.** A fishery where
   the effort count is already directed at the target species does not need `f`, and applying
   one would be wrong.
4. **Every cap, floor and prior centre in `run_config.R` was derived on 2024-25** and is
   tagged `SEASON-DERIVED`. On a new season they are starting points, not answers; the
   workflow for re-deriving them is `NEW_SEASON_GUIDE.md`.

**It must be re-derived, not merely re-run, if:** the sampling design changes (different
count protocol, different sites, a different shift structure); the gear vocabulary changes
(see the 2022-24 ring-net label problem, CHANGE_REGISTER D20); or the effort frame changes.
On that last point, note now that the current frame is known to be incomplete: private boats
moored at the marina floats are interviewed and their catch rates enter the CPUE, but their
effort is in neither the trailer count nor the OSP ramp total (Section 20).

---

# PART II: RUNNING IT

## 8. Prerequisites and repository layout

**Software.** R 4.6.2, **rstan** 2.32.7 with StanHeaders 2.32.10 (this pipeline uses rstan, not
cmdstanr), and a C++ toolchain (Rtools 4.5 on Windows): the platform the authoritative run was rendered on, pinned together since 2026-12-04 (CHANGE_REGISTER D59, B92 to B95). The R packages are the nine in `bss_required_packages`
(`03_R_functions/bss_packages.R`: tidyverse, lubridate, rstan, here, readxl, rmarkdown, knitr,
loo, digest; suncalc only under a time-denominated shore unit, B55, and still pinned in
`renv.lock`), pinned with their dependencies in `renv.lock` (125 packages, each at its version in the CRAN snapshot of 2026-09-01); on a new machine IT installs R and `source("setup_environment.R")` does the rest and ends READY or says what is wrong
(README, "Setting up R"). `bss_load_packages()` restores or installs anything
missing, and the first run compiles the Stan models, which takes a while. The reference run was made with rstan 2.32.7 / StanHeaders 2.32.10. A run
needs no network: the one input that comes from a web service, the NWS marine hazard archive
the boat effort covariate reads (Section 21a), is committed, and its builder is run by hand
before a season (`NEW_SEASON_GUIDE.md`, section 0).

**Runtime.** About 3 to 6 hours on 4 cores for a full pooled run: four real MCMC fits plus
the diagnostics (the 2026-09-28 render took 154.2 min pooled and 40.4 min gear-resolved on Matt's machine; the render B61, 247.8 and 58.8 min wall clock inside a batch; A31's container refits ran the shore fits several times faster, which that wall clock does not show). The gear-resolved cross-check at its
shipped periods (A32) is much faster, about 34 minutes of sections (the batch's stage D6); a finer
gear AR period costs more (the daily rung took about 105 minutes).

**Repository layout**, as a numbered pipeline:

| folder | contents |
|---|---|
| `01_BSS_models/` | the two production driver `.Rmd` reports |
| `02_stan_models/` | the Stan models; this method uses `crab_bss_pooled.stan` |
| `03_R_functions/` | the shared helper library, sourced whole by every driver |
| `04_input_files/` | the eleven input workbooks (nine model and diagnostic, the NWS archive, OSP's sampling-rate schedule), and the builders that generate seven of them (six by `build_all_inputs.R`, the NWS archive by its own) |
| `05_output/` | one dated folder per run |
| `06_diagnostics/` | the regression harness and the dated batch runners (the weather module that also lived there was removed 2026-09-13) |
| `07_documentation/` | this file and the rest of the reference layer |
| `run_config.R` | **the one file you edit** |
| `run_estimation.R` | the orchestrator |

**The inputs, and which are built.** Every input is an `.xlsx` workbook with a single sheet.
All but two use a `data` sheet with a `season` column and ISO `yyyy-mm-dd` dates; the
exceptions are `WBL_boat_counts.xlsx`, which keeps OSP's own layout (sheet `Sheet1`, integer
`Year` / `Month` / `Day`, no season column), and `nws_marine_hazards.xlsx`, a calendar of
hazard events with UTC instants and no season column. **Six of the nine are BUILT** from the per-season creel
workbooks in `04_input_files/raw/` by `04_input_files/build_all_inputs.R`, and must not be
hand-edited: `interview_combined.xlsx`, `effort_combined.xlsx`, `sampler_shifts.xlsx`,
`wes_commercial_tally.xlsx`, `charter_trips.xlsx`, `crabbing_holidays.xlsx`. An edit to one of
those is silently discarded the next time anyone adds a season; fix the raw workbook or the
builder. The three that are maintained by hand, because their sources are not the season
workbooks, are `ingress_egress.xlsx` (the I/E database export), `WBL_boat_counts.xlsx` (the
OSP port counts) and `fishery_opener_dates.xlsx` (the regulation calendar, used only by a
diagnostic). The tenth, `nws_marine_hazards.xlsx`, is built by its own networked builder,
`build_nws_marine_hazards.R`, before each season.

**Data quirks that are real and are matched in code.** Interview `number_of_gear` maps from
column N, not W, because of a duplicate iForm field name. The commercial `boat_type` is the
typo "Commerical", one m, matched by regex; do not correct the spelling without updating the
matcher. Windows and OneDrive long paths can exceed MAX_PATH, which the code detects and
works around.

## 9. Step-by-step: running a season

**One command runs everything**, after you edit one file.

```r
source("run_estimation.R")        # RStudio: use Source, NOT Knit
```
```sh
Rscript run_estimation.R                          # terminal / unattended
Rscript run_estimation.R --model gear_resolved    # the cross-check
```

1. **Add the season's data.** Drop the creel workbook into `04_input_files/raw/` as
   `<YYYY><YY>_rec_crab_harvest_data.xlsx` and run
   `Rscript 04_input_files/build_all_inputs.R`. Read each builder's report before committing.
2. **Edit `run_config.R`, section 1.2**: the nine per-season keys, as a set. Paste-ready
   blocks for the canonical 2024-25 window, for 2025-26, and a mechanical 2024-26 span example
   are in `NEW_SEASON_GUIDE.md` section 7.1 (the 2023-25 span is out of scope, D8).
3. **Run the harness first.** `Rscript 06_diagnostics/test_improvements_2026-08-25.R` takes
   about two minutes, needs no rstan, and pins every shipped invariant. It has caught a committed
   `DRY_RUN <- FALSE` five separate times.
4. **Run naively, with the AR ladder on**, if the season is new. Then read
   `ar_escalation_log.csv` and `model_adequacy.csv` and pin each fit's resolution
   deliberately. The full workflow, including what each diagnostic decides, is
   `NEW_SEASON_GUIDE.md`.
5. **Produce**, then run the gear-resolved cross-check and compare the port totals. The
   pre-set criterion is agreement within 2%.

**As shipped, `run_config.R` is the canonical run**: the single 2024-25 season, `model = "both"`,
Method v2.0 throughout. It differs from the reference run's configuration by B51 (`init_r = 0.5`)
and A31 (the single-section level collapse; Sections 13 and 14.2), so a render of it agrees with
the reference run within about 0.1 posterior SD per component, not to the crab. Since then A33 to A44
have moved it further: as shipped it reproduces the authoritative run B101
(`05_output/20261209/pooled-CPUE-2024-25-220016`, 85,026) on the platform that rendered it (the cloud
container, R 4.6.2, rstan 2.32.7, StanHeaders 2.32.10), and its gear track the cross-check 84,906;
with `shared_tau_sigma = list(shore = 0.35, private_boat = 0.15)` it reproduces B99 (84,870), with the scalar 0.15 and
`shared_tau_day_mean_one = FALSE` B89 (85,477), with also `boat_day_effect_reporting = "level"` it reproduces B70, and with A33 to A40 also at their former
values, B61 (`20260929/pooled-CPUE-2024-25-220449`). Since B38
(2026-09-26) two renders of ONE configuration on the same machine and toolchain give one port
total, to the crab (across platforms or compilers Stan's floating point, and so the last digits,
may differ).

**Do not edit the `.Rmd` drivers or the `.stan` files for a routine run.** `run_config.R` is
the single control surface, and it is ordered so that section 1 is the run, section 2 is the
method, and sections 3 to 5 are diagnostics and levers you will rarely touch. Three toggles
force a Stan recompile when changed: `razor_dig_mode`, `estimate_cpue_density` and
`estimate_catch_zi`.

## 10. Judging whether a season's estimate is trustworthy

Read these five things, in this order. The first two are pass/fail; the last three are
judgement.

**1. Did every component report BSS?** `convergence_report.csv`, column `method_selected`. A
component that reads `PE (convergence fail)` or `PE (insufficient data)` contributed its
design-based estimate to the port total, with none of the model's temporal structure: as seeded lognormal draws with the PE catch SE since B73 (2026-10-19), and as a constant with no interval before, which widened nothing and hid everything. On
the reference run all four fits reported BSS.

**2. Is anything flagged in `model_adequacy.csv`?** Five flags, and each means something
different. `flag_overparameterised` (`p_loo` above 25% of observations) says the fit is
spending effective parameters at a rate the data cannot support. `flag_miscalibrated`
(50% coverage off by more than 0.15) says the intervals are the wrong width.
`flag_loo_unreliable`, `flag_pit_bias` and `flag_dispersion_neff` are the others. **On the
reference run nothing is flagged**, `p_loo` runs 7 to 18% of observations, and the only
`flag_loo_unreliable` cases are one bad Pareto k each on the two pot-closure fits.

**3. How much of the estimate is extrapolated, and from what?** `fit_data_summary.csv` gives
the sampled-day fraction per component. On 2024-25 the shore effort series covers 197 of 365
days and the boat 186 of 365, but the **boat CPUE** rests on far less: roughly 200 usable
private-boat interviews across the season, on about a quarter of the days. The boat is half
the port total. No modelling choice manufactures uncollected information.

**4. Do the PE and the BSS agree?** `pe_vs_bss_comparison.csv`. They share almost nothing, so
agreement is real evidence. Two cautions. The annual agreement is not monthly agreement:
on the reference run the shore annual totals agree to 1.9%, and since B44 (the PE's monthly
split read from its own strata) the shore months agree too, 0.90x to 1.23x of the BSS; the boat
months do not (0.34x to 1.61x), so the boat's annual agreement is not monthly agreement. And
the comparison depends on a lever: the boat PE sits 21.9% below the boat BSS under the
shipped `pe_empty_stratum = "local"`, and on the 2026-09-27 run about 9.5% below under
`"pooled"` (18.8% and 6.1% on R4, before the boat term raised the BSS; Section 20).

**5. Is the PE resting on thin cells?** `pe_empty_effort_strata.csv`. With weekly strata and
about 50% day coverage, **roughly 44% of the shore all-gear component's calendar days and 43%
of the boat's sit in a stratum with one sampled day or none**. That is priced (Section 15),
but on a thinner season it gets worse, and if a component's gate then fails, those cells
reach the headline.

## 11. Output catalog

Each run writes to `05_output/<YYYYMMDD>/<model>-<run_tag>/`. Outputs are committed to git on
purpose, so past estimates are preserved as produced; only the per-run `*.RData` workspaces
and compiled Stan caches are ignored. A given dated folder may be a partial run; use a recent
complete run as the reference catalog. `05_output/README.md` is the full per-file inventory;
what follows is what to read first.

**The estimate**

| file | contents |
|---|---|
| `port_total_<species>_<fate>.csv` | the port total: PE, BSS median, and the 95% interval, for expected catch and for predictive catch |
| `season_totals.csv` | per-season totals (always written; the season table renders on a multi-season span) |
| `pe_port_summary.csv` | the design-based port total, component by component |
| `pe_vs_bss_comparison.csv` | the side-by-side, per component, with the census row's construction spelled out |
| `monthly_pe_vs_bss.csv` | the same comparison split by month |
| `catch_by_gear_type*.csv` | catch apportioned to gear types from interview shares |

**The fits**

| file | contents |
|---|---|
| `convergence_report.csv` | the gate, per fit: every criterion, its value, its verdict, and `method_selected` |
| `model_adequacy.csv` | the adequacy statistics and the five flags, reported BESIDE the gate |
| `bss_summary_*.csv`, `bss_full_summary_*.csv` | posterior summaries per fit |
| `bss_daily_effort_*.csv`, `bss_daily_catch_*.csv`, `bss_daily_cpue_*.csv` | the latent daily series with intervals |
| `bss_draws_summed_*.csv` | the summed draws each component contributes to the port |
| `ar_escalation_log.csv` | one row per fit attempt: resolution, gate verdict, that rung's own estimate and interval, and per-rung adequacy |

**The method-of-record quantities**

| file | contents |
|---|---|
| `crab_fraction_strata_<fit>.csv` | every `f` stratum: its label, the contacts that informed it, the combo share, and the posterior median and interval |
| `shore_turnover_summary.csv` | the derived shore turnover, its bootstrap SE, the in-window day count and the window-only alternative |
| `osp_trailer_overlap_calibration.csv`, `osp_trailer_overlap_pairs.csv` | the boat turnover calibration and the paired overlap days |
| `census_daily.csv`, `census_variance.csv` | every census day flagged observed or no-operation, the two components separately, and the per-stratum variance |
| `pe_empty_effort_strata.csv` | how much of each PE component rests on thin cells, and what the three levers did |
| `bss_L_effective_*.csv` (and `L_effective_ie_detail.csv` under a time-denominated unit only, B55) | the fitted daily turnover `L` (and the I/E day-length regression) |

**Provenance**

`run_parameters.txt` (the exact config, untruncated), `session_info.txt` (R and package
versions), and `run_manifest_<timestamp>.txt` one level up (model, git SHA, per-stage timing,
a `str()` dump of the config, and full `sessionInfo()`).

## 12. Diagnostics: what each one answers

Every diagnostic in this pipeline is `tryCatch`-wrapped, so a failing diagnostic cannot abort
a multi-hour fit, and none of them changes an estimate.

| diagnostic | the question it answers |
|---|---|
| `cpue_linearity_*`, `cpue_saturation_*` | is catch linear in the effort unit? This is what justifies gear-deployments and rejects crabber-hours; it is re-measured every run, and any new gear type must pass it before its totals are trusted |
| `model_adequacy.csv` | is the model carrying the data, as distinct from did the sampler work |
| `ar_escalation_log.csv` | what would a finer or coarser AR resolution have given, and would it have passed |
| `sensitivity_incomplete_trips.csv` | what would the four treatments of interrupted trips do to the estimate and to the gear ratios |
| `effort_overdispersion_decomp_*.csv` | is the effort variance Poisson floor, observation overdispersion, or latent process? This says which lever would help |
| `osp_coverage_audit.csv` | which days the OSP stream covers, and how its counts compare with the trailer counts on the overlap days |
| `shift_coverage_*.csv`, `contact_hour_*.csv` | what fraction of a day's boat returns the sampler shifts cover, and whether the trip-type mix drifts with the hour inside them |
| `ppc_calibration_*`, `ppc_byobs_*` | posterior predictive checks: does the fitted observation model reproduce the observed count distribution. On a fit that carries the per-day effort effect the gear and trailer rows are day-integrated since 2026-12-09 (B97): each count against its predictive on a new day, the day's deviation integrated out. `ppc_calibrationcond_*` and `ppc_byobscond_*` hold the same rows at each day's fitted deviation, which over-cover by construction. Runs committed from 2026-10-18 to 2026-12-08 computed those rows without the day factor (D58) |
| `loo_block_*` | does the model predict a week of effort counts it has not seen (the held-out-week check, B39)? Read the reliable share before the difference. **On a fit that carries the per-day effort effect the table is DAY-INTEGRATED since 2026-11-25 (B85, D54):** each sampled day's deviation is integrated out of the importance ratio and the score, the gear and trailer rows score sampled DAYS (their `n_obs` counts days), and the conditional table, which returned mostly unusable weeks on such a fit (12 of 42 on the authoritative boat all-gear fit), is kept as `loo_blockcond_*`; `blockcv_checks_<fit>.csv` holds the two checks the writer makes on every fit. A fit without the effect is unchanged |
| `pe_empty_effort_strata.csv` | how much of the design-based estimate is imputed, and what it would be under the other levers |
| `tau_boat_sensitivity.csv` (the gear-resolved run folder only) | how the boat component moves across a grid of turnover prior centres |
| `fishery_spillover_raw.csv`, `fishery_spillover_adjusted.csv` | do other fisheries' openers coincide with effort surges that a constant crabbing fraction would mis-convert |

## 13. Reproducibility

`bss_seed` is fixed and should stay fixed. A fixed-seed re-run of the same configuration on
the same data reproduces the same fits, which is what makes the ladder's bit-identity claims
possible.

**The initial-value radius is part of the configuration (2026-09-29, B51).** rstan starts each
chain at a point drawn uniformly on `(-init_r, init_r)` on the unconstrained scale. Every render
before 2026-09-29 used rstan's default, 2; `run_config.R` now ships `bss_init_r = 0.5` for every
fit on both tracks. The reason is the shore all-gear fit's `sigma_mu_E` funnel (Section 20, and
CHANGE_REGISTER D33): with one section that scale is unidentified, and a chain started in the
funnel's mouth can stay there. One render of the B44 to B49 code did exactly that (23.3%
divergences, the gate failed, the component fell back to its PE); a refit of the same data and
seed at 0.5 gave four clean chains (1.6%, R-hat 1.000) and a median within 0.4% of the render
that passed. The radius moves where chains START, not the posterior they sample, so a
well-mixed fit at 0.5 is the same fit in distribution as at 2, but not the same draws: **a
render of the shipped configuration does not reproduce the 2026-09-28 reference run to the crab**,
which was rendered at 2 on the pre-A31 code; with A33 to A42 at their former values it does reproduce B61
(`20260929/pooled-CPUE-2024-25-220449`), rendered at 0.5 on the A31 code, and as shipped it reproduces B101 (Section 9). Expect agreement within Monte Carlo error. The same day the
funnel itself was removed (A31, Section 14.2), so the radius is now a precaution rather than the
thing that keeps the shore all-gear fit inside the gate; it stays at 0.5. The radius alone was not
enough: Matt's render at 0.5 on the pre-A31 model (CHANGE_REGISTER B57) brought the shore all-gear
fit to 2.47% but left a shore pot-closure chain stuck in the level funnels, and that component
failed its gate.

Two caveats that matter when comparing runs.

**A configuration change that resizes the parameter vector breaks bit-identity legitimately.**
Most optional features in this model use a zero-size-when-off declaration precisely so that
switching them off leaves the unconstrained parameter vector unchanged and a fixed-seed rerun
reproduces byte for byte (Section 14.9 lists which). Some features do not, and for those a
baseline reproduction has to be judged on medians and intervals within Monte Carlo error.

**The port total used to resample; since 2026-09-26 it does not.** rstan permutes each fit's
draws with an unseeded `sample.int()` when it samples, so the row-by-row pairing of component
draws behind the port median differed between bit-identical fits and the port total moved by
about 0.1 to 0.2% between them (measured 0.128% on 2026-09-26: 94,376 against 94,497 with
every parameter row identical). `bss_stan_fit()` now rebuilds each fit's permutation from the
Stan seed after the fit returns (rstan draws the original in each chain's own process, so it has
to be replaced rather than pre-seeded), and the drivers seed the census draw in the port block
(CHANGE_REGISTER B38), so two renders of one configuration give one port total. The gate is
still judged on per-fit posterior summaries, never on the port line, and a comparison against a
render made before B38 keeps the 0.2% allowance.

Every run records its git SHA, its full config and its session info (Section 11). The
improvement ladder additionally records a three-layer **code fingerprint** (Stan models,
drivers, R functions), so a cross-run comparison that rests on two folders having been fitted
by the same code can be checked rather than assumed.

---

# PART III: TECHNICAL REFERENCE

Everything below is written against `02_stan_models/crab_bss_pooled.stan` and the helper
library as they stand. Parameter names are the Stan file's own. Where a statement holds only
under the shipped configuration, the lever is named.

## 14. Model specification (`crab_bss_pooled.stan`)

### 14.1 Notation and dimensions

`D` days in the sub-season, `G = 1` gear group, `S = 1` section, `P_n` AR periods. The Stan
code carries `[g]` and `[s]` loops throughout and the R prep sets both to 1, so every such
loop is a single cell; the indices are kept below because the code keeps them.

One fit is one **population x sub-season**. Four fits per pooled run: shore pot closure,
shore all gear, private boat pot closure, private boat all gear.

**`lambda_E_S` does not have a fixed unit, and the Stan file does not declare one.** Its unit
is set entirely by which observation stream R feeds:

| population | `lambda_E_S` is | because the effort likelihood is |
|---|---|---|
| shore | crabbers | `Gear_I ~ NB2(lambda_E * R_G, r_E)` |
| private boat | gear units in the water | `T_I ~ NB2(lambda_E / R_G_boat, r_E)` |

The authority for that pairing is `03_R_functions/bss_effort_spec.R`, which is the single
source of the effort unit AND the matching I/E observation column, read by both the PE and
the BSS prep so the two cannot drift onto different scales.

### 14.2 The effort process

**The latent intensity.**

```
lambda_E_S[s][d,g] = exp( mu_E[g,s] + omega_E[period[d], gs]
                          + B1 * w[d] + B2 * holiday[d]
                          + X_open[d] . B_open )         (the last term only if K_open > 0)
```

**The level** is two-tier, `mu_E[g,s] = mu_mu_E[g] + eps_mu_E[g,s] * sigma_mu_E`, only where
there is something to pool: with ONE section (every production fit) the pair `mu_mu_E` and
`sigma_mu_E * eps_mu_E` enter the likelihood only through their sum, so `sigma_mu_E` was
unidentified and its funnel was what the shore all-gear divergences sat on (D33). **Since
2026-09-29 (A31, T2.5) the level is collapsed to `mu_E = mu_mu_E` on a single-section fit, and
the CPUE level likewise to `mu_C = mu_mu_C`** (`mu_hier_collapse_single = "both"`, the
gear-resolved model's structure; `"effort"` collapses the effort level only; `"none"` restores
the old form exactly). `sigma_mu_E` and `sigma_mu_C` stay declared with their proper priors and
enter nothing, so they report their priors and are flagged prior-only.
`collapse_mu_hier = 1` forces the collapse on a multi-section fit (off in production).

**The AR(1)** is on `omega_E`, indexed by PERIOD, not by day, so every day in a period shares
one deviation exactly:

```
omega_E[1]   = sigma_eps_E / sqrt(1 - phi_E^2) * omega_E_0_raw        (non-centred, stationary)
omega_E[p]   = phi_E * omega_E[p-1] + sigma_eps_E * eps_E[p-1]        p = 2..P_n
phi_E        = 2 * phi_E_scaled - 1,   phi_E_scaled ~ Beta(2,2)
eps_E        ~ std_normal()
```

`period[d]` and `P_n` come from the resolution (Section 18): daily gives `P_n = D` and
`period[d] = d`; weekly, biweekly and monthly give the corresponding calendar index (weekly: the
ISO week keyed by ISO year since B46, 2026-09-28; before it `%W` split the week spanning 1 January
into two periods, so the 2024-25 shore all-gear fit had 44 weekly periods where it now has 43;
biweekly: consecutive 14-day blocks from the window's first day). **The
Stan code is unchanged across resolutions**; only the index and `P_n` change.

**The `X_open` columns are whatever day covariates the R prep hands over. In production
there is exactly one, in exactly one fit** (the method of record since 2026-09-27, CHANGE_REGISTER
A30): in the **private-boat all-gear** fit, `K_open = 1` and the column is `nws_sca_any`, 1 on a
day when a National Weather Service Small Craft Advisory or a higher marine warning was in
effect for the Grays Harbor Bar or the coastal waters off Westport at any moment of the local
04:00 to 16:00 window, 0 otherwise, read from the archived NWS products and therefore known on
every day of the window, sampled or not. The shore fits and the boat pot-closure fit carry no
column (`K_open = 0`; `marine_hazard_gear_regimes = "all_gear"` confines the term). Its
coefficient in the 2024-25 all-gear fit is `B_open = -1.16 [-1.45, -0.87]`: an advisory day
carries 0.31 of the effort the day-type and the latent level would otherwise give it. The
block was built for the other-fishery openers (`opener_covariate_mode`, Section 21) and can
also carry, in experiments, the samplers' bar-restriction tick and a season-split of the
advisory flag (Section 21a). Two properties of the block matter for reading a fit that has
columns. They are real-valued, not integer: an imputed bar-restriction day carries a
probability, so `X_open[d] . B_open` on that day is an expected log-effect (the production
column is 0/1). And `B_open ~ normal(0, 1)` is per column with no selection inside Stan, so
which columns are present is decided entirely in R before the fit, and
`opener_covariates_<fit>.csv` is the only record of what `B_open_out[k]` means.

**The day-type effects are NESTED, not mutually exclusive, and this is easy to get wrong.**
The R prep builds `w[d] = 1` on weekends **and** holidays, and `holiday[d] = 1` only on
holidays. So the multiplicative day-type effect is `1` on a weekday, `exp(B1)` on a weekend,
and `exp(B1 + B2)` on a holiday: **`B2` is an increment on top of the weekend effect, not a
separate level.** The same nesting applies to `B1_C` and `B2_C` on CPUE. This follows from
`prep_days_crab.R`, not from anything in the Stan file.

**The Saturday/Sunday split (A36, 2026-10-16; rendered 2026-10-17, B67, the authoritative run from 2026-10-18 to 2026-10-19).** Rendered: the Sunday increment is -0.34 [-0.72, 0.07] on the shore all-gear fit (a Sunday at 0.71 of a Saturday, on four sampled Sundays), -0.11 [-0.44, 0.22] on the boat all-gear fit (0.89, beside OSP's raw 0.87), and within [-0.9, 0.8] of zero on the two pot-closure fits; `B1_sun` is sampled cleanly on all eight fits of both tracks. The shore all-gear component fell 32,455 to 30,804 with it. Under `sunday_split = TRUE`
the effort process gains a Sunday increment, on both tracks:

```
lambda_E_S[s][d,g] = exp( ... + B1 * w[d] + B1_sun * sunday[d] + B2 * holiday[d] + ... )
```

`sunday[d]` (named `sun` until B84, 2026-11-25) is the CALENDAR Sunday (`day_type_num_sunday`), so the day-type multiplier is 1 on a
weekday, `exp(B1)` on a Saturday, `exp(B1 + B1_sun)` on a Sunday, and a holiday is `exp(B2)` more
on top of whichever day it fell on (a Sunday holiday carries `w`, `sunday` and `holiday`; two of
2024-25's thirteen do). `B1_sun ~ normal(0, sunday_prior_sd)`, 0.5 as shipped. The CPUE process
keeps its pooled weekend effect `B1_C`, and the PE's (week x day-type) strata are unchanged. Why
it exists: Sunday is sampled on 10 of 196 boat days and 4 of 145 shore days in the 2024-25
all-gear window, so a pooled `B1` is Saturday's effect applied to every Sunday with Saturday's
precision. The Sundays that WERE counted (OSP's totals on 27 of them for the boat, against 28
Saturdays: 77.6 against 88.8 boats, a raw ratio of 0.87) inform the increment; where they were
not, the prior holds it near zero, which is the pooled model's assumption carried with its
uncertainty rather than asserted. `sunday_split = FALSE` is bit-identical to the model without it
(`B1_sun` is zero-size). The holiday increments' prior scale is `holiday_prior_sd` since A35 (the
same day; 0.5 as shipped, 1 before, hard-coded).

**The per-day effort effect (A39, 2026-10-18; adopted from the B68 lever on Matt's decision; rendered the same day, B69: clauses (1) to (3) of its rule met, clause (4) failed on the pooled shore pot-closure fit, where one count per day leaves `sigma_uE` unidentified, n_eff 301; Matt chose the identification floor, A40, 2026-10-19: each fit switches the term on only when at least `effort_day_effect_min_repeat_days` (5) of its sampled days carry two or more counts, so on 2024-25 the two all-gear fits of each track carry it and the pot-closure fits are the model without it bit for bit; rendered the same day, B70, with every clause of the A40 rule met and the pot-closure fits identical to B67 draw for draw; accepted by Matt the same day as the authoritative run).** Under `effort_day_effect = TRUE` every effort count's expectation carries a deviation shared by the day's repeat counts, on both tracks:

```
Gear_I[i] ~ NB2( lambda_E[day,1] * R_G      * exp(sigma_uE * uE[eday(i)] - sigma_uE^2 / 2), r_E )
T_I[i]    ~ NB2( lambda_E[day,G] / R_G_boat * exp(sigma_uE * uE[eday(i)] - sigma_uE^2 / 2), r_E )
uE[k] ~ normal(0, 1), non-centred, one per SAMPLED day;  sigma_uE ~ half-normal(0, effort_day_effect_sd), 0.5 as shipped
```

`eday(i)` is the sampled-day index of count `i` (`Eday_Gear` / `Eday_T`, `n_Eday` of them). The
factor has mean one across days, so `lambda_E` keeps its meaning as the expected count level and
an unsampled day's expected effort is the level; what a day's reported effort and catch
carry is set in transformed data (`eday_of_day`): a shore day with gear counts carries its fitted
deviation (`E` and `C_expected` multiplied by the day's factor). **Since A42 (2026-11-26,
`boat_day_effect_reporting = "carry_without_osp"`, Stan data `boat_day_carry = 1`) a sampled trailer
day WITHOUT an OSP count carries its fitted deviation too**, with the crabbing share taken at the
carried volume, `(lambda_E / R_G_boat) * L[d] * dayfac`. An OSP day keeps the level times its own
`L[d]`, which OSP's count sets (carrying the deviation there would count that day's boats twice). An
unsampled day, and every day of a fit below the A40 floor, keeps the level. A39 had kept the boat at
the level on every day, on the premise that OSP's every-boat total pins it and the trailer counts'
shared deviation is a snapshot nuisance. That premise holds on an OSP day and was tested on the others
on 2026-11-25 (B86, D55): on the 51 days of 2024-25 with both counts the trailer deviation predicts
OSP's boat total with slope 0.93 [0.73, 1.12], so it is boat effort. `"level"` is the pre-A42 reporting
and reproduces B70. Adopted by Matt as A42 and rendered as B89, the authoritative run until A43's render B99 (2026-12-09): the pooled boat
all-gear catch 34,405 against B70's 35,462 (-3.0%). Why it exists: Float 20 takes three counts on most
two-sampler days and they are near-replicates (intraclass correlation 0.83 on 2024-25), so the
likelihood without it treated three observations of one day as three independent observations of
the level and let `r_E` be set by the within-day spread (D45). Priced on the container (campaign
1z.14): the shore all-gear interval half-width +7.5% (posterior SD +8.9%) with the point +1.1%, the
boat +4.0% and +0.2%, the port SD +2.5%; `sigma_uE` 0.42 on the shore and 0.84 on the boat, `r_E`
5.5 to 22.6 and 1.3 to 12.8. The first cut of the lever lacked the `- sigma_uE^2 / 2` and read the
shore all-gear effort 5.8% low for that reason alone. `effort_day_effect = FALSE` is bit-identical
to the model without it (`uE` and `sigma_uE` zero-size, the multiplier the literal 1.0), checked
draw for draw on both tracks (1z.14, 1z.15). Under A40 the switch is per fit: `effort_day_effect` in
the fit's Stan data is 1 only when the fit's sampled days with repeat counts reach the floor, the run
warnings say when it is not, and `fit_data_summary.csv` records the switch and the count for every fit.

**Expected effort**, the quantity that becomes the estimate:

```
E[s][d,g] = lambda_E_S[s][d,g] * E_scale * L[d] * f_d * dayfac_d
  # f_d      f_crab[f_stratum[d]], or under the volume term (production boat fits) the day's own share
  # dayfac_d 1, except on a day that carries its deviation (a shore day with gear counts; since A42 a
  #          sampled trailer day without an OSP count)
E_scale   = R_G   if effort_scale_gear == 1   (shore, gear-deployments)
          = 1     otherwise                   (boat)
```

so **E = latent intensity x expansion x turnover x crabbing fraction**, and `E_sum` is its
sum over days. (The Stan model also multiplies both intensities, `lambda_E_S` and `lambda_C_S`, by an
open/closed indicator `O[d,s,g]`; the pooled model has `O = 1` on every day, so it drops out
and is omitted above.) `E` is **crab-directed** effort: `f` is inside it.

**The four streams that inform effort.**

| stream | likelihood | note |
|---|---|---|
| shore gear count | `Gear_I[i] ~ NB2(lambda_E[day,1] * R_G * dayfac[i], r_E)` | `R_G` is a MULTIPLIER |
| boat trailer count | `T_I[i] ~ NB2(lambda_E[day,G] / R_G_boat * dayfac[i], r_E)` | `R_G_boat` is a **DIVISOR**: `lambda_E` is gear in the water, `R_G_boat` is gear per boat group, so the quotient is boat groups, i.e. trailers. `L` does NOT appear here |
| OSP port count | `OSP_I[i] ~ NB2((lambda_E[day,G] / R_G_boat) * L[day], r_OSP)` | under `osp_scale_is_tau = 1`, production. Its own dispersion `r_OSP`, not `r_E`. `OSP_I` is the daily total of ALL private boats, crabbing or not |
| the day factor (A39, 2026-10-18) | `dayfac[i] = exp(sigma_uE * uE[eday(i)] - sigma_uE^2 / 2)` on both count streams | one `uE` per sampled day, shared by its repeat counts; mean one across days; the literal 1 when `effort_day_effect = FALSE` |
| ingress / egress | `IE_crabber_hours[i] ~ lognormal(log(lambda_E[day,1] * L[day]), sigma_IE)` (the gear program calls the data `IE_obs`) | shore in every 2024-25 fit; the boat form, which divides by `R_G_boat` (A37), is inert there; see the caution below |

`r_E` is shared between the gear and trailer streams. Two interview streams inform the
expansion ratios indirectly: `Gear_A[a] ~ Poisson(A_A_gear[a] * R_G)` and
`Gear_A_boat[a] ~ Poisson(R_G_boat)`. Because `R_G` is also `E_scale` for shore, the
gear-per-crabber interviews enter shore effort twice, once through the count mean and once
through the expansion.

> **The I/E likelihood asserts a MEDIAN, not a mean.** The first argument of a lognormal is
> its location, so `lambda_E * L` is the median of observed arrivals and the mean is
> `lambda_E * L * exp(sigma_IE^2 / 2)`. That is a genuine asymmetry with the three count
> streams, whose stated means are means. On the reference run's shore all-gear fit
> `sigma_IE = 0.566`, so the implied mean exceeds the median by 1.17x. The Stan file does not
> comment on this, and it is worth keeping in view whenever the I/E stream is used to argue
> about the level of shore effort.

> **The shore I/E likelihood compares one float with two (D51, found 2026-11-18; left as it is and stated, Matt's option (a), 2026-12-09).** The
> observation is the WDF20 arrival count, Float 20's alone, and `lambda_E` is calibrated by the
> gear count on Float 20 plus Floats 17-21, whose gear is 1.20 times Float 20's. No term relates
> the two, so the stream reads the turnover about 18% low and pulls `tau_bar` below the derived
> centre in proportion to the fit's in-window I/E days: 2.378 against 2.477 on the authoritative
> run's shore all-gear fit (4 days; B101, where `tau_bar` is the mean day's turnover; 2.374 on B99; 2.380 on B89), 2.296 against 2.516 on the 2025-26 readiness render (16
> days). The derivation of Section 14.4 is a ratio within the one float and is not affected.
> Limitation 17 has the measurement and the options.

**Effort overdispersion is marginalized.** The earlier form was
`Poisson(lambda * eps * R)` with `eps ~ Gamma(r_E, r_E)`; the gamma-Poisson marginal is
exactly `NB2(lambda * R, r_E)`, so the per-observation latents no longer exist. The
dispersion parameters are reparameterized: `r_E = 1/sigma_r_E^2`, and likewise `r_OSP`,
`r_C`, with the `sigma_r_*` being what is sampled. `NB2(mu, r)` has variance `mu + mu^2/r`.

### 14.3 The crabbing fraction `f` and the combo share `c`

This is the block that defines Method v2.0, so it is specified in full.

**The walk.** `f` is a logit random walk over strata, with year-month strata in production:

```
eta_f[k] = f_level_mu + f_level_sd * z_f[k]                      if k is anchored
         = eta_f[prev[k]] + sigma_f * sqrt(gap[k]) * z_f[k]      otherwise
f_crab[k] = inv_logit(eta_f[k])                                  (squeezed off 0 and 1 by 1e-6)
```

- **Level prior:** `f_level_mu = logit(crab_fraction_set)` with `crab_fraction_set = 0.3`,
  `f_level_sd = 1.5`. The 0.3 is now only the anchored stratum's prior CENTRE, not a value
  the model uses; on 2024-25 no month's posterior sits near it.
- **Innovation SD:** `sigma_f ~ half-normal(0, 1.5)`. On the reference run
  `sigma_f = 0.696` (posterior mean; 0.701 on R4), away from zero, so the walk is identified rather than collapsing to a
  constant.
- **Step scaling:** `sqrt(gap[k])`, Brownian, so a two-month gap takes a step of SD
  `sigma_f * sqrt(2)`.
- **Innovation family:** `z_f ~ student_t(f_walk_df, 0, 1)` when `f_walk_df > 0`, else
  standard normal. **Shipped `f_walk_df = 4`.** Note precisely: `z_f` is the same vector for
  the anchored level deviation and for the innovations, so under the shipped setting the
  LEVEL prior is `f_level_mu + f_level_sd * t_4`, not a normal. The file's own prose writes
  the two lines separately and then gives one distribution for `z_f`, which does not
  distinguish the two roles. This is the code's behaviour, stated without any claim about
  what was intended.
- **Walk order:** built by `crab_fraction_walk_structure()`. Monthly strata chain each month
  to the latest earlier month in the same class. **Under `crab_fraction_strata = "day_type"`,
  `"opener"` or `"none"` there is no walk at all**: every stratum is anchored, an independent
  draw from the level prior, and `sigma_f` enters no likelihood.
- `transformed data` **rejects** a walk whose predecessor does not precede it, rather than
  producing a silently wrong chain.

**The observation model for the sampler contacts**, which is what makes the walk informative:

```
cfi_crab[i] ~ beta_binomial(cfi_total[i],
                            f_crab[stratum[i]] * cfi_kappa,
                            (1 - f_crab[stratum[i]]) * cfi_kappa)
```

**One observation per CONTACT DAY**, not per boat and not per stratum sum. That choice is
load-bearing: a binomial on the stratum sum would treat roughly 7,500 boat-days as
independent trials and return an `f` posterior SD near 0.005, which would be a false
precision, not a result. `cfi_kappa ~ lognormal(log(20), 0.75)`, with the log-SD hard-coded
in the Stan file. The stream observes `f` itself, because a combo trip counts as crabbing
when the sampler saw the crab gear. **The denominators are observed boat counts, never the
latent effort**, which is what keeps `f` out of the effort and CPUE likelihoods.

**The combo-trip share `c`** is a second walk with the same order, the same gaps and the same
innovation family, but its own step SD `sigma_c ~ half-normal(0, 1.5)`, its own level prior
centred at 0.3, and its own concentration `cfc_kappa ~ lognormal(log(20), 0.75)`:

```
cfc_combo[i] ~ beta_binomial(cfc_crab[i],
                             combo_c[stratum[i]] * cfc_kappa,
                             (1 - combo_c[stratum[i]]) * cfc_kappa)
```

where `cfc_crab[i]` is the day's typed crabbing boats and `cfc_combo[i]` how many of those
were combo trips. The `c` walk is live whenever typed contacts exist or the OSP crab-only
stream is on; typed counts come from the interview workbook's `trip_type_class` column.

**`f` enters generated quantities and nothing else.** It appears in the model block only on
observed boat counts, and in the generated quantities at `E`, `lambda_Ctot_S` and `f_crab_out`.
It appears nowhere in `lambda_E_S` or `lambda_C_S`. Therefore **the boat total is exactly
linear in the per-day shares, and the model's CPUE is invariant to them** (since A34 those shares depend on the model's day volume, so the total is no longer an effort total times one stratum `f`) - which is the property the R2-vs-R2f
control rung measured rather than assumed (Section 6).

**The OSP crabbing-only stream: ON since 2026-10-04 (A33), first rendered in B65.** The
R side switches it on (`osp_crab_lower = 1`) only when `use_osp_crab_lower = TRUE` and
`use_osp_boat_counts = TRUE`, the workbook carries the crab-only column, and at least one stratum
clears `crab_fraction_osp_min_obs` (`crab_fraction.R`). Since A33 all four hold on 2024-25 for
the two private-boat fits only (the shore fits carry no `f`): the all-gear fit takes 115 OSP
days (March to September 2025) and the pot-closure fit 8; December to February have no OSP
rows, and their `f` moves only through the walk. What the stream does depends on the
construction of `f`:

- **Under the dynamic `f` (production).** `osp_f_kappa` is sized by `osp_crab_lower` alone,
  whatever the construction, and the OSP crab-only share enters as a SOFT beta-binomial
  likelihood on `f * (1 - c)`: `osp_f_crab[i] ~ beta_binomial(osp_f_total[i], p * osp_f_kappa,
  (1 - p) * osp_f_kappa)` with `p = f_crab[k] * (1 - combo_c[k])` (`crab_bss_pooled.stan`, model
  block). The R side switches `combo_dynamic` on whenever the stream is on, so `c` is live;
  where typed contacts inform `c` it is data, and elsewhere the share is a soft lower bound on
  `f` whose width is `c`'s walk prior. It is **not a hard bound** on this path, and
  `f_lower_param` is zero-size.
- **Under the legacy (non-dynamic) construction only**, `f_lower_param` is live and the form is a
  genuine hard bound: `f = f_lower + (1 - f_lower) * theta`, so `f` can never fall below the
  crab-only share OSP observed directly.

**The crabbing share varies with the day's boat volume (D40, A34; 2026-10-04, rendered with A33
in B65: the boat all-gear fit 35,211 against 47,105, `beta_fvol` -0.758 [-0.998, -0.522]).** `f` is one value per month, and the totals multiply every day's effort by
it, so the share they need is the month's BOAT-WEIGHTED share, `sum_d V_d p_d / sum_d V_d`. A
per-day beta-binomial caps each day's weight near its concentration once the day holds more
boats than that, so it fits close to the AVERAGE day's share; and OSP's own data show the share
FALLS on busy days (the correlation of the daily total with the crab-only share is -0.47 to
-0.72 in every summer month of 2025). Measured on OSP's days at the container refit's
concentration, the likelihood's share was 1.41x to 1.59x the boat-weighted one in June to
September, the months that carry most of the boat catch. `crab_fraction_volume = TRUE` gives
each day its own share:

```
logit f_d = eta_f[k] + beta_fvol * (log V_d - fvol_centre[k]),   beta_fvol ~ normal(0, 1)
```

with `eta_f[k]` the walk above (now the share at the stratum's central volume) and
`fvol_centre[k]` the mean log volume over the stratum's days that have one. **Both classification
streams use OBSERVED volumes** (`crab_fraction_day_volume()`: OSP's daily total where OSP counted,
else the day's mean trailer count times its turnover centre, which puts both on the scale of
`(lambda_E / R_G_boat) * L`), so `f` still enters no effort or CPUE likelihood. **The totals use
the model's own daily volume**, `(lambda_E[d] / R_G_boat) * L[d]`, the OSP stream's mean, times the day's
factor on a day that carries its deviation (A42), so the share they apply is weighted by the model's day volumes; on the days that carry none it is not weighted over the residual day-to-day variation (limitation 18, D56); `f_crab_bw_out` reports it per
stratum and `beta_fvol_out` the slope. With the key FALSE every quantity is bit-identical to the
model without it (`beta_fvol` and `f_crab_bw_out` are zero-size). On OSP's days alone a
quasi-binomial fit of the same form gives `beta = -0.88` (SE 0.105) and reproduces OSP's monthly
expansion estimate (July 0.082 against 0.081). **Container refits of the pooled boat fits at
production settings (not renders):** all-gear 35,519 [25,613, 50,023], against 46,538 with the OSP
stream alone and 46,947 with neither, 0 divergences, `beta_fvol` -0.76 [-1.00, -0.52],
`osp_f_kappa` 20.7 [12.7, 35.4] (10.6 without the term: the term explains much of what the
concentration had absorbed as day-to-day spread); boat-weighted `f` June 0.272, July 0.282, August
0.217, against 0.408, 0.386 and 0.315; pot closure 1,381 [563, 4,695] (1,378 on the then-authoritative
run). **What it does not settle:** the model's boat-weighted crab-only share `f_bw (1 - c)` still
sits above OSP's own expansion in June and July (0.127 and 0.124 against 0.083 and 0.081), because
the sampler contacts hold `f` up where `c` is thin (D11); and the slope is one per fit, so the
winter months, which have no OSP day, take the slope the summer teaches through the contacts and
the walk (February's boat-weighted `f` 0.907 against 0.858).

**What `osp_f_total` is: the boats OSP SAMPLED, not the boats that returned (B48, 2026-09-28).**
OSP does not interview every boat. Per its sampling manual (Erica, OSP, 2026-09-28), a sampler
samples every k-th returning private boat past a fixed landmark, all day, at a rate set in the
morning from the anticipated effort and the staff on the docks; the manual's schedule gives the
minimum rate by the day's exit/entrance count (<30 every boat, 30-50 80%, 51-75 two in three,
76-100 half, 101-150 40%, 151-200 one in three, >200 one in four; charters are sampled at an
independent rate). The `crabbing_only` count is therefore out of `n_d = r_d x N_d` boats, `N_d`
the day's private total and `r_d` the day's rate, and that `n_d` is the beta-binomial's trials:

```
osp_f_crab[d] ~ beta_binomial(n_d, p * osp_f_kappa, (1 - p) * osp_f_kappa),   n_d = r_d * N_d
```

Dividing by `N_d` instead would read a 50%-rate day's share at half. The reader resolves `n_d`
per day (`osp_sampling_rates.R`): the number sampled if OSP delivers it, else the day's rate
times the total, else the schedule's rate for the day's count. The schedule is a MINIMUM (a
sampler may run above it), so a schedule day's `n_d` is a lower bound and its share an upper
bound; each run with crab rows writes `osp_crab_only_daily.csv` saying which source each day
used. Every-k-th sampling past a landmark is a systematic sample, which the binomial treats as
simple random; with the boats' arrival order unrelated to their trip type that is the standard
approximation, and the beta-binomial's `osp_f_kappa` absorbs extra day-to-day spread.

**How much rides on the rate (B74, 2026-10-19).** No daily rate has been delivered, so every
2024-25 OSP day's `n_d` is the schedule minimum. Refitting the two boat fits with `n_d = N_d`
(`osp_sampling_rate_source = "none"`, every returning boat sampled, the bound in the other
direction) moves the boat all-gear fit 35,462 to 26,492 (-25.3%) and the port -10.4%, with the
turnover and the day effects unmoved: the whole difference is the crabbing share, which the OSP
stream's weight, set by `n_d`, pulls down against the contacts. OSP's actual daily rates, or the
number of private boats sampled per day, are therefore the most consequential data item
outstanding (CHANGE_REGISTER D2). The other open reading of the delivery, a day with boats and
no crab-only value (D39, `osp_absent_day`), is worth about 100 crab on the port whichever way
OSP answers.

> **`f_lower_out` MEANS TWO DIFFERENT THINGS under the same name, and this is a cross-run
> hazard.** Under the legacy construction it is the hard lower bound just described. Under
> the dynamic construction, which is production, it is **not a bound at all**: it is the
> derived quantity `f * (1 - c)`, the model's prediction of what OSP's crabbing-only column
> should read, and it is pinned to 0 when the `c` walk is off. Any comparison of
> `f_lower_out` across runs must first establish which construction was live. Before A33 it
> was an out-of-sample check on the shift-time contacts: OSP's monthly crab-only share at the
> schedule n fell inside the 2026-09-29 run's `f(1 - c)` 95% interval in all seven OSP months
> of 2025 (CHANGE_REGISTER D2). Since A33 OSP's column is fitted, so `f_lower_out` is a
> posterior predictive quantity of that column, not an independent check.

**The A33 evidence and its rule.** Container refits of the private-boat all-gear fit at
production sampler settings (not a render): off 46,947 [31,769, 69,621]; on 46,538 [32,451,
67,969] (-0.9%, the interval 6% narrower, no divergences, `osp_f_kappa` 10.6 [7.3, 15.7]);
`f` moved only where OSP has days (April 0.625 to 0.572, July 0.417 to 0.386, September 0.198
to 0.267), December to February within 0.10 posterior SD. Taking n as every returning boat
instead (`osp_sampling_rate_source = "none"`, a bound, not an option) gives 43,006: the most
that OSP sampling above its minimum rate could move this fit. Rule A33, written before the
render: the render of `run_config.R` as shipped (`--model both`) is adopted if every fit on
both tracks passes the convergence gate with no stuck chain and the gear cross-check is within 2%;
since D40's fix (A34, the same day, before any render) also if `beta_fvol`'s 95% interval excludes
zero on both tracks' boat all-gear fits. A33's first clause on the winter `f` (less than 0.25
posterior SD from the 2026-09-29 run) was retired with D40, which changes `f` in every month by
design; the winter `f` and the boat total are reported, not judged.

### 14.4 The turnovers

`L[d]` is the daily expansion factor and it is a **TURNOVER**, not a day length: trips per
gear slot per day, dimensionless. `L_effective` in hours (and the civil-twilight day length) is
used only if the shore effort unit is set back to a time unit, and since 2026-09-29 (B55) it is
computed only then (or with `day_length_diagnostics = TRUE`).

```
L[d] = tau_bar * exp(shared_tau_sigma * L_raw[d] - shared_tau_sigma^2 / 2)   if shared_tau == 1 and tau_day_mean_one == 1
     = tau_bar * exp(shared_tau_sigma * L_raw[d])                            if shared_tau == 1 and tau_day_mean_one == 0
     = L_data[d] * exp(L_prior_sigma[d] * L_raw[d])                          otherwise
L_raw ~ std_normal()
```

The first line is what ships since A43 (2026-12-09): the day deviation has mean one, so `tau_bar` is the
MEAN day's turnover and the season's level does not depend on the day spread. The second line is the form
of every render up to B89, kept as its own branch (`shared_tau_day_mean_one = FALSE`): there `tau_bar` is
the median day's turnover and the season's level sits `exp(sigma^2 / 2)` above it, 1.1% at 0.15, measured
as 1.011 on all eight of B89's fits. Both prior centres are ratios of pooled sums, which are mean turnovers,
so the first line is the one that matches what the priors say.

**What `shared_tau` fixes.** With `shared_tau = 0` there are `D` independent per-day draws,
each anchored on its own prior centre, with nothing pooling information across days. That
sounds harmless and is not: measured, shore with 4 in-window I/E days out of 289 produced a
season median `L` of 1.6998 against a prior centre of 1.7000, and the boat with 148 OSP days
gave 1.201 against a centre of 1.200. **The prior, not the data, was setting the turnover.**
With `shared_tau = 1` there is one estimated level `tau_bar` with per-day lognormal
deviations of FIXED spread. The spread is fixed deliberately: `shared_tau_sigma` is data, not
a parameter, so the day-to-day scatter cannot trade off against the level on a series where
most days are unobserved.

R refuses `shared_tau = 1` when `L_data` varies across days (a time-denominated unit), or
when fewer than `shared_tau_min_obs = 15` days can inform `L`. The floor is applied per fit, and on 2024-25 the boat
has 148 OSP days over its two fits, 130 in the all-gear fit and 18 in the pot-closure fit, each above it.
**For the shore the floor is waived whenever the shore centre is derived** (the shipped setting:
`bss_resolve_tau_shore_prior()` sets the shore entry to 0), so both shore fits also run one `tau_bar`,
on their 4 and 0 informed days: its posterior stays close to the derived prior, and that shared level is
what carries the turnover's uncertainty into the shore interval. Under a numeric shore prior the floor
would keep the shore out, which is how this paragraph read ("boat-only in effect") until 2026-11-27.
**The day spread is 0.15 on both populations (A44, 2026-12-09), and for the shore that is a choice with a
stated cost.** `shared_tau_sigma = 0.15`; the key also takes a per-population list. The boat has always run
0.15. The shore ran it from 2026-09-09 to B89 without anyone having chosen it (D57), and the between-day
log-SD of the count-hour turnover on the 40 I/E days is about 0.37, each day's sampling error included.
A43 (2026-12-09, Matt's option (b) with (c)) therefore gave the shore 0.35, and its render, B99, showed
what the wider spread does and does not do: it did not widen the season's interval (half-width -0.1%,
because independent day deviations average out over a season), it did not move the shore all-gear `tau_bar`
(2.386 in the posterior mean against 2.392), and it raised that fit's divergent share (0.85% of draws on the
pooled track against 0.32%, 1.80% on the gear track against 0.09%, both inside the gate). On reading it Matt
kept the mean-one form, which is what moved the totals (the shore fits fell by the 1.1% excess they had
carried), and took the 0.35 back (A44). Its render, B101, is the authoritative run: the shore all-gear fit
diverges on 0.19% and 0.22% of draws, its `tau_bar` reads 2.390, and the shore fits sit within 0.5% of B99's.
**What this gives up:** a single shore day's turnover interval is narrower than the I/E days support. A
season's or a month's total does not read it; a figure for one shore day would, and should not be quoted
with its interval from this model (CHANGE_REGISTER A43, A44, B99, B101).

**What a refused fit runs (A41, 2026-10-20; D49 closed).** Until A41 a refused fit ran the
retired structure: independent per-day lognormal draws at the calibration centre with log-SD
`tau_boat_prior_sigma` (0.50), every day's `L` its prior when nothing in the fit observes trips. A
season sum of 289 independent lognormals concentrates at the sum of their MEANS, centre x
exp(sigma^2 / 2), so the effort was centred 13.3% above the centre (3.50 to 3.97 on 2025-26) while
the PE, which multiplies by the centre, was not, and the turnover's share of the effort interval
was the per-day spread averaged over the days, about 5% CV, where the season-level turnover is in
truth unknown to within the prior (D49, found by the 2025-26 readiness render, B75). Since A41
(`shared_tau_refusal = "shared_prior"`, Matt's option (iii)) the refused fit keeps the shared
structure: one `tau_bar ~ lognormal(log(centre), tau_boat_prior_sigma)` scales every day with the
fixed day spread, and no day observes it: the fit's OSP boat totals, if any, observe presence
through the free scale `kappa_OSP` (`osp_scale_is_tau = 0` for that fit) and its boat I/E stream
is dropped. The season effort is then centred on the calibration centre and carries the prior's
whole uncertainty, which is the truth of a season without OSP days; `"per_day"` restores the
former fallback bit for bit. No 2024-25 fit is below the floor (130 and 18 informed days), so the
authoritative run does not read the key; the 2025-26 boat all-gear fit is, until OSP's record
arrives, and the readiness record was re-rendered under A41 (B76). The report's section 12.2 row
says the level is its prior; `fit_data_summary.csv` records `shared_tau_refusal` per fit.

**Where the two centres come from, and this is the second-largest change in Method v2.0.**

| | shipped setting | 2024-25 prior centre | fitted | what it replaced |
|---|---|---|---|---|
| shore | `tau_shore_prior_mu = "derived"` | **2.477**, log-SD 0.10 (floored) | posterior median 2.378 [1.98, 2.87], mean 2.390 (B101, the mean day's turnover since A43; 2.374 [1.98, 2.87], mean 2.386 on B99, at the shore day spread 0.35; before A43 `tau_bar` was the median day's: 2.380 [1.97, 2.89] on B89 and B70, whose shore fits are identical; 2.373 [1.98, 2.86] on B61); below the centre because of the I/E stream, limitation 17 | a literal 1.7 |
| boat | `tau_boat_prior_mu = "calibration"` | **3.030**, SD 0.50, from 61 paired overlap days | `tau_bar` median **2.984** [2.24, 3.87], mean 3.004 (B101, whose boat fits are B99's byte for byte; the mean day's turnover since A43, which is the same turnover as before times `exp(0.15^2 / 2)` = 1.011; as the median day's: 2.949 [2.26, 3.83], mean 2.970 on B89; 2.951, mean 2.972 on B70; 3.158 in the mean on B67, before the per-day effort effect; 3.097, mean 3.118 on the 2026-09-28 reference run; 2.977 on R4, before the boat term) | a literal 1.2 |

Both resolve per run and both are printed with their source, so a run says where its turnover
came from rather than leaving it to be looked up: `derived (I/E time column, 40 days,
count-time-weighted ratio of sums)` and `calibration (trailer_mean_per_visit, n = 61)`.

The shore centre is derived from the I/E `time` column: a diel presence profile, evaluated at
the hours the creel counts were actually taken, giving a count-time-weighted ratio of
arrivals to presence. The retired 1.7 was arrivals over PEAK presence, which is a different
quantity, not a competing estimate of the same one. The boat centre is the implied turnover
of the OSP daily total divided by the trailer snapshot on the paired overlap days.

**`L` enters the likelihood in exactly two places**: the I/E lognormal location, and the OSP
mean under `osp_scale_is_tau = 1`. It does not enter the gear or trailer means. That is
precisely the definition of an "informed day" behind the `shared_tau_min_obs` floor.

**One tension the code carries and does not settle.** `kappa_OSP`, the free OSP scale under
`osp_scale_is_tau = 0`, sat near 2.7 while the `tau_boat` prior centred near 1.2, and the
Stan file's own comments record that the roughly 2.5x conflict was being absorbed by the OSP
overdispersion (`r_OSP` near 1.6) rather than moving `L`, showing up independently as a boat
trailer PIT mean of 0.42 against a nominal 0.50. Production runs with
`osp_scale_is_tau = 1`, under which `L` IS the OSP turnover and `kappa_OSP` drops out of the
likelihood entirely while still being sampled from its prior and reported. The file does not
claim the tension is resolved, and neither does this document.

### 14.5 The CPUE process

```
lambda_C_S[s][d,g] = exp( mu_C[g,s] + omega_C[period[d], gs]
                          + B1_C * w[d] + B2_C * holiday[d]
                          + gamma_C * (log lambda_E - log_E_ref) )   (last term off in production)
```

Identical in form to the effort process: a two-tier level (collapsed to `mu_C = mu_mu_C` on a
single-section fit since A31, Section 14.2), a non-centred stationary AR(1)
initial state, `phi_C = 2 * phi_C_scaled - 1` with `phi_C_scaled ~ Beta(2,2)`, standard-normal
innovations, and the same `period[d]` index and `P_n`. The day-type effects nest the same way
(Section 14.2). The density term `gamma_C` is the rejected same-day-effort interaction; it
ships off.

**Expected catch is formed twice, consistently.** Per interview, in the likelihood:
`mu_c = lambda_C * h[a]`, with `h[a]` that interview's own effort denominator. Per day, for
reporting:

```
lambda_Ctot_S[s][d,g] = E[s][d,g] * lambda_C_S[s][d,g] * zi_scale
```

**The `zi_scale` factor is essential.** Under the zero-inflated mixture `lambda_C` is fitted
to the non-inflated component and rises to absorb the structural zeros, so reporting
`lambda_C * E` unscaled would inflate the season total by `1/(1 - theta_C)`. `zi_scale` is
`1 - theta_C` when the mixture is on and 1 when it is off.

### 14.6 Observation models

| stream | distribution | mean (or location) | dispersion | zero-inflation |
|---|---|---|---|---|
| shore gear count | NB2 | `lambda_E[day,1] * R_G` | `r_E` | none |
| boat trailer count | NB2 | `lambda_E[day,G] / R_G_boat` | `r_E` | none |
| OSP port count | NB2 | `(lambda_E[day,G] / R_G_boat) * L[day]` | `r_OSP` | none |
| I/E effort | lognormal | location `log(lambda_E[day,1] * L[day])` on the shore; on the boat (A37, 2026-10-16, `ie_group_scale = 1`) `log((lambda_E[day,1] / R_G_boat) * L[day])`, boat trips, read when `use_boat_ie = TRUE` and at least `ie_min_obs_boat` WBL days fall in the window (none in 2024-25) | `sigma_IE` | n/a (continuous) |
| interview catch | NB2, or a two-component ZINB mixture | `lambda_C[day,gear] * h[a]` | `r_C` | `theta_C`, shore only |
| gear per crabber | Poisson | `A_A_gear[a] * R_G` | - | none |
| gear per boat group | Poisson | `R_G_boat` | - | none |
| sampler contacts | beta-binomial | `f_crab[k]`, concentration `cfi_kappa`; under the volume term (D40) the day's own share `f_d` | - | none |
| typed combo contacts | beta-binomial | `combo_c[k]`, concentration `cfc_kappa` | - | none |
| OSP crab-only count (A33; boat fits) | beta-binomial on the boats OSP sampled | `f_crab[k] * (1 - combo_c[k])`, under the volume term `f_d * (1 - combo_c[k])`; concentration `osp_f_kappa` | - | none |

**The zero-inflated catch block, exactly.**

```
if (c[a] == 0)  target += log_mix(theta_C, 0, NB2_lpmf(0 | mu_c, r_C));
else            target += log1m(theta_C) + NB2_lpmf(c[a] | mu_c, r_C);
```

It applies **only to the interview catch stream**. No effort stream is zero-inflated. The
switch is **per fit, not per run**: with `estimate_catch_zi = TRUE` and
`catch_zi_populations = c("shore")`, the mixture is on for the shore fits and off for the
boat fits **within the same run**, which makes the boat fits a deliberate untouched negative
control. `theta_C` is declared zero-size when off, so an off run is bit-identical rather than
merely similar. Prior `theta_C ~ Beta(1, 9)`, which is SEASON-DERIVED from the 2024-25 zero
bin.

The evidence that put the mixture in the method, compared like for like at the same
resolution: shore all-gear zero bin z from +3.7 to +2.0, one bin z from -6.1 to -3.3; shore
pot closure zero bin +2.9 to +0.7, one bin -3.5 to -1.2; elpd +11.6 nats at 2.30 paired SE;
Pareto k above 0.7 from 1 to 0, the only fit in this project with none. What it does **not**
fix is in Section 20.

The pointwise log-likelihood generated for PSIS-LOO mirrors the mixture exactly, because a
mismatched `log_lik` would invalidate every `elpd_loo` comparison. **PSIS-LOO on this model
covers the gear, trailer, OSP and catch streams only**; there is no `log_lik` for the I/E
stream, the two gear-ratio interview streams, or any crabbing-fraction stream.

### 14.7 Priors

| parameter | prior | hyperparameter source |
|---|---|---|
| `mu_mu_E[G]` | `normal(mu, 2)` | `mu = log(25)` shore, `log(10)` boat |
| `sigma_mu_E`, `sigma_mu_C` | half-Cauchy(0, 1) | hard-coded scale 1 |
| `eps_mu_E`, `eps_mu_C` | `std_normal()` | - |
| `mu_mu_C[G]` | `normal(log(0.5), 2)` | - |
| `phi_E_scaled`, `phi_C_scaled` | `Beta(2, 2)` on (0,1), mapped to `phi = 2p - 1` | symmetric about 0 with a mild interior mode |
| `sigma_eps_E`, `sigma_eps_C` | half-Cauchy(0, 1) | - |
| `sigma_r_E`, `sigma_r_C`, `sigma_r_OSP` | half-Cauchy(0, 1) | `sigma_r_OSP` reuses the effort hyperparameter |
| `eps_E`, `eps_C`, `omega_*_0_raw`, `L_raw` | `std_normal()` | - |
| `B1`, `B1_C`, `B_open` | `normal(0, 1)` | - |
| `B2`, `B2_C` | `normal(0, holiday_prior_sd)` | `holiday_prior_sd`, 0.5 as shipped (A35, 2026-10-16; 1 before, hard-coded) |
| `B1_sun` (A36) | `normal(0, sunday_prior_sd)` | `sunday_prior_sd`, 0.5 as shipped; only under `sunday_split = TRUE` |
| `sigma_uE` (A39) | `half-normal(0, effort_day_effect_sd)` | `effort_day_effect_sd`, 0.5 as shipped; `uE ~ std_normal()` non-centred; only under `effort_day_effect = TRUE` |
| `gamma_C` | `normal(0, 1)` | hard-coded; off in production |
| `R_G` | `lognormal(log(mu), 0.3)` | `mu` = the run's empirical gear-per-crabber ratio |
| `R_G_boat` | `lognormal(log(4), 0.5)` | hard-coded |
| `kappa_OSP` | `lognormal(log(3.0), 0.3)` | SEASON-DERIVED from the 2024-25 overlap days |
| `sigma_IE` | `exponential(5)`, **unconditional** | hard-coded |
| `tau_bar` | `lognormal(log(median L_data), median L_prior_sigma)` | the resolved turnover centre |
| `theta_C` | `Beta(1, 9)` | SEASON-DERIVED |
| `z_f`, `z_c` | `student_t(4, 0, 1)` | `f_walk_df = 4` |
| `sigma_f`, `sigma_c` | half-normal(0, 1.5) | - |
| `cfi_kappa`, `cfc_kappa` | `lognormal(log(20), 0.75)` | log-SD hard-coded |
| `osp_f_kappa` | `lognormal(log(20), 0.75)` | `crab_fraction_osp_kappa_prior_mu`; log-SD hard-coded; only with the OSP crab-only stream |
| `beta_fvol` (D40) | `normal(0, 1)` | `crab_fraction_volume_beta_sd`; only with the volume term |

**Two naming traps in the data block.** The five `value_cauchyDF_*` names read as degrees of
freedom and are used as the **scale** of a Cauchy centred at zero; combined with the
`<lower=0>` declarations each is a **half-Cauchy(0, 1)**, not a Cauchy with one degree of
freedom. And `value_betashape_phi_*_scaled` is one value used for **both** Beta shapes, giving
the symmetric `Beta(2,2)`.

`sigma_IE` is placed unconditionally on purpose. It previously had no prior when `IE_n = 0`,
an improper flat direction that drifted to about 1e307 and was the boat's dominant divergence
source.

### 14.8 Generated quantities

| quantity | what it is |
|---|---|
| `E`, `E_sum` | crab-directed effort per day and its total: `lambda_E * E_scale * L * f * dayfac`, with `f` the day's own share `f_d` under the volume term (D40) and `dayfac` the day's factor on a day that carries its deviation (A39, A42; 1 elsewhere) |
| `lambda_Ctot_S`, `C_expected`, `C_expected_sum` | expected catch per day and its total: `E * lambda_C * zi_scale` |
| `C`, `C_sum` | Poisson predictive catch draws and their total (not reported since B46; see the box) |
| `L_out`, `tau_bar_out` | the fitted daily turnover and its shared level |
| `f_crab_out`, `f_lower_out`, `combo_c_out` | the per-stratum crabbing fraction, the implied crab-only share, the combo share. Under the volume term (D40) `f_crab_out` is the share at the stratum's CENTRAL volume, not the share the totals apply |
| `beta_fvol_out`, `f_crab_bw_out` (D40) | the volume slope, and each stratum's boat-weighted share `sum_d V_d f_d / sum_d V_d`, the share the totals apply; zero-size without the volume term |
| `sigma_f_out`, `cfi_kappa_out`, `sigma_c_out`, `cfc_kappa_out` | the walk and contact-model hyperparameters |
| `theta_C_out`, `zi_scale` | the zero-inflation probability and the reporting multiplier |
| `R_G_out`, `R_G_boat_out`, `kappa_OSP_out`, `sigma_IE_out` | the expansion ratios and scales |
| `B1_C_out`, `B2_C_out`, `gamma_C_out` | the CPUE effects |
| `B_open_out`, `B1_sun_out`, `sigma_uE_out` | effort-side terms: the day-covariate coefficients (A30), the Sunday increment (A36) and the per-day effort effect's SD (A39) |
| `osp_f_kappa_out`, `beta_fvol_out`, `f_crab_bw_out` | the crab-only stream's concentration (A33), the volume slope of the crabbing share and the share as the totals apply it (A34) |
| `log_lik_gear`, `log_lik_trailer`, `log_lik_osp`, `log_lik_catch` | pointwise log-likelihood for PSIS-LOO |

> **`C_sum` is NOT a full predictive distribution for the season total; since B46
> (2026-09-28) the reported `Predictive_Catch` does not use it.** The Stan predictive draw is
> `C = poisson_rng(lambda_Ctot_S)`: Poisson on the expected rate. It propagates all posterior
> parameter uncertainty but carries **neither** the catch likelihood's NB2 overdispersion `r_C`
> **nor** the zero-inflation mixture, so it is under-dispersed relative to the fitted
> observation model. On the 2026-09-27 render, before B46, this is why `Predictive_Catch` (96,119
> [79,418, 120,553]) was no wider than `Expected_Catch` (96,118 [79,418, 120,558]).
>
> **The reported predictive catch (B46).** Both drivers now build `Predictive_Catch` after the
> fit, in R, from the saved draws (`bss_predictive_catch()`), leaving the Stan code and every
> fit byte-identical. An interview is one party's trip, `c ~ ZINB(theta_C, lambda_C * h, r_C)`;
> a day's harvest is the sum over its `n_d = E_d / hbar` parties (`hbar` the mean `h` over the
> fitted interviews). Given the day's rate the parties are independent, so the day total has
> mean `mu_d = E_d * lambda_C * (1 - theta_C)` (the expected catch) and variance
> `mu_d * (1 + m / r_C + theta_C * m)`, `m = lambda_C * hbar`, and is drawn as NB2 with that
> mean and variance (size `n_d (1 - theta_C) / (1 / r_C + theta_C)`; with `theta_C = 0`, exactly
> the sum of `n_d` NB2 parties). Days sum within a draw, seeded per fit with the caller's RNG
> restored. The two approximations are stated: the day's party count is taken as `E_d / hbar`
> rather than drawn, and the ZINB sum is moment-matched by one NB2. The headline interval this
> document quotes remains the **expected-catch** interval, the right quantity for a seasonal
> harvest total; `Predictive_Catch` answers what the realised harvest could have been given the
> fitted rates.

### 14.9 Declared-but-inert parameters, and dead code

This section exists because it matters for cross-run comparison: several parameters are
sampled, reported, and mean nothing in a given run.

**Sampled from their prior, entering no likelihood.** Each of these is a genuine sampled
dimension whose posterior IS its prior, reported in the output as if it were an estimate.

| parameter | inert when | reported as |
|---|---|---|
| `kappa_OSP` | `osp_scale_is_tau = 1` (**production**) or no OSP days | `kappa_OSP_out` |
| `sigma_r_OSP` / `r_OSP` | no OSP days | `sigma_r_OSP` |
| `R_G_boat` | every shore fit | `R_G_boat_out` |
| `R_G` | every boat fit | `R_G_out` |
| `sigma_IE` | every boat fit, and any shore fit below the I/E day floor | `sigma_IE_out` |
| `gamma_C` | `estimate_cpue_density = 0` (**production**) | `gamma_C_out` |
| `B2`, `B2_C` | a window containing no holiday | `B2_C_out` |
| `B1_sun` (A36) | a window containing no Sunday; zero-size when `sunday_split = FALSE` | `B1_sun_out` |
| `uE_raw` (written `uE` in this document), `sigma_uE` (A39) | zero-size when `effort_day_effect = FALSE`; sampled in every fit with effort counts when on | `sigma_uE_out` |
| `Lcorr_E`, `Lcorr_C` | always, at `G*S = 1`: a 1 x 1 correlation Cholesky factor is the constant 1, so nothing is sampled and the `lkj_corr_cholesky(1)` prior is a no-op (D42) | `Omega_E`, `Omega_C` (the constant 1) |
| `sigma_mu_E`, `sigma_mu_C` | every single-section fit under `mu_hier_collapse_single = "both"` (**production**, A31) | `sigma_mu_E`, `sigma_mu_C` (flagged prior-only) |

The unconditional priors on `R_G`, `R_G_boat` and `sigma_IE` are deliberate and must not be
moved inside a guard: a `real<lower=0>` with no prior is improper, which is what the
`sigma_IE` history above records. `model_diagnostics.R` flags a decoupled parameter so a
prior-only posterior is never read as an estimate.

**Zero-size when off**, so switching the feature off leaves the unconstrained parameter
vector unchanged and a fixed-seed rerun reproduces byte for byte: `theta_C`, `f_theta`,
`f_lower_param`, `z_f` / `sigma_f` / `cfi_kappa`, `z_c` / `sigma_c` / `cfc_kappa`,
`osp_f_kappa`, `beta_fvol` (A34), `B1_sun` (A36), `uE_raw` / `sigma_uE` (A39, A40), `tau_bar`, `B_open`, `L_raw`, and (A31) `eps_mu_E` / `eps_mu_C` on a single-section
fit under `mu_hier_collapse_single = "both"`.

**Unreachable under the shipped configuration.** The entire legacy scalar-`f` construction
(`crab_fraction_dynamic = TRUE` makes it zero-size), including the hard OSP lower bound
`f_lower_param` (the OSP crab-only beta-binomial itself is live since A33, on the boat fits);
the `kappa_OSP` arm of the OSP mean
(`osp_scale_is_tau = TRUE`); and the `estimate_L = 0` branch, which the prep never selects.

**Dead code, kept and named so nobody re-derives it by accident.** The `Crab_*` census stream
(`Crab_n`, `day_Crab`, `section_Crab`, `Crab_I`, `p_I_crab`) is declared in the data block and
referenced nowhere else in the program; it contributes no likelihood term and cannot be
activated without editing the Stan file. `n_effort_obs` is retained for R-interface
compatibility after the overdispersion marginalization. `osp_f_n_crab` is carried for
reporting only.

**The boat I/E path is wired since A37 (2026-10-16) and inert on 2024-25.** With `use_boat_ie = TRUE`
and at least `ie_min_obs_boat` (2) WBL days in the window the prep passes the boat trips with
`ie_group_scale = 1`, and the likelihood divides the mean by `R_G_boat` (the boat's `lambda_E` is gear,
not groups) before the turnover multiplies. No 2024-25 boat fit has such a day, so `IE_n = 0` there.
(Until A37 this paragraph said the path needed a code change, which was true of the pooled program then.)

## 15. The Point Estimator

One call per population x sub-season. The stratum is **(stat-week x day-type)** in production
(`period_pe = "week"`, the ISO week keyed by its ISO year since B46, so the week that spans 1 January
is one stratum and week k of two seasons never shares one; `"month"` is keyed by year x month; three day types: weekday, weekend, holiday; `sections = c(1)` collapses
the section dimension).

**Effort.** Sampled days are averaged within a cell and expanded to that cell's calendar days:

```
ybar_h = mean( daily effort )  over the cell's sampled days
est_h  = ybar_h * N_h                                 N_h = the cell's calendar days
effort_total = SUM_h est_h
```

Daily effort matches the BSS's unit exactly, read from the same `bss_effort_spec()`:

```
boat:   mean_count(d) * gear_per_group * tau_boat * f_crab(d)
shore:  mean_count(d) * tau_shore                             (gear-deployments; no f)
```

The PE's `f_crab(d)` is **not** the BSS walk. It is `crab_fraction_point_day()`
(`crab_fraction.R`), a point estimate per month stratum: under the dynamic construction each
stratum with at least `crab_fraction_min_obs` (20) contacts takes the posterior mean of a
Beta prior at the set value with concentration `crab_fraction_pe_prior_kappa` = 1 updated by
its contacts, `(n_crab + a) / (n + a + b)`; a thinner stratum is interpolated on the logit scale
between the informed strata of its walk chain (end values carried outward), and a chain with no
informed stratum takes the set value. The OSP stream does not enter it (it observes `f(1 - c)`,
and `c` is a model quantity). So the PE and the BSS agree on `f` where contacts are plentiful
and can differ in the thin months.

**Catch.** The within-stratum catch rate is a **RATIO OF SUMS**, `sum(catch)/sum(gear)` over
the cell's sampled days, not a weighted mean of per-day ratios. That is not a stylistic
choice: with weekly strata and about 50% day coverage many cells rest on one or two sampled
days, and a day with very little sampled effort produces an extreme daily ratio that then
multiplies the full cell effort. Before the fix that made the shore PE's implied CPUE 2.9x
its own ratio-of-sums. Ratio-of-sums is also the estimator the BSS `lambda_C` converges to as
`r_C` grows, and it is what the gear-resolved PE uses, so the two tracks cannot drift.

```
est_catch_h = est_h * cpue_h        cpue_h = sum(catch) / sum(gear) over the cell's sampled days
catch_total = SUM_h est_catch_h
```

A hard internal-consistency stop guards the whole thing: the implied CPUE
(`catch_total / effort_total`) must sit within a factor of 2 of the interview ratio-of-sums,
or the run stops rather than reporting.

**Thin cells, which is where the interesting behaviour is.** A cell with calendar days but no
sampled day is retained with `n = 0`, and a cell resting on exactly one sampled day has no
sample SD. On 2024-25 that is not rare: **21 of 93 shore all-gear cells are unsampled and 37
rest on one day, covering 44% of the component's calendar days**; for the boat, 23 unsampled
and 34 singletons, 43% of days. Three levers price them.

| lever | shipped | what it decides |
|---|---|---|
| `pe_empty_effort_stratum` | `"local_day_type"` | the MEAN an unsampled cell is filled with |
| `pe_empty_stratum` | `"local"` | the CPUE an unsampled cell is expanded at |
| `pe_variance` | `"impute_aware"` | what an unsampled or singleton cell contributes to the SE |

**The mean and the spread are borrowed from DIFFERENT donor levels, on purpose.** Donors are
computed over sampled days at three nested levels: month x day-type, day-type, and
sub-season. The **mean** comes from the finest level with at least ONE sampled day; the
**spread** from the finest level with at least TWO. Coupling them (requiring two for both)
moves the point estimate, which is how the fill was first got wrong.

**The variance, case by case.** `Var(est_h) = N_h^2 * Var(ybar_h)`:

| case | `Var(ybar_h)` | rationale |
|---|---|---|
| `n_h >= 2` | `s_h^2 / n_h` | the cell's own sampled days |
| `n_h == 1` | `s_donor^2` | a collapsed stratum: the donor spread with divisor 1. `sd()` of one observation is NA, and replacing it with 0 is what made a singleton cell contribute its full point estimate and no variance at all |
| `n_h == 0`, filled | `s_donor^2 * (1/n_mean + 1)` | the donor mean's own error plus one between-cell deviation, which is what imputing a cell actually costs. `n_mean` is the sample size of the level the MEAN came from (since 2026-09-28, B44; it was the spread level's, which priced a one-day mean as a many-day one) |
| `n_h == 0`, zeroed | `0`, and a **bias** is reported instead | the point estimate is 0 and the error is a bias, not a variance. An SE around a zero would imply the truth could be negative |

**The component SE is not the sum of the cells' (B44, 2026-09-28).** Imputed cells that borrow
ONE donor mean share its error, and the donor mean is built from the sampled days of the cells
beside it, so the component variance adds two covariance terms to the cells' own: for a donor
group `G` with `n_G` days and spread `s_G`, and `A_G` the calendar days of the imputed cells
borrowing it, `(A_G^2 - sum N_i^2) s_G^2 / n_G` between the imputed cells and
`2 A_G (s_G^2 / n_G) sum_j N_j m_jG / n_j` against the sampled cells whose `m_jG` days are in
`G` (`pe_donor_covariance()`). On 2024-25 the effort SE moves from 3.9% to 4.9% (shore
all-gear) and 9.4% to 11.5% (boat all-gear); on a Monte Carlo fixture the independent sum
averaged 38% of the true variance and the covariance-aware estimate 101%.

That last row is why the retired `"zero"` fill is retired: on 2024-25 it priced 45 of 289
shore all-gear days and 48 of 289 boat days at zero effort, with the empty cells sitting in
the high months, and reported no uncertainty for any of it. Under `"zero"` the shore PE sat
21.5% below the shore BSS; under the shipped `"local_day_type"` it sat **1.3% above** on that run (6.7% above on B89, where the Sunday split has since lowered the shore BSS), which
is what the fill was adopted to achieve.

**One thing the PE does NOT do, deliberately and open, and one it does since 2026-10-19
(B73).** It applies **no finite-population correction anywhere**, although a cell's `n_h`
sampled days are drawn without replacement from its `N_h` calendar days, so `Var(ybar_h)`
should carry `(1 - n/N)`. Adding one would REDUCE the SE and would have mixed an
opposite-signed change into the variance work, making neither attributable; it is tracked as
CHANGE_REGISTER D22 (part 1), and note the inconsistency with Section 16, where the charter
expansion DOES apply an FPC. **The PE has a catch SE since B73** (`pe_catch_variance()`,
`03_R_functions/pe_effort_strata.R`; until then it produced an effort SE only, D22 part 2):
per stratum the product variance of the expanded effort and the stratum CPUE, taken as
independent, `E^2 Var(R) + R^2 Var(E) + Var(E) Var(R)`, with `Var(R)` the day-level
ratio-of-sums variance of the CPUE (two or more interview days from the cell's own
residuals; one day borrowing the residual variance of the finest level with two or more days,
month else sub-season, as the effort's collapsed-stratum cells; a filled cell carrying the
donor ratio's own error plus, under `impute_aware`, one day's between-day spread), plus the
effort donor covariances weighted by the cells' CPUE and the CPUE donor covariances between
filled cells and the sampled cells whose interview days build the donor ratio. Not carried,
stated: the day's count and the day's interviews may covary. In the headline port total a
PE-reported component therefore enters as seeded lognormal draws around its point with
CV = SE / point (before B73, as a constant), the monthly-by-mode table scales by the catch
relative SE (before, the effort's), and `pe_vs_bss_comparison.csv` carries `PE_catch_se`.
On 2024-25 at the shipped settings the four components' SEs are 959, 3,102, 432 and 6,864
(10.5%, 9.4%, 36% and 18.6% of the PE catch), and every B70 BSS median sits inside its PE's
+/- 1.96 SE.

## 16. The commercial census and the charter expansion

This component is two different estimators under one heading, split on the design fact that
the census premise holds for the commercial vessels and not for the charter vessels.

**The commercial part is an exact census.** The frame is the daily vessel tally, on the days
it was taken. Under the shipped `census_expansion = "none"` the estimate is exactly

```
commercial_dung = SUM over tally days of ( commercial_tally(d) * mean crab per commercial vessel )
```

with unsampled calendar days contributing zero. That is not an omission: samplers are
scheduled on the days those vessels are confirmed to operate, so a window day with no tally
is a day with no operation. On 2024-25 that is **6,405 crab from 164 vessel-trips on 47 tally
days, with 23 unsampled days that had no operation**.

**The charter part is an expansion**, because charter trips are not fully sampled. The frame
is the charter trip roster, taking per day the larger of the roster's trips and the tally's
charter count, with any excess carried as an unattributed row. The expansion is stratified by
**vessel**, and the variance is simple-random-sampling with a finite-population correction:

```
est_v = N_v * mean_per_trip_v
var_v = N_v^2 * (1 - n_v / N_v) * s_v^2 / n_v
charter_dung = SUM_v est_v          charter_var = SUM_v var_v
```

A vessel with one interview takes the vessel mean with the pooled SD and divisor 1, which is
the same collapsed-stratum logic as the PE's singleton cell. A vessel never interviewed, and
the unattributed surplus row, take the pooled charter mean. Pooling to a single stratum is
what `charter_expansion = "pooled"` does, and it is the honest fallback: splitting `N` across
vessel rows while giving each the pooled `n` would apply the FPC stratum by stratum to a
sample that was never stratified, and understate the variance.

On 2024-25: **34 trips, 20 interviewed (59%), 1,286 crab observed, expanding to 2,133 crab
with an SE of 73**, including 514 crab on 8 days that had roster trips but no tally.

**What reaches the port interval.** `census_uncertainty` decides. Under the shipped
`"charter"` setting, the charter expansion variance is carried and the commercial census
enters as a constant: the port assembly draws the component from a normal centred on the
total with that SE, truncated below at the catch actually observed (the commercial census
plus the charter crab seen). The total variance is reported in `census_variance.csv` either
way.

**How the port total pairs the fits (A38, 2026-10-16).** The port total sums the component fits' draws row by row (B38 makes the pairing reproducible). Since A38 the two shore fits are paired comonotonically in `tau_bar` before the sum (`port_tau_coupling = "comonotone"`, `port_tau_coupling_populations = "shore"`; `bss_port_tau_coupling.R`): the component with the larger median keeps its draws in order and the other is re-indexed so that row j carries the draw at the reference's `tau_bar` quantile, every draw vector of that component moving with the same index, the monthly tables included. Both shore fits are prior-dominated on one derived turnover centre, so pairing them independently summed one uncertainty as two (D44); the comonotone pairing is the bound a fully shared centre implies, about +5% on the port SD on the authoritative run (measured at +4.8% on the 2026-10-16 container refit, D44), with the mean of the sum unchanged and the medians moving only by the components' asymmetry. The boat is paired as before. Every run writes `port_tau_coupling.csv` with the shore sum, the boat sum and the port total under both pairings, and `"none"` restores the former pairing bit for bit.

**The residual this component reports but does not carry.** "A census without error" is a
statement about the COUNT, not about the catch. The commercial per-vessel catch MEAN is
itself a sample: 141 of 164 vessel-trips in 2024-25 (86%, SE 123, which is 1.9%) and 44 of 67
in 2025-26 (66%, SE 146, 5.5%). `census_uncertainty = "sampling"` carries it.

**When the frame is missing** the component is zero, not NA, and it says so: a `warning()`
naming the interview count and the window, a per-day table flagging every day as
`no frame (no vessel tally or roster this season)`, and a zero-row variance table with the
full schema so downstream binds do not break. This is the 2023-24 situation, where 33
Westport commercial-vessel interviews exist with no vessel count to expand to. A `warning()`
four hours into a knit is easy to miss; read the census section of the report before quoting
a total from a span that includes such a season.

## 17. The convergence gate and model adequacy

**The gate is the single authority on method selection**, and it asks one question: did the
sampler work? Four criteria, all of which must pass:

| criterion | threshold |
|---|---|
| `pass_rhat` | `max(R-hat)` over the catch and effort totals `< 1.01` |
| `pass_neff` | `min(n_eff)` over the same `> 400` |
| `pass_div_fraction` | divergent transitions `< 5%` of post-warmup draws |
| `pass_impact` | the divergence-impact test `< 0.10` posterior SD |

**The divergence-impact test is the one worth understanding.** Divergences are not
automatically fatal; what matters is whether they move the answer. The test is

```
impact = | median(all draws) - median(non-divergent draws) | / sd(all draws)
```

computed on the catch total and the effort total, in posterior-SD units, after Betancourt
(2017). A fit with a few hundred divergences that do not shift the posterior location passes;
a fit with fewer that do, fails. When there are no divergences the test returns zero rather
than NA, so a clean fit passes rather than being unjudgeable.

Reported beside the gate but **not gating**: the legacy level-distortion statistic (kept for
continuity; it scales with posterior width) and treedepth saturation, which raises a soft
warning above 5% and explicitly does not affect the verdict.

On the reference run every fit passed, one of them without much room: the worst divergence
fraction was **4.07% (shore all-gear) against the 5% backstop** (1.78% on the 2026-09-27 run,
before the Float 17-21 fill; Section 20, limitation 15, and D33), treedepth saturation 0%, the
gate's R-hats within 1.0007, `n_eff` on the summed catch and effort from 4,604 to 12,502
against the 400 floor, and divergence impact at most **0.010** posterior SD against the 0.10
threshold. Every chain now starts within `init_r = 0.5` (Section 13), and the funnel itself was
removed the same day by collapsing the single-section level hierarchies (A31, limitation 15); the
reference run predates both. (Until 2026-09-28
this paragraph quoted 2.17%, 21,200 and 0.003: those were the extremes of the whole 2026-09-11
ladder, from rungs R1, R2 and R2f, not of the reference run.)

**`bss_use_pe_for(b)` is the only correct way to ask whether a component should report PE**
in a totals section. It combines the pre-fit data-sufficiency flag with the post-fit gate
verdict, and its shape is fail-safe: a missing verdict reads as PE. Diagnostic sections
deliberately check the data-sufficiency flag alone, so a fitted-but-gate-failed component
keeps its per-fit diagnostics; do not "fix" those to use the combined helper.

**Model adequacy is a different question and is never allowed to gate.** The gate asks
whether the sampler worked; adequacy asks whether the model is carrying the data. A fit can
pass the gate and still be flagged. The statistics, from PSIS-LOO and randomized-PIT
posterior predictive checks:

| statistic | flag threshold | what it means |
|---|---|---|
| `p_loo_frac` | `> 0.25` | effective parameters as a fraction of observations: the fit is spending structure the data cannot support |
| `n_pareto_bad` | `> 0` | PSIS-LOO is unreliable for some observations |
| `pit_worst_bias` | `> 0.05` | the predictive distribution is systematically off-centre |
| `cov50_worst_dev` | `> 0.15` | the 50% intervals are the wrong width |
| `disp_neff_min` | `< 400` | a dispersion parameter is poorly sampled |

Turning any of these into a hard gate is a modelling decision that would need its own
justification and its own run; it is not a default anyone should inherit. One statistic,
`disp_scale_min`, is reported and deliberately NOT flagged, because flagging it would need a
defensible reference for "too small" and the half-Cauchy priors on those scales have no
finite SD, so the contraction diagnostic is undefined.

## 18. AR temporal resolution

**Resolution is an inference lever, not a tuning knob.** It is selected per fit from effort
data density, then capped per population.

```
daily    if coverage >= 0.25 and effort days >= 20
weekly   else if effort days per week >= 1.5 and weeks >= 3
monthly  otherwise
```

then coarsened by `ar_max_resolution` if the cap is finer. The cap **only ever coarsens**; a
cap finer than the data-driven pick is ignored. Shipped caps:

| | shore pot closure | shore all gear | private boat |
|---|---|---|---|
| pooled | biweekly | **weekly** | monthly |
| gear-resolved (the dormant `ar_max_resolution` map) | biweekly | monthly | monthly |
| gear-resolved, as fitted (`gear_period_bss`, A32) | biweekly | **weekly** | all gear monthly, pot closure biweekly |

The gear-resolved row is the `ar_max_resolution$gear_resolved` map, and **it is dormant**: the
gear driver runs `ar_adaptive = FALSE` and takes each fit's period from `gear_period_bss`
(shipped since A32, 2026-10-02, in its per-population form through `bss_gear_period()`: shore
all-gear weekly, shore pot closure biweekly, boat all-gear monthly, boat pot closure biweekly;
the flat per-sub-season form, all-gear monthly and pot closure biweekly, is the pre-A32
configuration). So the gear shore fits match the pooled caps, and only the boat pot-closure fit
differs: biweekly on the gear track, monthly on the pooled.

`"biweekly"` is unreachable from the data-driven branch; it arrives only from a cap or from
`ar_force`.

**Why the shore all-gear cap is weekly, and why that decision needed a ladder.** The
data-driven selector picks daily for that component, and **all four rungs passed the
convergence gate**, so the gate could not choose between them. Adequacy could:

| rung | periods | catch | `p_loo`/`n_obs` | bad Pareto k | gear coverage_50 |
|---|---:|---:|---:|---:|---|
| daily | 289 | 20,898 | 0.352 | 41 | 0.701 (+7.1 SD) |
| weekly | 44 | 21,547 | 0.096 | 1 | 0.559 (+2.1 SD) |
| biweekly | 21 | 21,383 | - | - | - |
| monthly | 10 | 20,771 | - | - | - |

The four rungs span only 3.7% in catch, so this is a smaller lever on the number than it
looks. But daily was spending about one effective parameter per three observations and was
flagged miscalibrated, and weekly was not. **`elpd` favoured daily by 85.8 nats on the effort
stream and must not be believed**: that is 1.08 nats per additional effective parameter, and
41 of the daily fit's 311 gear observations had Pareto k above 0.7, so PSIS-LOO had failed
for 13% of the stream being cited. Only daily is an outlier; weekly, biweekly and monthly sit
within 0.5 sampling SD of each other, so the evidence does not choose among them and the
agreed rule does: **report the finest rung that PASSES the gate.**

**The escalation ladder** implements that rule per run rather than freezing it in config.
With `ar_escalate` on, a component starts at the finest rung and coarsens only on a gate
failure, stopping at the first pass. It costs one extra multi-hour fit per failed rung, which
is why it ships off; it is the tool for a new season, and every attempt is logged with its
gate verdict, its own estimate and interval, and its per-rung adequacy. Degenerate rungs are
pruned (a resolution that yields the same period count as a coarser one, or fewer than three
periods: a one- or two-period AR is not an AR).

---

## 19. Design decisions and their rationale

The decisions that would look arbitrary without the reason, each with the evidence that
settled it.

**Gear-deployments, not crabber-hours.** Catch is sub-linear in soak time for pot and trap
gear (measured saturation 0.13 to 0.27), so a time-denominated effort unit fails the
pipeline's own linearity test while gear-deployments passes it (`beta_h` covers 1). This is
re-measured every run. A "gear-deployment" is a piece of gear a crabber had in the water on
that trip; it is **not** a pot lift, repeat checks of one gear slot are not extra
deployments, and slot re-use across the day is carried separately by `tau`.

**One CPUE process, with gear-type catch apportioned afterwards.** The pooled model fits a
single latent catch rate and splits the total to gear types using trip-level bootstrap
interview shares per population and sub-season (`gear_share_bootstrap.R`, A17). The alternative, a genuine per-gear CPUE process, is what the gear-resolved
model is for, and it is the cross-check rather than the headline because the per-gear
likelihood is thinner; on the authoritative run (B101) they agree to 0.14% at the port (84,906 against 85,026; 0.29% on B99, 84,624 against 84,870; 0.35% on B89, 85,179 against 85,477); when the gear track was first matched (2026-10-02, A32) to 0.53% (99,294 against
99,822) since the gear track's shore periods and zero-inflated catch were matched to the pooled
track's (2026-10-02, A32); before that 1.44% (98,382), 1.29% under the 2026-09-28 run and 1.17% at
R4's configuration.

**The AR(1) is on a period index, not on days.** That is what makes resolution a lever at
all, and it means the same Stan program serves every resolution.

**A beta-binomial per contact day, not a binomial on the stratum sum.** Stated in Section
14.3 and repeated here because it is the single most consequential choice in the `f` block: a
binomial on the sum would have returned a posterior SD near 0.005 and called it precision.

**`f` in generated quantities only.** It would have been easier to put the crabbing fraction
inside `lambda_E`. Keeping it out means the boat total is exactly linear in the shares applied, the CPUE
posterior is invariant to them, and the +11,963 it moved in the ladder's model (before the volume term
of A34) is attributable to it alone, which a control rung then measured.

**The turnover level is shared and its day-to-day spread is fixed.** Two hundred
eighty-nine independent per-day draws reproduced their own prior centre to four decimal
places. Fixing the spread as data is what stops it trading off against the level on a series
where most days are unobserved.

**Zero-inflation on shore only, in the same run as an unmodified boat.** The boat fits are a
deliberate negative control, and they are bit-identical to a run with the feature off, which
is what makes them one.

**Adequacy beside the gate, never gating.** Two different questions deserve two different
answers, visibly. Collapsing them would let a well-sampled but overparameterised fit be
reported as clean, or a slightly ragged but adequate fit be discarded.

**Outputs are committed to git.** Past estimates are preserved as produced, so a claim about
what a run said can be checked rather than recalled.

**Validate by run, never by reasoning alone.** A change that looks inference-neutral on paper
can perturb the sampler geometry. Every adopted change in Section 6 was isolated in a ladder
rung against pre-set criteria, and an item is not "done" until a run confirms it. Changes that
NARROW reported uncertainty need explicit sign-off, because they move the headline interval.

## 20. Limitations

Ordered by how much they could move or break the number, which is not the order in which they
are easiest to measure.

**1. Moored private boats are outside the effort frame entirely, and this is unbounded.**
Private boats interviewed at the marina (34 in 2024-25, all crab-only) and at the docks (88
in 2024-25; 221 dock boat interviews in 2025-26) are moored at the floats. **Their catch
rates enter the CPUE; their effort is in neither the trailer count nor the OSP ramp total.**
The private boat component is half the port total, and this omission is one-directional:
correcting it can only add. It is not sized, and it cannot be sized from the desk. What would
size it is a Westport moorage count, slips occupied or a marina boat count, on enough days to
build a ratio to the ramp total. The 2022-24 effort protocol had a "Boats Entering Marina
Count" column, recorded at Ilwaco (2,209 in 2023-24) and never at Westport, so the field form
already supports it. **If a reviewer finds one thing in this method, it will be this.**

**2. The boat CPUE denominator is thin, and the boat is half the port.** Roughly 200 usable
private-boat interviews across the 2024-25 season, on about a quarter of the days. The OSP
stream fixed the boat's EFFORT problem and does nothing for its CPUE problem; no amount of
boat counting fixes a thin catch-rate sample, and no modelling choice manufactures
uncollected information. More boat interviews is the acknowledged limitation of this method.

**3. The derived shore turnover is a multi-season quantity presented as a per-window one.**
The shipped 2.477 pools all 40 I/E days in the workbook, spanning 2023-08 to 2026-08, of
which **6** fall inside the 2024-25 season. The window's own 6 days give **2.225**, 10.2%
lower, which is worth about **3,500 crab (3.6%)** on the port total. Two things should be said
about it together. The DIRECTION of the change from 1.7 is well supported: 1.7 was the wrong
quantity, and both candidates sit far above it. But the MAGNITUDE is not resolvable from the
I/E data that exists: with a between-day log-SD of 0.344, the gap between a 6-day subset and
the pooled 40 is about **0.83 standard errors**, and the window value sits **1.07 prior SDs**
from the shipped centre, so the shipped prior already covers it, which is why the fitted
posterior landed between the two on every render (2.378 on B101; 2.374 on B99; 2.380 on B89 and B70; 2.381 on B65; 2.373 on B61; 2.394 on R4; since 2026-11-18 that landing is known to be the I/E stream reading one float against two, limitation 17, not the window's days preferring a lower turnover). `tau_shore_derive_window_only = TRUE` prices the
alternative, and the field fix that would actually settle it is a paired gear count on every
I/E day. Tracked as CHANGE_REGISTER D24. Re-measured 2026-10-18 (campaign 1z.14): the window-only centre 2.225 prices at -9.5% on the shore all-gear fit (27,866 against 30,804) and -10.4% on the pot-closure fit (8,303 against 9,264), -3,882 crab on the port (82,232 against 86,114); the fitted turnover follows the centre (2.379 to 2.154) and `sigma_IE` eases 0.540 to 0.510, so the model cannot choose between the two centres; Matt kept 2.477 (2026-10-18), with the window-only price quoted as the D24 sensitivity. Two related items, registered 2026-10-16: the two shore fits each draw their turnover around this one centre with no shared term, so until A38 the port total summed two draws of one uncertainty as if they were independent; since A38 (the same day) their draws are paired comonotonically in `tau_bar`, the bound a shared centre implies, about +5% on the port SD (D44, closed); and the three counts Float 20 takes on most two-sampler days enter the effort likelihood as three independent observations of the day's level when an intraclass correlation of 0.83 says they are nearly one, which narrows the interval and does not move the point (D45; priced 2026-10-18 with the B68 lever, 1z.14: the shore all-gear half-width +7.5% and the point +1.1%, the boat +4.0% and +0.2%, the port SD +2.5%; adopted the same day as A39 on both tracks; its render, B69, failed clause (4) on the shore pot-closure fit, and A40, 2026-10-19, answers it with an identification floor, rendered the same day, B70, with every clause of its rule met).

**4. The PE's unsampled-cell CPUE fill moves the validation rather than the estimate; it was
not settled until 2026-10-20 (D19 closed by Matt, keeping `local`).** The boat PE sits 21.9% below the boat BSS under the shipped
`pe_empty_stratum = "local"` and about 9.5% below under `"pooled"` (18.8% and 6.1% on R4: the
boat term raised the BSS and left the PE alone), and the PE's own internal target points the
same way: the boat interview ratio-of-sums is 3.276 crab per deployment while the PE's implied
CPUE is 2.650 under `local` (0.81x) against 3.067 under `pooled` (0.94x), with the BSS at 2.956
(0.90x; 2.928 on R4). Against that, the theoretical case for `local` is sound: a
month-local effort fill multiplied by a season-pooled rate counts the seasonal gradient
twice, and a correct month-local fill SHOULD pull the effort-weighted implied CPUE below an
interview ratio-of-sums that is not weighted by the calendar. So the open question is whether
0.81x is too far. Because no component fell back to PE in the reference run, this affects the
cross-check that the estimate is judged by, not the estimate. Tracked as D19. The figures above
are the pre-A33 reading: re-measured against B70 on 2026-10-19 (campaign 1z.17), after A33 and A34
moved the boat BSS, the boat all-gear PE sits +4.2% ABOVE the BSS under `local`, within one PE SE,
against +20.6% at `pooled` and -35.8% at `zero`. Matt closed D19 on 2026-10-20 keeping `local`.

**5. The catch stream is under-covered at every AR resolution.** Randomized-PIT 50% coverage
runs 3.5 to 4.6 sampling SD low on the catch stream regardless of resolution, so it is a
likelihood problem, not a resolution problem. The zero-inflated mixture halved both count
bins and did not close the shore all-gear one bin, which is still 3.3 SD out: the data has
more zeros AND fewer ones than a zero-inflated NB can produce, i.e. it is more bimodal than
that mixture can be. A hurdle model, or a two-component NB with its own mean in the low
regime, is the shape that would fit it. **The remaining gain is bounded at roughly 6% of the
catch**, which is stated so the effort can be judged before it is spent. Tracked as D4.
**Decided 2026-09-28 (Matt): the catch likelihood stays as it is.** The interviews carrying
the misfit (0 or 1 crab) hold 5.8% of the shore all-gear catch and 0.4% of the boat's on the
reference run, and the misfit is a limitation of the method, stated here, not a pending change.

**6. `Predictive_Catch` is a prediction interval only as good as the observation model.**
Until B46 (2026-09-28) it was a Poisson draw on the expected rate and under-dispersed; it now
carries the fitted ZINB (the box in Section 14.8). It inherits that model's misfit at the
interview level: on the reference run the shore all-gear fit predicts 643 zero-catch interviews
where 681 were observed and 287 one-crab interviews where 236 were (D4).

**7. The annual PE-BSS agreement is not monthly agreement, for the boat.** On the reference run
the PE's monthly figures were split from the component total by effort share at ONE season-wide
CPUE, over sampled days only; that split, not the PE, produced the shore "over-allocates January
to March by about 2.2x, under-allocates June and July" this item used to report. Since B44
(2026-09-28) the split spreads each stratum's own estimate over its own calendar days
(`pe_monthly_split()`). In the reference run's `monthly_pe_vs_bss.csv`, the first render to
carry the new split: the shore all-gear PE reads 0.90x to 1.23x of the BSS in every month (the
old split gave 0.35x to 2.26x); the boat all-gear reads 0.34x to 1.61x (was 0.23x to 2.34x),
the boat's thin interview sample
showing through its stratum CPUEs. So the shore agrees month by month; the boat does not, and
its annual agreement must not be cited as monthly agreement. `monthly_pe_vs_bss.csv` has
carried the new split since the 2026-09-28 render.

**8. The design-based layer is inconsistent on finite-population corrections, and the PE's
catch variance (B73, 2026-10-19) takes the day's count and the day's interviews as
independent.** Section 15 states both. Neither affects the headline, because the headline is
the BSS posterior; both affect what the PE column can be asked to support, and the second
understates the PE catch SE where a day's conditions move the count and the catch rate together.

**9. The contact stream sees boats during sampler shifts only.** The shifts cover about 75%
of a day's boat returns, and the trip-type mix does not drift with the hour inside them on
2024-25, which is measured rather than assumed. The roughly 15% of returns after the last
check-out are unclassified. **Only OSP's all-day crabbing-only count can say whether their
mix differs.** It arrived on 2026-10-02 and, compared out of sample at the schedule n, it sat
inside the model's `f(1 - c)` interval in every OSP month of 2025, below the median in April,
June and July. That is consistent with no shift-time bias but not a test with much power, and
since A33 fits the column the comparison is no longer independent. Tracked as D11.

**10. The gear-resolved cross-check now differs only in how CPUE is modelled, and its weekly
shore fit is fragile without the zero inflation.** Until 2026-10-02 it differed in two more ways:
its shore all-gear period was monthly rather than weekly and its zero-inflation block, ported
2026-09-13, shipped off. Both were adopted together (CHANGE_REGISTER A32, campaign Section 1z.10):
`gear_period_bss` in its per-population form puts the gear shore fits at the pooled periods, and
`catch_zi_tracks = c("pooled", "gear_resolved")`. The cross-check moved from -1.44% to **-0.53%**.
They were adopted together because the weekly gear shore fit WITHOUT the zero inflation trapped a
chain at the shipped `bss_seed` (renders are reproducible, so it would have fallen back to its PE
in every cross-check); with it, the configuration passed at both seeds tried. Two seeds is thin:
a new season whose gear shore all-gear fit traps a chain at weekly reopens D3.

**10a. The boat all-gear AR period is a resolution choice the data cannot make (D29, closed by
rule).** Fitted at every period on both tracks (campaign Section 1z.10), the boat all-gear
component reads 47,105 at monthly (shipped), 50,800 at biweekly and 53,651 at weekly (full-posterior medians; the batch's tables, on the 2,000 saved draws, read 47,192, 50,888 and 53,546), all three
adequate and gate-passing; daily is inadequate. On held-out weeks neither finer rung interpolates
better or worse than monthly, and the gear track rises the same way. Monthly is kept (Matt,
2026-10-02, the batch's rule D29-4 b); the span is this component's resolution uncertainty and
lies OUTSIDE the posterior interval: the port total reads 99,822 at monthly and 106,380 at weekly
(+6.6%). Quote it beside the total. **Re-measured 2026-10-18 under the current model (campaign
1z.14, the pooled track):** 35,403 at monthly, 37,947 at biweekly (+7.2%) and 38,767 at weekly
(+9.5%), all three gate-passing with no divergences, the effort total within 1% across the rungs; the
port 86,113 to 89,387 (+3.8%). The decision stands; quote this span beside the total.

**11. Pre-2024-25 gear labels are one option short.** There was no ring-net option on the
2022-23 or 2023-24 forms, which offered "Collapsible trap or ring" and, separately, "FISHING
ROD WITH foldable trap" and "Star trap", so a hand-held foldable trap had no home but the "or
ring" option. The builder implements the 2023-24 workbook's own `gear_key` mapping to "Ring
net", which is one-to-many in truth. Affects the gear-resolved 2022-24 fits only, and those seasons are out of scope (limitation 14), so
the item is moot; it was tracked as D20.

**12. The boat advisory term describes all private boats.** The effort covariate adopted
2026-09-27 (Sections 14.2 and 21a) lowers boat effort on an advisory day by a factor fitted to
the trailer and OSP counts, which count every private vessel. If crabbing boats stay in port
on an advisory day at a different rate from finfish boats (a bay crabber does not cross the
bar; a salmon boat must), the crabbing fraction differs on those days. **Measured 2026-11-19
(B81) for March to September, and found carried by the model.** On the 115 OSP days of 2024-25
after the pot opening, crab-only boats are 29.1% of the sampled boats on the 25 advisory days
against 11.8% on the others (odds ratio 2.82 [1.55, 5.15]): crabbing boats are deterred less.
Beyond what the day's boat volume predicts there is no detectable difference (1.21 [0.70,
2.08]), so the day-level volume term of the crabbing share (A34, `beta_fvol` -0.76) already
carries it: an advisory day in a month with a crabbing share of 0.30 has 0.32 times the boats
and about 0.54 times the crabbing boats. What remains open is December to February, where OSP
has no day and a share near 0.9 leaves the volume term no room, so there the coefficient
fitted to all boats is applied to crabbers nearly unchanged (item 13). Tracked as D30.

**13. The advisory term is one coefficient for the season, and the winter effect is smaller.**
Established on two seasons (B80, 2026-11-19): the split arm's winter coefficient is -0.64
[-1.31, +0.02] on 2024-25 and -0.80 [-1.37, -0.20] on 2025-26 against -1.23 and -1.56 for the
rest of each season, and together the two put winter minus rest at +0.67 (SE 0.27, 2.5 SE): a
rate ratio of about 0.48 on a winter advisory day against 0.26 in the rest of the season. (The
four-season desk screen of 2026-09-27 read 0.43 against 0.22.) The method carries the
season-wide 0.32 into the winter, where it over-corrects. **What that costs is small and
known.** A model with a separate winter coefficient predicts held-out weeks no better (+0.3
and +0.6 nats at 0.2 SE on the two seasons), and on B70, the authoritative run when it was measured (2026-11-19), it read the port
total 86,555 against 86,497 (+0.1%) and the December to February boat catch 4,668 against
4,787 (-2.5%; not re-measured under A42, where B89 reads 4,349 there with the one coefficient); the arm with no term at all reads 4,306 there, which bounds the whole
question. No held-out test, on either season, registers anything in the winter weeks, whose
days hold a handful of trailers. A reason for the difference is credible and not proven: in
the winter about nine boats in ten are crabbing and crabbing boats are deterred less than the
rest of the fleet (item 12; B81, B82). Whether to keep one coefficient, adopt the split or
build a fleet-composition form is a decision for Matt
(`development_notes/A30-advisory-term-brief-2026-11-19.docx`). Tracked as D32.

**14. Seasons before 2024-25 are out of scope (Matt, 2026-09-28).** 2022-23 and 2023-24 were
exploratory: insufficient sampling coverage and not the current protocol (2023-24 has one peak
count per day). They are not to be run with this modelling approach, so the 2023-25 span once
staged for it is out of scope (CHANGE_REGISTER D8, closed). Multi-season spans remain supported
mechanically (A14) from 2024-25 onward; D32's multi-season test is such a span, once the
2025-26 data (including its OSP record, D18) are complete. The four-season desk screen behind
D32 reads the pre-2024-25 trailer counts only as a descriptive screen, not as a model fit.

**15. The single-section levels were unidentified, and the funnels they made are removed
(D33, T2.5, closed 2026-09-29 by A31, confirmed by the authoritative render, B61).** Until A31 each
level was two-tier (`mu_E = mu_mu_E + eps_mu_E * sigma_mu_E`, and the same for `mu_C`), and with
one section the spreads `sigma_mu_E`, `sigma_mu_C` had nothing to learn from: their posteriors
followed the half-Cauchy(0, 1) prior's tail. On the 2026-09-28 reference run the shore all-gear fit passed the gate at 4.07% divergences (0.49% on B61, the first render at the A31 code)
against the 5% backstop, and a render of the same code elsewhere left a chain stuck in the
funnel and failed the gate. The collapse removes the funnels rather than steering around them
(Section 14.2): on container refits from the saved Stan data the shore all-gear fit is under
0.2% divergent at both seeds and both radii, including the two that had failed, the estimate
moves by at most 0.1 posterior SD on any fit, and the fits run several times faster
(CHANGE_REGISTER A31 has the table). Collapsing the effort level alone was not enough: it left
the CPUE funnel, and 4.7% divergences at the shipped radius. Neither was the initial-value radius
alone: a full render at `init_r = 0.5` on the pre-A31 model (B57) failed the shore pot-closure fit's
gate with a chain stuck in both level funnels, while the gear-resolved track, collapsed at both
levels, ran clean on the same machine. What remains: the collapse was
validated on refits of one season's data and on two to four seeds per fit, and on one full
render (B61); the short shore pot-closure fit's CPUE level mixed slowly at one of four seeds without
moving its total (the gate reads the totals, so this shows in `mu_mu_C`'s R-hat, not in a gate
failure); the 2026-06 attempt to collapse the level made a DAILY-AR shore fit hang, and every
shore fit has been on a coarse AR since 2026-09-07, so a future window fitted at daily AR
should be watched for the same symptom (long trajectories, treedepth saturation).

**16. A fit below the shared-turnover floor has no data on its turnover, and says so (D49, found 2026-10-19 by the 2025-26 readiness render, B75; closed 2026-10-20 by A41).** Until A41 such a fit ran per-day prior draws whose season sum sat at the lognormal mean, 13% above the calibration centre at the shipped log-SD 0.50, with the turnover's uncertainty averaged over the days (the shared-turnover paragraphs state the arithmetic). Since A41 it keeps one `tau_bar` at its prior that no day observes, so the boat effort of a season without OSP days is centred on the calibration and carries the prior's whole uncertainty, a factor of 2.7 either way at 95%. That width is the limitation, and it is the honest one: nothing but OSP's days can narrow it, and the report's section 12.2 row says so on the fit. No 2024-25 fit is below the floor.

**17. The shore I/E likelihood compares one float with two, and reads the turnover low wherever it binds (D51, found 2026-11-18 by the D50 desk comparison, B78; LEFT AS IT IS AND STATED by Matt's decision of 2026-12-09, option (a), B100).** Matt confirmed that the tally sampler counts Float 20 only, and chose to keep the likelihood and state the exposure; the options that would remove it (dropping the stream, a Float 20 share in the prediction, observing the day's own turnover) were not taken and not rendered. Since B100 every fit that keeps the stream writes this limitation to its run warnings, which both reports print, so a report on a season with many I/E days carries it beside its shore figures. The I/E observation is the WDF20 arrival count, Float 20's alone, and the workbook holds no tally for Floats 17-21. The level it is compared with is calibrated by the gear count on both floats, whose gear is 1.20 times Float 20's (1.200 on 324 observed pairs in 2025-26, 1.213 on 175 in 2024-25). On the 2025-26 shore all-gear fit's 16 I/E days that mismatch is 0.197 on the log scale (SE 0.030) of the 0.245 gap between the fit's reading of the turnover and the derivation's, and everything else is 0.048 (SE 0.109). The derivation is the reading to trust: it is a ratio within the one float, weighted to the regular count hours, and its premise (a Float 20 gear count over `R_G` is the tally's presence) holds there, 0.983 on 2025-26 and 1.009 on 2024-25 as ratios of sums. A shore fit is exposed in proportion to its in-window I/E days: `tau_bar` 2.296 against the centre 2.516 on 2025-26 (16 days), 2.380 against 2.477 on the authoritative run (4 days). By desk approximation (prior and likelihood combined by precision, which reproduces both fitted values; not a fit) the authoritative run's shore all-gear fit would be 1.3% higher with the Float 20 share in the prediction and 4.1% higher with the stream dropped, +0.5% to +1.5% on the port. The pot-closure fits (no I/E stream after the day floor) and the PE (it multiplies by the centre) are not exposed; the gear track is, alike. Two related facts from the same comparison (D52): on an I/E day the gear counts follow the tally's schedule, 27% of them before 10:00 or at 15:00 and after against 6% on other days, which the count likelihood reads as regular counts, so a coverage factor alone would not make the stream like for like; and a tally that ends at 18:00 misses about 8% of a summer day's arrivals, which the derivation shares. Limitation 3's field fix, a paired gear count on every I/E day, exists already in both seasons; what it lacks is the regular count hours. The rule, the table and the options are CHANGE_REGISTER B78 and D51 and campaign Section 1z.20.

**18. The crabbing share is applied at the model's day volume, not weighted over the real day-to-day volume (D56, found 2026-11-25, B87 and B88; waiting, by Matt's decision, for OSP's 2025-26 record to tighten B88's check).** A34 fits the share against OSP's observed daily totals, so the fitted function is the share at a day's real volume, and the totals evaluate it at the model's day volume, `lambda_E[d] L[d] / R_G_boat` (times the day's own factor on a sampled trailer day without an OSP count, since A42, which removes the problem on those days and leaves it on OSP days and unsampled days), whose day-to-day spread within a month is the fixed `shared_tau_sigma` (0.15) where real boat days vary by about 0.8 on the log scale (the per-day effect's 0.85, which B86 showed is boat effort). A day's crab effort is concave in its log volume (the share falls as the boats rise), so the level overstates a day's expected crab effort: the boat-weighting A34 brought covers the model's own variation across months, weekends, holidays and advisory days and not the residual. Priced exactly from B70's fit, the authoritative one then, with the level on every boat day: -10.2% on the boat all-gear catch at the fitted spread (about -3,600 crab, -4.2% of the port), -3.5% at 0.5; about -4% in December to February and -11% from April on; -11.6% with A42's switch also on, measured from B70's level, of which A42 has since taken its -3.1%. OSP's own data on the 115 days it classified: the share the totals apply is 1.18 times its boat-weighted crab-only share, [0.92, 1.55], consistent with the pricing and not confirming it. The options are CHANGE_REGISTER D56.

## 21. Weather and tide covariates: evaluated and excluded

Tide phase and range, daytime high-tide timing, wind and wave height were screened as
candidate covariates on both effort and catch rate, after accounting for weekend and holiday
effects, and compared against the baseline with PSIS-LOO under a **pre-committed** margin.

**They are excluded.** No candidate cleared the margin, and the result is worth stating in
its own terms: the apparent covariate signal was **false precision**, an artefact of
comparing a covariate model's `elpd_loo` against the SE of one model total rather than
against the paired SE of the difference. The module that produced this conclusion lived in
`06_diagnostics/` and was **removed 2026-09-13** (CHANGE_REGISTER A29); its analysis is
`WEATHER_COVARIATE_ANALYSIS.md`. Before removal it was stale: its Stan fork was missing roughly
40 data variables the production model declares, so do not cite any harvest number from it. Its conclusion, exclusion, stands.

The related **other-fishery opener** covariates are a separate mechanism and are also off:
they are built, tested and inert, and the razor-dig predecessor bought no predictive gain
(elpd within 1 SE) while moving the port +0.6%. One thing to know before ever switching a
BOAT opener covariate on: boat effort is a count of ALL private vessels, so an opener term
makes the latent effort track a surge of boats that are going fishing for something else, and
a crabbing fraction that is not opener-aware then converts that surge to crab effort at the
same rate as a closed-opener day. Pair the two or the bias gets worse, not better. CPUE is
deliberately offered no opener covariate at all: all eight opener-versus-catch-rate tests on
2024-25 came back null (p 0.29 to 0.90).

### 21a. The marine hazard covariate: built 2026-09-25, adopted 2026-09-27 for the boat all-gear fit

The weather module asked whether CONTINUOUS conditions (wind speed, wave height, tide) predict
effort or catch rate, and the answer was no under a fair test. A different question is
whether the BINARY decisions other agencies make about those conditions predict effort: the
NWS Small Craft Advisory (or a higher warning) for the Grays Harbor Bar and the coastal waters
off Westport, and the Coast Guard's bar restriction. Both are known on every day of the window:
the advisories from the archived VTEC events (`04_input_files/nws_marine_hazards.xlsx`, built
by `04_input_files/build_nws_marine_hazards.R`, which needs the network and is run by hand
before a season), the restriction from the samplers' tick on sampled days and, on unsampled
days, as the expected value of a logistic regression on the archived advisories. Either enters
the effort process as an extra `X_open` column (Section 14.2), so no Stan model changed.

**What was adopted, and why only that.** The method of record carries `nws_sca_any` on the
private-boat all-gear effort process and nothing else (`run_config.R` section 2.10). The
evidence, from a five-rung ladder with its rule stated before the run (`VALIDATION_CAMPAIGN.md`
Section 1x), a leave-one-week-out block cross-validation of the effort streams (Section 1y) and
a season-split rung (Section 1z):

- **The boat term is real and it interpolates.** In the all-gear fit the coefficient is
  -1.16 [-1.45, -0.87] (rate ratio 0.31, eight standard errors); adequacy and the catch fit are
  unmoved. Holding out one calendar week of boat effort counts at a time (trailer and OSP
  together) and scoring the week under the posterior without it, the term gains +18.9 nats on
  the OSP counts (3.9 paired SE, 21 of 25 reliable weeks positive) and +26.5 on both boat
  effort streams together (2.9 SE); the trailer stream alone reads +7.9 at 1.2 SE, the weaker
  instrument. Under the term the boat all-gear estimate is 47,319 against 45,604 (+3.8%) and
  the port +1.85% as rendered (96,118 against R4's 94,376; the ladder's M2, which also carried
  the terms not adopted, read +1.6%), upward because the sampled boat days were advisory days more often
  than the unsampled ones (41% against 35%), so the level the non-advisory days inherit rises.
- **No shore term.** Not identified (+0.04 [-0.14, +0.21]), no held-out gain, and it doubles
  the divergences of both shore fits: an unidentified term is not free.
- **Not the bar-restriction tick.** Beyond the archive it is identified by a hair (0.70 [0.49,
  1.00]) on sampled days and adds nothing on held-out weeks (-2.0 trailer, -0.4 OSP nats); on
  unsampled days it is imputed FROM the archive, so it cannot add information there.
- **Not the pot-closure fit.** Under the term the boat pot-closure estimate read 1,233 against
  1,372 with a coefficient identified at 3.5 SE; the decision (2026-09-27) confines the term to
  the all-gear window, where the harvest is, and the pot-closure boat fit stays covariate-free.

**Two limitations travel with the term** (Section 20; both were re-measured on 2026-11-19, and
items 12 and 13 there carry the current reading, which this paragraph, written at adoption,
does not). A boat term describes ALL private
vessels: the monthly crabbing fraction cannot see whether crabbing boats stay in port on an
advisory day at a different rate from finfish boats (D30). And the term is one coefficient for
the season, while the four-season trailer record says the winter effect is about half the
summer's (rate ratio 0.43 against 0.22, `06_diagnostics/desk_sca_season_split_2026-09-27.R`);
the season-split rung M6 could not identify a winter coefficient from one season
(-0.59 [-1.24, +0.06]) and left the season total where the constant term put it (47,290
against 47,319) while halving the winter months' correction (January +15% against +29%), so
the constant term probably over-corrects the winter months and the season total is
insensitive to that shape (D32). Design, evidence and caveats:
`development_notes/marine-hazard-covariates-2026-09-25.md`.

**On a second season (2026-11-19, B80 to B83; `VALIDATION_CAMPAIGN.md` Section 1z.21).** The
term was adopted on one season, and the test on a season it was not chosen on was run once
2025-26 had a full season of trailer counts, each reading rule committed before its
measurement. The coefficient fitted on 2024-25 (-1.15), carried to 2025-26 without
re-estimation, improves the prediction of that season's held-out weeks by 36.6 nats at 4.5
paired SE; the two seasons' fitted coefficients, -1.15 and -1.32, are 0.7 SE apart. In the
fitted model, weeks held out of the boat all-gear fit are predicted better with the term on
both seasons: +17.4 nats at 2.6 SE on 2025-26 (trailer counts alone) and +24.3 at 3.0 SE on
2024-25 (OSP +18.1 at 3.9 SE, trailer +6.4 at 1.2 SE), the adoption figures above reproduced on
the current model. Those two readings use the held-out-week check with each day's deviation
integrated out, because the check as the drivers computed it at the time (conditional on each
day's deviation, now `loo_blockcond_*`) returned mostly unusable weeks on a fit with the per-day effort
effect; since 2026-11-25 (B85, D54 closed) the drivers write the integrated form as `loo_block_*` (Section 12); the integrated form was
specified before any comparison existed and agrees with an exact refit of two held-out weeks
to 0.02 nats. **What the term is worth to the estimate depends on whether the OSP counts are
there.** On 2024-25, where they hold the boat level on 130 days from 8 March, the estimate
with the term is +0.7% on the boat all-gear catch and +0.3% on the port against the model
without it (it was +3.8% and +1.85% when adopted, before the OSP crab-only count, the
day-level crabbing share and the per-day effect), and what it changes is December to
February (4,306 without it, 4,787 with, on B70). On a fit with no OSP day after the pot opening, which
is 2025-26 until its OSP record arrives, the sign is the other way and the size is larger
(-8.6% on that fit's boat all-gear figure, in the summer months): there the model without the
term credits advisory days with 2.8 times the trailers counted on them. The term is
unchanged.

**Rendered.** The method of record's first production render was
`05_output/20260927/pooled-CPUE-canonical-2024-25` (96,118, superseded 2026-09-28 by the
re-render at B44 to B49, whose boat fits are byte-identical to it; `VALIDATION_CAMPAIGN.md`
Sections 1z.5 and 1z.6): its boat all-gear fit is the ladder's rung M2 fit byte for byte, and its other three fits
are R4's, so the term entered the one fit it was confined to and moved nothing else. Port
96,118 [79,418, 120,558] against R4's 94,376, **+1.85%**, all on the boat all-gear component;
by month the port rises 1.5% to 7.7% from December to March and moves a few percent either way
from April to September. The report shows the fitted term per fit (pooled section 12.4, gear
section 13.1, `effort_day_covariates.csv`).

## 22. Glossary

| term | meaning |
|---|---|
| **BSS** | Bayesian state-space model: the time-series estimator, `crab_bss_pooled.stan` |
| **PE** | Point Estimator: the design-based stratified expansion, `run_pe_pooled()` |
| **the gate** | the convergence gate, which decides PE vs BSS per fit (Section 17) |
| **adequacy** | the model-adequacy statistics, reported beside the gate and never gating |
| **gear-deployment** | a piece of gear a crabber had in the water on that trip; the effort unit. Not a pot lift |
| **turnover, `tau`** | trips per gear slot per day, dimensionless. The daily expansion factor `L` |
| **`L_effective`** | the effective day length in hours, from the I/E regression. Used, and since B55 computed, only under a time-denominated effort unit; never the expansion factor under gear deployments |
| **crabbing fraction, `f`** | the share of counted boats that were crabbing. A per-stratum logit random walk in Method v2.0 |
| **combo share, `c`** | among crabbing boats, the share whose trip also targeted another fishery |
| **`f_lower`** | under the dynamic `f`, the derived quantity `f(1-c)`: the model's prediction of OSP's crabbing-only column. Under the legacy construction, a hard lower bound on `f`. Same name, two meanings |
| **sub-season** | pot closure or all gear, split at the pot-open date. Each is an independent fit |
| **`ring_net_only`** | the internal key for the pot-closure sub-season, kept for filename continuity. Displayed as "Pot closure" |
| **stratum (PE)** | a (stat-week x day-type) cell |
| **stratum (`f`)** | a year-month, in production |
| **thin cell** | a PE stratum with one sampled day or none |
| **donor level** | the nested level (month x day-type, day-type, sub-season) an unsampled cell borrows from |
| **AR resolution** | the period index the AR(1) runs on: daily, weekly, biweekly or monthly |
| **the ladder** | the improvement ladder: a sequence of runs isolating one change per rung. Also the AR escalation ladder, which is a different thing |
| **rung** | one run of the improvement ladder, or one resolution attempt of the AR ladder |
| **`p_loo`** | the effective number of parameters from PSIS-LOO; read as a fraction of observations |
| **SEASON-DERIVED** | a `run_config.R` tag: this value was derived on 2024-25 and is a starting point on new data |

## 23. Development history (summary)

Newest first. The full version-by-version log with working notes is
`BSS-GH-pooled-CPUE-model-development-history.md`; every change on the current branch with
its status and evidence is `development_notes/CHANGE_REGISTER.md`.

- **2026-12-09.** A44 (Matt's choice of (c) alone on reading B99): the shore's day spread is back at 0.15, the mean-one day deviation of A43 kept. Section 14.4 says what that gives up (a single shore day's turnover interval is narrower than the I/E days support) and why it was chosen (0.35 moved neither a season's level nor its interval and cost the shore all-gear fit divergences). Its render, B101, met every clause of a rule written before it and is the authoritative run (85,026 [71,539, 102,154], +0.18% against B99, -0.53% against B89; campaign 1z.29).
- **2026-12-09.** B100 (D51 closed, Matt's option (a), leave it and state it). Nothing in the model changed. Limitation 17 and the caution in Section 14 say the shore I/E likelihood is kept as it is by decision, and a fit that keeps the stream writes the statement to its run warnings.
- **2026-12-09.** A43 (D57 closed, Matt's option (b) with (c)): the day deviation around the shared turnover is mean-one on both populations and the shore's day spread is 0.35 (the boat's stays 0.15). Section 14.4 has the form and what the render showed. Built as a switch whose OFF render reproduced B89 byte for byte (B98); its ON render, B99, met every clause of a rule written before either and was the authoritative run (84,870 [71,408, 101,969], -0.71% against B89; campaign 1z.28) until A44, the entry above, took the 0.35 back the same day.
- **2026-12-09.** B97 (D58 closed, Matt's option (a)). Nothing in the model changed. The effort predictive checks carry the per-day effort factor on a fit that has it: the gear and trailer rows of `ppc_calibration_*` and `ppc_byobs_*` are day-integrated, the conditional rows are written beside them, and the overdispersion decomposition has a fourth share, the day effect (65% of a new-day count's predictive variance on the shore gear stream and 82% on the boat trailer stream of the authoritative fits). On the authoritative boat all-gear fit the trailer stream reads coverage_50 0.538 and PIT mean 0.491, where the files of B89 read 0.359 and 0.398 with a PIT-bias flag that was the diagnostic's. Accepted by a rule committed first, on a re-render of B89's fits that sampled nothing (campaign 1z.27).
- **2026-11-27.** B90, a housekeeping review of the branch (no fit, nothing in the method changed). This document was read against the two Stan programs, `run_config.R` and B89's folders, and corrected where it described an earlier model in the present tense: the per-day effect paragraph and the effort equation now carry A42 and the day factor (Section 14.2); the shared-turnover floor is described as waived for the shore under the derived centre, so all four fits run one `tau_bar` (Section 14.4; the day spread the shore runs is opened as D57); the boat I/E path is described as wired since A37 (Section 14.9); the Sunday indicator is `sunday`; figures labelled "the authoritative run" name their run. Found and not fixed here: the effort-overdispersion decomposition omits the per-day effect's variance (its how-to says so; CHANGE_REGISTER D58).
- **2026-11-26.** A42 (D55 adopted, Matt): a sampled trailer day without an OSP count carries its own deviation into the reported effort and catch. Its render, B89, is the authoritative run (85,477), accepted by Matt as a one-time exception after two clauses of its rule failed on a false premise of mine (campaign 1z.23).
- **2026-11-25.** B84 to B88 (campaign 1z.22). The method does not change and the authoritative run stands. Both Stan programs use the `array[N] type name` declarations and call the Sunday indicator `sunday`, so they run on current Stan (2.39) as on the lock's, generating the same C++ on the lock's parser (D53 closed). The held-out-week check is day-integrated on a fit with the per-day effect (Section 12; D54 closed). A trailer day's deviation is boat effort, and a switch that carries it on the sampled days without an OSP count is built and ships off (the per-day effect paragraph; D55, Matt's decision). The crabbing share is not weighted over the real day-to-day boat volume (limitation 18; D56, Matt's decision). D31 closed by Matt.
- **2026-11-19.** B80 to B83: the boat advisory term on a second season (six renders of the pooled driver on 2025-26 and 2024-25, a transfer test, two desk checks and an exact refit; every rule written before its measurement; campaign 1z.21). The method does not change. The term carries: its 2024-25 coefficient predicts 2025-26's held-out weeks at 4.5 SE, and the fitted model predicts held-out weeks better with it on both seasons. The winter effect is established as the weaker one and is immaterial to the authoritative total (limitation 13). Crabbing boats are deterred less than the rest of the fleet, and the volume term of the crabbing share already carries that from March to September (limitation 12). Found on the way: the held-out-week check has returned mostly unusable weeks since the per-day effort effect (D54; Section 12), CRAN's current Stan no longer parses the models (D53), and on a boat day with no OSP count the day's own counts do not move its reported effort (D55); all three were closed on 2026-11-25 and 2026-11-26, the entries above. The decision brief is `development_notes/A30-advisory-term-brief-2026-11-19.docx`.
- **2026-11-18.** B78: the D50 shore turnover desk comparison (no fit; the rule written before its table; campaign 1z.20). The method does not change. It found that the shore I/E likelihood compares Float 20's arrivals with a level calibrated to both floats' gear, so the fit reads the turnover about 18% low wherever the stream binds, and that the derivation is the reading to trust (the caution in Section 14.2, limitation 17; D51, with Matt). Pull requests #8 and #9 merged the branch into `main` the same day.
- **2026-10-20.** A41 (Matt's option (iii) for D49): a fit below the shared-turnover floor keeps one `tau_bar` at its prior that no day observes (`shared_tau_refusal = "shared_prior"`; the fit's `osp_scale_is_tau` 0, its boat I/E dropped); the per-day fallback stays as `"per_day"`; no 2024-25 fit changes (every one clears the floor; the Stan data identical field for field), the 2025-26 readiness record re-rendered under it (B76; limitation 16). D19 closed by Matt keeping `pe_empty_stratum = "local"` (limitation 4).
- **2026-10-19.** B75: the 2025-26 readiness render, the novel-season workflow end to end on both tracks on the container (campaign 1z.18; nothing citable, D18), every check met, the cross-check PASS at -0.24%; it found D49 (a refused shared turnover's per-day draws sum at the lognormal mean, 13% above the centre; limitation 16, Matt's decision) and D50 (the season's PE/BSS gaps), and fixed three report gaps (the gear driver's sensitivity column, the PE component row's interval, the turnover table's omission of a refused fit). B73: the PE has a catch SE (Section 15; D22 part 2 closed) and a PE-reported component enters the port total with it; B72: `osp_absent_day`, how an OSP day with boats and no crab-only value is read (D39; shipped "unclassified"), and the report's OSP table beside the model's `f(1 - c)` (D41). A40: the identification floor on the per-day effort effect (`effort_day_effect_min_repeat_days = 5`; Section 14.2), Matt's option (a) after A39's render (B69) failed clause (4) of its rule on the pooled shore pot-closure fit; `effort_day_effect = TRUE` again; rendered the same day (B70): every clause of the A40 rule met, the fits with the term off identical to B67 draw for draw and those with it on identical to B69, the port 86,497 [72,869, 104,595], cross-check -0.25%; accepted by Matt the same day as the authoritative run, B67 replaced (+0.4% on the port; the shared boat turnover 3.16 to 2.97 in the posterior mean).
- **2026-10-18.** A39: the per-day effort effect adopted on both tracks (`effort_day_effect = TRUE`; Section 14.2, the paragraph after the Sunday split; D45 closed), rendered the same evening (B69): clauses (1) to (3) of the rule met, clause (4) failed on the pooled shore pot-closure fit, the key back to FALSE per the rule pending Matt's decision; D24 closed by Matt's decision (the pooled centre kept, the window-only price, -4.5% on the port, quoted as the sensitivity); D29's span re-measured under the current model (10a). The container pricing batch is campaign Section 1z.14.
- **2026-10-18.** The container render of A35 to A38 (B67, 2026-10-17) accepted as the authoritative run: 86,113 [72,407, 103,557], cross-check -0.27%; the shore all-gear fit 32,455 to 30,804 with the Sunday split, the boat all-gear 35,211 to 35,403; A38 +4.8% on the port SD. The first authoritative run rendered off Matt's machine (R 4.3.3, rstan 2.32.5).
- **2026-10-16.** A38: the two shore fits' draws paired comonotonically in `tau_bar` before the port sum (`port_tau_coupling`, Section 16; D44 closed, the interval only); A35: the holiday prior at normal(0, 0.5) from `holiday_prior_sd` (Section 14.7);
  A36: the Saturday/Sunday split of the weekend effort effect on both tracks (Section 14.2);
  A37: the pooled prep reads the WBL boat I/E stream as the gear prep has (Section 14.6; D35
  closed; inert on 2024-25). The first two pending one render under the A35/A36 rule, written
  before it (CHANGE_REGISTER A36).
- **2026-10-04.** A33: OSP's crab-only count (delivered 2026-10-02, B64) switched on as an
  observation of `f(1 - c)` on both tracks (`use_osp_crab_lower = TRUE`; Section 14.3), on
  Matt's instruction, with its rule written before the render. A34 (D40) the same day: the
  crabbing share varies with the day's boat volume, so the share the totals apply is
  boat-weighted. Rendered together (B65): the authoritative run 87,932 [75,193, 105,271], -11.9%
  on 99,822, all of it the boat all-gear fit; cross-check -0.03%.
- **2026-10-02.** The authoritative batch finished. Stage A, the first render at the A31 code,
  became the authoritative run (99,822 [82,090, 124,718], every component within 0.02 posterior SD
  of the 2026-09-28 run; B61). D3 and D6 adopted together on the gear track (A32), the cross-check
  -0.53%. D29 closed by rule: the boat all-gear fit stays monthly and its rung span is quoted
  beside the total (limitation 10a). The method of record's pooled model did not change.
- **2026-09-29 (second).** A31: the single-section level hierarchies collapsed (T2.5,
  closing D33; Section 14.2, limitation 15), container-validated on every fit and on the seeds
  and radii that had failed; B52 the census clipped to the estimation window; B53 the turnover
  fallbacks (3.03 / 2.477) and a run-level warnings log; B55 the day length computed only under
  a time-denominated unit; B56 the results report rebuilt. Not yet rendered.
- **2026-09-28 / 2026-09-29.** The method of record re-rendered at the current code with its
  gear cross-check (B50): port total **99,873 [82,414, 124,438]**, +3.9% on 96,118, all of it the
  shore (the Float 17-21 fill, B45); the boat fits byte-identical; the gear-resolved track at
  -1.29%, inside the 2% criterion. Also B44 (unique interview ids; the gear port total on the
  expected catch; the PE's monthly split and donor covariances), B46 (ISO-week strata; the gear
  `R_G` prior from the season; the predictive catch from the fitted zero-inflated NB; fail-closed
  verdicts; `run_estimation.R --model both`), B48 (OSP's crab-only share out of the boats sampled,
  inert until the column arrives) and B51 (`init_r = 0.5`, Section 13).
- **2026-09-27 / 2026-09-28.** The NWS Small-Craft-Advisory day flag on the private-boat
  all-gear effort process adopted (A30) and rendered: port total **96,118 [79,418, 120,558]**,
  +1.85% on R4, every fit byte-identical to the fit the adoption named (Section 21a).
- **Method v2.0 (2026-09-12).** The method of record becomes the model that runs: the dynamic
  monthly crabbing fraction from the coastal crab samplers' interview contacts, the OSP daily
  port count as a second boat effort stream, both turnovers data-derived, the zero-inflated
  shore catch likelihood, the weekly shore all-gear AR, the commercial census plus charter
  expansion, and the PE's month-local unsampled-cell fill. Method v1.0 is archived.
- **2026-09-11.** The first full improvement ladder ran. Port total 72,027 (superseded) to **94,376
  [77,566, 118,602]**, with the four movers summing to the whole within 24 crab, the `f`
  factorization proved, shore and boat bit-identity measured, and the gear-resolved
  cross-check at -1.17%.
- **2026-09-08 to 2026-09-10.** The dynamic `f` and the combo share `c`; both turnover priors
  resolved per window; the inputs rebuilt from the per-season creel workbooks; multi-season
  spans; the PE's unsampled-cell levers; the commercial/charter split.
- **2026-09-07 / 2026-09-08.** The weekly shore all-gear AR and the zero-inflated shore catch
  likelihood adopted together and gate-confirmed, the adoption render reproducing its
  candidate bit-identically across 10,253 shared parameter rows.
- **2026-09-01 / 2026-09-02.** The shared boat turnover `tau_bar` adopted. The gear-track boat
  sampler fix, which restored a cross-check that had never worked.
- **2026-08-25 to 2026-08-31.** The improvement batch: the shore I/E observation-unit fix,
  model adequacy reported beside the gate, the AR escalation ladder, opener covariates, the
  regression harness.
- **2026-07-31.** The OSP boat-count branch opens: the OSP second effort stream, the crabbing
  fraction as a scalar, and OSP-identifies-tau.
- **v7.5 to v7.9 (2026-07).** The incomplete-trip filter; the boat and then the shore moved
  onto the gear-deployment effort scale; the repository refactor and the shore PE completion
  fix; `run_config.R` restructured.
- **v6.0 to v7.4.** The post-critique arc: adaptive AR(1), `L_effective` from the I/E
  surveys, the weekend CPUE effect, a data-driven `R_G` prior, the convergence-debugging
  sequence (divergence gate, boat tuning, non-centred AR, marginalized NB, scale-aware
  gate), extended diagnostics and PSIS-LOO. **Method v1.0 = code v7.4.**
- **v1 to v5.** Single-population dock prototype through three populations and two
  sub-seasons.

## 24. References

Betancourt, M. (2017). *A Conceptual Introduction to Hamiltonian Monte Carlo.*
arXiv:1701.02434. The divergence-impact reasoning behind the gate.

Cochran, W. G. (1977). *Sampling Techniques*, 3rd ed. Wiley. Stratified expansion, the
finite-population correction, and collapsed strata (section 5A.12).

Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., and Rubin, D. B. (2013).
*Bayesian Data Analysis*, 3rd ed. CRC Press.

Hansen, M. H., Hurwitz, W. N., and Madow, W. G. (1953). *Sample Survey Methods and Theory.*
Wiley. The donor-variance treatment of an imputed cell.

Vehtari, A., Gelman, A., and Gabry, J. (2017). Practical Bayesian model evaluation using
leave-one-out cross-validation and WAIC. *Statistics and Computing* 27, 1413-1432. PSIS-LOO
and the Pareto k diagnostic.

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., and Bürkner, P.-C. (2021). Rank-
normalization, folding, and localization: an improved R-hat for assessing convergence of
MCMC. *Bayesian Analysis* 16(2), 667-718.

Wolter, K. M. (2007). *Introduction to Variance Estimation*, 2nd ed. Springer, ch. 2.
Imputation variance.

**Upstream.** This pipeline is a derivative work of
[CreelEstimates](https://github.com/dfw-wa/CreelEstimates), the WDFW freshwater creel
estimation framework (GPL-3.0). The BSS and PE methodology, the project structure, and
substantial portions of the R and Stan code originate there and remain copyright their
authors; the adaptation to recreational Dungeness crab is by WDFW. See `NOTICE`.
