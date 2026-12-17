#############################################################
# 04a_supplement_tables.R — Appendix C & D Word tables for the R1 revision (E&B-26-0394)
#
#   Table C.1   H1 main effects: EMMs and contrasts vs. control (Dunnett-adjusted)
#   Table C.7   Focal-behavior robustness of the H1 effect (R1.4)
#   Table D.1   Red-meat subgroup: each frame vs. control (exploratory, uncorrected)
#   Table D.4   Frame − control by amount of focal behavior (exploratory, uncorrected)
#   Table C.5   Exploratory 3 x 2 interaction & within-referent contrasts (uncorrected)
#
# All models use HC1 robust standard errors, as in the manuscript.
# Output: results/TableC1_H1_emmeans.docx, TableC7_focal_behavior_robustness.docx,
#         TableD1_meat_subgroup.docx, TableD4_heavy_users.docx,
#         TableC5_3x2_format_by_referent.docx
#         results/tables/table_heavy_users_by_condition.csv
#############################################################

# Package versions pinned to CRAN as of 2026-12-10
Sys.setenv(TAR = "internal") # groundhog cannot unpack into "~" with system tar
options(repos = c(CRAN = "https://cloud.r-project.org"))
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(groundhog)
groundhog.library(c("tidyverse", "sandwich", "lmtest", "emmeans", "flextable", "here"), "2026-12-10")

local({
  target <- "scripts/04a_supplement_tables.R"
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

dir.create(here("results", "tables"), recursive = TRUE, showWarnings = FALSE)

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
d <- df_trim %>%
  ungroup() %>%
  mutate(Condition_Frame = relevel(factor(Condition_Frame), ref = "Control"))

frames <- setdiff(levels(d$Condition_Frame), "Control")
fmt_p  <- function(p) if_else(p < .001, "< .001", sub("^0", "", sprintf("%.3f", p)))
fmt_ci <- function(lo, hi) sprintf("[%.2f, %.2f]", lo, hi)

# supplement style: Garamond 9 pt, APA rules
style_table <- function(ft, note) {
  ft %>%
    add_footer_lines(note) %>%
    font(fontname = "Garamond", part = "all") %>%
    fontsize(size = 9, part = "all") %>%
    bold(part = "header") %>%
    border_remove() %>%
    hline_top(border = officer::fp_border(width = 0.75), part = "header") %>%
    hline_bottom(border = officer::fp_border(width = 0.75), part = "header") %>%
    hline_bottom(border = officer::fp_border(width = 0.75), part = "body") %>%
    align(j = -1, align = "center", part = "all") %>%
    align(part = "footer", align = "left") %>%
    padding(padding = 2, part = "all") %>%
    set_table_properties(layout = "autofit", width = 1)   # Word sizes columns (avoids font measuring)
}

robust_rows <- function(m, logit = FALSE) {
  V  <- vcovHC(m, type = "HC1")
  ct <- coeftest(m, vcov. = V)
  ci <- coefci(m, vcov. = V)
  k  <- paste0("Condition_Frame", frames)
  tibble(Frame = frames, est = ct[k, 1], se = ct[k, 2], stat = ct[k, 3], p = ct[k, 4],
         lo = ci[k, 1], hi = ci[k, 2]) %>%
    mutate(across(c(est, lo, hi), ~ if (logit) exp(.x) else .x))
}

# ---- Table C.1: H1 main effects (EMMs + Dunnett contrasts) --------------------
h1_outcomes <- c("Willingness (1–5)" = "Change_Willing",
                 "Ability (1–5)" = "Change_Able",
                 "Likelihood (1–5)" = "Change_Likely",
                 "Commitment (% / OR)" = "Commit")
c1 <- bind_rows(lapply(names(h1_outcomes), function(out_lab) {
  y <- h1_outcomes[[out_lab]]
  is_logit <- y == "Commit"
  m <- if (is_logit) glm(as.formula(paste(y, "~ Condition_Frame")), data = d, family = binomial)
       else lm(as.formula(paste(y, "~ Condition_Frame")), data = d)
  em <- emmeans(m, ~ Condition_Frame, vcov. = vcovHC(m, type = "HC1"))
  em_df <- summary(em, type = "response") %>% as_tibble() %>%
    rename_with(~ "em_est", matches("^(emmean|prob)$")) %>%
    rename_with(~ "em_lo", matches("^(lower\\.CL|asymp\\.LCL)$")) %>%
    rename_with(~ "em_hi", matches("^(upper\\.CL|asymp\\.UCL)$")) %>%
    mutate(Condition = as.character(Condition_Frame))
  r <- robust_rows(m, logit = is_logit)
  dn <- summary(contrast(em, "trt.vs.ctrl", ref = 1, adjust = "dunnettx"))
  r$p_dunnett <- dn$p.value
  em_df %>%
    left_join(r, by = c("Condition" = "Frame")) %>%
    transmute(
      Outcome = out_lab,
      Condition,
      `EMM [95% CI]` = if (is_logit) {
        sprintf("%.1f%% [%.1f%%, %.1f%%]", em_est * 100, em_lo * 100, em_hi * 100)
      } else {
        sprintf("%.2f [%.2f, %.2f]", em_est, em_lo, em_hi)
      },
      `Contrast vs. Control [95% CI]` = if (is_logit) {
        if_else(Condition == "Control", "Reference", sprintf("OR = %.2f %s", est, fmt_ci(lo, hi)))
      } else {
        if_else(Condition == "Control", "Reference", sprintf("%+.2f %s", est, fmt_ci(lo, hi)))
      },
      `p (raw)` = if_else(is.na(p), "\u2014", fmt_p(p)),
      `p (Dunnett)` = if_else(is.na(p_dunnett), "\u2014", fmt_p(p_dunnett))
    )
}))
print(c1)
flextable(c1) %>%
  merge_v(j = "Outcome") %>%
  valign(valign = "top") %>%
  style_table(paste0("Note. Unadjusted H1 main-effects models across all seven randomized conditions and four outcomes (N = ", nrow(d),
                     "). Willingness, Ability, and Likelihood (1–5) are estimated from OLS models (b); Commitment (0/1) shows predicted percentages ",
                     "(EMM) and logistic odds ratios (OR) vs. control. 95% CIs and p-values use HC1 robust standard errors; p (Dunnett) adjusts for the six ",
                     "comparisons with control within each outcome.")) %>%
  save_as_docx(path = here("results", "TableC1_H1_emmeans.docx"))

# ---- Table D.1: red-meat subgroup (exploratory) -------------------------------
meat <- filter(d, Condition == "Meat")
lik <- robust_rows(lm(Change_Likely ~ Condition_Frame, data = meat))
com <- robust_rows(glm(Commit ~ Condition_Frame, data = meat, family = binomial), logit = TRUE)
lik$p_holm <- p.adjust(lik$p, method = "holm")
com$p_holm <- p.adjust(com$p, method = "holm")

c11 <- tibble(Frame = frames,
              `Likelihood b (SE)` = sprintf("%.2f (%.2f)", lik$est, lik$se),
              `Likelihood 95% CI` = fmt_ci(lik$lo, lik$hi),
              `Likelihood p` = fmt_p(lik$p),
              `Commitment OR` = sprintf("%.2f", com$est),
              `Commitment 95% CI` = fmt_ci(com$lo, com$hi),
              `Commitment p` = fmt_p(com$p))
print(c11)
flextable(c11) %>%
  style_table(paste0("Note. Participants whose focal behavior was red meat consumption (N = ", nrow(meat),
                     "). Each frame is compared with the control condition. Likelihood: OLS; commitment: logistic regression. ",
                     "95% CIs and p-values use HC1 robust standard errors. Exploratory subgroup analysis (unadjusted p-values).")) %>%
  save_as_docx(path = here("results", "TableD1_meat_subgroup.docx"))

# ---- Table C.7: focal-behavior robustness of H1 --------------------------------
h1 <- function(dat, rhs, label) {
  pick <- function(m, logit) {
    r <- robust_rows(m, logit) %>% filter(Frame == "American Comparison + Equivalencies")
    r
  }
  l <- pick(lm(as.formula(paste("Change_Likely ~", rhs)), data = dat), FALSE)
  c <- pick(glm(as.formula(paste("Commit ~", rhs)), data = dat, family = binomial), TRUE)
  tibble(Specification = label, N = nrow(dat),
         `Likelihood b [95% CI]` = sprintf("%.2f %s", l$est, fmt_ci(l$lo, l$hi)), `Likelihood p` = l$p,
         `Commitment OR [95% CI]` = sprintf("%.2f %s", c$est, fmt_ci(c$lo, c$hi)), `Commitment p` = c$p)
}
c12 <- bind_rows(
  h1(d, "Condition_Frame", "Main model (as reported)"),
  h1(d, "Condition_Frame + Condition", "Adding focal-behavior fixed effects"),
  h1(filter(d, Condition != "Driving"), "Condition_Frame + Condition", "Excluding driving participants"),
  h1(filter(d, Condition == "Driving"), "Condition_Frame", "Driving participants only")) %>%
  mutate(`Likelihood Holm p` = fmt_p(p.adjust(`Likelihood p`, method = "holm")),
         `Commitment Holm p` = fmt_p(p.adjust(`Commitment p`, method = "holm")),
         `Likelihood p` = fmt_p(`Likelihood p`),
         `Commitment p` = fmt_p(`Commitment p`))
print(c12)
flextable(c12) %>%
  style_table(paste("Note. Effect of the social comparison (American comparison) and equivalencies frame relative to control.",
                    "Likelihood: OLS; commitment: logistic regression; HC1 robust standard errors.",
                    "Focal behavior was assigned by a fixed rule (red meat, then driving alone, then long showers, then composting), so it could not be randomized.")) %>%
  save_as_docx(path = here("results", "TableC7_focal_behavior_robustness.docx"))

# ---- Table D.4: frame − control by amount of focal behavior (exploratory) ------
amt <- d %>%
  mutate(behavior = factor(Condition),
         amount = case_when(behavior == "Meat"    ~ Meat_Servings,
                            behavior == "Driving" ~ Drive_miles,
                            behavior == "Water"   ~ Water_Time,
                            behavior == "Compost" ~ 1 - Compost_Volume),
         any_frame = factor(if_else(Condition_Frame == "Control", "Control", "Any frame"),
                            levels = c("Control", "Any frame"))) %>%
  filter(!is.na(amount)) %>%
  group_by(behavior) %>%
  mutate(pct = (rank(amount, ties.method = "average") - 0.5) / n()) %>%   # mid-rank percentile
  ungroup() %>%
  mutate(third = cut(pct, c(-Inf, 1/3, 2/3, Inf), labels = c("Lightest third", "Middle third", "Heaviest third")))

pp <- function(m, spec) {
  emmeans(m, spec, by = "third", vcov. = vcovHC(m, type = "HC1"), regrid = "response") %>%
    contrast("trt.vs.ctrl", adjust = "none") %>%
    summary(infer = TRUE) %>%
    as_tibble() %>%
    rename_with(~ "lo", matches("lower.CL|asymp.LCL")) %>%
    rename_with(~ "hi", matches("upper.CL|asymp.UCL")) %>%
    transmute(Frame = str_remove_all(contrast, "[()]| - Control"), third,
              estimate = estimate * 100, lo = lo * 100, hi = hi * 100, p_raw = p.value)
}
m_pool <- glm(Commit ~ any_frame * third + behavior, data = amt, family = binomial)
m_cond <- glm(Commit ~ Condition_Frame * third + behavior, data = amt, family = binomial)
c13_long <- bind_rows(
  pp(m_pool, ~ any_frame) %>% mutate(Frame = "All six frames (pooled)", family = "pooled frame by third"),
  pp(m_cond, ~ Condition_Frame) %>% mutate(family = "six frames by three thirds")
) %>%
  group_by(family) %>% mutate(p_holm = p.adjust(p_raw, method = "holm")) %>% ungroup() %>%
  mutate(cell = sprintf("%+.1f [%.1f, %.1f]%s", estimate, lo, hi,
                        case_when(p_raw < .001 ~ "***", p_raw < .01 ~ "**", p_raw < .05 ~ "*", TRUE ~ "")))
write.csv(c13_long, here("results", "tables", "table_heavy_users_by_condition.csv"), row.names = FALSE)
c13 <- c13_long %>% select(Frame, third, cell) %>%
  pivot_wider(names_from = third, values_from = cell)
ctrl_n <- amt %>% filter(any_frame == "Control") %>% count(third)
print(c13)
# non-composters all tie, so their mid-rank decides which third composting lands in
n_comp <- sum(amt$behavior == "Compost")
n_none <- sum(amt$behavior == "Compost" & amt$amount == 1)
stopifnot(all(amt$third[amt$behavior == "Compost" & amt$amount == 1] == "Middle third"))
flextable(c13) %>%
  style_table(paste0("Note. Difference in the percentage committing (frame − control, percentage points) with 95% CIs, ",
                     "from logistic models with a frame × third interaction and focal-behavior fixed effects (HC1 robust standard errors). ",
                     "Thirds rank each participant's self-reported amount of their focal behavior (weekly miles driven alone, weekly red-meat servings, ",
                     "minutes per shower, or share of food waste not composted) within that behavior, using mid-ranks for ties. ",
                     "Composting has no heaviest third: the ", n_none, " of ", n_comp, " composting participants who composted nothing ",
                     "share one mid-rank below the two-thirds cutoff and are counted in the middle third, and the other ", n_comp - n_none, " in the lightest. ",
                     "Control n per third: ", paste(ctrl_n$n, collapse = ", "), ". N = ", nrow(amt), ". ",
                     "Stars show unadjusted p-values (* p < .05, ** p < .01, *** p < .001); exploratory, not preregistered.")) %>%
  save_as_docx(path = here("results", "TableD4_heavy_users.docx"))

# ---- Table C.5: exploratory 3 x 2 interaction & within-referent contrasts ------
d6 <- d %>%
  filter(Condition_Frame != "Control") %>%
  mutate(
    Condition_Ref = droplevels(factor(Condition_Ref)),
    Condition_Num = droplevels(factor(Condition_Num))
  )

d5_specs <- list(
  list(y = "Change_Willing", label = "Willingness (1–5)", logit = FALSE),
  list(y = "Change_Able",    label = "Ability (1–5)",     logit = FALSE),
  list(y = "Change_Likely",  label = "Likelihood (1–5)",  logit = FALSE),
  list(y = "Commit",         label = "Commitment (pp)",   logit = TRUE)
)

d5_tbl <- bind_rows(lapply(d5_specs, function(sp) {
  m_add <- if (sp$logit) glm(reformulate("Condition_Ref + Condition_Num", sp$y), d6, family = binomial())
           else lm(reformulate("Condition_Ref + Condition_Num", sp$y), d6)
  m_int <- if (sp$logit) glm(reformulate("Condition_Ref * Condition_Num", sp$y), d6, family = binomial())
           else lm(reformulate("Condition_Ref * Condition_Num", sp$y), d6)
  V <- vcovHC(m_int, type = "HC1")
  wt <- lmtest::waldtest(m_add, m_int, vcov = V)
  omni <- tibble(
    Outcome = sp$label,
    `Comparison / Omnibus Test` = sprintf("3 × 2 Interaction, F(%d, %d)", as.integer(wt$Df[2]), as.integer(wt$Res.Df[2])),
    `Estimate [95% CI]` = sprintf("F = %.2f", as.numeric(wt$F[2])),
    `p` = fmt_p(as.numeric(wt$`Pr(>F)`[2]))
  )
  em <- emmeans(m_int, ~ Condition_Num | Condition_Ref, vcov. = V,
                regrid = if (sp$logit) "response" else "none")
  ct <- summary(contrast(em, list("Equivalencies - Numbers" = c(1, -1)), adjust = "none"), infer = TRUE) %>%
    as_tibble() %>%
    rename_with(~ "lo", matches("lower\\.CL|asymp\\.LCL")) %>%
    rename_with(~ "hi", matches("upper\\.CL|asymp\\.UCL"))
  mult <- if (sp$logit) 100 else 1
  est_str <- if (sp$logit) sprintf("%+.1f [%.1f, %.1f]", ct$estimate * mult, ct$lo * mult, ct$hi * mult)
             else sprintf("%+.2f [%.2f, %.2f]", ct$estimate, ct$lo, ct$hi)
  con <- tibble(
    Outcome = sp$label,
    `Comparison / Omnibus Test` = paste0(ct$Condition_Ref, ": Equivalencies − Numbers"),
    `Estimate [95% CI]` = est_str,
    `p` = fmt_p(ct$p.value)
  )
  # group-based (American + Collective) vs. individual; grouping chosen post hoc
  em_cells <- emmeans(m_int, ~ Condition_Num * Condition_Ref, vcov. = V,
                      regrid = if (sp$logit) "response" else "none")
  g <- as.data.frame(em_cells)
  s <- ifelse(g$Condition_Num == "Equivalencies", 1, -1)
  am <- g$Condition_Ref == "American Comparison"
  co <- g$Condition_Ref == "Collective Impact"
  ind <- g$Condition_Ref == "Individual Impact"
  gt <- summary(contrast(em_cells, list(
    "Group-based (American and Collective): Equivalencies − Numbers" = s * ifelse(ind, 0, 0.5),
    "Difference: Group-based − Individual" = s * ifelse(ind, -1, 0.5),
    "Difference: American − Collective" = s * (am - co)
  ), adjust = "none"), infer = TRUE) %>%
    as_tibble() %>%
    rename_with(~ "lo", matches("lower\\.CL|asymp\\.LCL")) %>%
    rename_with(~ "hi", matches("upper\\.CL|asymp\\.UCL"))
  grp <- tibble(
    Outcome = sp$label,
    `Comparison / Omnibus Test` = as.character(gt$contrast),
    `Estimate [95% CI]` = if (sp$logit) sprintf("%+.1f [%.1f, %.1f]", gt$estimate * mult, gt$lo * mult, gt$hi * mult)
                          else sprintf("%+.2f [%.2f, %.2f]", gt$estimate, gt$lo, gt$hi),
    `p` = fmt_p(gt$p.value)
  )
  bind_rows(omni, con, grp)
}))
print(as.data.frame(d5_tbl))   # data.frame print so p values are not truncated
flextable(d5_tbl) %>%
  merge_v(j = "Outcome") %>%
  valign(valign = "top") %>%
  style_table(paste0("Note. Exploratory 3 × 2 factorial models across the six framed conditions (excluding control; N = ", nrow(d6),
                     "). Omnibus interaction tests use HC1 robust Wald F-tests comparing Condition_Ref * Condition_Num against ",
                     "Condition_Ref + Condition_Num. Within-referent contrasts show Equivalencies minus Numbers (unadjusted HC1 ",
                     "simple effects: OLS b on the 1–5 scale for willingness, ability, and likelihood; percentage-point difference ",
                     "on the probability scale for commitment). Group-based rows weight American Comparison and Collective Impact equally; ",
                     "each Difference row is a single-df interaction contrast between format effects. The group-based versus individual ",
                     "grouping was chosen after inspecting the within-referent results. Exploratory, not preregistered (unadjusted p-values).")) %>%
  save_as_docx(path = here("results", "TableC5_3x2_format_by_referent.docx"))
