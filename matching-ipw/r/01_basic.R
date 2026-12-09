# =============================================================================
# 01_basic.R — Matching & IPW: Lalonde data, ATT/ATE, balance diagnostics
# References: Rosenbaum & Rubin (1983), Imbens & Rubin (2015), Greifer (cobalt)
# =============================================================================
library(MatchIt)
library(WeightIt)
library(cobalt)
library(lmtest)
library(sandwich)
library(ggplot2)

data("lalonde", package = "cobalt")

# ── 1. Raw imbalance (before any adjustment) ───────────────────────────────────
cat("\n=== Section 1: Pre-adjustment Balance ===\n")
covs <- c("age", "educ", "race", "married", "nodegree", "re74", "re75")
pre_bal <- bal.tab(treat ~ ., data = lalonde[, c("treat", covs)],
                   stats = c("mean.diffs", "variance.ratios"))
print(pre_bal)
cat("→ SMD > 0.1 on multiple covariates → adjustment is needed\n")

# ── 2. IPW (GLM) for ATE — with HC3 robust SEs ────────────────────────────────
cat("\n=== Section 2: IPW — ATE Estimand ===\n")
ipw_model <- weightit(reformulate(covs, response = "treat"),
                      data    = lalonde,
                      method  = "glm",
                      estimand = "ATE")

# Balance check
cat("\nBalance after IPW:\n")
bal_ipw <- bal.tab(ipw_model, un = TRUE, stats = c("mean.diffs", "variance.ratios"))
print(bal_ipw)

# Outcome regression with IPW weights + HC3 SEs
fit_ipw <- lm(reformulate(c("treat", covs), response = "re78"),
              data    = lalonde,
              weights = ipw_model$weights)

cat("\nIPW (ATE) estimate:\n")
print(coeftest(fit_ipw, vcov. = vcovHC(fit_ipw, type = "HC3")))

# ── 3. Nearest-Neighbour Matching (ATT) — 1:1, caliper 0.20, no replacement ───
cat("\n=== Section 3: Matching — ATT Estimand ===\n")
match_model <- matchit(reformulate(covs, response = "treat"),
                       data     = lalonde,
                       method   = "nearest",
                       distance = "glm",
                       caliper  = 0.20,
                       replace  = FALSE)

cat("\nMatching summary:\n")
print(summary(match_model))

matched_data <- match.data(match_model)

# Outcome regression on matched sample with cluster-robust SEs (subclass)
fit_match <- lm(reformulate(c("treat", covs), response = "re78"),
                data    = matched_data,
                weights = weights)

cat("\nMatching (ATT) estimate (cluster-robust on subclass):\n")
print(coeftest(fit_match, vcov. = vcovCL(fit_match, cluster = ~subclass)))

# ── 4. Comparison table ───────────────────────────────────────────────────────
cat("\n=== Section 4: Comparison — Raw vs IPW vs Matching ===\n")
# Naive difference-in-means without adjustment
raw_diff <- coef(lm(re78 ~ treat, data = lalonde))["treat"]
ipw_coef <- coef(fit_ipw)["treat"]
match_coef <- coef(fit_match)["treat"]

cmp <- data.frame(
  Estimator = c("Raw (unadjusted)", "IPW (ATE)", "Matching (ATT)"),
  Estimate  = round(c(raw_diff, ipw_coef, match_coef), 0),
  stringsAsFactors = FALSE
)
print(cmp)
cat("\nNote: Raw estimate is biased downward; IPW and Matching aim to correct\n",
    "selection on observables. True experimental benchmark ≈ $1,794 (Lalonde 1986).\n")

# ── 5. Love Plot — SMD before/after ───────────────────────────────────────────
cat("\n=== Section 5: Love Plot for Balance Diagnostics ===\n")
set.cobalt.options(binary = "std")
love.plot(
  reformulate(covs, response = "treat"),
  data          = lalonde,
  weights       = list(IPW = ipw_model, Matching = match_model),
  abs           = TRUE,
  drop.distance = TRUE,
  var.order     = "unadjusted",
  line          = TRUE,
  thresholds    = c(m = 0.1),
  colors        = c("gray40", "dodgerblue3", "firebrick"),
  shapes        = c(21, 24, 22),
  sample.names  = c("Unadjusted", "IPW (ATE)", "Matching (ATT)"),
  title         = "Balance Diagnostics: Standardised Mean Differences"
) + theme_bw(base_size = 13) + theme(legend.position = "bottom")

cat("\n=== 01_basic.R finished successfully ===\n")