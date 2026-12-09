# =============================================================================
# 02_results_table.R — ATT/ATE + Balance Diagnostics Table
# Exports: matching_results.csv, matching_balance.csv
# =============================================================================
library(MatchIt)
library(WeightIt)
library(cobalt)
library(lmtest)
library(sandwich)

data("lalonde", package = "cobalt")
covs <- c("age", "educ", "race", "married", "nodegree", "re74", "re75")

# ── 1. Raw (unadjusted) ───────────────────────────────────────────────────────
cat("\n=== Section 1: Raw difference ===\n")
raw_lm <- lm(re78 ~ treat, data = lalonde)
raw_coef <- coef(raw_lm)["treat"]
raw_se   <- sqrt(vcovHC(raw_lm, type = "HC1")["treat", "treat"])
cat(sprintf("Raw:    coef = %.0f  se = %.0f\n", raw_coef, raw_se))

# ── 2. IPW (ATE) ──────────────────────────────────────────────────────────────
cat("\n=== Section 2: IPW ATE ===\n")
ipw <- weightit(reformulate(covs, response = "treat"), data = lalonde,
                method = "glm", estimand = "ATE")
ipw_lm <- lm(re78 ~ treat + ., data = lalonde[, c("re78", "treat", covs)],
             weights = ipw$weights)
ipw_test <- coeftest(ipw_lm, vcov. = vcovHC(ipw_lm, type = "HC3"))
ipw_coef <- ipw_test["treat", "Estimate"]
ipw_se   <- ipw_test["treat", "Std. Error"]
cat(sprintf("IPW:    coef = %.0f  se = %.0f\n", ipw_coef, ipw_se))

# ── 3. Matching NN 1:1 caliper 0.20 (ATT) ─────────────────────────────────────
cat("\n=== Section 3: Matching ATT ===\n")
match_mod <- matchit(reformulate(covs, response = "treat"), data = lalonde,
                     method = "nearest", distance = "glm",
                     caliper = 0.20, replace = FALSE)
mdata <- match.data(match_mod)
match_lm <- lm(reformulate(c("treat", covs), response = "re78"),
               data = mdata, weights = weights)
match_test <- coeftest(match_lm, vcov. = vcovCL(match_lm, cluster = ~subclass))
match_coef <- match_test["treat", "Estimate"]
match_se   <- match_test["treat", "Std. Error"]
cat(sprintf("Match:  coef = %.0f  se = %.0f\n", match_coef, match_se))

# ── 4. Combined results table ─────────────────────────────────────────────────
cat("\n=== Section 4: Results Table ===\n")
res_tab <- data.frame(
  Method   = c("Raw (unadjusted)", "IPW (ATE)", "Matching NN 1:1 (ATT)"),
  Coef     = c(raw_coef, ipw_coef, match_coef),
  SE       = c(raw_se, ipw_se, match_se),
  CI_lower = NA_real_,
  CI_upper = NA_real_,
  stringsAsFactors = FALSE
)
res_tab$CI_lower <- res_tab$Coef - 1.96 * res_tab$SE
res_tab$CI_upper <- res_tab$Coef + 1.96 * res_tab$SE

print(res_tab, row.names = FALSE)
cat("\n")
write.csv(res_tab, "matching_results.csv", row.names = FALSE)

# ── 5. Balance diagnostics table ──────────────────────────────────────────────
cat("\n=== Section 5: Balance Table (SMD) ===\n")
bal_ipw <- bal.tab(ipw, un = TRUE, stats = c("mean.diffs"))
bal_match <- bal.tab(match_mod, un = TRUE, stats = c("mean.diffs"))

# Individual SMD vectors (skip the first entry: "distance" / "prop.score")
rows_ipw    <- rownames(bal_ipw$Balance)[-1]
smd_raw     <- bal_ipw$Balance$Diff.Un[-1]
smd_ipw_vec <- bal_ipw$Balance$Diff.Adj[-1]
smd_match_vec <- bal_match$Balance$Diff.Adj[-1]

smd_df <- data.frame(
  Covariate    = rows_ipw,
  Raw_SMD      = smd_raw,
  IPW_SMD      = smd_ipw_vec,
  Matching_SMD = smd_match_vec,
  stringsAsFactors = FALSE
)
cat("\n")
print(smd_df, digits = 3)
write.csv(smd_df, "matching_balance.csv", row.names = FALSE)

cat(sprintf("\nMax Raw SMD  = %.3f\n", max(abs(smd_df$Raw_SMD))))
cat(sprintf("Max IPW SMD  = %.3f  %s\n", max(abs(smd_df$IPW_SMD)),
            if (max(abs(smd_df$IPW_SMD)) < 0.1) "PASS" else "FAIL"))
cat(sprintf("Max Match SMD = %.3f  %s\n", max(abs(smd_df$Matching_SMD)),
            if (max(abs(smd_df$Matching_SMD)) < 0.1) "PASS" else "FAIL"))

cat("\n=== Exported: matching_results.csv, matching_balance.csv ===\n")
cat("=== 02_results_table.R finished successfully ===\n")