# =============================================================================
# 02_results_table.R — IV Models Comparison Table + Diagnostics
# Exports: results_iv.md, results_iv.csv
# =============================================================================
library(fixest)
library(modelsummary)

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
  regiao         = regiao
)

# ── 1. Model specifications ───────────────────────────────────────────────────
m_ols  <- feols(y ~ var_endogena + controle_exog | regiao, data = df, vcov = "hetero")
m_2sls <- feols(y ~ controle_exog | regiao | var_endogena ~ instrumento_z,
                data = df, vcov = "hetero")

# ── 2. Diagnostics ────────────────────────────────────────────────────────────
diag_stats <- fitstat(m_2sls, c("ivf1", "ivwald1"))
fs_f <- diag_stats[[ grep("^ivf1::",     names(diag_stats))[1] ]][["stat"]]
kw_f <- diag_stats[[ grep("^ivwald1::",  names(diag_stats))[1] ]][["stat"]]

# Add diagnostic notes column
models <- list("OLS (viés)" = m_ols, "2SLS" = m_2sls)

cat("\n=== IV Model Comparison ===\n")
msummary(
  models,
  stars      = TRUE,
  title      = "IV/2SLS: OLS vs 2SLS vs LIML — True β = 2.0",
  notes      = paste0(
    "True causal effect β = 2.0. ",
    "OLS biased upward (endogeneity: corr(X,u) ≈ 0.45). ",
    "First-stage F = ", round(fs_f, 1), " (", kw_f, " robust). ",
    "All models include region FE + robust SEs."
  ),
  output     = "results_iv.md"
)

msummary(models, stars = TRUE, output = "results_iv.tex")

# ── 3. Compact CSV export ─────────────────────────────────────────────────────
est_out <- data.frame(
  model       = c("OLS", "2SLS"),
  coef        = c(coef(m_ols)["var_endogena"],
                  coef(m_2sls)["fit_var_endogena"]),
  se          = c(se(m_ols)["var_endogena"],
                  se(m_2sls)["fit_var_endogena"]),
  true_beta   = 2.0,
  stringsAsFactors = FALSE
)

est_out$bias      <- est_out$coef - est_out$true_beta
est_out$ci_lower  <- est_out$coef - 1.96 * est_out$se
est_out$ci_upper  <- est_out$coef + 1.96 * est_out$se

cat("\n")
print(est_out, digits = 4)
write.csv(est_out, "results_iv.csv", row.names = FALSE)

cat("\n=== Exported: results_iv.md, results_iv.tex, results_iv.csv ===\n")
cat("=== 02_results_table.R finished successfully ===\n")