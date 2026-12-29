# 07_documentation

Written documentation for the project: how the models work, what decisions were made and why, change history, and the forward-looking status and backlog. None of this is executed by a run; it is the reference layer.

For the one-paragraph project overview and quick start, see the [root README](../README.md).

## Start here

| File | Role |
|---|---|
| `NEW_SEASON_GUIDE.md` | **How to run the model on a new season, a part-season window, or a multi-season span**: the naive-run -> ladder -> pin-resolutions -> production workflow, the per-season config checklist, and the failure-mode table. The 2024-25 season was the development test season; this is the document for every season after it. |
| `development_notes/PIPELINE_STATUS.md` | **The single living status document**: current state, what is done, and the prioritized backlog. Read this first to see where the pipeline is. |
| `CLAUDE.md` | Guidance for Claude Code (and any new reader): the architecture, the conventions that bite, and the five governed documents with their jobs. The repository root's `CLAUDE.md` imports it. |

## Start here, part 2

| File | Role |
|---|---|
| `development_notes/CHANGE_REGISTER.md` | **Every change since the OSP work began, and its status** (ADOPTED / BUILT, INERT / OPEN / REJECTED / BLOCKED), the evidence, the effect on the number, the defects found and what each cost. The tabular companion to `PIPELINE_STATUS.md`. |
| `BSS-GH-pooled-CPUE-model-documentation.md` | **Method v2.0**: what the model IS. The method of record, the full specification and the limitations. |
| `development_notes/VALIDATION_CAMPAIGN.md` | **How it got there**: the dated run-by-run record of the 2026-08/09 campaign, Sections 1b to 1z (1b to 1v are the former sections of `PIPELINE_STATUS.md`; 1w to 1z were written there). |

## Method documentation (Method v2.0, LIVE)

These describe **the model that runs**. Method v2.0 was adopted 2026-09-12, replacing the frozen Method v1.0, and unlike v1.0 it is **not frozen**: when an adopted change moves the method, these documents move with it and the change is logged in `development_notes/CHANGE_REGISTER.md`. Every number in them comes from the reference run named at the top, which may be superseded; the authoritative run always lives in the box at the top of `development_notes/PIPELINE_STATUS.md`.

| File | Describes |
|---|---|
| `BSS-GH-pooled-CPUE-model-documentation.md` | **Method v2.0**, the method of record and the headline estimator. Read this one. Three parts: for everyone, for whoever runs it, and the full technical reference (the generative specification, the Point Estimator, the census, the gate, the priors, the limitations). |
| `BSS-GH-gear-type-CPUE-model-documentation.md` | **Framework v6.0**, the gear-resolved CROSS-CHECK. Deliberately short: it describes only what differs from the pooled model and defers everything shared. |

What changed from Method v1.0 is nine things, and they are not settings: the boat effort streams, the crabbing fraction's whole construction, both turnovers, the shore catch likelihood, the shore AR resolution, the commercial-charter component, the PE's unsampled-cell fill, and the number of seasons a window may span. The table is in the archive banner and in Section 6 of the pooled document, with what each was worth on the 2024-25 season.

## archive/

Superseded method documents, kept unaltered below a banner because several later decisions are only legible as departures from them.

| File | Was |
|---|---|
| `archive/method-v1.0-pooled-CPUE.md` | the pooled method of record, frozen against code v7.4, with a table of the nine places v1.0 and v2.0 differ |
| `archive/method-v1.0-gear-resolved-CPUE.md` | the gear-resolved framework v5.6 |
| `archive/method-v1.0-pooled-CPUE.html` | the rendered v1.0 pooled document |
| `archive/PR-5-merge-OSP-boat-count-incorporation.md` | the description of pull request #5, which merged `OSP-boat-count-incorporation` into `main` on 2026-09-28 (the root `PULL_REQUEST.md` until then): the before-and-after port totals, what moved them, and the open decisions the merge carried. A record; its header predates B46 |
| `archive/PR-10-merge-OSP-boat-count-incorporation.md` | the description of pull request #10, which merged the branch's third span (A42 and the authoritative run B89, B78 to B95, the platform pinned together) into `main` on 2026-12-08 (merge commit `8c418ce`). A record; nothing in it supersedes the box at the top of `development_notes/PIPELINE_STATUS.md` |
| `archive/PR-11-merge-OSP-boat-count-incorporation.md` | the description of pull request #11, which merged the branch's fourth span (A43 and A44 and the authoritative run B101, B96 to B101, with D51, D57 and D58 closed) into `main` on 2026-12-13 (merge commit `cff8861`). A record; nothing in it supersedes the box at the top of `development_notes/PIPELINE_STATUS.md` |
| `archive/PR-12-merge-OSP-boat-count-incorporation.md` | the description of pull request #12, which carried the post-merge sweep (B102) and the set-up protocol for a computer with nothing on it (B103) into `main` on 2026-12-29 (merge commit `bccaaa5`). A record; no estimate is in it |
| `archive/PR-8-merge-OSP-boat-count-incorporation.md` | the description of pull request #8, which merged the branch's second span (A31 to A41, B50 to B76, the authoritative run B70) into `main` on 2026-11-18 (merge commit `27d68c7`): its dated status paragraphs, newest first, each the state of the branch when it was written. A record; nothing in it supersedes the box at the top of `development_notes/PIPELINE_STATUS.md` |
| `archive/weather-tide-covariate-module-REMOVED.md` | the weather-tide covariate module's method document. The module was **removed 2026-09-13** (A29); its finding, exclusion, is kept live at `WEATHER_COVARIATE_ANALYSIS.md` because it is a decision record rather than module documentation |

## Development histories (the version-by-version change log)

| File | Describes |
|---|---|
| `BSS-GH-pooled-CPUE-model-development-history.md` | Full change log for the pooled model and its Stan file, newest first. |
| `BSS-GH-gear-type-CPUE-model-development-history.md` | Full change log for the gear-resolved model. |

The method documents summarize the history in one screen and point here for detail. `PIPELINE_STATUS.md` is the forward-looking backlog, not a changelog; these histories are the backward-looking record.

## Decision records and how-tos

| File | Content |
|---|---|
| `WEATHER_COVARIATE_ANALYSIS.md` | The finding that weather/tide covariates are **excluded** under the pre-committed PSIS-LOO margin, and the false-precision result behind it (an `elpd_loo` compared against the SE of one model total rather than the PAIRED SE of the difference; that mistake is not specific to weather). **The module was removed 2026-09-13**; this document is kept in place because the exclusion is a result, and a result is worth more written down than a module is worth carrying. |
| `effort_overdispersion_diagnostic_HOWTO.md` | How to read and run the effort-overdispersion diagnostic. |

## development_notes/

`PIPELINE_STATUS.md` (above) consolidated and superseded the generic historical working notes that used to live here. The folder now holds the living status document, the original critique, and the design and validation notes for the larger feature branches:

**Since 2026-09-12 the dated run-by-run narrative lives in `development_notes/VALIDATION_CAMPAIGN.md`**, which is what were Sections 1b to 1v of `PIPELINE_STATUS.md`, moved out unaltered so the status document can be the current state and the backlog, and has since grown to Section 1z. Every "Section 1x" reference in the repository resolves there. Read it for WHY a decision was taken and what the run said.

The per-batch review documents below are the raw material that narrative was built from, newest first; each supersedes parts of the one before:

| File | Status |
|---|---|
| `VALIDATION_CAMPAIGN.md` Sections 1z.11 to 1z.29 | **The current endpoint** (2026-12-09). 1z.29: A44, the mean-one day deviation alone, adopted by its rule and rendered, B101, `20261209/pooled-CPUE-2024-25-220016`, **85,026 [71,539, 102,154]**, cross-check -0.14%; D51 closed as left and stated. 1z.28: A43 adopted by its rule and rendered, B99, `20261209/pooled-CPUE-2024-25-090411`, 84,870 [71,408, 101,969], cross-check -0.29% (D57 closed: the shore's day spread and a mean-one day deviation around the shared turnover; the authoritative run for part of that day). 1z.27: the effort predictive checks carry the per-day effort factor (D58). 1z.24 to 1z.26: the housekeeping review and the platform pinned together (D59). 1z.23: A42 rendered, B89, `20261125/pooled-CPUE-2024-25-190951`, **85,477 [72,037, 102,630]**, cross-check -0.35%, accepted by Matt as a one-time exception after two clauses of its rule failed on a false premise. 1z.22: D53, D54 and D55 addressed, D56 opened. 1z.21: the boat advisory term on a second season. 1z.20: the D50 shore turnover desk comparison (D51). 1z.11 to 1z.19: the runs B65 (87,932), B67 (86,113) and B70 (86,497), the readiness renders of 2025-26 and A41. |
| `VALIDATION_CAMPAIGN.md` Sections 1z.5 to 1z.10 | **The endpoint of 2026-10-02, superseded** (2026-10-02; 1z.10 the batch finished: D3 and D6 adopted together on the gear track, A32, the cross-check `20260930/gear-type-CPUE-model-2024-25-AB-D6-gear-matched-zi` at 99,294, -0.53%; D29 closed with the boat all-gear span, 99,822 to 106,380 at the port, reported outside the interval; 1z.9 the overnight batch read: the first render at the A31 code, `20260929/pooled-CPUE-2024-25-220449`, **99,822 [82,090, 124,718]**, becomes the authoritative run (B61); 1z.7 the A31 level collapse validated by container refits, 1z.8 the render at `init_r = 0.5` on the pre-A31 code, which failed its shore pot-closure gate and is not the authoritative run): the method of record, adopted 2026-09-27 (the boat all-gear advisory-day term, A30), rendered by `run_estimation.R` as shipped (96,118, 1z.5) and re-rendered at B44 to B49 with its gear cross-check (1z.6): `20260928/pooled-CPUE-2024-25` at 99,873 [82,414, 124,438], the gear track at -1.29% (PASS), the boat fits byte-identical to 1z.5's; both 99,873 and 96,118 are superseded. Sections 1x to 1z are the ladder, the block cross-validation and the decision that led there. |
| `VALIDATION_CAMPAIGN.md` Section 1v (was `PIPELINE_STATUS.md` Section 1v) | **The previous endpoint** (2026-09-11): the first full improvement ladder ran, `IMP-R4-shore-tau-newf` became the authoritative run at **94,376 [77,566, 118,602]** (superseded 2026-09-28), the +31% was attributed to four changes that sum to the whole within 24 crab, and the `f` factorization proof was established. There is no separate review file for this batch; the account lives in `VALIDATION_CAMPAIGN.md`. |
| `adoption-review-2026-09-08.md` | **SUPERSEDED 2026-09-12.** The adoption gate passed and `AD-A1-adopted` became the authoritative run at 72,027; the cross-track gap was shown to be a resolution difference (0.08% agreement at a common resolution). The gate finding stands; the total does not. |
| `candidate-config-review-2026-09-07.md` | The completed 2x2 (AR resolution x catch likelihood); C1 identified as the candidate; the gear-track "monthly is also bad" figure retracted as a cross-model misattribution. |
| `ladder-zinb-review-2026-09-06.md` | The ladder's first real run (daily is overfitted; the estimate barely moves) and the ZINB re-scored under the corrected PPC. |
| `shore-ar-zi-review-2026-09-04.md` | Review of the 2026-09-03 batch: three one-line defects, five of eleven verdicts wrong, all corrected with an audit trail. |
| `validation-batch-review-2026-09-02.md` | Review of the 2026-09-01 validation batch: the shared-turnover adoption confirmed, the gear-track boat fit that had never worked, and the shore all-gear AR promoted to Tier 1. |
| `stage5-batch-review-2026-08-31.md` | Review of the 2026-08-30 Stage 5 batch: the tau x AR 2x2, and the retracted trailer over-coverage item. |
| `improvement-batch-review-2026-08-29.md` | Review of the 2026-08-27 improvement batch. |
| `improvement-plan-2026-08-27.md` | The sequenced follow-up plan (Stages 0-5), with status marks carried forward. |
| `ladder-validation-review-2026-08-27.md` | Review of the 2026-08-26 five-rung validation ladder. |
| `20260331-model-critique.docx` | Keep. The original external critique (primary source). |
| `PIPELINE_STATUS.md` | The single living status document (also linked under "Start here" above). |
| `GR-7-per-gear-CPUE-design.md` | Design note for the gear-resolved per-gear CPUE work. |
| `marine-hazard-covariates-2026-09-25.md` | Design note for the NWS marine hazard effort covariates (A30): the flag definitions, the archive, the ladder design and its decision rule. The term it designed is the method of record since 2026-09-27. |

**Decision briefs** (2026-11-19 onward). One document per open decision, written for the person who decides: the issue explained with figures, the evidence, and each option with its positives and negatives. The register row stays the authority for the item's status; the brief is the long form. Figures live in `development_notes/figures/<item>/` and are redrawn from committed material by a `06_diagnostics/desk_*_brief_figures_*.R` script. A brief can also be built as a Word file from its markdown (pandoc with the shared template `development_notes/figures/brief-reference.docx`); the markdown stays the source.

| File | Decision |
|---|---|
| `D51-shore-ie-likelihood-brief-2026-11-19.md` | **D51, closed 2026-12-09 on Matt's option (a), leave it and state it (B100); the brief recommended (b):** the shore I/E likelihood compares Float 20's arrivals with a level calibrated to both floats' gear and reads the turnover about 18% low wherever it binds. Four options, (a) leave it, (b) drop the shore I/E stream, (c) put the Float 20 share into the prediction, (d) observe the day's own turnover, with a recommendation for (b) and what would overturn it. |
| `A30-advisory-term-brief-2026-11-19.docx` (source `A30-advisory-term-brief-2026-11-19.md`) | **D32, open with Matt (D31, D54 and D55, which the brief also raised, were closed on 2026-11-25 and 2026-11-26):** the boat advisory term tested on a second season (B80 to B83). It carries (the 2024-25 coefficient predicts 2025-26's held-out weeks at 4.5 SE; the fitted model predicts held-out weeks better with it on both seasons), the winter effect is the weaker one, and modelling that moves the authoritative port total by 0.1%. Options for the form of the term, each with its positives and negatives: (a) keep one coefficient, (b) adopt the winter split, (c) a fleet-composition form, (d) keep (a) and reopen on written conditions; a recommendation for (a) with (d) and what would overturn it. Its other questions are settled: D31 closed by Matt with the recorded limits, D54 closed (B85, the day-integrated check is in the pipeline), D55 adopted as A42 (B89). Still open: the form of the term (D32) and the brief's first question, whether December to February boat figures are ever used on their own. The Word file is built from the markdown by `06_diagnostics/desk_advisory_brief_figures_2026-11-19.R --docx`; edit the markdown. |

**OSP boat-count and crabbing-fraction design + validation notes.** `WBL-boat-count-plan.md` (its stale rendered `.html` was removed 2026-09-27), `phase1-osp-second-stream.md`, `phase1b-osp-gear-resolved.md`, `phase2-crab-fraction.md`, `phase2b-crab-fraction-pe.md`, `phase3-time-varying-f-and-osp-tau.md`, `osp-validation-review-2026-07-31.md`, and `osp_trailer_overlap.png`.

## Change register

`development_notes/CHANGE_REGISTER.md` lists every change made on the `OSP-boat-count-incorporation` branch (merged into `main` in four spans: pull request #5 on 2026-09-28, pull request #8 on 2026-11-18, after which the branch was restarted from `main`, pull request #10 on 2026-12-08 and pull request #11 on 2026-12-13) and after it, with its status (ADOPTED / BUILT, INERT / OPEN / REJECTED / BLOCKED, and the further words the register's vocabulary line lists), the evidence for it, and its effect on the reported number, plus the defects found and what each cost. Start there for a view of where the work stands; `development_notes/PIPELINE_STATUS.md` is the current state and backlog; `development_notes/VALIDATION_CAMPAIGN.md` is the run-by-run narrative.
