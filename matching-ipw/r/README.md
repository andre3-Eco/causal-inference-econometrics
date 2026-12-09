# Matching & IPW in R
Practical guide for propensity-score methods: Matching (Nearest Neighbor, ATT) and
Inverse Probability Weighting (IPW, ATE).

## Canonical Knowledge Bases
- Rosenbaum & Rubin (1983): "Central Role of the Propensity Score"
- Imbens & Rubin (2015): Causal Inference for Statistics (Ch. 12–14)
- Ho, Imai, King & Stuart (2007): "MatchIt"
- Greifer: WeightIt & cobalt package vignettes
- Stuart (2010): "Matching Methods for Causal Inference"

## Stack
- `MatchIt`: Nearest-neighbor and genetic matching.
- `WeightIt`: IPW with GLM, CBPS, entropy balancing.
- `cobalt`: Balance diagnostics, Love plots, SMD tables.
- `lmtest + sandwich`: HC/cluster robust SEs post-adjustment.
- `ggplot2`: Custom visualization.

## Local Files
- `data-format.md`: Required columns (treat, covariates, outcome).
- `01_basic.R`: IPW (ATE) + Matching (ATT) on Lalonde, Love plot, balance.
- `02_results_table.R`: ATT/ATE estimates + balance table export.
- `03_visualization.R`: Love plot, propensity density overlap, balance forest.