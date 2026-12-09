# ==============================================================================
# Shift-Share Instrumental Variables (SSIV / Bartik) em R
# ==============================================================================
# Implementação completa baseada em:
# 1. Borusyak, Hull & Jaravel (REStud 2022): Choques Quase-Aleatórios e Regressão Setorial
# 2. Adão, Kolesár & Morales (QJE 2019): Erros-Padrão Robustos à Exposição
# 3. Goldsmith-Pinkham, Sorkin & Swift (AER 2020): Pesos de Rotemberg
#
# Dependências:
# install.packages(c("fixest", "data.table", "Matrix"))
# devtools::install_github("kolesarm/ShiftShareSE")
# ==============================================================================

library(fixest)
library(data.table)
library(Matrix)

# ------------------------------------------------------------------------------
# 1. FUNÇÃO AUXILIAR: Agregação ao Nível de Choque (Borusyak et al. 2022)
# ------------------------------------------------------------------------------
ssaggregate_r <- function(y, x, g, shares_mat, weights = NULL, controls = NULL, 
                          shock_controls = NULL, shock_clusters = NULL, add_sum_shares = TRUE) {
  
  L <- nrow(shares_mat)
  N <- ncol(shares_mat)
  
  if (is.null(weights)) {
    e <- rep(1 / L, L)
  } else {
    e <- weights / sum(weights)
  }
  
  # Checagem de shares incompletos (sum_n s_{ln} < 1)
  sum_s <- rowSums(shares_mat)
  is_incomplete <- !all(abs(sum_s - 1.0) < 1e-4)
  
  # Matriz de controles W
  ctrl_list <- list(matrix(1, nrow = L, ncol = 1))
  if (!is.null(controls)) {
    ctrl_list[[length(ctrl_list) + 1]] <- as.matrix(controls)
  }
  
  if (is_incomplete && add_sum_shares) {
    message(">> Alerta: Shares incompletos detectados (sum s_ln < 1). Adicionando S_l aos controles.")
    ctrl_list[[length(ctrl_list) + 1]] <- matrix(sum_s, ncol = 1)
  }

  if (!is.null(shock_controls)) {
    q_mat <- as.matrix(shock_controls)
    shock_ctrl_local <- shares_mat %*% q_mat
    ctrl_list[[length(ctrl_list) + 1]] <- shock_ctrl_local
  }
  
  W <- do.call(cbind, ctrl_list)
  
  # Residualização ponderada: v_perp = v - W (W'EW)^(-1) W'Ev
  # Robusto a colinearidade (coefs NA substituídos por zero)
  sqrt_e <- sqrt(e)
  W_w <- W * sqrt_e
  
  resid_weighted <- function(v) {
    v_w <- v * sqrt_e
    coefs <- qr.coef(qr(W_w), v_w)
    coefs[is.na(coefs)] <- 0
    pred <- W %*% coefs
    return(as.numeric(v - pred))
  }
  
  y_perp <- resid_weighted(y)
  x_perp <- resid_weighted(x)
  
  # Instrumento regional Z_l = S * g
  z <- as.numeric(shares_mat %*% g)
  z_perp <- resid_weighted(z)
  
  # Pesos agregados dos choques: s_n = S' * e
  s_n <- as.numeric(t(shares_mat) %*% e)
  s_n_safe <- ifelse(s_n > 1e-12, s_n, 1e-12)
  
  # Agregações no nível de choque
  y_bar_perp <- as.numeric(t(shares_mat) %*% (e * y_perp)) / s_n_safe
  x_bar_perp <- as.numeric(t(shares_mat) %*% (e * x_perp)) / s_n_safe
  z_bar_perp <- as.numeric(t(shares_mat) %*% (e * z_perp)) / s_n_safe
  
  # Métricas de Concentração
  HHI <- sum(s_n^2)
  N_eff <- 1 / HHI
  
  # Estimador 2SLS (Proposições 1 e 2 de BHJ 2022)
  cov_gy <- sum(s_n * g * y_bar_perp)
  cov_gx <- sum(s_n * g * x_bar_perp)
  if (abs(cov_gx) < 1e-12) {
    stop("Primeiro estágio nulo: covariância ponderada entre choques e tratamento é zero.")
  }
  beta_ssiv <- cov_gy / cov_gx
  
  # Verificação da equivalência com 2SLS regional
  cov_zy_reg <- sum(e * z * y_perp)
  cov_zx_reg <- sum(e * z * x_perp)
  beta_regional <- cov_zy_reg / cov_zx_reg
  
  # Resíduo no nível de choque
  eps_bar <- y_bar_perp - beta_ssiv * x_bar_perp
  
  # Resíduo dos choques (g_tilde): projeção com intercepto
  if (!is.null(shock_controls)) {
    q_mat <- as.matrix(shock_controls)
    has_const <- any(apply(q_mat, 2, function(col) length(unique(col)) == 1 && col[1] != 0))
    if (!has_const) {
      Q_full <- cbind(1, q_mat)
    } else {
      Q_full <- q_mat
    }
    Q_w <- Q_full * sqrt(s_n)
    g_w <- g * sqrt(s_n)
    delta <- qr.coef(qr(Q_w), g_w)
    delta[is.na(delta)] <- 0
    g_tilde <- as.numeric(g - Q_full %*% delta)
  } else {
    g_mean <- sum(s_n * g) / sum(s_n)
    g_tilde <- g - g_mean
  }
  
  # Erro-padrão robusto à exposição
  denom <- sum(s_n * g_tilde * x_bar_perp)
  
  if (is.null(shock_clusters)) {
    omega <- (s_n * g_tilde * eps_bar)^2
    var_beta <- sum(omega) / (denom^2)
  } else {
    score <- s_n * g_tilde * eps_bar
    clust_scores <- tapply(score, shock_clusters, sum)
    var_beta <- sum(clust_scores^2) / (denom^2)
  }
  
  se_ssiv <- sqrt(max(var_beta, 1e-14))
  t_stat <- beta_ssiv / se_ssiv
  p_val <- 2 * (1 - pnorm(abs(t_stat)))
  
  # Primeiro Estágio F-stat
  cov_gz <- sum(s_n * g * z_bar_perp)
  pi_fs <- cov_gx / cov_gz
  eps_fs <- x_bar_perp - pi_fs * z_bar_perp
  if (is.null(shock_clusters)) {
    var_fs <- sum((s_n * g_tilde * eps_fs)^2)
  } else {
    score_fs <- s_n * g_tilde * eps_fs
    var_fs <- sum(tapply(score_fs, shock_clusters, sum)^2)
  }
  se_fs <- sqrt(var_fs) / abs(sum(s_n * g_tilde * z_bar_perp))
  F_fs <- (pi_fs / se_fs)^2

  # Decomposição de Pesos de Rotemberg (Goldsmith-Pinkham et al. 2020)
  alpha_rotemberg <- (s_n * g * x_bar_perp) / cov_gx
  beta_just_identified <- ifelse(abs(x_bar_perp) > 1e-12, y_bar_perp / x_bar_perp, NA)
  rotemberg_df <- data.frame(
    sector = 1:N,
    s_n = s_n,
    g_n = g,
    alpha_rotemberg = alpha_rotemberg,
    beta_n = beta_just_identified
  )
  rotemberg_df <- rotemberg_df[order(-rotemberg_df$alpha_rotemberg), ]
  
  return(list(
    beta = beta_ssiv,
    beta_regional = beta_regional,
    se = se_ssiv,
    t_stat = t_stat,
    p_value = p_val,
    ci_95 = c(beta_ssiv - 1.96 * se_ssiv, beta_ssiv + 1.96 * se_ssiv),
    first_stage_pi = pi_fs,
    first_stage_F = F_fs,
    herfindahl = HHI,
    n_eff = N_eff,
    max_share = max(s_n),
    is_incomplete = is_incomplete,
    rotemberg_weights = rotemberg_df
  ))
}

# ------------------------------------------------------------------------------
# 2. EXEMPLO DE APLICAÇÃO: REGRESSÃO REGIONAL COM FIXEST E AKM
# ------------------------------------------------------------------------------
# Suponha um data.frame 'df_regional' com dados de municípios/commuting zones:
# - outcome: delta_emprego_mfg
# - treatment: exposicao_importacoes_china
# - instrument: z_bartik
# - controls: escolaridade, participacao_feminina, soma_shares_mfg
# - cluster: estado

# Modelo Regional 2SLS Canônico com Incomplete Shares Interagido com Período:
# fit_regional <- feols(
#   delta_emprego_mfg ~ escolaridade + participacao_feminina + 
#     soma_shares_mfg:as.factor(ano) | regiao_censo |
#     exposicao_importacoes_china ~ z_bartik,
#   data = df_regional,
#   weights = ~populacao_inicial,
#   cluster = ~estado
# )
# summary(fit_regional)

# Para inferência robusta Adao-Kolesar-Morales (2019):
# library(ShiftShareSE)
# fit_akm <- ivreg_ss(
#   formula = delta_emprego_mfg ~ exposicao_importacoes_china + soma_shares_mfg | 
#             escolaridade + participacao_feminina,
#   X = "exposicao_importacoes_china",
#   Z = "z_bartik",
#   data = df_regional,
#   weights = populacao_inicial,
#   shares = matriz_shares,
#   sector_c = clusters_sic3
# )
# summary(fit_akm)
