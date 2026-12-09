# Difference-in-Differences (DiD) in R
Practical guide for causal inference using the DiD framework.

## Canonical Knowledge Bases
- Cunningham Mixtape: Chapter 9
- [[04_Literatura_e_Fichamentos/DiD/FICHAMENTO_Goodman_Bacon_2021_Difference_in_Differences_Variation_in_Treatment_Timing.md|Goodman-Bacon (2021)]]: "Difference-in-differences with varied treatment timing"
- [[04_Literatura_e_Fichamentos/DiD/FICHAMENTO_Callaway_SantAnna_2021_DiD_Multiple_Time_Periods.md|Callaway & Sant'Anna (2021)]]: `did` package
- [[04_Literatura_e_Fichamentos/DiD/FICHAMENTO_Sun_Abraham_2021_Estimating_Dynamic_Treatment_Effects.md|Sun & Abraham (2021)]]: Event study correction

## Stack
- `fixest`: The gold standard for TWFE and event studies via `feols`.
- `did`: Implementation of Callaway & Sant'Anna (CS) for staggered adoption.
- `modelsummary`: Table generation.
- `ggplot2`: Evolution and event-study plots.

## Local Files
- `data-format.md`: Panel and cross-section specifications.
- `01_basic.R`: 2x2 DiD, TWFE, and Parallel Trends.
- `02_results_table.R`: Comparison of DiD estimators.
- `03_visualization.R`: Evolution and event-study plots.
