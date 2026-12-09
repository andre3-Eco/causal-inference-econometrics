# =============================================================================
# 03_visualization.R — IV Visuals: First Stage, Reduced Form, OLS vs 2SLS comparison
# Outputs: plot_iv_first.png, plot_iv_rf.png, plot_iv_coef.png, plot_iv_endo.png
# =============================================================================
library(fixest)
library(ggplot2)

set.seed(20240705)
N <- 2000
regiao           <- sample(letters[1:10], N, replace = TRUE)
efeito_regiao    <- as.numeric(factor(regiao)) * 3
controle_exog    <- rnorm(N, mean = 50, sd = 10)
u                <- rnorm(N, mean = 0, sd = 10)
v                <- 0.7 * u + rnorm(N, mean = 0, sd = 5)
instrumento_z    <- rnorm(N, mean = 20, sd = 5)

var_endogena <- 10 + 1.5 * instrumento_z + 0.5 * controle_exog + efeito_regiao + v
y            <-  5 + 2.0 * var_endogena + 1.2 * controle_exog + efeito_regiao + u

df <- data.frame(
  y              = y,
  var_endogena   = var_endogena,
  controle_exog  = controle_exog,
  instrumento_z  = instrumento_z,
  regiao         = regiao,
  u              = u
)

# Run models
ols  <- feols(y ~ var_endogena + controle_exog | regiao, data = df, vcov = "hetero")
iv   <- feols(y ~ controle_exog | regiao | var_endogena ~ instrumento_z,
              data = df, vcov = "hetero")

# ── Plot 1: First Stage — instrument Z ⟶ endogenous X ─────────────────────────
cat("\n=== Plot 1: First Stage ===\n")
# Residual-ize on controls+FE for visual clarity
fs_lm <- lm(var_endogena ~ instrumento_z + controle_exog + factor(regiao), data = df)
df$X_resid <- residuals(lm(var_endogena ~ controle_exog + factor(regiao), data = df))
df$Z_resid <- residuals(lm(instrumento_z ~ controle_exog + factor(regiao), data = df))

p1 <- ggplot(df, aes(x = Z_resid, y = X_resid)) +
  geom_point(alpha = 0.25, size = 1, color = "#2E86AB") +
  geom_smooth(method = "lm", se = TRUE, color = "#A23B72", fill = "#F18F01", alpha = 0.2,
              linewidth = 1.2) +
  labs(
    title    = "First Stage: Instrument → Endogenous Variable",
    subtitle = paste0("Partial out: controls + region FE  —  First-stage F = ",
                      sprintf("%.0f", attr(fitstat(iv, "ivf1")[[1]], "stat"))),
    x        = "Instrument Z (residualized)",
    y        = "Endogenous X (residualized)"
  ) +
  theme_minimal(base_size = 13)
ggsave("plot_iv_first.png", p1, width = 8, height = 5, dpi = 150)
cat("Saved: plot_iv_first.png\n")

# ── Plot 2: Reduced Form — instrument Z ⟶ outcome Y ───────────────────────────
cat("\n=== Plot 2: Reduced Form ===\n")
rf_lm <- lm(y ~ instrumento_z + controle_exog + factor(regiao), data = df)
df$Y_resid <- residuals(lm(y ~ controle_exog + factor(regiao), data = df))

p2 <- ggplot(df, aes(x = Z_resid, y = Y_resid)) +
  geom_point(alpha = 0.25, size = 1, color = "#2E86AB") +
  geom_smooth(method = "lm", se = TRUE, color = "#A23B72", fill = "#F18F01", alpha = 0.2,
              linewidth = 1.2) +
  labs(
    title    = "Reduced Form: Instrument → Outcome",
    subtitle = paste0("Intent-to-Treat effect (ITT)   —   Slope ≈ ",
                      sprintf("%.3f", coef(rf_lm)["instrumento_z"])),
    x        = "Instrument Z (residualized)",
    y        = "Outcome Y (residualized)"
  ) +
  theme_minimal(base_size = 13)
ggsave("plot_iv_rf.png", p2, width = 8, height = 5, dpi = 150)
cat("Saved: plot_iv_rf.png\n")

# ── Plot 3: Coefficient comparison — OLS vs 2SLS ─────────────────────────────
cat("\n=== Plot 3: OLS vs 2SLS Coefplot ===\n")
est_df <- data.frame(
  model     = c("OLS (viesado)", "2SLS (consistente)"),
  coef      = c(coef(ols)["var_endogena"], coef(iv)["fit_var_endogena"]),
  se        = c(se(ols)["var_endogena"],  se(iv)["fit_var_endogena"]),
  stringsAsFactors = FALSE
)
est_df$ci_lower <- est_df$coef - 1.96 * est_df$se
est_df$ci_upper <- est_df$coef + 1.96 * est_df$se

p3 <- ggplot(est_df, aes(x = coef, y = model)) +
  geom_vline(xintercept = 2.0, linetype = "dashed", color = "grey50",
             linewidth = 1) +
  annotate("text", x = 2.0, y = Inf, label = "True β = 2.0",
           vjust = -0.5, color = "grey50", size = 4) +
  geom_point(size = 4, color = c("#CA054D", "#3C6E71")) +
  geom_errorbar(
    aes(xmin = ci_lower, xmax = ci_upper),
    orientation = "y", width = 0.25,
    color = c("#CA054D", "#3C6E71"), linewidth = 1.2
  ) +
  labs(
    title    = "IV Identification: OLS vs 2SLS",
    subtitle = "OLS is biased upward (endogeneity); 2SLS recovers true β = 2.0",
    x        = "Estimated coefficient of Endogenous X",
    y        = ""
  ) +
  theme_minimal(base_size = 14)
ggsave("plot_iv_coef.png", p3, width = 9, height = 3.5, dpi = 150)
cat("Saved: plot_iv_coef.png\n")

# ── Plot 4: Endogeneity visualization — OLS bias in the scatter ──────────────
cat("\n=== Plot 4: Endogeneity Bias in Residuals ===\n")
# Residualize y and X_en on controls + FE to isolate their structural relationship
res_y <- residuals(lm(y            ~ controle_exog + factor(regiao), data = df))
res_x <- residuals(lm(var_endogena ~ controle_exog + factor(regiao), data = df))

df_res <- data.frame(
  res_y       = res_y,
  res_x       = res_x,
  inst_high   = df$instrumento_z > median(df$instrumento_z),
  u           = df$u
)

p4 <- ggplot(df_res, aes(x = res_x, y = res_y)) +
  geom_point(alpha = 0.25, size = 1, aes(color = u > 0)) +
  geom_smooth(method = "lm", se = TRUE, color = "#CA054D", fill = "#CA054D",
              alpha = 0.1, linewidth = 1.2) +
  geom_abline(intercept = 0, slope = 2.0, color = "#3C6E71",
              linetype = "dashed", linewidth = 1) +
  scale_color_manual(values = c("TRUE" = "#CA054D40", "FALSE" = "#2E86AB40"),
                     guide = "none") +
  labs(
    title    = "Endogeneity Bias: Why OLS Is Not Causal",
    subtitle = "Red line = OLS slope (biased). Green dashed = true β = 2.0",
    x        = "Endogenous X (residualized)",
    y        = "Outcome Y (residualized)",
    caption  = "Points coloured by sign of structural error u"
  ) +
  theme_minimal(base_size = 13)
ggsave("plot_iv_endo.png", p4, width = 8, height = 5, dpi = 150)
cat("Saved: plot_iv_endo.png\n")

cat("\n=== 03_visualization.R finished successfully ===\n")