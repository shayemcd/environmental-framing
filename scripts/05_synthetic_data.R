#############################################################
# 05_synthetic_data.R — synthetic stand-in for the private df_trim.rds
#
# Lets readers run the analysis code without participant data. The synthetic
# file does NOT reproduce the paper's estimates.
#
# Requires the private data/processed/df_trim.rds (authors only).
# Output: data/synthetic/df_trim_synthetic.rds (same 1,535 x 64 layout).
#############################################################

# Package versions pinned to CRAN as of 2026-12-10
Sys.setenv(TAR = "internal") # groundhog cannot unpack into "~" with system tar
options(repos = c(CRAN = "https://cloud.r-project.org"))
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(groundhog)
suppressPackageStartupMessages({
  groundhog.library(c("synthpop", "here", "dplyr"), "2026-12-10")
})
here::i_am("scripts/05_synthetic_data.R")

SEED <- 42
d <- dplyr::ungroup(readRDS(here("data", "processed", "df_trim.rds")))

# Never synthesized (returned as empty columns): identifiers, free text, dates,
# completion time and raw race checkboxes (no analysis uses the last two)
blank <- c(
  "ResponseId", "workerId", "FreeText_Engagement", "Gender_4_TEXT",
  "StartDate", "RecordedDate", "Duration (in seconds)", paste0("RaceEthn_", 1:5)
)
# Calculated columns: synthpop does not know coding rules, so rebuild them
recode <- c(
  Condition_Ref = "Condition_Frame", Condition_Num = "Condition_Frame",
  PolOrientation = "Political", GenderClean = "Gender",
  EducationClean = "Education", Income = "IncomeClean"
)
means <- list(
  CCImportance = paste0("CCImportance_", c(
    "Celebrities", "Neighbors", "Family", "Coworkers", "Workplace", "ShoppingPlaces"
  )),
  CCThreat = c("Global_Threat", "National_Threat", "Local_Threat", "Generations_Threat")
)
row_mean <- function(data, cols) {
  m <- rowMeans(as.data.frame(data)[cols], na.rm = TRUE)
  m[is.nan(m)] <- NA_real_
  unname(m)
}
# amount, thirds and outlier flag: same rules as 01_cleaning.Rmd
amount_cols <- c("amount", "amount_pct", "amount_outlier", "third")
add_amount <- function(data) {
  data %>%
    mutate(amount = case_when(
      Condition == "Meat"    ~ Meat_Servings,
      Condition == "Driving" ~ Drive_miles,
      Condition == "Water"   ~ Water_Time,
      Condition == "Compost" ~ 1 - Compost_Volume)) %>%
    group_by(Condition) %>%
    mutate(
      amount_pct = (rank(amount, ties.method = "average", na.last = "keep") - 0.5) / sum(!is.na(amount)),
      amount_outlier = Condition != "Compost" &
        amount > quantile(amount, .75, na.rm = TRUE) + 3 * IQR(amount, na.rm = TRUE)) %>%
    ungroup() %>%
    mutate(third = cut(amount_pct, c(-Inf, 1 / 3, 2 / 3, Inf), labels = c("Lightest", "Middle", "Heaviest")))
}
# Check the rebuilding rules against the real data before relying on them
stopifnot(isTRUE(all.equal(add_amount(d[setdiff(names(d), amount_cols)])[amount_cols], d[amount_cols],
                           check.attributes = FALSE)))
for (v in names(recode)) stopifnot(nrow(unique(d[c(recode[[v]], v)])) == length(unique(d[[recode[[v]]]])))
for (v in names(means)) stopifnot(isTRUE(all.equal(row_mean(d, means[[v]]), as.numeric(d[[v]]))))

x <- as.data.frame(d[setdiff(names(d), c(blank, names(recode), names(means), amount_cols))])
x[] <- lapply(x, function(v) {
  class(v) <- setdiff(class(v), "labelled")
  v
})
# Unusual driving distances could be traced to a person: round up to the next
# 10 miles and cap at 200 before synthesis, so no one-of-a-kind value is left
x$Drive_miles <- pmin(ceiling(x$Drive_miles / 10) * 10, 200)
stopifnot(all(table(x$Drive_miles) > 1))
# Randomized frame and assigned behaviour first, so every later column (including
# the frequency ratings that determine the behaviour) is predicted from them
x <- dplyr::relocate(x, Condition_Frame, Condition)

s <- syn(x, seed = SEED, print.flag = FALSE)

# A participant's assigned behaviour requires a qualifying rating on it. The
# trees miss this for a few rows, so redraw those ratings from real values
set.seed(SEED)
for (b in c("Meat", "Driving", "Water", "Compost")) {
  rating <- paste0(b, "_Likert")
  donors <- x[[rating]][x$Condition == b]
  bad <- which(s$syn$Condition == b & !s$syn[[rating]] %in% donors)
  s$syn[[rating]][bad] <- donors[sample.int(length(donors), length(bad), replace = TRUE)]
  stopifnot(all(s$syn[[rating]][s$syn$Condition == b] %in% donors))
}

out <- s$syn
for (v in names(recode)) out[[v]] <- d[[v]][match(out[[recode[[v]]]], d[[recode[[v]]]])]
for (v in names(means)) out[[v]] <- row_mean(out, means[[v]])
out[amount_cols] <- add_amount(out)[amount_cols]
out[blank] <- d[rep(NA_integer_, nrow(d)), blank]
out <- dplyr::as_tibble(out[names(d)])

# Disclosure check: no synthetic record may copy a real one
dup <- replicated.uniques(s, x)$res_tab
print(dup)
stopifnot(
  identical(names(out), names(d)),
  nrow(out) == nrow(d),
  all(vapply(out[blank], function(v) all(is.na(v)), logical(1))),
  dup["Replicated uniques", "Number"] == 0
)

# Marks the file so scripts can skip checks that only hold for the real data
attr(out, "synthetic") <- TRUE
dir.create(here("data", "synthetic"), showWarnings = FALSE)
saveRDS(out, here("data", "synthetic", "df_trim_synthetic.rds"))
cat("Wrote data/synthetic/df_trim_synthetic.rds:", nrow(out), "rows,", ncol(out), "columns\n")
