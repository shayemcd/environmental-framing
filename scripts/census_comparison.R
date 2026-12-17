#############################################################
# census_comparison.R — Table A.2: sample vs. US population (R1.9)
#
# Benchmarks: 2023 ACS 1-year detailed tables (data collected May 2023),
# national level, pulled from data.census.gov on 2026-12-02 and saved in
# data/external/acs2023_benchmarks.csv (table IDs + universe listed there).
# Sample percentages exclude missing / prefer-not-to-say responses.
#############################################################

# Package versions pinned to CRAN as of 2026-12-10
Sys.setenv(TAR = "internal") # groundhog cannot unpack into "~" with system tar
options(repos = c(CRAN = "https://cloud.r-project.org"))
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(groundhog)
groundhog.library(c("tidyverse", "flextable", "here"), "2026-12-10")

local({
  target <- "scripts/census_comparison.R"
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
  p <- if (length(file_arg) == 1L) file_arg else character(0)
  if (length(p) != 1L || !nzchar(p) || basename(p) != basename(target)) {
    p <- tryCatch(as.character(rstudioapi::getSourceEditorContext()$path), error = function(e) character(0))
  }
  if (length(p) != 1L || !nzchar(p) || basename(p) != basename(target)) {
    p <- tryCatch(as.character(rstudioapi::getActiveDocumentContext()$path), error = function(e) character(0))
  }
  if (length(p) == 1L && nzchar(p) && file.exists(p) && basename(p) == basename(target)) {
    setwd(dirname(normalizePath(p, mustWork = FALSE)))
  }
  here::i_am(target)
})

replication_data <- here("data", "processed", "df_trim.rds")
if (file.exists(replication_data)) {
  df_trim <- readRDS(replication_data)
} else {
  rdata_fallback <- here("data", "processed", ".RData")
  if (!file.exists(rdata_fallback)) {
    stop("Missing data/processed/df_trim.rds. Knit 01_cleaning.Rmd first.")
  }
  e <- new.env(parent = emptyenv())
  load(rdata_fallback, envir = e)
  df_trim <- e$df_trim
}
d <- ungroup(df_trim)
acs <- read_csv(here("data", "external", "acs2023_benchmarks.csv"), show_col_types = FALSE)

recode_sample <- function(x, map) {
  out <- unname(map[as.character(x)])
  out[is.na(x)] <- NA
  out
}

sample_long <- bind_rows(
  tibble(variable = "Age", category = recode_sample(d$Age, c(
    "18-24 years old" = "18–24", "25-34 years old" = "25–34", "35-44 years old" = "35–44",
    "45-54 years old" = "45–54", "55-64 years old" = "55–64", "65+ years old" = "65+"))),
  tibble(variable = "Gender", category = recode_sample(d$GenderClean, c(
    Female = "Female", Male = "Male", Other = "Other"))),
  tibble(variable = "Race/ethnicity", category = recode_sample(d$Race, c(
    "White" = "White", "Black" = "Black", "Asian" = "Asian", "Hispanic/Latino/a" = "Hispanic/Latino/a",
    "Multi-racial" = "Multiracial", "Native American/American Indian" = "Other",
    "Native Hawaiian or Other Pacific Islander" = "Other", "Other" = "Other"))),
  tibble(variable = "Education", category = recode_sample(d$EducationClean, c(
    "Some high school" = "High school or less", "High school diploma" = "High school or less",
    "Some college" = "Some college", "Associates degree" = "Associate degree",
    "Bachelor’s degree" = "Bachelor's degree", "Graduate degree" = "Graduate degree"))),
  tibble(variable = "Household income", category = recode_sample(d$IncomeClean, c(
    "Less than $25,000" = "<$25k", "$25,000-$49,999" = "$25–50k", "$50,000-$74,999" = "$50–75k",
    "$75,000-$99,999" = "$75–100k", "$100,000-$149,999" = "$100–150k", "$150,000 or more" = "$150k+")))
)

sample_pct <- sample_long %>%
  filter(!is.na(category)) %>%
  count(variable, category) %>%
  group_by(variable) %>%
  mutate(sample_pct = n / sum(n) * 100) %>%
  ungroup()

tab <- acs %>%
  select(variable, category, acs_pct) %>%
  full_join(sample_pct, by = c("variable", "category")) %>%
  mutate(variable = factor(variable, levels = unique(acs$variable)),
         diff = sample_pct - acs_pct) %>%
  arrange(variable, match(category, acs$category)) %>%
  mutate(across(c(sample_pct, acs_pct, diff), ~ round(.x, 1)))

print(tab, n = 40)
write_csv(tab, here("results", "TableA2_census_comparison.csv"))

ft <- tab %>%
  transmute(Characteristic = as.character(variable), Category = category,
            `Sample n` = n, `Sample %` = sample_pct, `US %` = acs_pct, `Difference (pp)` = diff) %>%
  mutate(Characteristic = if_else(duplicated(Characteristic), "", Characteristic)) %>%
  flextable() %>%
  colformat_double(digits = 1, na_str = "—") %>%
  colformat_int(na_str = "—") %>%
  set_caption("Table A.2. Sample demographics compared with US Census benchmarks (2023 ACS 1-year)") %>%
  add_footer_lines(paste(
    "Note. Sample percentages exclude missing and prefer-not-to-say responses.",
    "US benchmarks are national 2023 American Community Survey 1-year estimates: age and gender from B01001 (adults 18+),",
    "race/ethnicity from B03002 (total population; non-Hispanic single-race groups and Hispanic of any race),",
    "education from B15003 (adults 25+), and household income from B19001 (households).",
    "The survey asked race without a separate Hispanic-origin question, so the race/ethnicity rows are approximate.",
    "The ACS does not report an 'Other' gender category.")) %>%
  autofit()

save_as_docx(ft, path = here("results", "TableA2_census_comparison.docx"))
