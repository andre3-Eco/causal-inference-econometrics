# =============================================================================
# 01_basic.R — Staggered DiD: Callaway & Sant'Anna (2021) + Sun & Abraham (2021)
# References: CS (2021) J.Econometrics, SA (2021) AER, Goodman-Bacon (2021)
# =============================================================================
library(did)
library(fixest)
library(ggplot2)

# ── 1. Data Generating Process — unbalanced panel with staggered adoption ──────
set.seed(20240705)
n_units       <- 500
years         <- 2008:2022
cohort_options <- c(0, 2012, 2015, 2018)              # 0 = never treated
cohort_probs   <- c(0.2, 0.3, 0.3, 0.2)

# Base panel + cohort assignment
df <- expand.grid(unit_id = 1:n_units, year = years)
cohort_df <- data.frame(
  unit_id        = 1:n_units,
  first_treat    = sample(cohort_options, n_units, replace = TRUE, prob = cohort_probs),
  baseline_covar = rnorm(n_units, mean = 50, sd = 15)
)
df <- merge(df, cohort_df, by = "unit_id")

# Treatment indicator: 1 if cohort > 0 AND year >= first_treat
df$treat <- with(df, ifelse(first_treat > 0 & year >= first_treat, 1, 0))

# Time-since-treatment (exposure): 0 before treatment, 1,2,... after
df$exposure <- with(df, ifelse(first_treat > 0 & year >= first_treat,
                               year - first_treat, 0))

# Outcome Y: common trend + baseline covar + dynamic heterogeneous effects
# Effect grows with exposure: 0.02 per period + bonus 0.05 after 2+ periods
effect <- with(df, 0.02 * exposure + 0.05 * (exposure >= 2))
df$y <- 4 +
        0.10 * df$year +
        0.05 * df$baseline_covar +
        effect * df$treat +
        rnorm(nrow(df), mean = 0, sd = 0.5)

df <- df[order(df$unit_id, df$year), ]

cat("\n=== Section 1 — DGP Summary ===\n")
cat(sprintf("Units: %d  |  Years: %d–%d  |  T: %d  |  Never-treated: %.0f%%\n",
            n_units, min(years), max(years), length(years),
            100 * mean(cohort_df$first_treat == 0)))
cat(sprintf("Cohort sizes: 2012 = %.0f, 2015 = %.0f, 2018 = %.0f, Never = %.0f\n",
            sum(cohort_df$first_treat == 2012),
            sum(cohort_df$first_treat == 2015),
            sum(cohort_df$first_treat == 2018),
            sum(cohort_df$first_treat == 0)))
cat("True ATT dynamic: 0.02 at t=0, 0.04 at t=1, 0.09 at t=2, 0.11 at t=3, ...\n")

# ── 2. Callaway & Sant'Anna (2021) — Doubly Robust, never-treated control ─────
cat("\n=== Section 2 — Callaway & Sant'Anna (2021) via 'did' ===\n")
cs_attgt <- att_gt(
  yname         = "y",
  gname         = "first_treat",
  idname        = "unit_id",
  tname         = "year",
  xformla       = ~ baseline_covar,
  data          = df,
  control_group = "nevertreated",
  est_method    = "dr",
  bstrap        = TRUE,
  cband         = TRUE
)

cat("\nATT(g,t) summary:\n")
print(summary(cs_attgt))

# Dynamic aggregation (event-study)
cs_es <- aggte(cs_attgt, type = "dynamic")
cat("\n=== CS Event-Study (dynamic aggregation) ===\n")
print(summary(cs_es))

# ── 3. Sun & Abraham (2021) via fixest::sunab ──────────────────────────────────
cat("\n=== Section 3 — Sun & Abraham (2021) via fixest ===\n")
# SA requires never-treated cohort coded as Inf
df$cohort_sa <- with(df, ifelse(first_treat == 0, Inf, first_treat))

sa_mod <- feols(
  y ~ sunab(cohort_sa, year) + baseline_covar | unit_id + year,
  data    = df,
  cluster = ~ unit_id
)

cat("\nSA full coefficient table:\n")
print(summary(sa_mod))

# Global ATT aggregate
cat("\n=== SA Global ATT (post-treatment average) ===\n")
print(summary(sa_mod, agg = "ATT"))

# ── 4. Wald test for parallel trends (pre-treatment coefs = 0) ────────────────
cat("\n=== Section 4 — Pretrends Wald Test ===\n")

# CS pretrends: built-in via summary(cs_attgt) — shows p-value for pre-treatment periods
cat("\nCS pretrends: see summary(cs_attgt) above — visual check via ggdid\n")

# SA pretrends: Wald test on pre-treatment leads (< -1)
pre_names <- grep("::-[2-9]|::-1[0-9]", names(coef(sa_mod)), value = TRUE)
if (length(pre_names) > 0) {
  sa_pretest <- wald(sa_mod, keep = pre_names)
  # fixest wald returns stat/p in the printed table; extract from the object
  pretest_p <- sa_pretest$p
  cat(sprintf("\nSA Wald pretrends: F = %.2f  p = %.3f\n",
              sa_pretest$fstat, pretest_p))
  cat(if (!is.null(pretest_p) && pretest_p > 0.05)
      "✓ parallel trends not rejected\n"
      else "parallel trends check: see p-value above\n")
}

cat("\n=== 01_basic.R finished successfully ===\n")