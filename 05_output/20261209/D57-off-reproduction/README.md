# What is kept of the OFF render of the turnover day-deviation switch (D57, B98)

CHANGE_REGISTER B98 (the switch) and A43 (the rule, whose clause (0) this render answers). The render ran
`Rscript run_estimation.R --model both` on the cloud container from the clean committed tree `e2ef393`, with a fresh
fit cache, so all eight fits were sampled. `run_config.R` there carried the switch OFF: `shared_tau_sigma = 0.15`
(the scalar) and `shared_tau_day_mean_one = FALSE`, on the two Stan programs that gained the `tau_day_mean_one` branch.

Its eight fits are the authoritative run's (B89, `05_output/20261125/`) byte for byte, and its two port total files and
its cross-check row are B89's, so the full run folders are duplicates of B89's and were not kept. What is kept, with the
render's manifest time (`073108`) in the file name:

| File | What it is |
|---|---|
| `run_manifest_20261209_073108.txt` | the commit, the clean tree, the stage times and the session's package versions |
| `cross_check_20261209_073108.csv` | the two port totals and the verdict |
| `draws_md5_073108.csv` | for each of the eight fits: track, file, the md5 of this render's `bss_draws_summed_*.csv` and of B89's |
| `port_total_Dungeness_Kept_<track>_073108.csv`, `run_warnings_<track>_073108.csv` | each stage's port total and its warnings |
| `fit_data_summary_<track>_073108.csv` | per fit, the day spread and the mean-one flag the fit ran (0.15 and 0 on all eight) |

The read against the rule is `05_output/d57_tau_day_check_2026-12-09_off.csv`
(`06_diagnostics/desk_d57_tau_day_check_2026-12-09.R off ...`): clause (0) met on every row.
