#!/usr/bin/env Rscript
# ==============================================================================
# Script: export_results_bundle.R
# Purpose: Precomputes verified model estimates, SEM fit indices, and subgroup
#          statistics, saving to results/results_bundle.rds
# ==============================================================================

# Package versions pinned to CRAN as of 2026-12-10
Sys.setenv(TAR = "internal") # groundhog cannot unpack into "~" with system tar
options(repos = c(CRAN = "https://cloud.r-project.org"))
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(groundhog)
suppressPackageStartupMessages({
  groundhog.library(c("lavaan", "dplyr", "broom", "here"), "2026-12-10")
})

here::i_am("scripts/export_results_bundle.R")
rds_path <- here::here("data", "processed", "df_trim.rds")
rdata_path <- here::here("data", "processed", ".RData")
output_path <- here::here("results", "results_bundle.rds")

if (file.exists(rds_path)) {
  cat("Loading dataset from:", rds_path, "\n")
  df_trim <- readRDS(rds_path)
} else {
  cat("Loading dataset from:", rdata_path, "\n")
  load(rdata_path)
}

cat("df_trim observations:", nrow(df_trim), "\n")

# Raw and valid counts come from 01_cleaning output
counts <- read.csv(here::here("results", "tables", "cleaning_counts.csv"))

# 1. Primary Factorial Models
m_likely <- lm(Change_Likely ~ Condition_Frame, data = df_trim)
m_commit <- glm(Commit ~ Condition_Frame, data = df_trim, family = binomial(link = "logit"))

# 2. Meat Subgroup Models (N = 426)
df_meat <- df_trim %>% filter(Condition == "Meat")
m_likely_meat <- lm(Change_Likely ~ Condition_Frame, data = df_meat)
m_commit_meat <- glm(Commit ~ Condition_Frame, data = df_meat, family = binomial(link = "logit"))

# 3. SEM Specification & Fit Measures
df_sem <- df_trim %>%
  mutate(
    dummy_Amer_Eq  = ifelse(Condition_Frame == "American Comparison + Equivalencies", 1, 0),
    dummy_Amer_Num = ifelse(Condition_Frame == "American Comparison + Numbers", 1, 0),
    dummy_Coll_Eq  = ifelse(Condition_Frame == "Collective + Equivalencies", 1, 0),
    dummy_Coll_Num = ifelse(Condition_Frame == "Collective + Numbers", 1, 0),
    dummy_Ind_Eq   = ifelse(Condition_Frame == "Individual + Equivalencies", 1, 0),
    dummy_Ind_Num  = ifelse(Condition_Frame == "Individual + Numbers", 1, 0)
  )

sem_syntax <- '
  Change_Willing ~ a_AmEq*dummy_Amer_Eq + dummy_Amer_Num + a_ColEq*dummy_Coll_Eq + dummy_Coll_Num + dummy_Ind_Eq + dummy_Ind_Num + CCImportance_Family + CCImportance_Neighbors + CCImportance_ShoppingPlaces
  Change_Able ~ dummy_Amer_Eq + dummy_Amer_Num + dummy_Coll_Eq + dummy_Coll_Num + dummy_Ind_Eq + dummy_Ind_Num + CCImportance_Family + CCImportance_Neighbors + CCImportance_ShoppingPlaces
  Change_Likely ~ b_Will*Change_Willing + Change_Able + CCImportance_Family + CCImportance_Neighbors + CCImportance_ShoppingPlaces
  Commit ~ c_Like*Change_Likely + Change_Able + CCImportance_Family + CCImportance_Neighbors + CCImportance_ShoppingPlaces
  Change_Willing ~~ Change_Able
  indirect_AmEq := a_AmEq * b_Will * c_Like
  indirect_ColEq := a_ColEq * b_Will * c_Like
'

fit_dwls <- sem(model = sem_syntax, data = df_sem, ordered = c("Commit"), estimator = "DWLS")
fm_dwls <- fitMeasures(fit_dwls, c("chisq", "df", "pvalue", "cfi", "tli", "rmsea", "srmr", "wrmr"))

fit_ml <- sem(model = sem_syntax, data = df_sem, estimator = "MLR")
fm_ml <- fitMeasures(fit_ml, c("chisq", "df", "pvalue", "cfi", "tli", "rmsea", "srmr"))

pe_sem <- parameterEstimates(fit_dwls, standardized = TRUE)
indirect_res <- pe_sem[pe_sem$op == ":=", ]

# Compile bundle object
results_bundle <- list(
  meta = list(
    generated_at = Sys.time(),
    r_version = R.version.string,
    total_raw_n = counts$n[counts$stage == "raw source"],
    total_valid_n = counts$n[counts$stage == "valid non-preview responses"],
    total_clean_n = nrow(df_trim),
    n_meat = nrow(df_meat),
    n_driving = sum(df_trim$Condition == "Driving"),
    n_water = sum(df_trim$Condition == "Water"),
    n_compost = sum(df_trim$Condition == "Compost")
  ),
  primary = list(
    likely_model = tidy(m_likely),
    commit_model = tidy(m_commit)
  ),
  meat_subsample = list(
    n = nrow(df_meat),
    likely_model = tidy(m_likely_meat),
    commit_model = tidy(m_commit_meat)
  ),
  sem = list(
    dwls_fit = fm_dwls,
    ml_fit = fm_ml,
    indirect_effects = indirect_res
  )
)

dir.create(dirname(output_path), recursive = TRUE, showWarnings = FALSE)
saveRDS(results_bundle, file = output_path)
cat("Successfully wrote results bundle to:", output_path, "\n")

