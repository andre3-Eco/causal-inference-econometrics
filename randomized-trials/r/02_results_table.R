# =============================================================================
# 02_results_table.R — RCT Results Table
# =============================================================================
library(tidyverse)
library(fixest)
library(estimatr)
library(modelsummary)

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

m1 <- difference_in_means(outcome_post ~ D, data = df)
m2 <- lm_robust(outcome_post ~ D + age + female + factor(education), data = df, se_type = "HC1")
m3 <- lm_robust(outcome_post ~ D + age + female + factor(education), data = df, clusters = id, se_type = "stata")
m4 <- lm_robust(outcome_post ~ D * female + age + factor(education), data = df, clusters = id, se_type = "stata")

models <- list("Diff-in-Means" = m1, "+ Controls" = m2, "+ Cluster SE" = m3, "+ Gender Int." = m4)
msummary(models, stars = TRUE, output = "results_ate.tex")
msummary(models, stars = TRUE, output = "results_ate.md")
msummary(models, stars = TRUE)
