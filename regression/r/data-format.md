# Regression Data Format
Expected structure for causal regression analysis.

## Expected Columns
- `outcome_y`: Numeric continuous outcome.
- `treatment_D`: Binary (0/1) treatment indicator.
- `covariates_X`: Numeric or factor controls.
- `cluster_id`: Categorical identifier for clustering SEs.

## Contexts
- **Cross-section**: Single observation per unit.
- **Panel**: Multiple observations per unit over time.

## Real-world Data Examples
- `causaldata::CPS1985`
- `AER::Fertility`
- `causaldata::black_vote`
- `causaldata::gilens`

## Pre-flight Checklist
1. Check for missing values (`NA`).
2. Inspect outliers via boxplots.
3. Correlation heatmap of covariates.
4. VIF (Variance Inflation Factor) to check for multicollinearity.
