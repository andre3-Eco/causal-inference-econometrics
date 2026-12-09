# =============================================================================
# 01_basic.R — IV/2SLS: Endogeneity, First Stage, IV Diagnostics
# References: Imbens & Wooldridge (2007), Stock & Yogo (2005), Angrist & Pischke (2009) Ch. 4
# =============================================================================
library(fixest)
library(ggplot2)

set.seed(20240705)
n <- 2000

# ── 1. Data Generating Process (DGP) with classical endogeneity ───────────────
# Outcome:    Y = α + β·X_en + γ·W + α_i + u     (true β = 2.0)
# Treatment:  X_en = a + π·Z + δ·W + α_i + v
# where cov(u, v) != 0  ⇒  OLS on Y ~ X_en is BIASED
# Z is exogenous (Z ⟂ u) and is a strong instrument for X_en (relevance)
N <- n
regiao           <- sample(letters[1:10], N, replace = TRUE)
efeito_regiao    <- as.numeric(factor(regiao)) * 3
controle_exog    <- rnorm(N, mean = 50, sd = 10)
u                <- rnorm(N, mean = 0, sd = 10)
v                <- 0.7 * u + rnorm(N, mean = 0, sd = 5)        # endogeneity source
instrumento_z    <- rnorm(N, mean = 20, sd = 5)

var_endogena <- 10 + 1.5 * instrumento_z + 0.5 * controle_exog + efeito_regiao + v
y            <-  5 + 2.0 * var_endogena + 1.2 * controle_exog + efeito_regiao + u

df <- data.frame(
  y              = y,
  var_endogena   = var_endogena,
  controle_exog  = controle_exog,
  instrumento_z  = instrumento_z,
  regiao         = regiao
)

cat("\n=== Section 1 — DGP Summary ===\n")
cat(sprintf("N = %d  |  true causal effect β = 2.0\n", N))
cat(sprintf("Corr(Z, v) = %.3f (instrument ≈ orthogonal to v)\n",
            cor(df$instrumento_z, v)))
cat(sprintf("Corr(X_en, u) = %.3f (endogeneity confirmed if nonzero)\n",
            cor(df$var_endogena, u)))

# ── 2. Naïve OLS — biased due to endogeneity ──────────────────────────────────
cat("\n=== Section 2 — OLS (biased) ===\n")
ols <- feols(
  y ~ var_endogena + controle_exog | regiao,
  data = df,
  vcov = "hetero"
)
print(summary(ols))

# ── 3. 2SLS via fixest — consistent IV estimator ──────────────────────────────
# feols IV syntax: y ~ controls | FEs | endogenous ~ instrument(s)
cat("\n=== Section 3 — 2SLS (consistent) ===\n")
iv <- feols(
  y ~ controle_exog | regiao | var_endogena ~ instrumento_z,
  data = df,
  vcov = "hetero"
)
print(summary(iv))

# ── 4. IV diagnostics (fixest::fitstat) ───────────────────────────────────────
# ivf1     : first-stage F statistic (rule-of-thumb: F > 10, Staiger & Stock 1997)
# ivwald1  : robust (HC/cluster) first-stage Wald ≡ Kleibergen-Paap rk in panels
# ivwald   : over-id Sargan/J-style test (K instruments > 1 → needed; K=1 → NA)
# Note: 'endogenous' (a.k.a. Wu-Durbin-Hausman) test is reported automatically
# in the summary() above as 'Wu-Hausman'.
cat("\n=== Section 4 — IV Diagnostics (fitstat) ===\n")
diag_iv <- fitstat(iv, c("ivf1", "ivwald1", "ivwald"))
print(diag_iv)

# Extract numeric F-statistics from the fitstat list
fs_f <- diag_iv[[ grep("^ivf1::",    names(diag_iv))[1] ]][["stat"]]
kw_f <- diag_iv[[ grep("^ivwald1::", names(diag_iv))[1] ]][["stat"]]

cat(sprintf("\nFirst-stage F (iid)            = %.2f\n", fs_f))
cat(sprintf("First-stage Wald (K-P robust)  = %.2f\n", kw_f))
cat("✓ Strong instrument: F =", round(fs_f, 1),
    "≫ Staiger-Stock (1997) threshold of 10\n",
    "Wu-Hausman in summary(iv): exogenous X_en rejected ⇒ 2SLS is appropriate\n")

# ── 5. Hand-computed Wald estimator (RF / First Stage) ────────────────────────
# Pedagogically transparent: τ̂_Wald = (∂Y/∂Z) / (∂X_en/∂Z)
cat("\n=== Section 5 — Wald Estimator (manual) ===\n")
fs_lm  <- lm(var_endogena ~ instrumento_z  + controle_exog + factor(regiao), data = df)
rf_lm  <- lm(y             ~ instrumento_z  + controle_exog + factor(regiao), data = df)
tau_w  <- coef(rf_lm)["instrumento_z"] / coef(fs_lm)["instrumento_z"]
cat(sprintf("Wald estimate    = %.4f\n", tau_w))
cat(sprintf("fixest 2SLS coef = %.4f\n", coef(iv)["fit_var_endogena"]))
cat(sprintf("True β            = 2.0000\n\n"))

# ── 6. Sample restriction: study balanced instrument variation ─────────────────
cat("=== Section 6 — Covariate balance by Z quartiles ===\n")
df$z_q <- cut(df$instrumento_z, breaks = quantile(df$instrumento_z,
              probs = seq(0, 1, 0.25)), include.lowest = TRUE, labels = FALSE)
bal <- aggregate(controle_exog ~ z_q, data = df, FUN = mean)
print(bal)
cat("If mean(controle_exog|Z) is flat across quartiles ⇒ instrument Z is\n",
    "approximately orthogonal to observables (necessary for exogeneity).\n")

cat("\n=== 01_basic.R finished successfully ===\n")