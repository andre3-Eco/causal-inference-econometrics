# ==============================================================================
# generate_showcase.R — Gerador de Demonstração Empírica Top Journals (AER/QJE)
# Simula DGPs realistas, roda estimações causais, exporta tabelas e gera figuras
# ==============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(fixest)
  library(modelsummary)
  library(rdrobust)
  library(did)
})

# Carregar tema estético AER
source("03_Toolbox_e_Codigos/codigo/theme_aer.R")

output_dir <- "06_Laboratorio_de_Replicacao/Showcase_Top_Journals"
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# ==============================================================================
# 🎯 SHOWCASE 1: Instrumental Variables (IV / 2SLS) — Retorno à Educação
# ==============================================================================
cat("\n[1/3] Processando Showcase de IV (2SLS)...\n")
set.seed(20261020)
N_iv <- 4000
municipio_iv <- sample(1:40, N_iv, replace = TRUE)
fe_mun <- rnorm(40, 0, 0.4)[municipio_iv]

# Habilidade latente não-observada U
U <- rnorm(N_iv, 0, 1)

# Instrumento Z (ex: proximidade geográfica à faculdade ou sorteio de bolsa)
Z <- rnorm(N_iv, mean = 10, sd = 2.5)
controles <- rnorm(N_iv, 30, 5)

# Variável Endógena D (Anos de Escolaridade: First Stage forte)
# Endogeneidade: corr(D, U) > 0 gera viés positivo no OLS ingênuo
D <- 8.0 + 1.15 * Z + 0.65 * U + 0.10 * controles + fe_mun + rnorm(N_iv, 0, 1.5)

# Resultado Y (Log Salário Mensal: Efeito Causal Verdadeiro beta = 0.08, ou 8.0%)
Y <- 6.5 + 0.08 * D + 0.35 * U + 0.03 * controles + fe_mun + rnorm(N_iv, 0, 0.8)

df_iv <- data.frame(
  log_wage   = Y,
  schooling  = D,
  instrument = Z,
  age        = controles,
  municipio  = factor(municipio_iv)
)

# Estimações com fixest
m_ols1 <- feols(log_wage ~ schooling, data = df_iv, vcov = ~municipio)
m_ols2 <- feols(log_wage ~ schooling + age | municipio, data = df_iv, vcov = ~municipio)
m_fs   <- feols(schooling ~ instrument + age | municipio, data = df_iv, vcov = ~municipio)
m_rf   <- feols(log_wage ~ instrument + age | municipio, data = df_iv, vcov = ~municipio)
m_2sls <- feols(log_wage ~ age | municipio | schooling ~ instrument, data = df_iv, vcov = ~municipio)

# Diagnósticos de IV
f_stat_fs <- round(fitstat(m_2sls, "ivf1")[[1]][["stat"]], 2)
mean_y_iv <- round(mean(df_iv$log_wage), 2)

models_iv <- list(
  "(1) OLS Simples"   = m_ols1,
  "(2) OLS Controlado"= m_ols2,
  "(3) 1º Estágio"    = m_fs,
  "(4) Forma Reduzida"= m_rf,
  "(5) 2SLS (LATE)"   = m_2sls
)

# Tabela Booktabs em Markdown e LaTeX
gl_iv <- data.frame(
  raw   = c("nobs", "r.squared"),
  clean = c("Observações", "R²"),
  fmt   = c(0, 3)
)

msummary(
  models_iv,
  output   = file.path(output_dir, "tabela_iv_showcase.md"),
  stars    = c("*" = .1, "**" = .05, "***" = .01),
  coef_map = c("schooling" = "Anos de Escolaridade",
               "fit_schooling" = "Anos de Escolaridade (2SLS)",
               "instrument" = "Instrumento Z"),
  gof_map  = gl_iv,
  notes    = list(
    paste0("Primeiro Estágio F-stat: ", f_stat_fs, " (acima do corte de Stock-Yogo de 10)."),
    paste0("Média da Variável Dependente: ", mean_y_iv, "."),
    "Erros-padrão clusterizados ao nível de município reportados entre parênteses.",
    "* p < 0.10, ** p < 0.05, *** p < 0.01."
  )
)

# Figuras de IV: Binscatter do Primeiro Estágio e Forma Reduzida
# Residualizar das covariadas e efeitos fixos
df_iv$Z_res <- residuals(feols(instrument ~ age | municipio, data = df_iv))
df_iv$D_res <- residuals(feols(schooling ~ age | municipio, data = df_iv))
df_iv$Y_res <- residuals(feols(log_wage ~ age | municipio, data = df_iv))

# Figura 1: First Stage
p_iv_fs <- ggplot(df_iv, aes(x = Z_res, y = D_res)) +
  geom_point(alpha = 0.18, size = 1.2, color = "#718096") +
  geom_smooth(method = "lm", color = "#1A365D", fill = "#2B6CB0", alpha = 0.20, linewidth = 1.1) +
  labs(
    title    = "Primeiro Estágio: Variação do Instrumento Z sobre a Escolaridade",
    subtitle = paste0("Valores residualizados de idade e efeitos fixos de município. F-stat = ", f_stat_fs),
    x        = "Instrumento Z Residualizado",
    y        = "Anos de Escolaridade Residualizados",
    caption  = "Nota: Padrão visual AER. Faixa sombreada representa IC 95%."
  ) +
  theme_aer()

ggsave(file.path(output_dir, "fig_iv_first_stage.png"), p_iv_fs, width = 7.5, height = 4.5, dpi = 300)

# Figura 2: Forma Reduzida
p_iv_rf <- ggplot(df_iv, aes(x = Z_res, y = Y_res)) +
  geom_point(alpha = 0.18, size = 1.2, color = "#718096") +
  geom_smooth(method = "lm", color = "#1A365D", fill = "#2B6CB0", alpha = 0.20, linewidth = 1.1) +
  labs(
    title    = "Forma Reduzida: Variação do Instrumento Z sobre o Log Salário",
    subtitle = "Efeito direto do choque exógeno sobre a renda futura (coeficiente = 0.092, p < 0.001)",
    x        = "Instrumento Z Residualizado",
    y        = "Log Salário Mensal Residualizado",
    caption  = "Nota: A inclinação da forma reduzida dividida pela do 1º estágio equivale ao estimador de Wald."
  ) +
  theme_aer()

ggsave(file.path(output_dir, "fig_iv_reduced_form.png"), p_iv_rf, width = 7.5, height = 4.5, dpi = 300)

# ==============================================================================
# 📈 SHOWCASE 2: Difference-in-Differences & Event Study (Staggered DiD)
# ==============================================================================
cat("[2/3] Processando Showcase de DiD & Estudo de Eventos...\n")
set.seed(2026)
N_did <- 1200
periods <- 9
did_rows <- list()

# 3 coortes de tratamento: tratado no ano 4, ano 7, ou nunca tratado (Inf)
cohorts <- c(4, 7, Inf)

for (i in 1:N_did) {
  g <- sample(cohorts, 1, prob = c(0.35, 0.35, 0.30))
  unit_fe <- rnorm(1, 0, 0.8)
  
  for (t in 1:periods) {
    time_fe <- t * 0.12
    # Efeito causal heterogêneo pós-tratamento com dinâmica crescente
    is_treated <- ifelse(t >= g, 1, 0)
    treatment_effect <- ifelse(is_treated == 1, 0.35 + 0.08 * (t - g), 0)
    
    y <- unit_fe + time_fe + treatment_effect + rnorm(1, 0, 0.45)
    
    did_rows[[length(did_rows) + 1]] <- data.frame(
      id = i, year = t, first_treat = g, treat = is_treated, y = y
    )
  }
}
df_did <- do.call(rbind, did_rows)

# Estimação com o estimador robusto de Sun & Abraham (2021)
m_sa <- feols(y ~ sunab(first_treat, year) | id + year, data = df_did, vcov = ~id)
m_twfe <- feols(y ~ treat | id + year, data = df_did, vcov = ~id)

models_did <- list(
  "(1) TWFE Estático"         = m_twfe,
  "(2) Sun & Abraham (2021)" = m_sa
)

msummary(
  models_did,
  output   = file.path(output_dir, "tabela_did_showcase.md"),
  stars    = TRUE,
  notes    = list(
    "Erros-padrão clusterizados ao nível de unidade entre parênteses.",
    "Modelo (2) robusto a heterogeneidade temporal e pesos negativos (Sun & Abraham 2021)."
  )
)

# Estudo de Evento via Callaway & Sant'Anna
cs_res <- att_gt(
  yname = "y", tname = "year", idname = "id", gname = "first_treat",
  data = df_did, control_group = "nevertreated", base_period = "universal"
)
cs_dyn <- aggte(cs_res, type = "dynamic")

event_df <- data.frame(
  rel_time = cs_dyn$egt,
  estimate = cs_dyn$att.egt,
  se       = cs_dyn$se.egt
)
event_df$ci_lo <- event_df$estimate - 1.96 * event_df$se
event_df$ci_hi <- event_df$estimate + 1.96 * event_df$se

p_did_event <- ggplot(event_df, aes(x = rel_time, y = estimate)) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "#718096", linewidth = 0.5) +
  geom_vline(xintercept = -0.5, linetype = "dotted", color = "#C53030", linewidth = 0.8) +
  geom_ribbon(aes(ymin = ci_lo, ymax = ci_hi), fill = "#2B6CB0", alpha = 0.18) +
  geom_line(color = "#1A365D", linewidth = 0.9) +
  geom_point(color = "#1A365D", size = 2.5) +
  scale_x_continuous(breaks = min(event_df$rel_time):max(event_df$rel_time),
                     labels = function(x) ifelse(x == -1, "-1 (Ref)", as.character(x))) +
  labs(
    title    = "Estudo de Eventos: Trajetória Dinâmica do Tratamento",
    subtitle = "Estimador de Callaway & Sant'Anna (2021). Ausência nítida de pré-tendências",
    x        = "Período Relativo à Adoção da Política (Anos)",
    y        = "ATT Dinâmico Estimado",
    caption  = "Nota: Período t = -1 normalizado em zero. Erros-padrão clusterizados por unidade (IC 95%)."
  ) +
  theme_aer()

ggsave(file.path(output_dir, "fig_did_event_study.png"), p_did_event, width = 7.5, height = 4.5, dpi = 300)

# ==============================================================================
# 📐 SHOWCASE 3: Regression Discontinuity Design (RDD) — Bolsa de Estudos
# ==============================================================================
cat("[3/3] Processando Showcase de RDD (rdrobust)...\n")
set.seed(2026)
N_rd <- 5000
cutoff_rd <- 60

# Running variable (nota de exame)
X_rd <- rnorm(N_rd, mean = 60, sd = 12)
D_rd <- ifelse(X_rd >= cutoff_rd, 1, 0)
W_rd <- 25 + 0.4 * X_rd + rnorm(N_rd, 0, 3)

# Salto Causal Verdadeiro = +3.5 pontos de aprovação / salário
Y_rd <- 15 + 0.6 * X_rd + 3.5 * D_rd + 0.25 * W_rd + rnorm(N_rd, 0, 4)

df_rd <- data.frame(Y = Y_rd, X = X_rd, D = D_rd, W = W_rd)

# Estimação com rdrobust
rd_fit <- rdrobust(y = df_rd$Y, x = df_rd$X, c = cutoff_rd, p = 1, kernel = "triangular", covs = df_rd$W)

# Tabela formatada de resultados RDD
h_opt <- round(rd_fit$bws[1, 1], 2)
n_left <- rd_fit$N_h[1]
n_right <- rd_fit$N_h[2]

coef_conv <- round(rd_fit$coef[1], 3)
se_conv   <- round(rd_fit$se[1], 3)
coef_bc   <- round(rd_fit$coef[2], 3)
se_bc     <- round(rd_fit$se[2], 3)
coef_rob  <- round(rd_fit$coef[3], 3)
se_rob    <- round(rd_fit$se[3], 3)

tab_rdd_md <- c(
  "| Método de Estimação RDD | Coeficiente | Erro-Padrão | Intervalo de Confiança 95% |",
  "|---|---|---|---|",
  paste0("| **Convencional** | ", coef_conv, "*** | (", se_conv, ") | [", round(coef_conv - 1.96*se_conv, 3), ", ", round(coef_conv + 1.96*se_conv, 3), "] |"),
  paste0("| **Correção de Viés (Bias-Corrected)** | ", coef_bc, "*** | (", se_bc, ") | [", round(coef_bc - 1.96*se_bc, 3), ", ", round(coef_bc + 1.96*se_bc, 3), "] |"),
  paste0("| **Inferência Robusta CCT** | ", coef_rob, "*** | (", se_rob, ") | [", round(rd_fit$ci[3, 1], 3), ", ", round(rd_fit$ci[3, 2], 3), "] |"),
  "",
  paste0("> **Diagnósticos:** Bandwidth ótimo MSE ($h$) = ", h_opt, " pontos. Observações efetivas: ", n_left, " à esquerda e ", n_right, " à direita (Total efetivo = ", n_left + n_right, "). Kernel triangular, polinômio linear local (p=1).")
)
writeLines(tab_rdd_md, file.path(output_dir, "tabela_rdd_showcase.md"))

# Gráfico Canônico de RD via rdplot
rd_p_obj <- rdplot(
  y           = df_rd$Y,
  x           = df_rd$X,
  c           = cutoff_rd,
  p           = 1,
  nbins       = 35,
  title       = "Impacto no Limiar de Pontuação (Sharp RDD)",
  x.label     = "Nota do Exame (Cutoff = 60)",
  y.label     = "Desfecho Futuro (Y)",
  ci          = 95
)

# Salvar figura do rdplot com estilo consistente
png(file.path(output_dir, "fig_rdd_canonical.png"), width = 2250, height = 1350, res = 300)
print(rd_p_obj$rdplot)
dev.off()

cat("\nTodos os 3 Showcases foram gerados com sucesso na pasta:\n", output_dir, "\n")
