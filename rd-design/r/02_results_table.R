# =============================================================================
# 02_results_table.R — RD Bandwidth & Specification Sensitivity Table
# Exports rd_sensitivity.csv and rd_sensitivity.md
# =============================================================================
library(rdrobust)
library(modelsummary)

set.seed(20240705)
n     <- 2000
cutoff <- 50
df <- data.frame(
  id = 1:n,
  R  = runif(n, 0, 100)
)
df$D <- ifelse(df$R >= cutoff, 1, 0)
df$Y <- 5 + 0.2 * df$R + 0.03 * (df$R - cutoff)^2 + 0.5 * df$D + rnorm(n, sd = 1)

# 1. Get MSE-optimal bandwidth from main specification
rd_opt <- rdrobust(y = df$Y, x = df$R, c = cutoff)
h_opt <- rd_opt$bws[1, 1]

# 2. Build specification grid
specs <- expand.grid(
  bandwidth = c(h_opt * 0.5, h_opt, h_opt * 1.5, h_opt * 2),
  p         = c(1, 2),                           # local-linear vs local-quadratic
  kernel    = c("triangular", "epanechnikov", "uniform"),
  stringsAsFactors = FALSE
)

# 3. Run all specifications
results <- list()

for (i in seq_len(nrow(specs))) {
  row <- specs[i, ]
  suppressWarnings({
    res <- tryCatch(
      rdrobust(
        y      = df$Y,
        x      = df$R,
        c      = cutoff,
        h      = row$bandwidth,
        p      = row$p,
        kernel = row$kernel
      ),
      error = function(e) NULL
    )
  })
  if (is.null(res) || length(res$coef) < 1) {
    next
  }
  nl <- if (!is.null(res$beta_Y_p_l) && length(res$beta_Y_p_l) > 0) res$beta_Y_p_l[1] else NA_real_
  nr <- if (!is.null(res$beta_Y_p_r) && length(res$beta_Y_p_r) > 0) res$beta_Y_p_r[1] else NA_real_
  n_in <- if (!is.null(res$N)) res$N else NA_real_
  results[[length(results) + 1]] <- data.frame(
    spec_id     = sprintf("spec_%02d", i),
    bandwidth   = round(row$bandwidth, 2),
    p           = row$p,
    kernel      = row$kernel,
    coef        = round(res$coef[1], 4),
    robust_se   = round(res$se[1], 4),
    p_value     = round(res$pv[1], 4),
    ci_lower    = round(res$ci[1, 1], 4),
    ci_upper    = round(res$ci[1, 2], 4),
    n_in_band   = n_in,
    n_eff_left  = nl,
    n_eff_right = nr,
    stringsAsFactors = FALSE
  )
}
results <- do.call(rbind, results)

# 4. Display summary
cat("\n=== RD Sensitivity Table ===\n")
print(results, row.names = FALSE)

# 5. Export
write.csv(results, "rd_sensitivity.csv", row.names = FALSE)

# 6. Publication-ready summary
hs <- c(h_opt * 0.5, h_opt, h_opt * 1.5, h_opt * 2)
key_label <- c("0.5x opt", "1.0x opt (MSE)", "1.5x opt", "2.0x opt")

key_idx <- vapply(hs, function(h) {
  which.min(abs(results$bandwidth - round(h, 2)))
}, integer(1))

tab <- data.frame(
  Specification = key_label,
  Coef          = results$coef[key_idx],
  `Robust SE`   = results$robust_se[key_idx],
  `P-value`     = results$p_value[key_idx],
  `95% CI Lower`= results$ci_lower[key_idx],
  `95% CI Upper`= results$ci_upper[key_idx],
  check.names   = FALSE,
  row.names     = NULL
)
cat("\n=== Publication-ready summary (triangular, p=1 specs) ===\n")
modelsummary::datasummary_df(tab, output = "markdown",
                             title = "RD Sensitivity to Bandwidth Choice")
cat("\nSaved: rd_sensitivity.csv\n")