# What is kept of the renders that judged the re-baselined `renv.lock` (D59)

CHANGE_REGISTER B92 (the rule), B93, B94 and B95 (the attempts). These renders ran `Rscript run_estimation.R --model both`
on the cloud container with the project's renv library active, so with the packages `renv.lock` pins, from a clean
committed tree and a fresh fit cache.

Their eight fits are the authoritative run's (B89, `05_output/20261125/`) byte for byte, so the full run folders are
duplicates of B89's and were not kept. What is kept, per render, with the render's manifest time in the file name:

| File | What it is |
|---|---|
| `run_manifest_<time>.txt` | the commit, the clean tree, the stage times and the session's package versions |
| `cross_check_<time>.csv` | the two port totals and the verdict |
| `draws_md5_<time>.csv` | for each of the eight fits: track, file, the md5 of this render's `bss_draws_summed_*.csv` and of B89's |
| `port_total_Dungeness_Kept_<track>_<time>.csv`, `run_warnings_<track>_<time>.csv` | each stage's port total and its warnings |

`005230` is the second attempt's render (from `1478ef4`).
`024236` is the third attempt's render (from `7f363de`), the one the lock was adopted on (B95).
