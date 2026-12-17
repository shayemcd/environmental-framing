#############################################################
# 04c_income_emissions_check.R — is the frame × income interaction on commitment
# explained by higher-income people emitting more?
#
# Only the American-comparison frames showed personal emissions
# (piped from the participant's own behavior, vs. a "typical American" figure).
# Formulas below copy the Qualtrics piping (Environmental_Framing_Lab_Study_V2.qsf).
#############################################################

# Package versions pinned to CRAN as of 2026-12-10
Sys.setenv(TAR = "internal") # groundhog cannot unpack into "~" with system tar
options(repos = c(CRAN = "https://cloud.r-project.org"))
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(groundhog)
suppressMessages(groundhog.library(c("tidyverse", "sandwich", "lmtest", "here", "emmeans"), "2026-12-10")) # quiet, so the report omits local paths

local({
  target <- "scripts/04c_income_emissions_check.R"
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
  suppressMessages(here::i_am(target))
})

rds_file <- here("data", "processed", "df_trim.rds")
if (file.exists(rds_file)) {
  df_trim <- readRDS(rds_file)
} else {
  rdata_fallback <- here("data", "processed", ".RData")
  if (!file.exists(rdata_fallback)) {
    stop("Missing data/processed/df_trim.rds. Knit 01_cleaning.Rmd first.")
  }
  load(rdata_fallback)
}

df <- df_trim %>%
  ungroup() %>%
  mutate(Condition_Frame = relevel(factor(Condition_Frame), ref = "Control"),
         behavior = Condition,
         # personal annual emissions shown to American-comparison participants (lbs CO2)
         # formulas are copied from the survey's piped text (T5 items in the .qsf)
         own_lbs = case_when(
           # red meat servings per week. Survey tip: one fewer serving a week saves 174 lb a year
           behavior == "Meat"    ~ Meat_Servings * 174,
           # miles driven alone per week. 57.2 matches 52 weeks x 1.1 lb per mile (inferred, not stated in survey)
           behavior == "Driving" ~ Drive_miles * 57.2,
           # minutes per shower. Survey tip: 3 fewer minutes saves 414 lb, so 138 lb per minute
           behavior == "Water"   ~ Water_Time * 138,
           # share composted (0 to 1). 1014 lb with no composting, minus up to 110 lb for composting it all
           behavior == "Compost" ~ 1014 - Compost_Volume * 110),
         # "typical American" figures, shown to participants as fixed text
         typical_lbs = case_when(
           behavior == "Meat"    ~ 870,     # same as 5 servings a week
           behavior == "Driving" ~ 12926,   # same as about 226 miles a week
           behavior == "Water"   ~ 936,     # same as about 6.8 minutes per shower
           behavior == "Compost" ~ 904),    # 1014 - 110, same as composting 100%
         ratio     = own_lbs / typical_lbs,        # >1 = told they emit more than a typical American
         log_ratio = log(ratio),
         above_typical = as.integer(ratio > 1)) %>%
  filter(!is.na(Income))

rob <- function(m) coeftest(m, vcov. = vcovHC(m, type = "HC1"))
show_int <- function(ct, pattern) {
  ct <- as.data.frame(unclass(ct))
  ct[grepl(pattern, rownames(ct)), c(1, 2, 4), drop = FALSE] %>% round(3)
}

cat("\n== 1. Does income predict personal emissions? (Spearman, within focal behavior) ==\n")
df %>% filter(is.finite(log_ratio)) %>%
  group_by(behavior) %>%
  summarise(n = n(),
            rho = cor(Income, own_lbs, method = "spearman", use = "complete.obs"),
            p   = cor.test(Income, own_lbs, method = "spearman", exact = FALSE)$p.value,
            pct_above_typical = mean(above_typical, na.rm = TRUE) * 100) %>%
  mutate(across(where(is.numeric), ~ round(.x, 3))) %>% print()

cat("\n== 1b. Does income predict which behavior people were assigned? ==\n")
print(round(prop.table(table(df$Income, df$behavior), 1) * 100, 1))
print(chisq.test(table(df$Income, df$behavior)))

cat("\n== 2. Original model: Commit ~ frame * Income (logit, HC1) ==\n")
m0 <- glm(Commit ~ Condition_Frame * Income, data = df, family = binomial)
print(show_int(rob(m0), ":Income"))

cat("\n== 3. Same, restricted to people with valid personal emissions ==\n")
d_e <- filter(df, is.finite(log_ratio))
m1 <- glm(Commit ~ Condition_Frame * Income, data = d_e, family = binomial)
print(show_int(rob(m1), ":Income"))
cat("N =", nobs(m1), "\n")

cat("\n== 4. Add frame × personal emissions (log own/typical) + behavior fixed effects ==\n")
m2 <- glm(Commit ~ Condition_Frame * Income + Condition_Frame * log_ratio + behavior,
          data = d_e, family = binomial)
print(show_int(rob(m2), ":Income|:log_ratio"))

cat("\n== 5. Add behavior fixed effects × frame (focal behavior as the confound) ==\n")
m3 <- glm(Commit ~ Condition_Frame * Income + Condition_Frame * behavior,
          data = df, family = binomial)
print(show_int(rob(m3), ":Income"))

cat("\n== 6. Is it the control group or the frames that move with income? ==\n")
df <- mutate(df, any_frame = as.integer(Condition_Frame != "Control"))
m4 <- glm(Commit ~ any_frame * Income, data = df, family = binomial)
print(show_int(rob(m4), "Income"))
df %>% group_by(Income, any_frame) %>%
  summarise(pct_commit = round(mean(Commit) * 100, 1), n = n(), .groups = "drop") %>%
  pivot_wider(names_from = any_frame, values_from = c(pct_commit, n),
              names_glue = "{c('control','frames')[any_frame + 1]}_{.value}") %>%
  mutate(gap_pp = frames_pct_commit - control_pct_commit) %>% print()


#############################################################
# PART 2 — the self-reported amounts themselves
# Meat_Servings  = red-meat servings per week
# Drive_miles    = miles driven alone per week
# Water_Time     = minutes per shower
# Compost_Volume = share of a kitchen bin composted per week (0 to 1)
# amount, amount_pct and third are built in 01_cleaning.Rmd. amount_pct is the percentile
# rank WITHIN the participant's focal behavior (0 = least, 1 = most emitting), so behaviors
# with different units (and outliers like 4,000 miles) are comparable.
#############################################################

cat("\n== 7. Median self-reported amount by income bracket (focal behavior only) ==\n")
df %>% filter(!is.na(amount)) %>%
  group_by(behavior, Income) %>%
  summarise(median = median(amount), n = n(), .groups = "drop") %>%
  pivot_wider(names_from = Income, values_from = c(median, n), names_prefix = "inc") %>%
  print(width = 200)

cat("\n== 8. Income vs amount: Spearman within behavior, and pooled percentile ==\n")
df %>% filter(!is.na(amount)) %>% group_by(behavior) %>%
  summarise(n = n(), rho = cor(Income, amount, method = "spearman"),
            p = cor.test(Income, amount, method = "spearman", exact = FALSE)$p.value) %>%
  mutate(across(c(rho, p), ~ round(.x, 3))) %>% print()
ct <- cor.test(df$Income, df$amount_pct, method = "spearman", exact = FALSE)
cat(sprintf("pooled (within-behavior percentile): rho = %.3f, p = %.3f\n", ct$estimate, ct$p.value))

d_a <- filter(df, !is.na(amount_pct))

cat("\n== 9. Do heavier users respond more to the frames? any_frame × amount (logit, HC1) ==\n")
m5 <- glm(Commit ~ any_frame * amount_pct + behavior, data = d_a, family = binomial)
print(show_int(rob(m5), "amount_pct"))
cat("N =", nobs(m5), "\n")

cat("\n== 10. Income interaction with vs. without frame × amount ==\n")
m6a <- glm(Commit ~ any_frame * Income + behavior, data = d_a, family = binomial)
m6b <- glm(Commit ~ any_frame * Income + any_frame * amount_pct + behavior, data = d_a, family = binomial)
print(rbind(without_amount = show_int(rob(m6a), "any_frame:Income"),
            with_amount    = show_int(rob(m6b), "any_frame:Income|any_frame:amount_pct")))

cat("\n== 11. Same, six frames separately (frame × Income terms) ==\n")
m7 <- glm(Commit ~ Condition_Frame * Income + Condition_Frame * amount_pct + behavior,
          data = d_a, family = binomial)
print(show_int(rob(m7), ":Income|:amount_pct"))

cat("\n== 12. % committing by amount (thirds within behavior), control vs. frames ==\n")
d_a %>%
  group_by(third, any_frame) %>%
  summarise(pct = round(mean(Commit) * 100, 1), n = n(), .groups = "drop") %>%
  pivot_wider(names_from = any_frame, values_from = c(pct, n),
              names_glue = "{c('control','frames')[any_frame + 1]}_{.value}") %>%
  mutate(gap_pp = frames_pct - control_pct) %>% print()

cat("\n== 13. By behavior: any_frame × amount_pct ==\n")
for (b in c("Driving", "Meat", "Compost", "Water")) {
  m <- glm(Commit ~ any_frame * amount_pct, data = filter(d_a, behavior == b), family = binomial)
  cat(b, "(n =", nobs(m), "): "); print(show_int(rob(m), "any_frame:amount_pct"))
}


#############################################################
# PART 3 — frame effect within thirds of the amount distribution,
# by condition and by activity (percentage-point differences vs. control)
#############################################################

d_t <- d_a %>%
  mutate(frame_any = factor(if_else(any_frame == 1, "Any frame", "Control"),
                            levels = c("Control", "Any frame")))

pp_table <- function(m, spec, by) {
  emmeans(m, spec, by = by, vcov. = vcovHC(m, type = "HC1"), regrid = "response") %>%
    contrast("trt.vs.ctrl", adjust = "none") %>%
    summary(infer = TRUE) %>% as_tibble() %>%
    rename_with(~ "lo", matches("lower.CL|asymp.LCL")) %>%
    rename_with(~ "hi", matches("upper.CL|asymp.UCL")) %>%
    transmute(across(all_of(by)), contrast = str_remove_all(contrast, "[()]| - Control"),
              diff_pp = round(estimate * 100, 1),
              ci = sprintf("[%.1f, %.1f]", lo * 100, hi * 100),
              p = round(p.value, 3))
}

cat("\n== 14. By condition: frame − control (pp) within each third, behavior FE ==\n")
m_c <- glm(Commit ~ Condition_Frame * third + behavior, data = d_t, family = binomial)
pp_table(m_c, ~ Condition_Frame, by = "third") %>% print(n = 30)

cat("\n== 15. By activity: any frame − control (pp) within each third ==\n")
m_b <- glm(Commit ~ frame_any * third * behavior, data = d_t, family = binomial)
pp_table(m_b, ~ frame_any, by = c("behavior", "third")) %>% print(n = 30)

cat("\n== 16. Cell sizes (control / frames) ==\n")
d_t %>% count(behavior, third, frame_any) %>%
  pivot_wider(names_from = frame_any, values_from = n) %>% print(n = 30)
d_t %>% count(Condition_Frame, third) %>%
  pivot_wider(names_from = third, values_from = n) %>% print()
