# RD Design Data Format
Expected structure for RD analysis.

## Expected Columns
- `running_var`: The continuous variable determining treatment (R).
- `outcome_y`: Numeric continuous outcome (Y).
- `treatment_D`: Binary indicator (1 if R >= cutoff).
- `cutoff`: The value at which treatment status changes (X_c).
- `covariates`: Controls to improve precision.

## Required Tests
1. **Manipulation Test**: Check if there is a "jump" in the density of the running variable at the cutoff (`rddensity`).
2. **Covariate Balance**: Verify that covariates are continuous at the cutoff.
3. **Bandwidth Sensitivity**: Test if the result holds across different bandwidths.

## Real-world Data Examples
- `causaldata::STAR`
- `causaldata::close_elections`
