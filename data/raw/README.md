# Raw Data Storage Policy

Raw data exports from Qualtrics are stored locally here (gitignored):
- `EnvironmentalFramingData_numeric.xlsx`
- `EnvironmentalFramingData_text.xlsx`

These files contain original survey outputs and are excluded from version control per `.gitignore` rules to protect respondent privacy. All analyses read from the cleaned datasets processed by `scripts/01_cleaning.Rmd` in `data/processed/` (`df_trim.rds`).
