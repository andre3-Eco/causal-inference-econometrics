# Instrumental Variables / 2SLS in R
Practical guide for dealing with endogeneity using IV.

## Canonical Knowledge Bases
- Cunningham Mixtape: Chapters 5-6
- Imai: estimatr docs
- AER: `ivreg` documentation
- Foast: Applied Statistics

## Stack
- `AER::ivreg`: Standard 2SLS.
- `fixest::feols`: Fast IV (two-stage) with the `|` syntax.
- `estimatr::iv_robust`: Robust standard errors for IV.
- `modelsummary`: Table generation.

## Local Files
- `data-format.md`: Instrument and relevance specifications.
- `01_basic.R`: DGP, OLS vs 2SLS, Wald Estimator.
- `02_results_table.R`: Comparison of OLS, 2SLS, and Diagnostics.
- `03_visualization.R`: First-stage and Reduced-form plots.
