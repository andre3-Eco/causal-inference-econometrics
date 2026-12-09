# =============================================================================
# 03_visualization.R — RD Diagnostic and Sensitivity Plots
# Outputs: plot_rd_bins.png, plot_rd_density.png, plot_rd_sensitivity.png
# =============================================================================
library(ggplot2)
library(rdrobust)
library(rddensity)

set.seed(20240705)
n     <- 2000
cutoff <- 50
df <- data.frame(
  id = 1:n,
  R  = runif(n, 0, 100)
)
df$D <- ifelse(df$R >= cutoff, 1, 0)
df$Y <- 5 + 0.2 * df$R + 0.03 * (df$R - cutoff)^2 + 0.5 * df$D + rnorm(n, sd = 1)

# ── Plot 1: Binned scatter with local-polynomial fit + confidence bands ──────
cat("\n=== Plot 1: RD Binned Scatter (rdplot) ===\n")
rdplot(
  y       = df$Y,
  x       = df$R,
  c       = cutoff,
  title   = "Sharp RD: Outcome by Running Variable",
  x.label = "Running Variable (R)",
  y.label = "Outcome (Y)",
  ci      = TRUE
)
# Note: rdplot writes to R graphics device; to save to file use the following:

png("plot_rd_bins.png", width = 800, height = 600)
rdplot(
  y       = df$Y,
  x       = df$R,
  c       = cutoff,
  title   = "Sharp RD: Outcome Discontinuity at Cutoff",
  x.label = "Running Variable (R)",
  y.label = "Outcome (Y)",
  ci      = TRUE
)
dev.off()
cat("Saved: plot_rd_bins.png\n")

# ── Plot 2: Density histogram with cutoff line ───────────────────────────────
cat("\n=== Plot 2: Running Variable Density ===\n")
dens_test_obj <- rddensity(df$R, c = cutoff)

p_dens <- ggplot(df, aes(x = R)) +
  geom_histogram(
    binwidth = 2,
    fill     = "#4472C4",
    color    = "white",
    alpha    = 0.85
  ) +
  geom_vline(
    xintercept = cutoff,
    linetype   = "dashed",
    color      = "#C00000",
    linewidth  = 1
  ) +
  annotate(
    "text", x = cutoff + 2, y = Inf,
    label = paste("Cutoff =", cutoff),
    vjust = 2, hjust = 0, color = "#C00000", size = 4
  ) +
  labs(
    title    = "Density of Running Variable at Cutoff",
    subtitle = paste0(
      "Cattaneo-Jansson-Ma test p-value: ",
      sprintf("%.3f", dens_test_obj[["p"]])
    ),
    x = "Running Variable (R)",
    y = "Count"
  ) +
  theme_minimal(base_size = 13)

ggsave("plot_rd_density.png", p_dens, width = 8, height = 5, dpi = 150)
cat("Saved: plot_rd_density.png\n")

# ── Plot 3: Sensitivity forest plot — bandwidth × polynomial order ───────────
cat("\n=== Plot 3: Bandwidth Sensitivity Forest Plot ===\n")
rd_opt <- rdrobust(y = df$Y, x = df$R, c = cutoff)
h_opt <- rd_opt$bws[1, 1]

# Run grid: 4 bandwidths × 2 polynomials
sens_list <- list()
bws <- c(h_opt * 0.5, h_opt, h_opt * 1.5, h_opt * 2)
ps  <- c(1, 2)
for (h in bws) {
  for (p in ps) {
    r <- rdrobust(y = df$Y, x = df$R, c = cutoff, h = h, p = p)
    sens_list[[length(sens_list) + 1]] <- data.frame(
      bw_factor = ifelse(h == h_opt * 0.5, "0.5×",
                  ifelse(h == h_opt,       "1.0× (opt)",
                  ifelse(h == h_opt * 1.5, "1.5×", "2.0×"))),
      poly      = paste0("p = ", p),
      coef      = r$coef[1],
      se        = r$se[1],
      stringsAsFactors = FALSE
    )
  }
}
sens_df <- do.call(rbind, sens_list)
sens_df$ci_lower <- sens_df$coef - 1.96 * sens_df$se
sens_df$ci_upper <- sens_df$coef + 1.96 * sens_df$se
# tie breaker for ordering
sens_df$bw_order <- rep(1:4, each = 2)
sens_df$label <- paste0(sens_df$bw_factor, " | ", sens_df$poly)

p_sens <- ggplot(sens_df, aes(x = coef, y = reorder(label, -bw_order))) +
  geom_vline(xintercept = 0.5, linetype = "dashed", color = "grey40") +
  geom_point(size = 3, color = "#4472C4") +
  geom_errorbar(
    aes(xmin = ci_lower, xmax = ci_upper),
    orientation = "y",
    width        = 0.2,
    color        = "#4472C4",
    linewidth    = 1
  ) +
  labs(
    title    = "RD Coefficient Sensitivity to Bandwidth and Polynomial Order",
    subtitle = "Vertical dashed line = true τ = 0.5",
    x        = "Estimated LATE (τ̂)",
    y        = ""
  ) +
  theme_minimal(base_size = 13)

ggsave("plot_rd_sensitivity.png", p_sens, width = 9, height = 5, dpi = 150)
cat("Saved: plot_rd_sensitivity.png\n")

cat("\n=== 03_visualization.R finished successfully ===\n")