# Regression Discontinuity (RD) in R
Practical guide for analyzing discontinuities at a cutoff.

## Canonical Knowledge Bases
- Cattaneo-Titiunik Tutorials
- rdrobust R package vignettes (CRAN)
- Lee & Lemieux (2010): "Measuring the effect of an instrument"
- [[04_Literatura_e_Fichamentos/RDD/FICHAMENTO_Calonico_Cattaneo_Titiunik_2014_Robust_Data_Driven_Inference_RDD.md|Calonico-Cattaneo-Titiunik (2014)]]

## Stack
- `rdrobust`: The gold standard for sharp and fuzzy RD.
- `rddtools`: Local linear regression tools.
- `rddensity`: Density tests for manipulation.
- `ggplot2`: Bin-scatter plots.

## Local Files
- `data-format.md`: Running variable and cutoff specs.
- `01_basic.R`: Sharp RD simulation, rdrobust, and placebo tests.
- `02_results_table.R`: Sensitivity analysis (bandwidths).
- `03_visualization.R`: Bin-scatter and density plots.
