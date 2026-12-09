# =============================================================================
# 02_results_table.R — DiD Results Table
# =============================================================================
library(tidyverse)
library(fixest)
library(modelsummary)

set.seed(20240705)
n_units <- 100
df <- expand.grid(id = 1:n_units, post = 0:1) |> 
  mutate(
    treat = if_else(id <= n_units/2, 1, 0),
    Y = 10 + 2*treat + 1*post + 0.5*(treat * post) + rnorm(n(), 0, 1),
    treat_post = treat * post
  )

m1 <- lm(Y ~ treat + post + treat_post, data = df)
m2 <- feols(Y ~ treat_post | id + post, data = df)

models <- list("OLS (with dummies)" = m1, "TWFE (fixest)" = m2)
msummary(models, stars = TRUE, output = "results_did.md")
msummary(models, stars = TRUE, output = "results_did.tex")
msummary(models, stars = TRUE)
