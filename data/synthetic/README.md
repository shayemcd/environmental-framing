# Synthetic data

`df_trim_synthetic.rds` is **not real participant data**. It was generated from the private analytic file with [`synthpop`](https://cran.r-project.org/package=synthpop) 1.9.3 ([`scripts/05_synthetic_data.R`](../../scripts/05_synthetic_data.R), seed 42) so that the analysis code can be run without access to the participant data.

**It does not reproduce the paper.** Overall distributions are similar, but group sizes, condition differences, coefficients and *p*-values differ. Do not use it for substantive analysis.

Same 1,535 × 64 layout as `df_trim`. Identifiers, free text, dates, completion time and the raw race checkboxes are empty. Driving distance (`Drive_miles`) is rounded up to the next 10 miles and capped at 200.

## Running the code on it

In a fresh clone, from the repository root:

```r
dir.create("data/processed", showWarnings = FALSE)
file.copy("data/synthetic/df_trim_synthetic.rds", "data/processed/df_trim.rds")
rmarkdown::render("scripts/02_analysis.Rmd")   # also runs the SEM (05b)
rmarkdown::render("scripts/03_figures.Rmd")
```

Skip `01_cleaning.Rmd`, which needs the raw private file. These scripts **overwrite** the files in `results/` and `figures/` with synthetic-data output; restore the published versions with `git checkout -- results figures scripts`.
