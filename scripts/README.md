# Analysis Scripts

**Directory:** `scripts/`  
All scripts anchor paths with `here::i_am(...)` and `.here` at the repository root so they knit cleanly from anywhere after cloning from GitHub.

---

## Primary Reproducible Pipeline

Each script loads its packages with `groundhog` (via `pacman`), pinned to CRAN as of 2026-12-10. See the [root README](../README.md#replicate) for the one-time folder setup.

1. **`01_cleaning.Rmd`** → [`01_cleaning.html`](01_cleaning.html)
   - Rebuilds the $N = 1,535$ analytic frame (`data/processed/df_trim.rds`) from private source `df.RData` and logs exclusion counts (`results/tables/cleaning_counts.csv`).
2. **`02_analysis.Rmd`** → [`02_analysis.html`](02_analysis.html)
   - Organized in manuscript and supplement flow (`2`, `3.1`–`3.5`, Appendix C & D), retaining formatted `sjPlot::tab_model`, `gtsummary::tbl_summary`, and `Table C.1` EMM tables, exporting CSVs to `results/tables/`, and calling `census_comparison.R`, `04a_supplement_tables.R`, and `04b_sem.Rmd`.
3. **`03_figures.Rmd`** → [`03_figures.html`](03_figures.html)
   - Generates Figures 1–4, Figure C.1, Figure C.2, and Figure D.2 (`figures/`), using Dunnett-adjusted stars for confirmatory H1 (`fig2`), Holm-adjusted stars for H3 locus of control (`fig3a`), and unadjusted stars for exploratory panels (`fig3b`, `fig4`, `figC2`, `figD2`).
4. **`04b_sem.Rmd`** → [`../results/04b_sem.html`](../results/04b_sem.html)
   - Exploratory DWLS/WLSMV structural equation model (10,000 bootstrap draws, seed 42), outputting `results/TableD2_SEM_revised.docx`, `figures/figD1_sem_mediation.{pdf,png}`, and SEM CSVs with uncorrected exploratory *p*-values.
5. **`05_synthetic_data.R`** → [`../data/synthetic/`](../data/synthetic/README.md)
   - Authors only (needs the private `df_trim.rds`): builds a synthetic stand-in so readers can run the code.
6. **Helper & Diagnostic Files**
   - `census_comparison.R`: generates `results/TableA2_census_comparison.{csv,docx}`.
   - `04a_supplement_tables.R`: generates `results/TableC1_H1_emmeans.docx`, `results/TableC7_focal_behavior_robustness.docx`, `results/TableD1_meat_subgroup.docx`, `results/TableD4_heavy_users.docx`, `results/TableC5_3x2_format_by_referent.docx`, and `results/tables/table_heavy_users_by_condition.csv`.
   - `04c_income_emissions_check.R`: exploratory diagnostic checking income vs. personal emissions and behavior-amount percentile (`amount_pct`).
   - `export_results_bundle.R`: builds `results/results_bundle.rds`.
