# Data: Environmental Framing Experiment

The participant-level survey data are **not included** in this repository. De-identified data may be shared upon reasonable request to the corresponding author, subject to Duke University IRB Protocol `#2023-0119` and applicable privacy requirements.

To reproduce the pipeline locally:
1. Obtain the source `df.RData` file (containing object `df`) and place it at `data/private/df.RData` (or set `ENVFRAMING_RDATA=/path/to/df.RData`).
2. Knit [`scripts/01_cleaning.Rmd`](../scripts/01_cleaning.Rmd) to rebuild the analytic frame at `data/processed/df_trim.rds` ($N = 1,535$).

A synthetic stand-in for running the code is in [`synthetic/`](synthetic/README.md).

Neither participant-level `.RData`/`.xlsx` files nor generated `df_trim.rds` is tracked by Git.

## Sample and Exclusions

- **Raw completes (`df`):** 1,799 CloudResearch US adult participants (May 23–24, 2023), after filtering out Qualtrics preview responses and empty/test `workerId`s.
- **Excluded (264 participants, 14.67%):**
  - 243 had no eligible focal behavior under the sequential assignment rule (or reported that composting was unavailable in their community; $n = 147$).
  - 15 completed $< 50\%$ of the survey (`Progress < 50`).
  - 6 were flagged as Qualtrics RelevantID duplicates (`!is.na(Q_RelevantIDDuplicate)`).
- **Analytic sample (`df_trim`):** $N = 1,535$ (217–221 per condition).

## Focal Behaviors (`Condition`)

Assigned sequentially from baseline frequency ratings (first qualifying behavior):
1. `Meat` ($n = 426$): Red meat consumption "most of the time" or "always".
2. `Driving` ($n = 801$): Driving alone "most of the time" or "always".
3. `Water` ($n = 98$): Showers > 15 minutes "most of the time" or "always".
4. `Compost` ($n = 210$): Composting food waste "rarely" or "never".

## Experimental Conditions

- `Condition_Frame` (7 levels, reference = `Control`): `Control` ($n = 220$), `Individual + Numbers` ($n = 217$), `Individual + Equivalencies` ($n = 219$), `Collective + Numbers` ($n = 219$), `Collective + Equivalencies` ($n = 219$), `American Comparison + Numbers` ($n = 220$), `American Comparison + Equivalencies` ($n = 221$).
- `Condition_Ref` (4 levels, reference = `Control`): `Control`, `Individual Impact`, `Collective Impact`, `American Comparison`.
- `Condition_Num` (3 levels, reference = `Control`): `Control`, `Numbers` (pounds of CO₂), `Equivalencies` (gallons of gasoline).

## Key Analysis Variables (`df_trim`)

| Variable | Type / Scale | Description |
| :--- | :--- | :--- |
| `Condition` | Categorical | Focal behavior (`Compost`, `Driving`, `Meat`, `Water`) |
| `Condition_Frame` | Categorical | 7-level experimental condition (reference = `Control`) |
| `Change_Willing` | 1–5 | Attitude: willingness to change focal behavior in next month |
| `Change_Able` | 1–5 | Perceived behavioral control: ability to change focal behavior |
| `Change_Likely` | 1–5 | Behavioral intention: likelihood of changing focal behavior (primary) |
| `Commit` | 0 / 1 | Active commitment to reducing/changing focal behavior (primary) |
| `CCImportance` | 1–5 | Mean perceived climate-change importance across 6 community referents |
| `CCImportance_*` | 1–5 | Specific referents (`Celebrities`, `Neighbors`, `Family`, `Coworkers`, `Workplace`, `ShoppingPlaces`) |
| `Control_Environ` | 1–5 | Internal locus of control over the environment's future |
| `Income` | 1–6 | Household income bracket ($1 = <\$25\text{k}$ to $6 = \$150\text{k}+$; "Prefer not to say" coded `NA`) |
| `Age` | 6 categories | Self-reported age bracket (`18-24 years old` through `65+ years old`) |
| `GenderClean` | Categorical | Cleaned gender (`Female`, `Male`, `Other`) |
| `EducationClean` | 6 categories | Highest education level attained |
| `amount` | Numeric | Amount of the focal behavior: meat servings, miles driven alone, shower minutes, or share not composted |
| `amount_pct` | 0–1 | Percentile rank of `amount` within focal behavior (ties share the middle rank) |
| `third` | 3 levels | `Lightest`, `Middle`, `Heaviest`, cut from `amount_pct` at 1/3 and 2/3 |
| `amount_outlier` | TRUE/FALSE | `amount` more than 3 IQRs above the third quartile (flagged, not excluded) |

## Removed Identifiers

`01_cleaning.Rmd` drops `EndDate`, `IPAddress`, `RecipientLastName`, `RecipientFirstName`, `RecipientEmail`, `ExternalReference`, `LocationLatitude`, `LocationLongitude`, `UserLanguage`, RelevantID fraud/duplicate metadata, `assignmentId`, `hitId`, `City`, `State`, and open-ended `ResourcesDet_*` text.
