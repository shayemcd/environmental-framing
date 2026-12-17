# Motivating Change: Combining Comparative Social Norms and Equivalency Frames Influences Pro-Environmental Behaviors

Analysis code, survey instruments, rendered reports, model output tables, and publication figures for the 3 × 2 + 1 randomized framing experiment ($N = 1,535$ US adults).

- **Authors:** Shaye-Ann Hopkins, Joseph Sherlock, Emma Martinez Daniel, Caylin Luebeck, Lyndsay Gavin, Michael Daly
- **Journal:** *Environment & Behavior*
- **IRB Approval:** Duke University IRB Protocol `#2023-0119`
- **Preregistration:** [Open Science Framework (OSF)](https://osf.io/hjfxv/?view_only=174fcebc010f4d478021e9174bcec86d)
- **License:** code MIT ([LICENSE](LICENSE)); documentation, survey instruments, aggregate outputs, and figures CC BY 4.0 ([LICENSE-DATA.md](LICENSE-DATA.md))

## Replicate

1. Install **R 4.6.x** (verified on R 4.6.2) and clone or download this repository. All scripts resolve paths relative to the `.here` marker at the repository root via `here::i_am(...)` regardless of working directory.
2. **Place the data:** Participant-level survey data (`df.RData`) are **not included** in this public repository and are shared upon reasonable request to the corresponding author (`shaye-ann.hopkins@wu.ac.at`), subject to Duke University IRB Protocol `#2023-0119` (see [data/README.md](data/README.md)). Place `df.RData` at `data/private/df.RData` (or set `ENVFRAMING_RDATA=/path/to/df.RData`).
3. Package versions are pinned with [`groundhog`](https://groundhogr.com) (CRAN as of 2026-12-10), loaded through `pacman` at the top of each script. On first use, authorize the folder groundhog installs into, once per computer: `groundhog::set.groundhog.folder(path.expand("~/R_groundhog"))`. Then run the pipeline from the repository root in R:

```r
rmarkdown::render("scripts/01_cleaning.Rmd")
rmarkdown::render("scripts/02_analysis.Rmd")
rmarkdown::render("scripts/03_figures.Rmd")
```

**Without the participant data**, the code can be run on a synthetic stand-in, which does not reproduce the paper's estimates: see [data/synthetic/README.md](data/synthetic/README.md).

Rendered HTML reports (`scripts/01_cleaning.html`, `scripts/02_analysis.html`, `scripts/03_figures.html`, `results/04b_sem.html`), machine-readable result CSVs (`results/tables/`), Word supplement tables (`results/Table*.docx`), and publication figures (`figures/`) are already included for inspection even without the private participant file.

Required R packages (installed automatically by the scripts): `pacman`, `groundhog`, `dplyr`, `tidyr`, `stringr`, `forcats`, `Hmisc`, `psych`, `data.table`, `MASS`, `sandwich`, `lmtest`, `emmeans`, `effectsize`, `gtsummary`, `sjPlot`, `parameters`, `lavaan` (0.7-4 or later; results were produced with 0.7-4, and 0.6-19 gives different SEM estimates), `mgcv`, `patchwork`, `ggplot2`, `flextable`, `officer`, `rmarkdown`, `knitr`, `here` (plus `synthpop` to regenerate the synthetic file).

## What is here

```
scripts/                cleaning, main/supplement analyses, figures, and SEM mediation
figures/                manuscript (Figures 1–4) and supplement (Figures C.1–D.2) figures (PDF + 600-dpi PNG)
results/                Word supplement tables, Census benchmarks CSV, SEM HTML report, and tables/ CSVs
surveys/                Qualtrics .qsf file and Word copy of the full survey
data/                   data placement instructions, synthetic data, exclusion documentation, and external 2023 ACS benchmarks
```

| Script                                                                          | Output                                                                                                             | What it does                                                                                              |
| :------------------------------------------------------------------------------ | :----------------------------------------------------------------------------------------------------------------- | :-------------------------------------------------------------------------------------------------------- |
| [`scripts/01_cleaning.Rmd`](scripts/01_cleaning.Rmd)                           | `data/processed/df_trim.rds`, `results/tables/cleaning_counts.csv`                                             | Applies preregistered exclusions ($1,799 \rightarrow 1,535$), recodes demographics & scales             |
| [`scripts/02_analysis.Rmd`](scripts/02_analysis.Rmd)                           | `scripts/02_analysis.html`, `results/tables/*.csv`, calls helpers below                                        | Executes Section `2`, `3.1`–`3.5`, and Appendix C/D models with HC1 SEs & multiplicity rules       |
| [`scripts/03_figures.Rmd`](scripts/03_figures.Rmd)                             | `figures/fig1_design`–`fig4_*`, `figC1`–`figC2`, `figD2`                                               | Generates publication PDFs and 600-dpi PNGs matching manuscript & supplement stars                        |
| [`scripts/04b_sem.Rmd`](scripts/04b_sem.Rmd) | `results/04b_sem.html`, `results/TableD2_SEM_revised.docx`, `figures/figD1_sem_mediation.*` | Exploratory DWLS/WLSMV structural equation model (`N_BOOT = 10,000`, `SEED = 42`)                     |
| [`scripts/04a_supplement_tables.R`](scripts/04a_supplement_tables.R)           | `results/TableC1_H1_emmeans.docx`, `TableC7_*`, `TableD1_*`, `TableD4_*`                                   | Builds formatted Appendix C & D Word tables + `results/tables/table_heavy_users_by_condition.csv`       |
| [`scripts/census_comparison.R`](scripts/census_comparison.R)                   | `results/TableA2_census_comparison.{csv,docx}`                                                                   | Compares analytic sample demographics with 2023 ACS benchmarks (`data/external/acs2023_benchmarks.csv`) |
| [`scripts/04c_income_emissions_check.R`](scripts/04c_income_emissions_check.R)   | Diagnostic console summary                                                                                         | Exploratory check testing income vs. personal emissions and baseline behavior volume                      |
| [`scripts/05_synthetic_data.R`](scripts/05_synthetic_data.R) | `data/synthetic/df_trim_synthetic.rds` | Builds the synthetic stand-in from the private analytic file (`synthpop`, seed 42) |

## Data, multiplicity, and figure notes

- **Data access & variables:** [`data/README.md`](data/README.md)
- **Multiplicity rules:** Dunnett for H1 `Table C.1` / Figure 2; Holm for H2/H3/confirmatory Appendix C tables and Figure 3a; unadjusted exploratory reporting in Appendix D, Figure 3b, Figure 4, Figure C.2, and Figure D.2
- **Figure inventory:** [`figures/README.md`](figures/README.md)
