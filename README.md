# Recreational Crab Creel Estimation, Grays Harbor / Westport

- **Agency:** Washington Department of Fish and Wildlife (WDFW)
- **Lead:** Matt George
- **Status:** **`main` is the method of record.** The OSP boat-count work reached it in four pull requests: [pull request #5](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/5) on 2026-09-28 (merge commit `a878a87`; pull requests #6 and #7 followed, `main` at `3a55a2e` on 2026-09-29) and [pull request #8](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/8) on 2026-11-18 (merge commit `27d68c7`, 59 commits: A31 to A41, B50 to B76 and B70, the authoritative run at that merge; [pull request #9](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/9), merge commit `bb0daaa`, carried the post-merge documentation sweep the same day) and [pull request #10](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/10) on 2026-12-08 (merge commit `8c418ce`, 49 commits: A42 and the authoritative run B89, port 85,477 [72,037, 102,630], cross-check -0.35%; B78 to B95; the platform pinned together with `setup_environment.R`) and [pull request #11](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/11) on 2026-12-13 (merge commit `cff8861`, 8 commits: A43 and A44 and the authoritative run B101, port 85,026 [71,539, 102,154], cross-check -0.14%; B96 to B101; D51, D57 and D58 closed; [pull request #12](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/12), merge commit `bccaaa5`, carried the post-merge sweep and the corrected set-up protocol, B103, on 2026-12-29). Development continues on `OSP-boat-count-incorporation`, restarted from `main` after the merge; a change reaches `main` through a new pull request. **The authoritative run is B101 (2026-12-09, A44): port 85,026 [71,539, 102,154], cross-check -0.14%, a mean-one day deviation around the shared turnover; `main` carries it since 2026-12-13, and the branch and `main` name the same run.** (A43's render, B99, 84,870 [71,408, 101,969], was the authoritative run for part of 2026-12-09: it also widened the shore's day spread to 0.35, which was taken back; its folders are kept.) Pooled is the headline estimator and gear-resolved is its cross-check; they are the only two models (the weather-tide covariate module was removed 2026-09-13). 2024-25 was the **development test season**, not the target: the pipeline is built to run any season, a part-season window, or a multi-season span (see [`07_documentation/NEW_SEASON_GUIDE.md`](07_documentation/NEW_SEASON_GUIDE.md)). **Nothing has been published from this pipeline.**

> **Where the work stands.** The method of record is **Method v2.0** (adopted 2026-09-12), specified in [`07_documentation/BSS-GH-pooled-CPUE-model-documentation.md`](07_documentation/BSS-GH-pooled-CPUE-model-documentation.md). Unlike the frozen Method v1.0 it tracks the working model, so that document is the answer to "what does this model do". For running the model on a NEW season or window, start at [`07_documentation/NEW_SEASON_GUIDE.md`](07_documentation/NEW_SEASON_GUIDE.md). **The current authoritative run and its port total live in ONE place**, the box at the top of [`07_documentation/development_notes/PIPELINE_STATUS.md`](07_documentation/development_notes/PIPELINE_STATUS.md), and no number anywhere else in this repository, including the method document, should be quoted without checking it there. Every change and its status is tabulated in [`07_documentation/development_notes/CHANGE_REGISTER.md`](07_documentation/development_notes/CHANGE_REGISTER.md); how each was arrived at, run by run, is [`07_documentation/development_notes/VALIDATION_CAMPAIGN.md`](07_documentation/development_notes/VALIDATION_CAMPAIGN.md).

---

## What This Does

Estimates total recreational Dungeness crab harvest at Westport and the greater Grays Harbor area by combining two statistical approaches:

- **Point Estimator (PE):** Stratified expansion. Averages sampled days within a stat-week by day-type stratum and expands to unsampled days. Fast, transparent, and used as the fallback when a BSS fit does not converge.
- **Bayesian State-Space (BSS):** A time-series model that treats daily effort and catch rate as latent quantities evolving smoothly over time. Fills temporal gaps, propagates uncertainty, and produces credible intervals.

Three crabbing populations are estimated independently and summed for the port total:

1. **Shore crabbers** (dock + jetty + beach), effort from gear counts, BSS + PE.
2. **Private boat crabbers**, effort from trailer counts, BSS + PE. Boat effort now also uses the OSP daily boat-total as a second effort stream, and a crabbing fraction f converts all-boat counts to crab effort.
3. **Commercial/charter vessels**, not modeled: an exact census of the commercial vessels over the daily vessel tally, plus an expansion of the charter trips over the charter trip roster (`estimate_comm_charter.R`; split 2026-09-11).

Both BSS models share the same effort model, the PE estimator, the I/E (ingress/egress) handling, the modular R pipeline in `03_R_functions/`, and a single run configuration in `run_config.R`. They differ in how catch-per-unit-effort (CPUE) is modeled.

---

## Repository Layout

The repository is organized into numbered stage folders that follow the order of the pipeline, from analysis driver through model code, helper functions, inputs, outputs, diagnostics, and documentation. Most folders have their own `README.md` with a file inventory.

```text
Coastal-Rec-Crab-BSS/
├── 01_BSS_models/      Production .Rmd analysis drivers (pooled, gear-resolved)
├── 02_stan_models/     Stan model code (.stan) called by the drivers
├── 03_R_functions/     Modular R helpers, auto-sourced by every driver
├── 04_input_files/     Raw season inputs (effort, interviews, tally, I/E)
├── 05_output/          Per-run outputs, one dated folder per run (YYYYMMDD)
├── 06_diagnostics/     Regression harness and the dated validation batch runners
├── 07_documentation/   Technical docs, change logs, equations, instructions
├── run_config.R        Single control surface: user toggles and per-model settings
├── run_estimation.R    Run orchestrator (sources run_config.R)
├── README-R-functions.md   Inventory of the 03_R_functions/ helper library
├── README.md           This file
├── CLAUDE.md           Imports 07_documentation/CLAUDE.md (guidance for Claude Code)
├── LICENSE             GPL-3.0 license text
├── NOTICE              Copyright and CreelEstimates attribution (confirmed 2026-09-28)
├── setup_environment.R One command that sets a computer up to run the model (see 'Setting up R')
├── renv.lock           Package lockfile: the full dependency closure, pinned (see 'Setting up R')
├── .Rprofile           Activates the project's renv library when R starts in the repository root
├── renv/               renv's bootstrap script (activate.R) and settings; the library it installs is git-ignored
├── .gitignore
└── Coastal-Rec-Crab-BSS.Rproj
```

| Folder | Contents | README |
|---|---|---|
| `01_BSS_models/` | The two production analysis drivers (`*-pooled-CPUE-model.Rmd`, `*-gear-type-CPUE-model.Rmd`) | [01_BSS_models/README.md](01_BSS_models/README.md) |
| `02_stan_models/` | The two Stan models (pooled, gear-resolved) | [02_stan_models/README.md](02_stan_models/README.md) |
| `03_R_functions/` | All R helper functions; the drivers source the whole folder via `purrr::walk` | [README-R-functions.md](README-R-functions.md) |
| `04_input_files/` | Twelve `.xlsx` workbooks: the eleven inputs (nine model and diagnostic workbooks plus the `build_*.R` scripts that generate six of them from the per-season creel workbooks in `raw/`, the NWS marine hazard archive with its own builder (read by every production run: `marine_hazard_mode` ships `"manual"`), and OSP's sampling-rate schedule (read whenever `WBL_boat_counts.xlsx` carries OSP's crab-only column, which it has since the 2026-10-02 delivery, so every production run reads it; B48, A33)) and `razor-clam-dig-dates-2021-2026.xlsx` (added 2026-11-02; read by no code path yet) | [04_input_files/README.md](04_input_files/README.md) |
| `05_output/` | Dated run folders, each with a per-model subfolder of CSVs and plots | [05_output/README.md](05_output/README.md) |
| `06_diagnostics/` | The regression harness and the dated validation batch runners | [06_diagnostics/README.md](06_diagnostics/README.md) |
| `07_documentation/` | Per-model documentation, change logs, the rendered equations/landing pages, and the WDFW instruction docs | [07_documentation/README.md](07_documentation/README.md) |

### How paths work (important when moving files)

Every file read or written by the drivers is resolved with `here::here()`, which anchors paths to the repository root (located via the `.Rproj` / `.git` sentinels), **not** to the location of the `.Rmd`. Consequences:

- An `.Rmd` can sit in any subfolder (the drivers live in `01_BSS_models/`; until 2026-09-13 the weather-tide driver lived in `06_diagnostics/`) and still resolve `here("04_input_files", ...)` correctly, because `here()` walks up to the repo root regardless of the knit working directory.
- The directory **names** inside `here(...)` must match the folder names on disk. The numbered reorganization therefore required updating every `here("R_functions"/"stan_models"/"input_files"/"output", ...)` call to its numbered equivalent (`03_R_functions`, `02_stan_models`, `04_input_files`, `05_output`). If a stage folder is ever renamed again, update the corresponding string in the drivers.

---

## Three Approaches

### 1. Pooled CPUE Model (production)

All gear types (pots, ring nets, traps, snares) share a single CPUE process; gear-type catch breakdowns are derived after estimation by applying interview-based proportions to the total. This is the simpler of the two production models and the one to use for a single headline harvest number.

Despite the name, the pooled model is not minimal: effort is measured in **gear-deployments** (catch is sub-linear in soak time, so time-denominated units fail the linearity test); AR(1) temporal resolution is selected per fit from effort-data density and capped per population (boat monthly; shore all-gear **weekly** since 2026-09-07, settled by an escalation ladder; shore pot-closure biweekly); the boat carries a **shared within-day turnover** `tau_bar` identified by the OSP daily boat counts; the shore catch likelihood is a **zero-inflated negative binomial** (2026-09-07); weekend and holiday CPUE effects (`B1_C`, `B2_C`); the shore turnover derived from the I/E `time` column (the I/E day-length regression only under a time-denominated unit, B55); a data-driven `R_G` prior; a scale-aware convergence gate deciding PE-vs-BSS per fit; and model-adequacy reporting (`p_loo`, Pareto k, randomized-PIT coverage) beside the gate.

| File | Description |
|---|---|
| `01_BSS_models/BSS-GH-pooled-CPUE-model.Rmd` | R analysis script |
| `07_documentation/BSS-GH-pooled-CPUE-model-documentation.md` | **Method v2.0**, the method of record |
| `02_stan_models/crab_bss_pooled.stan` | Stan model (single CPUE process) |

### 2. Gear-Resolved CPUE Model (production)

The cross-check model. With `gear_resolved_G = TRUE` the SHORE fits carry a genuine per-gear CPUE process with shared AR(1) dynamics (all-gear `G = 5`, pot-closure `G = 4`; boat stays `G = 1`), so gear-type catch estimates carry posterior uncertainty directly from the model; the **default is `G = 1`**, where the gear split is apportioned from interview proportions just as in the pooled model, and the optional `gear_share_dirichlet` (sampled 2026-09-01, default off) propagates gear-share uncertainty into those per-gear intervals. Like the pooled model it carries a holiday effort effect (`B2`); unlike it, it has no separate holiday CPUE term (holidays fold into `B1_C` where the pooled model has `B2_C`). It uses the same commercial census plus charter roster expansion as the pooled model (the day-type-stratified census expansion it used to carry was retired 2026-09-09 to 2026-09-11), an incomplete-trip filter, and explicit regulatory gear exclusions per sub-season. Use this when you need gear-type catch estimates with uncertainty.

| File | Description |
|---|---|
| `01_BSS_models/BSS-GH-gear-type-CPUE-model.Rmd` | R analysis script |
| `07_documentation/BSS-GH-gear-type-CPUE-model-documentation.md` | Framework v6.0; describes only what differs from the pooled model |
| `02_stan_models/crab_bss_gear_resolved.stan` | Stan model (per-gear CPUE processes) |

### 3. Weather & Tide Covariate Module: REMOVED 2026-09-13

There used to be a third track here that tested whether tide and weather covariates (tide
phase and range, daytime high-tide timing, wind, wave height) improve the prediction of effort
and catch rate. **It is gone** (CHANGE_REGISTER A29), and its conclusion is why rather than a
reason to keep it: the FWC creel team advised against using weather covariates, weather on its
own was not helpful, and the module's own committed finding was already EXCLUSION, with no
candidate clearing the pre-committed PSIS-LOO margin. Its Stan fork had also drifted about 40
data variables behind the production model, so it could not have been re-run without a re-base.

The finding is kept at [`07_documentation/WEATHER_COVARIATE_ANALYSIS.md`](07_documentation/WEATHER_COVARIATE_ANALYSIS.md)
and the module's method document at `07_documentation/archive/`. Method v2.0 states the
conclusion in its Section 21. **Not the same thing and not removed:** the other-fishery opener
covariates, which are built and inert in section 4.3 of `run_config.R`.

### Which Should I Use?

Use the **pooled model**: it is the headline estimator and the one the authoritative run used. Run the **gear-resolved model** after it, on the same configuration, as the cross-check, and compare the port totals against the 2% criterion; it is also what you want if you need gear-type catch estimates with their own posterior uncertainty (`gear_resolved_G = TRUE`). There is no third option.

---

## Stan Models

| File | Used by | Description |
|---|---|---|
| `crab_bss_pooled.stan` | Pooled model | Single pooled CPUE process |
| `crab_bss_gear_resolved.stan` | Gear-resolved model | Per-gear-type CPUE processes; holidays folded into `B1_C` (no `B2_C`) |

The `.Rmd` files select their Stan model via the `bss_model_file` parameter. Earlier prototype names (`BSS_crab_model_01/02/03.stan`) are retired.

---

## Quick Start

1. Clone this repository and set up R once (see **Setting up R** below).
2. Put input data in `04_input_files/`. **Most of it is BUILT, not placed.** Drop the season's creel workbook into `04_input_files/raw/` as `<YYYY><YY>_rec_crab_harvest_data.xlsx` and run:

   ```sh
   Rscript 04_input_files/build_all_inputs.R
   ```

   which regenerates `interview_combined.xlsx`, `effort_combined.xlsx`, `sampler_shifts.xlsx`, `wes_commercial_tally.xlsx`, `charter_trips.xlsx` and `crabbing_holidays.xlsx` in dependency order. **Do not hand-edit those six**; an edit is discarded the next time anyone adds a season. Five inputs are not built by `build_all_inputs.R`, because their sources are not the season workbooks; four are maintained by hand and the NWS archive has its own builder:
   - `ingress_egress.xlsx` (I/E surveys; the shore turnover, and `L_effective` only under a time-denominated effort unit)
   - `WBL_boat_counts.xlsx` (OSP daily private-boat totals; used when `use_osp_boat_counts = TRUE`)
   - `fishery_opener_dates.xlsx` (the other-fishery opener calendar; pooled report diagnostic only)
   - `osp_sampling_rates.xlsx` (OSP's minimum sampling-rate schedule, from its sampling manual; turns a day's boat count into the number of boats OSP sampled, the binomial n of the crab-only share; read by every production run since `use_osp_crab_lower = TRUE` ships, A33)
   - `nws_marine_hazards.xlsx` (the NWS Small Craft Advisory archive for the bar and coastal zones; read by every production run, since `marine_hazard_mode` ships `"manual"` (the method of record since 2026-09-27), and a run stops if it does not cover the window; only `"off"` skips it; rebuilt before each new season by `Rscript 04_input_files/build_nws_marine_hazards.R`, which needs the network and is not part of `build_all_inputs.R`)
3. Edit `run_config.R`: choose the `model` ("pooled", "gear_resolved", or "both", which renders the pooled headline and then the gear-resolved cross-check on the same configuration and writes `cross_check_<timestamp>.csv` comparing the two port totals against `cross_check_tolerance`), set a `run_tag` (letters, digits, `-`, `_`; a season token such as `2025-26` in the tag must match `season_filter`, and a tag that already names a non-empty folder gets `-HHMMSS` appended rather than overwriting it), set the season window (`est_date_start`, `est_date_end`), and set any other toggles. As of the 2026-07-11 consolidation, `run_config.R` is the single control surface for a run; you do not edit the `.Rmd` files for a routine run.
4. Launch the run with `source("run_estimation.R")` in RStudio (Source, not Knit) or `Rscript run_estimation.R` from a terminal (`Rscript run_estimation.R --model both` overrides `model`; an unknown flag stops the run rather than being ignored, and a failed model stage is recorded in the run manifest before the orchestrator exits non-zero). You can still knit a model `.Rmd` directly; it sources `run_config.R` automatically when `run_config` is not already present.
5. Output is written to `05_output/YYYYMMDD/<model>-<run_tag>/`.

### Setting up R

**One request to IT, then one command.** Since 2026-12-04 the whole platform is pinned together (CHANGE_REGISTER D59, B92), because pinning the packages alone did not survive a new R release (B91):

| What is pinned | To what | Who installs it |
|---|---|---|
| R | **4.6.2** | IT |
| RStudio | any current version | IT. It brings pandoc, which the report needs and which nothing else here installs |
| Git for Windows | any current version | IT. To clone and update the repository, and so a run's manifest records its commit |
| The C++ compiler Stan needs | Rtools 4.5 on Windows | `setup_environment.R` |
| The R packages | the 125 in `renv.lock`: rstan 2.32.7 with StanHeaders 2.32.10, and everything they need | `setup_environment.R` |
| Where the packages come from | one dated snapshot of CRAN, `packagemanager.posit.co/cran/2026-09-01`, which serves every one of them ready-built for R 4.6 on Windows | recorded in `renv.lock` |
| renv itself | 1.2.4 | `renv/activate.R`, on first use |

1. **Ask IT to install three programs: R 4.6.2 for Windows, RStudio and Git for Windows.** If a newer R is already on the machine, R 4.6.2 can sit beside it; its installer is kept at <https://cran.r-project.org/bin/windows/base/old/>. R is the only one the model cannot start without. RStudio is what makes the report possible on a computer that has nothing else: the report is written by pandoc, RStudio brings it, and the set-up script does not install it. Git is how the folder is cloned and kept current, and a run's manifest records the commit it ran from; a downloaded ZIP runs the model but records neither. If IT is at the machine anyway, ask for **Rtools 4.5** with its defaults (`C:\rtools45`) too: the script installs it otherwise, and on a managed computer that can need administrator rights. (Until 2026-12-29 this step asked for R alone and called RStudio optional, which was wrong for a computer with nothing on it; CHANGE_REGISTER B103.)
2. **Clone the repository to a folder outside OneDrive**, for example `C:\git\Coastal-Rec-Crab-BSS`. Inside OneDrive it works, but thousands of package files get synced and long paths can fail.
3. **Run the set-up, once.** Open `Coastal-Rec-Crab-BSS.Rproj` in RStudio (check that the Console's first line says R 4.6.2) and type `source("setup_environment.R")`. From a terminal in the folder: `Rscript setup_environment.R`. It takes about fifteen minutes, most of it compiling the two Stan programs and running the regression harness (`--quick` skips those two).
4. **Read its last line.** `READY` means the machine can run the model: go to step 2 of Quick Start. `READY, FROM RSTUDIO ONLY` means no pandoc was found, so start runs from RStudio (Source `run_estimation.R`), not from a terminal. Otherwise it lists what needs attention, in plain words, and `setup_report.txt` has the detail. Running it again is safe; every step checks before it acts.

What the script does, in order: checks the R version and the folder; on Windows looks for Rtools 4.5 and, if it is missing, downloads the installer from CRAN and runs it with its defaults; restores the locked packages into the project's own library (`renv/library/`, git-ignored, so R's own library is not touched); compares every installed version with the lock; builds and samples a three-line Stan program; checks pandoc and git, and says so when either is missing (it installs neither); compiles the two model programs and runs the harness.

**What has and has not been tested (2026-12-04).** On the Linux container that renders the authoritative runs, a fresh clone goes from nothing to `READY`, and a full render under the locked library reproduces the authoritative run's eight fits byte for byte; the rule that judged it is CHANGE_REGISTER B92, met on its third attempt (B95). **The Windows path has not been run by anyone yet**: every locked version is confirmed present as a Windows binary for R 4.6 in the snapshot's index, but the Rtools step and the restore on Windows are untested until the first technician or Matt runs them. If Windows refuses the Rtools installer, install Rtools 4.5 by hand from <https://cran.r-project.org/bin/windows/Rtools/> with its defaults and run the script again.

**What the lock does not promise.** The same versions on another computer give fits that are close, not bit-identical (another compiler and processor); the model's own gate and diagnostics are what say a run is sound. The set-up needs the internet once (CRAN for Rtools, the snapshot for the packages); a run needs none.

**Do not update packages in this project** (`install.packages()`, `renv::update()`, `renv::snapshot()`): the point of the lock is that they do not move. Moving the platform is a deliberate change with a render under a rule (CHANGE_REGISTER D59 says how this one was done).

For developers. Every driver and runner loads packages through `bss_load_packages()` (`03_R_functions/bss_packages.R`; the nine in `bss_required_packages`: tidyverse, lubridate, rstan, here, readxl, rmarkdown, knitr, loo, digest; suncalc only under a time-denominated shore effort unit, B55). With renv active it restores a missing package from the lockfile; with renv not active it installs from CRAN and says so, because those are then not the pinned versions. To run against a site library instead (the harness in a container), set `RENV_ACTIVATE_PROJECT=FALSE` for that session. Until 2026-12-04 the lock recorded R 4.2.2 and the packages of the machine that rendered the 2026-09-29 run; it did not restore on R 4.6.2 (21 of its 120 pins did not install, `05_output/renv_lock_audit_2026-12-03.csv`), which is why it was re-baselined to the platform that rendered the authoritative run. Both Stan programs also compile on CRAN's current Stan (StanHeaders 2.39; D53, B84), with fits close, not bit-identical; the lock stays on StanHeaders 2.32.10, the version the authoritative run was rendered with.

---

## Output Files

Each run writes to `05_output/YYYYMMDD/<model>-<run_tag>/`. Both models produce PE and combined PE+BSS port totals, monthly estimates, catch by mode and gear type, a per-fit `convergence_report.csv`, a `pe_vs_bss_comparison.csv`, daily BSS effort/catch series, and `run_parameters.txt`. The pooled model additionally writes `ie_analysis.csv`, `ie_representativeness.csv` and the fitted daily turnover `bss_L_effective_*.csv` (`L_effective_ie_detail.csv` only under a time-denominated unit, B55). The gear-resolved model additionally writes `catch_by_gear_type_detail.csv` (per-gear posterior rows only under `gear_resolved_G = TRUE`; one `All` row per fit as shipped, `G = 1`), `daily_combined_estimate.csv` and `tau_boat_sensitivity.csv`. See each model's documentation for the exact file list.

---

## Season Structure

The estimation window is user-selected (`est_date_start` / `est_date_end` with a matching `season_filter`) and is split into sub-seasons at the pot-closure boundary, because pots becoming legal is a structural break in effort and CPUE that one latent process should not bridge. The splitter (`build_subseasons.R`) handles the general case: a window that misses the closure is a single all-gear sub-season, a window inside the closure is a single pot-closure sub-season, and a mid-window closure yields pre/closure/post. A multi-season span lists its closures in `pot_closures` (one per season), which yields a closure and an all-gear sub-season per season, plus per-season census windows (`census_windows`) and season totals in the report (added 2026-09-10; `07_documentation/NEW_SEASON_GUIDE.md` section 7). Each sub-season gets its own BSS fit per population.

For the **2024-25 development test season** (Sep 16, 2024 to Sep 15, 2025, closure Sep 16 to Nov 30) that means two sub-seasons:

- **Pot closure** (internally `ring_net_only`; 76 days): ring nets, snares, foldable traps only.
- **All-gear** (Dec 1 to Sep 15, 289 days): all gear including pots.

**Running a NEW season, a part-season window, or a multi-season span:** the workflow (naive run with the AR ladder, reading the per-rung adequacy, pinning resolutions, then producing) is [`07_documentation/NEW_SEASON_GUIDE.md`](07_documentation/NEW_SEASON_GUIDE.md). The 2024-25-derived caps, floors and prior centers are tagged `SEASON-DERIVED` in `run_config.R` and are starting points on new data, not answers.

---

## Known Issues and Data Notes

- **Interview gear-count column:** `number_of_gear` maps from column N (not column W) in the raw iForm export, because of a duplicate field name. Still live; handled in `build_interview_combined.R`.
- **Boat type typo:** iForm exports "Commerical" (one 'm'), matched by regex. Do not correct the spelling without updating the matcher.
- **2022-24 gear labels are one option short.** There was no ring-net option before 2024-25: the 2022-23 and 2023-24 forms offered "Collapsible trap or ring", which the builder maps to "Ring net" per the workbook's own `gear_key`, but the mapping is one-to-many in truth. Affects the gear-resolved 2022-24 fits only (CHANGE_REGISTER D20).
- **Retired with the 2026-07-16 xlsx migration, kept here so old scripts make sense:** the CSV-era `QUOTE_ALL` re-export requirement for the notes field, and the M/D/YYYY interview dates that silently parsed to `NA` under the default reader. Every model input is now an `.xlsx` workbook with a single `data` sheet and ISO `yyyy-mm-dd` date text, with two exceptions that are not built from the season workbooks: the hand-maintained `ingress_egress.xlsx`, whose `date` and `time` are Excel date and time cells (readxl returns date-times), and OSP's `WBL_boat_counts.xlsx` (`Sheet1`, with `Year`, `Month`, `Day` columns).
- **Windows MAX_PATH:** with OneDrive and long paths the output directory may exceed 260 characters; the code detects this and falls back to a short path.
- **Boat all-gear convergence:** the private boat all-gear BSS fit was historically prone to non-convergence (sparse trailer-count effort series). Dedicated sampler tuning (v6.2), the scale-aware convergence gate (v7.0), and moving the boat onto the gear-deployment effort scale (v7.6) have largely resolved this; the boat now typically reports its BSS posterior and falls back to PE only if a fit fails the gate. See the pooled model documentation.
- **Non-crabbing interview filter:** interviews with `number_of_gear == 0` are dropped as non-crabbing before estimation, regardless of trip-completion status (complete, incomplete, or blank `completed_trip`); an unrecorded NA gear count is kept. Applied by the shared reader `fetch_crab_data` (called by both drivers; the former pooled/gear reader split was merged 2026-08-01).
- **Gear-tampered interview filter:** interviews with `gear_tampered == 1` are dropped, since the crabber believes a third party pulled their pots and the recorded catch and hours are unreliable. The column is populated since the 2026-09-09 rebuild (63 interviews flagged in 2024-25, 40 in 2025-26).

---

## Development History

Versions through v5 are a single shared milestone sequence. Since v5 the pooled and gear-resolved tracks have been versioned independently, each with its own detailed development-history document; the weather-tide module has its own version line. The table below is a one-line-per-milestone summary. See the two development-history documents for the full change log with working notes:

- `07_documentation/BSS-GH-pooled-CPUE-model-development-history.md` (pooled; v7.9 plus the dated 2026-08/09 entries)
- `07_documentation/BSS-GH-gear-type-CPUE-model-development-history.md` (gear-resolved; v5.6 plus the dated 2026-08/09 entries)

For the current state and the prioritized backlog (what is done and what remains), see the single living status document: `07_documentation/development_notes/PIPELINE_STATUS.md`.

| Version | Track | Key Changes |
|---|---|---|
| v1 to v2 | shared | Single-population dock-only prototype; bug fixes (CSV columns, Stan dimensions, output folders) |
| v3 to v4 | pooled | Three populations, two sub-seasons, convergence tuning; dawn/dusk day length, stat-week PE, census dates, team review |
| v5.0 to v5.5 | gear-resolved | Per-gear CPUE processes, `B2` holiday effect, stratified census, incomplete-trip filter, regulatory gear exclusions; empirical `pi_gear`; divergence-aware then R-hat < 1.01 gate; boat and shore moved onto the gear-deployment effort scale (v5.5) |
| v6.0 to v7.4 | pooled | Post-critique upgrades (adaptive AR(1), `L_effective` from I/E, `B1_C`, data-driven `R_G`); the convergence-debugging arc (divergence gate, boat tuning, non-centered AR, marginalized NB, scale-aware gate); extended diagnostics and PSIS-LOO. Method v1.0 = code v7.4 |
| v7.5 to v7.8 | pooled | Backlog fixes (incomplete-trip filter, CPUE diagnostics, `collapse_mu_hier` lever); boat (v7.6) then shore (v7.7) moved onto the gear-deployment effort scale; behavior-preserving repository refactor and the shore-PE completion fix (v7.8) |
| 2026-07 to 2026-09 | both | The OSP branch arc, versioned by date rather than v-number: the OSP second boat-effort stream and crabbing fraction `f`; the 2026-08-25 improvement batch (shore I/E unit fix, model adequacy, opener covariates); the **shared boat turnover** `tau_bar` (adopted 2026-09-01); the gear-track boat sampler fix (2026-09-02); the AR escalation ladder and per-rung adequacy; the **weekly shore all-gear AR** and the **zero-inflated shore catch likelihood** (both adopted 2026-09-07, gate-confirmed 2026-09-08). Then, in the first two weeks of September, the four changes the 2026-09-11 improvement ladder priced and adopted together: the **dynamic monthly crabbing fraction `f`** (a per-stratum logit random walk on the sampler boat contacts, replacing the flat 0.3 placeholder), the **boat turnover from the OSP/trailer calibration**, the **shore turnover derived from the I/E `time` column**, and the **census split** into a commercial census plus a charter roster expansion. Together +31% on the port total, each attributed. See `CHANGE_REGISTER.md` for every item and its status |
| **Method v2.0** (2026-09-12) | both | The method of record moves from the frozen v1.0 to the model that runs: the dynamic monthly crabbing fraction, the OSP daily port count as a second boat effort stream (the crabbing-only fraction still outstanding), both turnovers data-derived, the zero-inflated shore catch likelihood, the weekly shore all-gear AR, the commercial census plus charter roster expansion, and the PE's month-local unsampled-cell fill. `run_config.R` restructured into five sections, method first, and rolled back to the canonical 2024-25 window. v1.0 archived under `07_documentation/archive/` |
| 2026-09-27 to 2026-10-02 | both | The boat all-gear advisory-day term (A30); the single-section level collapse (A31) with `init_r = 0.5`; the gear track matched to the pooled shore periods and zero-inflated catch (A32); the authoritative run 99,822 [82,090, 124,718], cross-check -0.53%; the boat all-gear resolution span (D29) reported beside it |
| 2026-10-04 | both | OSP's crab-only count as an observation of the crabbing fraction (A33) and the day-level, boat-weighted crabbing share (A34, D40): the authoritative run **87,932 [75,193, 105,271]**, cross-check -0.03% (B65) |
| 2026-10-16 to 2026-10-18 | both | The holiday prior at normal(0, 0.5) (A35), the Saturday/Sunday split of the weekend effort effect (A36), the pooled boat I/E path (A37, inert on 2024-25) and the shore fits' draws paired comonotonically in the port total (A38); the per-fit checkpoint `BSS_FIT_CACHE_DIR` (B66); rendered on the cloud container and accepted as the authoritative run **86,113 [72,407, 103,557]**, cross-check -0.27% (B67) |
| 2026-10-18 to 2026-10-19 | both | The per-day effort effect (A39, closing D45: one multiplicative deviation per sampled day shared by its repeat counts, mean one across days) with its identification floor (A40: a fit carries the term only where at least five of its sampled days carry repeat counts, after A39's render, B69, failed clause (4) of its rule on a one-count-per-day fit); D24 closed by decision; the fit cache key fix (B71); rendered on the cloud container and accepted as the authoritative run **86,497 [72,869, 104,595]**, cross-check -0.25% (B70) |
| 2026-10-19 to 2026-10-20 | both | While waiting for OSP: the OSP absent-day reader key (B72), the PE catch SE (B73), the D39 and D2 pricing (B74: OSP's actual daily sampling rates are the most consequential open data item, the every-boat bound -25% on the boat all-gear fit), the 2025-26 readiness render (B75, the workflow end to end, nothing citable) and, on Matt's decisions, A41 (a fit below the shared-turnover floor keeps one `tau_bar` at its prior that no day observes; D49 closed) and D19 closed keeping `local`; B76 re-rendered 2025-26 under A41 and a 2024-25 re-sample reproduced the authoritative run draw for draw |
| 2026-11-18 | both | [pull request #8](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/8) merged into `main` (merge commit `27d68c7`): `main` carries Method v2.0 with A30 to A41 and the authoritative run **86,497 [72,869, 104,595]** (B70); the branch restarted from `main` for what follows |
| 2026-11-25 to 2026-11-26 | both | Current Stan works too (B84, D53); the repaired held-out-week check in the pipeline (B85, D54); a sampled trailer day without an OSP count carries its own deviation (A42, D55, after B86 showed the deviation is boat effort), rendered on the cloud container and accepted by Matt as the authoritative run **85,477 [72,037, 102,630]**, cross-check -0.35% (B89; a one-time exception after two clauses of its rule failed on a false premise); D56 opened and waiting for OSP's 2025-26 record |
| 2026-11-27 to 2026-12-04 | both | No model change. A review of the documents against the code (B90: D57 and D58 opened). The platform pinned together after an audit of `renv.lock` (B91 to B95, D59): R 4.6.2, Rtools 4.5, 125 packages from the CRAN snapshot of 2026-09-01, and `setup_environment.R`, one command that takes a machine with R 4.6.2 to READY; a render under the locked library reproduces the authoritative run **85,477 [72,037, 102,630]** byte for byte. The Windows path is not yet run by anyone |
| 2026-12-08 | both | [pull request #10](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/10) merged into `main` (merge commit `8c418ce`): `main` carries Method v2.0 with A30 to A42, the authoritative run **85,477 [72,037, 102,630]** (B89) and the pinned platform; the branch restarted from `main` for what follows |
| 2026-12-09 | both | No model change. The effort predictive checks carry the per-day effort factor (B97, D58 closed on Matt's option (a)): `ppc_calibration_*` and `ppc_byobs_*` are day-integrated on a fit that has the effect, the conditional tables are written beside them, and the variance decomposition has a day-effect share. Accepted by a rule committed first on a re-render of the authoritative fits that sampled nothing (`05_output/20261209/`); the boat all-gear fit's PIT-bias flag, which was the diagnostic's, is gone |
| 2026-12-09 | both | The day deviation around the shared turnover is mean-one on both populations, so `tau_bar` is the mean day's turnover, and the shore's day spread is 0.35 where it had run the boat's 0.15 (A43, D57 closed on Matt's option (b) with (c)). Built as a switch whose OFF render reproduced the previous authoritative run byte for byte (B98); the ON render met every clause of a rule written before either and was the authoritative run, **84,870 [71,408, 101,969]**, cross-check -0.29% (B99; -0.71% against B89, the interval's half-width unchanged) |
| 2026-12-09 | both | The shore's day spread goes back to 0.15 and the mean-one day deviation stays (A44, Matt's choice on reading B99: the 0.35 moved neither a season's level nor its interval and cost the shore all-gear fit divergences). No code. Its render met all seven clauses of a rule written before it and is the authoritative run, **85,026 [71,539, 102,154]**, cross-check -0.14% (B101; +0.18% against B99, -0.53% against B89). The same day D51 was closed as left and stated: every shore fit that keeps its I/E stream says in its run warnings that the stream reads one float against two (B100) |
| 2026-12-13 | both | [pull request #11](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/11) merged into `main` (merge commit `cff8861`): `main` carries Method v2.0 with A30 to A44 and the authoritative run **85,026 [71,539, 102,154]** (B101), with D51, D57 and D58 closed; the branch continues from `main` for what follows (the post-merge sweep, B102, 2026-12-14) |
| 2026-12-29 | both | No model change. The set-up protocol asks IT for R 4.6.2, RStudio and Git where it asked for R alone: a computer with nothing on it has no pandoc, which writes the report, and no git, and `setup_environment.R` installs neither; its last line now says `READY, FROM RSTUDIO ONLY` when pandoc is missing (B103). [pull request #12](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/12) carried it to `main` the same day with the post-merge sweep (merge commit `bccaaa5`). Still untested on Windows |
| 2026-11-18 | both | The D50 shore turnover desk comparison (B78; no fit, nothing in the method changed): the shore I/E likelihood compares Float 20's arrivals with a level calibrated to both floats' gear, so a shore fit reads the turnover about 18% low wherever its I/E days bind, and the derived centre is the reading to trust. Open decision D51; by desk approximation +0.5% to +1.5% on the authoritative port total |
| 0.1.0 to 0.1.1 | weather-tide module | Initial build (tide/weather fetch, GAM screen, augmented BSS, PSIS-LOO comparison); reference and file reconciliation. **The module was REMOVED 2026-09-13**; its conclusion, exclusion, stands and is Section 21 of Method v2.0 |
| OSP boat-count incorporation branch (2026-07-31) | pooled + gear-resolved | OSP second boat effort stream (kappa_OSP), crabbing fraction f (a flat 0.3 placeholder at the time, since replaced by the dynamic monthly walk), OSP-identifies-tau (osp_scale_is_tau, production ON after the trailer count was confirmed an instantaneous snapshot), non-crabbing + gear-tampered interview filters |

See each model's development-history document for details.

---

## License and attribution

Coastal-Rec-Crab-BSS is free software, licensed under the **GNU General Public License, version 3 only (GPL-3.0-only)**; see [`LICENSE`](LICENSE). Copyright (C) 2024-2026 Washington Department of Fish and Wildlife. The holder, the years, the GPL-3.0 release of WDFW's changes, the attribution and the version election were confirmed on 2026-09-28 (the CONFIRMATION RECORD in [`NOTICE`](NOTICE)).

This pipeline is a **derivative work of [CreelEstimates](https://github.com/dfw-wa/CreelEstimates)**, the WDFW freshwater creel estimation framework (also GPL-3.0). The BSS and PE methodology, the project structure, and substantial portions of the R and Stan code originate in CreelEstimates and remain copyright their authors under GPL-3.0; the adaptation to recreational Dungeness crab is by WDFW. See [`NOTICE`](NOTICE) for the full attribution. Every source file carries a GPL-3.0 header with the copyright and this attribution. If you use or redistribute this software, retain the license, the per-file headers, and this attribution, and cite CreelEstimates as the upstream source.
