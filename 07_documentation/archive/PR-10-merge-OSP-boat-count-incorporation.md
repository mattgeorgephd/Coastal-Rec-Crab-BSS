> **ARCHIVED: MERGED 2026-12-08.** This was the description of
> [pull request #10](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/10), which merged
> `OSP-boat-count-incorporation` into `main` (merge commit `8c418ce`, from head `2dd92a7`; 49
> commits over 694 files, most of them run outputs; opened 2026-12-04, merged 2026-12-08 by Matt). It
> is kept as the record of what the merge carried. Every figure in it is the figure of its date; the
> only current one is the box at the top of
> `07_documentation/development_notes/PIPELINE_STATUS.md`. Its "After merging" section is what the
> sweep of 2026-12-09 did (CHANGE_REGISTER B96).

# Merge `OSP-boat-count-incorporation` into `main`, the third span: A42 and the authoritative run B89, B78 to B95, the pinned platform

## Summary

This merges the third span of `OSP-boat-count-incorporation` into `main`: 49 commits, 2026-11-18 to 2026-12-04, everything since [pull request #9](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/9). After it, `main` carries Method v2.0 with A30 to A42, the authoritative run B89, and a platform that is pinned together and set up with one command.

**The authoritative run moves from B70 to B89.** `05_output/20261125/pooled-CPUE-2024-25-190951`, port total **85,477 [72,037, 102,630]**, gear-resolved cross-check 85,179 (-0.35%, PASS). `main` currently names B70 (86,497 [72,869, 104,595]).

WDFW has published no estimate from this pipeline. "Adopted" below means adopted into the working model.

## What moved the number

| Change | What it is | Effect |
|---|---|---|
| A42 (D55, Matt's decision) | A sampled trailer day without an OSP count carries its own fitted deviation into its reported effort and catch, with the crabbing share at the carried volume (`boat_day_effect_reporting = "carry_without_osp"`). Evidence, B86: on the 51 days with both counts the trailer deviation predicts OSP's boat total with slope 0.93 [0.73, 1.12] | Port 86,497 to 85,477 (-1.2%); pooled boat all-gear fit 35,462 to 34,405 (-3.0%); nothing else moved |

B89 was accepted by Matt on 2026-11-26 as a **one-time exception**: two clauses of its rule failed on a false premise of mine (a change made only in Stan's generated quantities still moves the sampler's draws). The rule-first practice stands for every later run, and the platform change below shows it being applied.

## What changed without moving the number

- **Current Stan works (B84, D53 closed).** Both Stan programs declare arrays as `array[N] type name` and call the Sunday indicator `sunday`; the generated C++ is unchanged on the lock's parser.
- **The held-out-week check works again (B85, D54 closed).** On a fit with the per-day effort effect, `loo_block_*` is day-integrated; the conditional table is kept as `loo_blockcond_*`.
- **The boat advisory term was tested on a second season (B80 to B83) and is unchanged.** Its 2024-25 coefficient predicts 2025-26's held-out weeks at 4.5 SE. D31 closed by Matt. The decision brief is `07_documentation/development_notes/A30-advisory-term-brief-2026-11-19.docx`.
- **The shore turnover comparison (B78, B79).** The shore I/E likelihood compares one float's arrivals with a level calibrated to two floats' gear. Opened as D51, with a decision brief; nothing changed in the model.
- **Housekeeping review (B90).** Every README, the guidance, the new-season guide, `run_config.R`'s comments and the method documents were read against the code and corrected. `run_config.R` now stops on a key set twice.
- **The platform is pinned together (B91 to B95, D59 closed, Matt's option (a)).** See the next section.

## The platform: one request to IT, then one command

An audit (B91) found that `renv.lock` pinned the packages of one R 4.2.2 machine, with versions published from 2016 to 2026, and that on the current R `renv::restore()` failed: 21 of its 120 pins did not install.

Since B92:

| What is pinned | To what |
|---|---|
| R | 4.6.2 (IT installs it) |
| C++ compiler | Rtools 4.5 on Windows |
| Packages | 125 in `renv.lock`, each at its version in the CRAN snapshot of 2026-09-01; rstan 2.32.7 with StanHeaders 2.32.10, the toolchain B89 was rendered with |
| renv | 1.2.4 |

`setup_environment.R` (repository root) takes a machine with R 4.6.2 to `READY`: it finds or installs Rtools, restores the packages, checks every version against the lock, builds a test Stan program, compiles the two models and runs the regression harness. The README's "Setting up R" is the protocol.

**How it was judged.** The rule (B92) was committed before anything was run. Three attempts, all kept in the record as they read:

| Attempt | Result |
|---|---|
| B93 | Not met. One harness check could not pass under renv on Linux, whatever the lock holds. Not adopted |
| B94 | Not met by the letter. The render reproduced B89 byte for byte, but clause (1) was worded wrongly about where one package sits. Not adopted |
| B95 | Every clause met, with that clause corrected before the attempt ran. Adopted |

Under the locked library, a fresh clone goes from nothing to `READY`, and two full renders reproduce B89's eight fits byte for byte.

**Not tested: Windows.** Every pinned version is confirmed present as a Windows binary for R 4.6, which is an index check and not a run. The Rtools step has been run by nobody. The first run of `source("setup_environment.R")` on a Windows machine is its test.

## Open items this merge carries

| Waiting on | Item |
|---|---|
| Matt | D32 and the advisory brief's first question: the form of the advisory term for the winter |
| Matt | D51: the shore I/E likelihood, one float against two; +0.5% to +1.5% on the port by desk approximation |
| Matt | D57: the shore fits run their shared turnover with the boat's day spread, never chosen for the shore |
| Matt | D58: the effort predictive checks omit the per-day effort factor, so the PIT-bias flag on the authoritative boat all-gear fit is the diagnostic's. Worth repairing before the 2025-26 ladder reads those columns |
| OSP | D18 (the 2025-26 record), D56 (the crabbing share at the model's day volume, -3.5% to -10.2% on the boat all-gear catch as priced, not confirmed), D2 (actual daily sampling rates), D39 (absent days) |
| A Windows machine | The first run of the set-up script |

## Verification

- Regression harness: 1,767 passed, 0 failed (`06_diagnostics/test_improvements_2026-08-25.R`), and 0 failed under the locked library.
- B89 reproduced byte for byte by two renders under the locked library (`05_output/20261204/D59-B89-reproduction/`).
- The parsed `run_config` is B89's configuration; no configuration value changed after B89.

Most of the 694 changed files are committed run outputs and desk tables, kept on purpose so that past estimates are preserved as produced.

## After merging

Several documents say that `main` still names B70 "until the next pull request merges". A short post-merge sweep, as was done after pull request #8, will update those statements and archive this description in `07_documentation/archive/`.

The record of every change is `07_documentation/development_notes/CHANGE_REGISTER.md`; the current state is the box at the top of `07_documentation/development_notes/PIPELINE_STATUS.md`.

---
_Generated by [Claude Code](https://claude.ai/code)_
