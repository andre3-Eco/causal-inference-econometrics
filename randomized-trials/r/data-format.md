---
title: "Data format for RCT analysis"
tags: [r, data-format, rct]
---

# Data format for RCT analysis

The minimum an RCT dataset needs for analysis, and what each variable is for.

## Expected columns

### Treatment / assignment
| Variable | Type | Description |
|---|---|---|
| `unit_id` | character/integer | Unique identifier of individual (or cluster_unit) |
| `treatment_assignment` | 0/1 | What the randomizer assigned (this is **Z**, not **D**) |
| `treatment_status` | 0/1 | Whether they actually took up/treatment delivered (**D**). May differ from assignment (non-compliance). |
| `assignment_prob` | numeric | Probability of being assigned to treatment (always 0.5 in 50/50 trials; sometimes 0.3, 0.7) |

### Outcomes
| Variable | Type | Description |
|---|---|---|
| `outcome_post` | numeric | Outcome measured **after** randomization |
| `outcome_baseline` | numeric | Outcome measured **before** (for paired designs) |

### Baseline covariates
Most analysis introduces controls `X` to improve precision:
- Demographics: `age`, `gender`, `education`
- Pre-treatment values of the outcome or related ones
- Geographic strata: `region`, `country`, `district`
- Cluster info: `cluster_id` (e.g. village / school)

## Types of unit data

### Individual-level
```
unit_id, treatment_assignment (Z), treatment_status (D), outcome_post (Y), X variables
```

### Cluster-level
If randomization is at the cluster (village), then `cluster_id` is the unit and we still include individual observations for outcomes. Essential for cluster-robust standard errors.

## Real-world data sources (where to obtain RCT data)

| Package / Source | Description |
|---|---|
| `AER::RandHIE` | RAND Health Insurance Experiment (subset) |
| `causaldata::black_vote` | Social-pressure voter RCT data |
| `causaldata::STAR_Students` | Project STAR class-size RCT |
| `causaldata::Enos_Railway_Recovery_2` | Railway placement for survey RCT |
| J-PAL / IPA / EGAP datapoints | Variable; download per paper |

## How to load common data sources

```r
# causaldata R package (Vincent Arel-Bundock, AEA registry)
remotes::install_github("NickCH-K/causaldata")
library(causaldata)
df_black <- causaldata::black_vote
df_star  <- causaldata::STAR_Students
```

## Pre-flight checklist before running an RCT analysis

1. **Column names match the conventions** above (or your dictionary).
2. **Treatment assignment column is binary 0/1**.
3. **Assignment was truly random** — verify with `table(df$treatment_assignment)` is roughly 50/50 (or expected ratio).
4. **`cluster_id` exists if randomization was clustered**.
5. **Outcome exists and has reasonable distribution** — check `summary(outcome_post)`.
6. **Missing data rule**: How is missingness coded? `-99`? `NA`?

## Tip: Always run `dplyr::count()` first to check N's

```r
df |> count(treatment_assignment, treatment_status)
```
