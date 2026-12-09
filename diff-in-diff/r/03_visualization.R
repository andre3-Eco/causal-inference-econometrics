# =============================================================================
# 03_visualization.R — DiD Visuals
# =============================================================================
library(tidyverse)
library(ggplot2)
library(fixest)

set.seed(20240705)
n_units <- 100
df_event <- expand.grid(id = 1:n_units, year = 1:4) |> 
  mutate(
    treat = if_else(id <= n_units/2, 1, 0),
    post = if_else(year >= 3, 1, 0),
    Y = 10 + 2*treat + 0.5*year + 0.8*(treat * post) + rnorm(n()*4, 0, 1),
    group = if_else(treat == 1, "Treated", "Control")
  )

# Plot 1: Evolution Plot
p1 <- df_event |> 
  group_by(group, year) |> 
  summarise(mean_Y = mean(Y), .groups = "drop") |> 
  ggplot(aes(x = year, y = mean_Y, color = group)) +
  geom_line(linewidth = 1) + geom_point() +
  geom_vline(xintercept = 2.5, linetype = "dashed", color = "red") +
  labs(title = "DiD: Outcome Evolution", subtitle = "Dashed line = treatment onset", x = "Year", y = "Mean Y") +
  theme_minimal()
ggsave("plot_did_evolution.png", p1)

# Plot 2: Event Study Plot
mod_event <- feols(Y ~ i(year, treat, ref = 2) | id + year, data = df_event)
iplot(mod_event, main = "Event Study: Treatment Effect by Year", xlab = "Year", ylab = "Estimate")
ggsave("plot_did_event.png")
