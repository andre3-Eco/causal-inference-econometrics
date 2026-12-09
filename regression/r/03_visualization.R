# =============================================================================
# 03_visualization.R — Regression Diagnostics
# =============================================================================
library(tidyverse)
library(ggplot2)
library(broom)

set.seed(20240705)
n <- 1000
df <- tibble(
  X1 = rnorm(n), X2 = rnorm(n),
  D = rbinom(n, 1, 0.5) + 0.4 * X1
) |> mutate(
  D = if_else(D > 1, 1, if_else(D < 0, 0, as.numeric(D))),
  Y = 1 + 0.5 * D + 0.3 * X1 + 0.2 * X2 + rnorm(n)
)

mod <- lm(Y ~ D + X1 + X2, data = df)

df_diag <- augment(mod)
p1 <- ggplot(df_diag, aes(x = .fitted, y = .resid)) + 
  geom_point(alpha = 0.5) + geom_hline(yintercept = 0, color = "red") +
  labs(title = "Residuals vs Fitted", x = "Fitted Values", y = "Residuals") +
  theme_minimal()
ggsave("plot_reg_diag.png", p1)

tidy_mod <- tidy(mod)
p2 <- ggplot(tidy_mod, aes(x = estimate, y = term)) + 
  geom_point() + geom_errorbarh(aes(xmin = estimate - 1.96*std.error, xmax = estimate + 1.96*std.error)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  labs(title = "Regression Coefficients", x = "Estimate", y = "") +
  theme_minimal()
ggsave("plot_reg_coef.png", p2)

p3 <- ggplot(df, aes(x = factor(D), y = Y)) + 
  stat_summary(fun = mean, geom = "bar", fill = "darkgrey") +
  stat_summary(fun.data = mean_cl_boot, geom = "errorbar", width = 0.2) +
  labs(title = "Marginal Effect of Treatment", x = "Treatment D", y = "Outcome Y") +
  theme_minimal()
ggsave("plot_reg_marginal.png", p3)
