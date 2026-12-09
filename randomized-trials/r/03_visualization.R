# =============================================================================
# 03_visualization.R — RCT Visuals
# =============================================================================
library(tidyverse)
library(ggplot2)

set.seed(20240705)
n <- 1000
df <- tibble(
  id = 1:n,
  Z = sample(0:3, n, replace = TRUE, prob = rep(0.25, 4)),
  age = round(rnorm(n, 35, 10)),
  female = rbinom(n, 1, 0.52),
  education = sample(1:4, n, replace = TRUE),
  baseline = rnorm(n, 3, 0.8),
  compliance = case_when(Z == 0 ~ 1, TRUE ~ rbinom(n, 1, 0.85)),
  D = if_else(Z == 0, 0, as.numeric(Z > 0 & compliance == 1)),
  outcome_post = baseline + 0.5 * D + 0.1 * age + 0.3 * female + rnorm(n, 0, 0.5),
  group_label = case_when(Z == 0 ~ "Control", TRUE ~ "Treated")
)

# Plot 1: Balance
balance_data <- df |> pivot_longer(cols = c(age, female, education, baseline), names_to = "cov", values_to = "val") |>
  group_by(group_label, cov) |> summarise(m = mean(val), se = sd(val)/sqrt(n()), .groups = "drop")
p1 <- ggplot(balance_data, aes(x = group_label, y = m, color = group_label)) + geom_point() + 
  geom_errorbar(aes(ymin = m-1.96*se, ymax = m+1.96*se), width=0.2) + facet_wrap(~cov, scales="free") + theme_minimal()
ggsave("plot_balance.png", p1)

# Plot 2: ATE
p2 <- ggplot(df, aes(x = factor(D), y = outcome_post)) + stat_summary(fun = mean, geom = "bar", fill = "steelblue") + 
  stat_summary(fun.data = mean_cl_boot, geom = "errorbar", width = 0.2) + theme_minimal()
ggsave("plot_ate.png", p2)

# Plot 3: Density
p3 <- ggplot(df, aes(x = outcome_post, fill = factor(D))) + geom_density(alpha = 0.3) + theme_minimal()
ggsave("plot_density.png", p3)
