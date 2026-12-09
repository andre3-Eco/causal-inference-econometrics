# =============================================================================
# 01_basic.R — Regression Basics: OVB, Robust SE, and Fixed Effects
# =============================================================================
library(tidyverse)
library(fixest)
library(estimatr)

# ── Seção 1: Simulação de Dados ─────────────────────────────────────────────
# Y = 1 + 0.5*D + 0.3*X1 + 0.2*X2 + eps
set.seed(20240705)
n <- 1000
df <- tibble(
  id = 1:n,
  X1 = rnorm(n),
  X2 = rnorm(n),
  D  = rbinom(n, 1, 0.5) + 0.4 * X1 # D is correlated with X1 (Endogeneity)
) |> mutate(
  D = if_else(D > 1, 1, if_else(D < 0, 0, as.numeric(D))),
  Y = 1 + 0.5 * D + 0.3 * X1 + 0.2 * X2 + rnorm(n)
)

cat("\\n=== Seção 2: Regressão Simples (Viesada) ===\\n")
# Omitted Variable Bias (OVB) because X1 is omitted and correlated with D
mod_simple <- lm(Y ~ D, data = df)
print(summary(mod_simple))
cat("→ Note: The coefficient of D is biased away from 0.5 due to X1.\\n")

cat("\\n=== Seção 3: Regressão Completa (Unbiased) ===\\n")
mod_full <- lm(Y ~ D + X1 + X2, data = df)
print(summary(mod_full))
cat("→ Note: D coefficient now recovers the real ATE of 0.5.\\n")

cat("\\n=== Seção 4: Demonstração de OVB ===\\n")
# OVB formula: beta_simple = beta_full + gamma * delta
mod_X1_Y <- lm(X1 ~ D, data = df)
delta <- coef(mod_X1_Y)["X1"]
cat("→ Bias is proportional to the relationship between omitted vars and treatment.\\n")

cat("\\n=== Seção 5: Regressão Robusta (HC1) ===\\n")
mod_robust <- lm_robust(Y ~ D + X1 + X2, data = df, se_type = "HC1")
print(summary(mod_robust))

cat("\\n=== Seção 6: Fixed Effects (FE) ===\\n")
df <- df |> mutate(group = sample(1:20, n, replace = TRUE))
mod_fe <- feols(Y ~ D + X1 + X2 | group, data = df)
print(summary(mod_fe))
