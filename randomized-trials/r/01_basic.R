# =============================================================================
# 01_basic.R — Randomized Trials: ITT, TOT, Balance Checks
# =============================================================================
library(tidyverse)
library(fixest)
library(estimatr)
library(modelsummary)
library(ggplot2)
library(broom)

set.seed(20240705)
n <- 1000
df <- tibble(
  id        = 1:n,
  Z         = sample(0:3, n, replace = TRUE, prob = rep(0.25, 4)),
  age       = round(rnorm(n, mean = 35, sd = 10)),
  female    = rbinom(n, 1, 0.52),
  education = sample(1:4, n, replace = TRUE, prob = c(0.15, 0.35, 0.30, 0.20)),
  baseline  = rnorm(n, mean = 3, sd = 0.8),
  compliance = case_when(Z == 0 ~ 1, TRUE  ~ rbinom(n, 1, 0.85)),
  D         = if_else(Z == 0, 0, as.numeric(Z > 0 & compliance == 1)),
  outcome_post = baseline + 0.5 * D + 0.1 * age + 0.3 * female + rnorm(n, 0, 0.5)
)

cat("\\n=== Balance Check ===\\n")
covariates <- c("age", "female", "education", "baseline")
for (cov in covariates) {
  print(summary(feols(as.formula(paste(cov, "~ factor(Z)")), data = df, vcov = "iid")))
}

cat("\\n=== ATE Diff-in-Means ===\\n")
print(difference_in_means(outcome_post ~ D, data = df))

cat("\\n=== ITT Regression ===\\n")
df <- df |> mutate(Z_bin = if_else(Z > 0, 1, 0))
print(summary(feols(outcome_post ~ Z_bin, data = df, vcov = ~id)))

cat("\\n=== ITT with Controls ===\\n")
print(summary(feols(outcome_post ~ Z_bin + age + female + factor(education), data = df, vcov = ~id)))

cat("\\n=== LATE/TOT (IV) ===\\n")
print(summary(feols(outcome_post ~ 1 | D ~ Z_bin, data = df, vcov = ~id)))
