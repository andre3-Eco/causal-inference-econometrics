# =============================================================================
# 02_results_table.R — Regression Comparison Table
# =============================================================================
library(tidyverse)
library(fixest)
library(estimatr)
library(modelsummary)

set.seed(20240705)
n <- 1000
df <- tibble(
  id = 1:n,
  X1 = rnorm(n), X2 = rnorm(n),
  D = rbinom(n, 1, 0.5) + 0.4 * X1
) |> mutate(
  D = if_else(D > 1, 1, if_else(D < 0, 0, as.numeric(D))),
  group = sample(1:20, n, replace = TRUE),
  Y = 1 + 0.5 * D + 0.3 * X1 + 0.2 * X2 + rnorm(n)
)

m1 <- lm(Y ~ D, data = df)
m2 <- lm(Y ~ D + X1, data = df)
m3 <- lm(Y ~ D + X1 + X2, data = df)
m4 <- lm_robust(Y ~ D + X1 + X2, data = df, se_type = "HC1")
m5 <- feols(Y ~ D + X1 + X2 | group, data = df)

models <- list(
  "Simple" = m1, 
  "+ X1" = m2, 
  "+ X1+X2" = m3, 
  "Robust" = m4, 
  "Cluster/FE" = m5
)

msummary(models, stars = TRUE, output = "results_regression.md")
msummary(models, stars = TRUE, output = "results_regression.tex")
msummary(models, stars = TRUE)
