> **ARCHIVED: MERGED 2026-12-13.** This was the description of
> [pull request #11](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/11), which merged
> `OSP-boat-count-incorporation` into `main` (merge commit `cff8861`, from head `732a0ff`; 8
> commits over 1,215 files, 35 of them code and documents and the rest run outputs; opened and
> merged 2026-12-13 by Matt, Pacific time, which is 2026-12-14 UTC). It is kept as the record of
> what the merge carried. Every figure in it is the figure of its date; the only current one is
> the box at the top of `07_documentation/development_notes/PIPELINE_STATUS.md`. Its "After
> merging" section is what the sweep of 2026-12-14 did (CHANGE_REGISTER B102).

# Merge `OSP-boat-count-incorporation` into `main`, the fourth span: A43 and A44, the authoritative run B101, and D51, D57 and D58 closed

## Summary

This merges the fourth span of `OSP-boat-count-incorporation` into `main`: 8 commits, all of 2026-12-09, everything since [pull request #10](https://github.com/mattgeorgephd/Coastal-Rec-Crab-BSS/pull/10). After it, `main` carries Method v2.0 with A30 to A44 and the authoritative run B101, and three open items are closed: D51, D57 and D58.

**The authoritative run moves from B89 to B101.** `05_output/20261209/pooled-CPUE-2024-25-220016`, port total **85,026 [71,539, 102,154]**, gear-resolved cross-check 84,906 (-0.14%, PASS). `main` currently names B89 (85,477 [72,037, 102,630]). The move is -0.53% with the interval's half-width unchanged.

WDFW has published no estimate from this pipeline. "Adopted" below means adopted into the working model.

## What moved the number

One thing: the day deviation around the shared turnover is now mean-one (D57).

Under the shared turnover a day's `L[d]` was `tau_bar * exp(sigma z)`, so `tau_bar` was the median day's turnover and the season's level sat `exp(sigma^2 / 2)` above it, 1.1% at 0.15. Both prior centres are ratios of pooled sums, which are mean turnovers. Since A43 the form is `tau_bar * exp(sigma z - sigma^2 / 2)`, so `tau_bar` is the mean day's turnover and the excess is gone.

| | B89 (on `main`) | B99 (A43) | B101 (A44, this merge) |
|---|---|---|---|
| Shore day spread; boat day spread | 0.15; 0.15 | 0.35; 0.15 | 0.15; 0.15 |
| Day deviation | median-one | mean-one | mean-one |
| Port total | 85,477 [72,037, 102,630] | 84,870 [71,408, 101,969] | 85,026 [71,539, 102,154] |
| Gear cross-check | 85,179, -0.35% | 84,624, -0.29% | 84,906, -0.14% |
| Shore pot closure | 9,264 | 9,158 | 9,151 |
| Shore all-gear | 31,130 | 30,719 | 30,804 |
| Boat pot closure | 1,354 | 1,344 | 1,344 |
| Boat all-gear | 34,405 | 34,214 | 34,214 |
| Census | 8,538 | 8,538 | 8,538 |
| Shore all-gear divergent share, pooled; gear | 0.32%; 0.09% | 0.85%; 1.80% | 0.19%; 0.22% |

**How it got there, in three renders, each under a rule committed before it ran.**

| Step | What | Result |
|---|---|---|
| B98 | The mean-one form built as a switch, `shared_tau_day_mean_one`, in both Stan programs, shipped OFF | The OFF render reproduced B89's eight fits and both port total files byte for byte, so the switch is inert when off |
| A43, B99 | Matt's decision, "D57 - B with c": the shore's day spread at 0.35 with the mean-one form | All six clauses met. It was the authoritative run for part of the day |
| A44, B101 | Matt, on reading B99: "I would rather have (c) alone, more divergences are not good". The shore's spread back at 0.15, the mean-one form kept | All seven clauses met, among them that the four boat fits are B99's byte for byte and that the shore all-gear divergent share is below B99's |

B99 separated the two halves of A43. The mean-one form is what moved the totals. The wider shore spread moved the shore all-gear fit by a quarter of one percent, did not widen the season's interval, did not move that fit's `tau_bar`, and raised its divergent share on both tracks. It was taken back.

**What A44 gives up, stated in its rule before the render.** The shore's day spread is the boat's 0.15, below what the 40 tally days show (about 0.37 on the log scale, sampling error included). A single shore day's turnover interval is therefore narrower than the data support. Season and month totals do not read it. A one-day shore figure should not be quoted with its interval from this model; the method document's Section 14.4 says so.

**Reading `tau_bar` across this merge.** Before A43 it was the median day's turnover, after it the mean day's. The boat's reads 3.004 where B89's read 2.970: the same turnover times `exp(0.15^2 / 2)` = 1.011, not a change.

## What changed without moving the number

- **The effort predictive checks carry the per-day effort factor (B97, D58 closed, Matt's option (a)).** On a fit with the per-day effort effect, the gear and trailer rows of `ppc_calibration_*` and `ppc_byobs_*` are day-integrated, the conditional rows are written beside them as `ppc_calibrationcond_*` and `ppc_byobscond_*`, and `effort_overdispersion_decomp_*` has a fourth share, `share_day_effect`. Accepted by a rule committed first, on a re-render of B89's fits that sampled nothing. On the boat all-gear fit the trailer stream reads coverage_50 0.538 and PIT mean 0.491 where B89's own files read 0.359 and 0.398; that fit's `flag_pit_bias` was the diagnostic's and is gone. Runs committed from 2026-10-18 to 2026-12-08, B89's folders among them, keep those rows as produced, without the factor.
- **D51 closed as left and stated (B100, Matt's option (a)).** The shore I/E likelihood compares Float 20's arrivals with a level calibrated to both floats' gear, so it reads the turnover about 18% low and pulls a shore fit's `tau_bar` below its derived centre. Matt confirmed the premise ("the sampler only counts float 20") and chose to leave the likelihood as it is. Every shore fit that keeps its I/E stream now writes one note to its run warnings, and the method document's limitation 17, the new-season guide and the guidance carry it. Options (b) to (d) were not rendered; the exposure stays a desk approximation, +0.5% to +1.5% on the 2024-25 port, and it grows with a season's tally days (about 10% on the 2025-26 shore all-gear fit, 16 days).
- **D32 waits (Matt, "D32 - wait").** The form of the boat advisory term for the winter, and the brief's first question, are taken up when OSP's 2025-26 record arrives.
- **Post-merge sweep (B96).** The documents that said `main` still named B70 say what pull request #10 carried, and its description is archived.

## Things a reader should know before merging

1. **Both Stan programs changed** (one data flag and one branch each), so the first run after the merge recompiles them.
2. **The gear track did not return to B89's divergence level on the shore all-gear fit**: 0.22% against 0.09%, 18 draws against 7 of 8,000. I read that as two realisations of a low count, not a difference between the forms; the pooled track is below B89's. It is far inside the gate (5%).
3. **One new adequacy flag.** The gear track's shore pot-closure fit gains `flag_loo_unreliable` from one observation's Pareto k, and diverges on 0.31% of draws (0.26% on B89). Every other flag is B99's. Adequacy is reported beside the gate and does not gate.
4. **B99 is committed and never was on `main`.** Its folders stay as the record of what the wider shore spread did; `shared_tau_sigma = list(shore = 0.35, private_boat = 0.15)` reproduces it.
5. **`05_output/20261209/` holds four things under similar names**: the unsuffixed pair (B89's fits with the repaired checks, B97), `-090411` and `-093509` (B99), `-220016` and `-223741` (B101), and `D57-off-reproduction/` (B98). `05_output/README.md` says which is which.
6. **The BSS sits 4.2% below the PE** (88,758), every component inside its PE's +/- 1.96 SE.

## Open items this merge carries

| Waiting on | Item |
|---|---|
| OSP | D18 (the 2025-26 record), and with it D32 and the advisory brief's first question |
| OSP | D56 (the crabbing share at the model's day volume, -3.5% to -10.2% on the boat all-gear catch as priced, not confirmed), D2 (actual daily sampling rates, the most consequential open data item), D39 (absent days) |
| A Windows machine | The first run of `setup_environment.R`; the Rtools step has still been run by nobody |

Nothing waits on a modelling decision.

## Verification

- Regression harness: 1,817 passed, 0 failed (`06_diagnostics/test_improvements_2026-08-25.R`).
- B101 was rendered from `16db585`, the commit that carries its rule, on a clean tree and an empty fit cache, so all eight fits were sampled (manifest `05_output/20261209/run_manifest_20261209_220013.txt`; R 4.6.2, rstan 2.32.7, StanHeaders 2.32.10).
- The three reads against their rules are committed: `05_output/d57_tau_day_check_2026-12-09_off.csv` and `_on.csv`, `05_output/a44_tau_mean_one_alone_check_2026-12-09.csv`, and `05_output/d58_ppc_check_2026-12-09.csv`.
- The parsed `run_config` is B101's configuration; no configuration value changed after it.

Of the 1,215 changed files, 35 are code and documents. The rest are committed run outputs and desk tables, kept on purpose so that past estimates are preserved as produced.

## After merging

Several documents say that `main` names B89 "until a pull request carries" B101. A short post-merge sweep, as after pull requests #8 and #10, will update those statements and archive this description in `07_documentation/archive/`.

The record of every change is `07_documentation/development_notes/CHANGE_REGISTER.md` (rows A43, A44, B96 to B101, D51, D57, D58); the run-by-run account is `VALIDATION_CAMPAIGN.md` Sections 1z.27 to 1z.29; the current state is the box at the top of `07_documentation/development_notes/PIPELINE_STATUS.md`.

---
_Generated by [Claude Code](https://claude.ai/code)_
