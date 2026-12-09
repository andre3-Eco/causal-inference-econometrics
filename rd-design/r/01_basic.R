# =============================================================================
# 01_basic.R — Sharp RD: simulation, diagnostics, estimation, robustness
# Reference: Cattaneo, Idrobo & Titiunik (2024/2019), Calonico-Cattaneo-Titiunik (2014)
# =============================================================================
library(rdrobust)
library(rddensity)
library(ggplot2)

set.seed(20240705)
n     <- 2000
cutoff <- 50

# ── 1. Simulação ──────────────────────────────────────────────────────────────
# Data generating process with nonlinear forcing variable effect and true τ = 0.5
df <- data.frame(
  id = 1:n,
  R  = runif(n, 0, 100)                         # running variable ~ Unif(0,100)
)
df$D  <- ifelse(df$R >= cutoff, 1, 0)            # sharp treatment indicator
df$x1 <- 60 + 0.3 * df$R + rnorm(n, sd = 8)      # predetermined covariate
df$Y  <- 5 + 0.2 * df$R + 0.03 * (df$R - cutoff)^2 +   # slope + quadratic (centered)
         0.5 * df$D + rnorm(n, sd = 1)                # true LATE = 0.5

cat("\n=== Head of data ===\n")
print(head(df, 10))

# ── 2. Density / manipulation test (Cattaneo, Jansson & Ma 2020) ──────────────
cat("\n=== Section 2: Manipulation Test (rddensity) ===\n")
dens_test <- rddensity(df$R, c = cutoff)
print(summary(dens_test))
# H0: density is continuous at cutoff → p > 0.05 indicates no manipulation

# ── 3. Covariate balance — predetermined covariate should NOT jump ───────────
cat("\n=== Section 3: Covariate Balance ===\n")
cov_bal <- rdrobust(y = df$x1, x = df$R, c = cutoff)
print(summary(cov_bal))
# H0: no discontinuity in x1 at cutoff → p > 0.05 confirms balance

# ── 4. Main estimation: local-polynomial with MSE-optimal bandwidth ──────────
cat("\n=== Section 4: Main Estimation (rdrobust) ===\n")
rd_main <- rdrobust(y = df$Y, x = df$R, c = cutoff)
print(summary(rd_main))
# rdrobust defaults: local linear (p=1), triangular kernel, MSE-optimal bandwidth
# Report: Coef (τ̂), Robust SE, 95% CI, effective N left/right, bandwidth h

# ── 5. Bandwidth sensitivity — half, optimal, double ─────────────────────────
cat("\n=== Section 5: Bandwidth Sensitivity ===\n")
h_opt <- rd_main$bws[1, 1]                       # MSE-optimal h from main model
bw_sens <- sapply(
  c(h_opt * 0.5, h_opt, h_opt * 2),
  function(h) {
    r <- rdrobust(y = df$Y, x = df$R, c = cutoff, h = h)
    c(h = h, coef = r$coef[1], se = r$se[1], pval = r$pv[1])
  },
  simplify = TRUE
)
bw_df <- as.data.frame(t(bw_sens))
colnames(bw_df) <- c("bandwidth", "coef", "robust_se", "p_value")
cat("\n")
print(bw_df, digits = 4)
# Stable estimates across bandwidths strengthens credibility

# ── 6. Placebo cutoffs — falsification tests at untreated thresholds ──────────
cat("\n=== Section 6: Placebo Cutoffs ===\n")
placebos <- c(30, 40, 70)                         # well away from true cutoff
for (pc in placebos) {
  p_res <- rdrobust(y = df$Y, x = df$R, c = pc)
  cat(sprintf("\nPlacebo at c = %.0f:  coef = %.4f  p = %.4f\n",
              pc, p_res$coef[1], p_res$pv[1]))
  # Expect: small coef, p >> 0.05 → no spurious jumps where treatment doesn't exist
}

# ── 7. Visualization ─────────────────────────────────────────────────────────
cat("\n=== Section 7: RD Plot ===\n")
# rdplot with confidence intervals — the canonical RD visualization
rdplot(
  y       = df$Y,
  x       = df$R,
  c       = cutoff,
  title   = "Sharp RD: Discontinuity at Cutoff (True τ = 0.5)",
  x.label = "Running Variable (R)",
  y.label = "Outcome (Y)",
  ci      = TRUE
)

cat("\n=== 01_basic.R finished successfully ===\n")