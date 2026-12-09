# =============================================================================
# 03_visualization.R — Matching/IPW: Love plot, propensity overlap, coef comparison
# Outputs: plot_match_love.png, plot_match_ps.png, plot_match_coef.png
# =============================================================================
library(MatchIt)
library(WeightIt)
library(cobalt)
library(lmtest)
library(sandwich)
library(ggplot2)

data("lalonde", package = "cobalt")
covs <- c("age", "educ", "race", "married", "nodegree", "re74", "re75")

# Models
ipw <- weightit(reformulate(covs, response = "treat"),
                data = lalonde, method = "glm", estimand = "ATE")

match_mod <- matchit(reformulate(covs, response = "treat"),
                     data = lalonde, method = "nearest",
                     distance = "glm", caliper = 0.20, replace = FALSE)

set.cobalt.options(binary = "std")

# ── Plot 1: Love Plot — SMD comparison ────────────────────────────────────────
cat("\n=== Plot 1: Love Plot (Balance Diagnostics) ===\n")

p1 <- love.plot(
  reformulate(covs, response = "treat"),
  data          = lalonde,
  weights       = list(IPW = ipw, Matching = match_mod),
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

ggsave("plot_match_love.png", p1, width = 8, height = 6, dpi = 150)
cat("Saved: plot_match_love.png\n")

# ── Plot 2: Propensity Score Density — overlap before/after matching ──────────
cat("\n=== Plot 2: Propensity Score Density ===\n")

p2 <- bal.plot(
  match_mod,
  var.name     = "distance",
  which        = "both",
  type         = "density",
  mirror       = TRUE,
  sample.names = c("Before Matching", "After Matching")
) +
  labs(
    title    = "Common Support: Propensity Score Distribution",
    x        = "Estimated Propensity Score",
    y        = "Density"
  ) +
  theme_minimal(base_size = 13)

ggsave("plot_match_ps.png", p2, width = 8, height = 5, dpi = 150)
cat("Saved: plot_match_ps.png\n")

# ── Plot 3: Estimated Treatment Effects — Raw vs IPW vs Matching ──────────────
cat("\n=== Plot 3: Treatment Effect Comparison ===\n")

# Raw estimate
raw_lm   <- lm(re78 ~ treat, data = lalonde)
raw_test <- coeftest(raw_lm, vcov. = vcovHC(raw_lm, type = "HC1"))
raw_coef <- raw_test["treat", "Estimate"]
raw_se   <- raw_test["treat", "Std. Error"]

# IPW
ipw_lm <- lm(reformulate(c("treat", covs), response = "re78"),
             data = lalonde, weights = ipw$weights)
ipw_test <- coeftest(ipw_lm, vcov. = vcovHC(ipw_lm, type = "HC3"))
ipw_coef <- ipw_test["treat", "Estimate"]
ipw_se   <- ipw_test["treat", "Std. Error"]

# Matching
mdata <- match.data(match_mod)
match_lm <- lm(reformulate(c("treat", covs), response = "re78"),
               data = mdata, weights = weights)
match_test <- coeftest(match_lm, vcov. = vcovCL(match_lm, cluster = ~subclass))
match_coef <- match_test["treat", "Estimate"]
match_se   <- match_test["treat", "Std. Error"]

est_df <- data.frame(
  Method   = factor(c("Raw (unadjusted)", "IPW (ATE)", "Matching NN 1:1 (ATT)"),
                    levels = c("Raw (unadjusted)", "IPW (ATE)",
                               "Matching NN 1:1 (ATT)")),
  Coef     = c(raw_coef, ipw_coef, match_coef),
  SE       = c(raw_se, ipw_se, match_se),
  stringsAsFactors = FALSE
)
est_df$ci_lower <- est_df$Coef - 1.96 * est_df$SE
est_df$ci_upper <- est_df$Coef + 1.96 * est_df$SE

p3 <- ggplot(est_df, aes(x = Coef, y = Method)) +
  geom_vline(xintercept = 0,   linetype = "dotted", color = "grey60") +
  geom_vline(xintercept = 1794, linetype = "dashed", color = "#3C6E71",
             linewidth = 1) +
  annotate("text", x = 1794, y = Inf, label = "Exp. benchmark ≈ $1,794",
           vjust = -0.5, color = "#3C6E71", size = 3.5) +
  geom_point(size = 3.5, color = c("grey50", "#4472C4", "#C00000")) +
  geom_errorbar(
    aes(xmin = ci_lower, xmax = ci_upper),
    orientation = "y", width = 0.2,
    color = c("grey50", "#4472C4", "#C00000"), linewidth = 1
  ) +
  labs(
    title    = "Causal Effect Estimates: Raw vs IPW vs Matching",
    subtitle = "Lalonde NSW data: Raw estimate is biased downward",
    x        = "Estimated Treatment Effect on Earnings (re78, USD)",
    y        = ""
  ) +
  theme_minimal(base_size = 14)

ggsave("plot_match_coef.png", p3, width = 9, height = 4, dpi = 150)
cat("Saved: plot_match_coef.png\n")

cat("\n=== 03_visualization.R finished successfully ===\n")