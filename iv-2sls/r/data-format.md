# IV/2SLS Data Format
Expected structure for Instrumental Variable analysis.

## Expected Columns
- `outcome_y`: Numeric continuous outcome.
- `treatment_D`: Endogenous variable (binary or continuous).
- `instrument_Z`: Instrument (Z).
- `exclusion_check_X`: Controls to ensure the exclusion restriction.
- `cluster_id`: ID for clustering SEs.

## Required Checks
1. **Relevance**: Correlation(Z, D) must be strong (First-stage F-stat > 10).
2. **Exogeneity/Balance**: Z should be unrelated to covariates X.
3. **Exclusion Restriction**: Z affects Y *only* through D (untestable, requires theory).

## Tools for Diagnostics
- `summary(ivreg)`: Provides first-stage diagnostics.
- `rdrobust` or `rddensity`: For RD-based instruments.
- Stock & Yogo (2005): Critical values for weak instruments.
