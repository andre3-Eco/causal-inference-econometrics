"""
Shift-Share Instrumental Variables (SSIV) & Shock-Level Aggregation (ssaggregate)
==================================================================================
Baseado em:
Borusyak, Kirill, Peter Hull, and Xavier Jaravel (2022).
"Quasi-Experimental Shift-Share Research Designs."
The Review of Economic Studies, 89(1): 181-213.

Implementação em Python com suporte a:
1. Agregação ao nível de choques (ssaggregate)
2. Equivalência exata entre 2SLS regional e 2SLS no nível de choque (Proposições 1 e 2)
3. Erros-padrão robustos à exposição (Exposure-Robust SE com heteroscedasticidade ou clusters)
4. Diagnóstico de concentração de choques (Herfindahl H e N_eff)
5. Verificação e correção mandatória de shares incompletos (Incomplete Shares)
"""

import numpy as np
import pandas as pd
from scipy import stats
from typing import Dict, List, Optional, Tuple, Union


class ShiftShareIV:
    """
    Estimador de Variáveis Instrumentais Shift-Share (SSIV / Bartik) via
    procedimento de equivalência ao nível de choques de Borusyak, Hull & Jaravel (2022).
    """

    def __init__(
        self,
        y: Union[np.ndarray, pd.Series, str],
        x: Union[np.ndarray, pd.Series, str],
        g: Union[np.ndarray, pd.Series, str],
        shares: Union[np.ndarray, pd.DataFrame],
        weights: Optional[Union[np.ndarray, pd.Series, str]] = None,
        controls: Optional[Union[np.ndarray, pd.DataFrame, List[str]]] = None,
        shock_controls: Optional[Union[np.ndarray, pd.DataFrame]] = None,
        shock_clusters: Optional[Union[np.ndarray, pd.Series]] = None,
        data: Optional[pd.DataFrame] = None,
        check_incomplete_shares: bool = True,
        auto_add_sum_shares: bool = True,
    ):
        """
        Parâmetros:
        -----------
        y : array-like ou str
            Variável de resultado regional (L x 1).
        x : array-like ou str
            Variável de tratamento endógeno regional (L x 1).
        g : array-like ou str
            Vetor de choques agregados setoriais (N x 1).
        shares : 2D array-like ou DataFrame (L x N)
            Matriz de participações (shares) locais s_{ln}.
        weights : array-like ou str, opcional
            Pesos amostrais regionais e_l (ex: população). Se None, usa pesos iguais 1/L.
        controls : array-like ou DataFrame, opcional
            Controles regionais w_l (L x K). Intercepto é adicionado automaticamente.
        shock_controls : array-like ou DataFrame, opcional
            Controles no nível do choque q_n (N x K_q). São convertidos para w_l via soma ponderada.
        shock_clusters : array-like, opcional
            Identificador de clusters de setores c(n) para cálculo de erros agrupados.
        data : DataFrame, opcional
            DataFrame contendo as colunas se nomes em strings forem passados.
        check_incomplete_shares : bool, default True
            Se True, audita se sum_n s_{ln} == 1 para todas as localidades.
        auto_add_sum_shares : bool, default True
            Se True e os shares forem incompletos, inclui a soma S_l como controle automaticamente.
        """
        # Extração de vetores do DataFrame se aplicável
        if data is not None:
            if isinstance(y, str):
                y = data[y].to_numpy()
            if isinstance(x, str):
                x = data[x].to_numpy()
            if isinstance(g, str):
                g = data[g].to_numpy()
            if isinstance(weights, str):
                weights = data[weights].to_numpy()
            if isinstance(controls, list) and len(controls) > 0 and isinstance(controls[0], str):
                controls = data[controls].to_numpy()
            if isinstance(shares, (list, tuple, pd.Index)) and len(shares) > 0 and isinstance(shares[0], str):
                shares = data[list(shares)].to_numpy()
            elif isinstance(shares, pd.DataFrame):
                shares = shares.to_numpy()
            if isinstance(shock_clusters, str):
                shock_clusters = data[shock_clusters].to_numpy()

        self.y = np.asarray(y, dtype=float).ravel()
        self.x = np.asarray(x, dtype=float).ravel()
        self.g = np.asarray(g, dtype=float).ravel()
        self.shares = np.asarray(shares, dtype=float)

        if self.shares.ndim != 2:
            raise ValueError(f"shares deve ser uma matriz 2D (L x N), formato recebido: {self.shares.shape}")

        self.L, self.N = self.shares.shape
        if self.L == 0 or self.N == 0:
            raise ValueError(f"Dimensões inválidas: matriz de shares vazia com dimensões {self.shares.shape}")

        if len(self.y) != self.L or len(self.x) != self.L:
            raise ValueError(f"Dimensões incompatíveis: y({len(self.y)}), x({len(self.x)}) e shares({self.shares.shape})")
        if len(self.g) != self.N:
            raise ValueError(f"Dimensões incompatíveis: g({len(self.g)}) e shares({self.shares.shape})")

        # Validação de NaNs ou Infs (Auditoria NVIDIA NIM)
        for name, arr in [("y", self.y), ("x", self.x), ("g", self.g), ("shares", self.shares)]:
            if not np.all(np.isfinite(arr)):
                raise ValueError(f"Entrada '{name}' contém valores ausentes (NaN) ou infinitos (Inf).")

        if np.any(self.shares < -1e-6):
            raise ValueError("Matriz de shares contém valores estritamente negativos.")

        # Pesos amostrais e_l
        if weights is None:
            self.e = np.ones(self.L) / self.L
        else:
            self.e = np.asarray(weights, dtype=float).ravel()
            if not np.all(np.isfinite(self.e)):
                raise ValueError("Vetor de pesos 'weights' contém valores ausentes ou infinitos.")
            if np.any(self.e <= 0):
                raise ValueError("Pesos amostrais 'weights' devem ser estritamente positivos.")
            self.e = self.e / np.sum(self.e)

        # Checagem de shares incompletos (Incomplete Shares)
        self.check_incomplete_shares = check_incomplete_shares
        self.auto_add_sum_shares = auto_add_sum_shares
        self.sum_shares = np.sum(self.shares, axis=1)
        self.is_incomplete = not np.allclose(self.sum_shares, 1.0, atol=1e-4)

        if self.is_incomplete and self.check_incomplete_shares and not self.auto_add_sum_shares:
            import warnings
            warnings.warn(
                "Shares incompletos detectados (sum s_ln < 1). Sem controlar por S_l (auto_add_sum_shares=False), "
                "o estimador SSIV captura o nível de especialização local e violará a exogeneidade se E[g] != 0.",
                UserWarning,
            )

        # Controles regionais
        ctrl_list = []
        if controls is not None:
            c_arr = np.asarray(controls, dtype=float)
            if c_arr.ndim == 1:
                c_arr = c_arr.reshape(-1, 1)
            ctrl_list.append(c_arr)

        if self.is_incomplete and auto_add_sum_shares:
            ctrl_list.append(self.sum_shares.reshape(-1, 1))

        # Controles de choques setoriais (q_n) transformados em controles locais
        if shock_controls is not None:
            q_arr = np.asarray(shock_controls, dtype=float)
            if q_arr.ndim == 1:
                q_arr = q_arr.reshape(-1, 1)
            # w_tilde_l = S * q
            shock_ctrl_local = self.shares @ q_arr
            ctrl_list.append(shock_ctrl_local)
            self.shock_controls = q_arr
        else:
            self.shock_controls = None

        if len(ctrl_list) > 0:
            user_controls = np.hstack(ctrl_list)
            # Adicionar constante
            self.W = np.column_stack([np.ones(self.L), user_controls])
        else:
            self.W = np.ones((self.L, 1))

        self.shock_clusters = shock_clusters
        self.results_ = {}

    def _weighted_residualize(self, v: np.ndarray) -> np.ndarray:
        """
        Residualiza um vetor ou matriz v em relação aos controles W usando pesos e.
        v_perp = v - W (W' E W)^(-1) W' E v
        """
        W = self.W
        e = self.e
        # Matriz ponderada W_e = sqrt(e) * W
        sqrt_e = np.sqrt(e)[:, None]
        W_w = W * sqrt_e
        
        if v.ndim == 1:
            v_w = v * np.sqrt(e)
            beta, _, _, _ = np.linalg.lstsq(W_w, v_w, rcond=None)
            pred = W @ beta
            return v - pred
        else:
            v_w = v * sqrt_e
            beta, _, _, _ = np.linalg.lstsq(W_w, v_w, rcond=None)
            pred = W @ beta
            return v - pred

    def aggregate_to_shocks(self) -> Dict[str, np.ndarray]:
        """
        Realiza a agregação exata ao nível de choques conforme BHJ (2022).
        Retorna:
        - s_n: pesos agregados dos choques
        - y_bar_perp: média residualizada do resultado
        - x_bar_perp: média residualizada do tratamento
        - z_bar_perp: média residualizada do instrumento Shift-Share
        """
        # 1. Residualizar outcome e treatment em nível regional
        y_perp = self._weighted_residualize(self.y)
        x_perp = self._weighted_residualize(self.x)

        # Instrumento regional Z_l = S * g
        z = self.shares @ self.g
        z_perp = self._weighted_residualize(z)

        # 2. Pesos setoriais s_n = sum_l e_l * s_{ln} = S' * e
        s_n = self.shares.T @ self.e

        # Evitar divisão por zero se algum setor tiver peso nulo
        eps = 1e-12
        s_n_safe = np.where(s_n > eps, s_n, eps)

        # 3. Agregações ponderadas ao nível de choque:
        # v_bar_n = (S' * E * v_perp) / s_n
        ey_perp = self.e * y_perp
        ex_perp = self.e * x_perp
        ez_perp = self.e * z_perp

        y_bar_perp = (self.shares.T @ ey_perp) / s_n_safe
        x_bar_perp = (self.shares.T @ ex_perp) / s_n_safe
        z_bar_perp = (self.shares.T @ ez_perp) / s_n_safe

        # 4. Concentração Herfindahl e N efetivo
        herfindahl = np.sum(s_n ** 2)
        n_eff = 1.0 / herfindahl if herfindahl > 0 else 0.0

        return {
            "s_n": s_n,
            "y_bar_perp": y_bar_perp,
            "x_bar_perp": x_bar_perp,
            "z_bar_perp": z_bar_perp,
            "y_perp_regional": y_perp,
            "x_perp_regional": x_perp,
            "z_perp_regional": z_perp,
            "z_regional": z,
            "herfindahl": herfindahl,
            "n_eff": n_eff,
        }

    def fit(self) -> "ShiftShareIV":
        """
        Estima a regressão 2SLS via procedimento de choque e computa
        erros-padrão robustos à exposição.
        """
        agg = self.aggregate_to_shocks()
        s_n = agg["s_n"]
        y_bar = agg["y_bar_perp"]
        x_bar = agg["x_bar_perp"]
        z_bar = agg["z_bar_perp"]
        g = self.g

        # Proposição 1 & 2: beta_SSIV = sum(s_n * g_n * y_bar) / sum(s_n * g_n * x_bar)
        cov_gy = np.sum(s_n * g * y_bar)
        cov_gx = np.sum(s_n * g * x_bar)

        if np.abs(cov_gx) < 1e-12:
            raise ValueError("Primeiro estágio nulo: covariância ponderada entre choques e tratamento é zero.")

        beta_ssiv = cov_gy / cov_gx

        # Verificação da equivalência com 2SLS regional:
        # beta_reg = sum(e_l * z_l * y_perp) / sum(e_l * z_l * x_perp)
        cov_zy_reg = np.sum(self.e * agg["z_regional"] * agg["y_perp_regional"])
        cov_zx_reg = np.sum(self.e * agg["z_regional"] * agg["x_perp_regional"])
        beta_regional = cov_zy_reg / cov_zx_reg

        # Primeiro estágio no nível de choque:
        # Regressão de x_bar_perp em z_bar_perp instrumentado por g_n ponderado por s_n
        # pi = sum(s_n * g_n * x_bar) / sum(s_n * g_n * z_bar)
        cov_gz = np.sum(s_n * g * z_bar)
        pi_fs = cov_gx / cov_gz if np.abs(cov_gz) > 1e-12 else np.nan

        # Resíduos do segundo estágio no nível de choque: epsilon_bar_n = y_bar - beta * x_bar
        eps_bar = y_bar - beta_ssiv * x_bar

        # Resíduo dos choques (g_tilde_n): se houver shock_controls q_n
        if self.shock_controls is not None:
            # Projeção de g em (1, q_n) ponderada por s_n conforme Proposição 5 (eq. 10) de BHJ (2022)
            q_mat = self.shock_controls
            # Verifica se já há uma coluna constante
            has_const = any(
                np.allclose(q_mat[:, col], q_mat[0, col]) and not np.allclose(q_mat[:, col], 0)
                for col in range(q_mat.shape[1])
            )
            if not has_const:
                Q_full = np.column_stack([np.ones((self.N, 1)), q_mat])
            else:
                Q_full = q_mat
            sqrt_s = np.sqrt(s_n)[:, None]
            Q_w = Q_full * sqrt_s
            g_w = g * np.sqrt(s_n)
            delta, _, _, _ = np.linalg.lstsq(Q_w, g_w, rcond=None)
            g_tilde = g - Q_full @ delta
        else:
            # Subtrair média ponderada para garantir E[g_tilde] = 0
            g_mean = np.sum(s_n * g) / np.sum(s_n)
            g_tilde = g - g_mean

        # Erro Padrão Robusto à Exposição (Exposure-Robust SE):
        # Var(beta) = [sum_n s_n^2 * g_tilde_n^2 * eps_bar_n^2] / [sum_n s_n * g_tilde_n * x_bar_n]^2
        denom = np.sum(s_n * g_tilde * x_bar)

        if self.shock_clusters is None:
            # Heteroskedasticity-Robust (HC1)
            omega_i = (s_n * g_tilde * eps_bar) ** 2
            var_num = np.sum(omega_i)
        else:
            # Cluster-Robust no nível setorial c(n)
            clusters = pd.Series(self.shock_clusters)
            score_i = s_n * g_tilde * eps_bar
            df_score = pd.DataFrame({"score": score_i, "cluster": clusters})
            cluster_sums = df_score.groupby("cluster")["score"].sum().to_numpy()
            var_num = np.sum(cluster_sums ** 2)

        var_beta = var_num / (denom ** 2)
        se_exposure_robust = np.sqrt(np.maximum(var_beta, 1e-14))

        # Estatística t e p-valor
        t_stat = beta_ssiv / se_exposure_robust
        p_val = 2.0 * (1.0 - stats.norm.cdf(np.abs(t_stat)))
        ci_lower = beta_ssiv - 1.95996 * se_exposure_robust
        ci_upper = beta_ssiv + 1.95996 * se_exposure_robust

        # F-statistic do primeiro estágio no nível de choque
        # t_fs = cov_gx / sqrt(var_num_fs)
        eps_fs = x_bar - pi_fs * z_bar
        if self.shock_clusters is None:
            var_num_fs = np.sum((s_n * g_tilde * eps_fs) ** 2)
        else:
            score_fs = s_n * g_tilde * eps_fs
            df_fs = pd.DataFrame({"score": score_fs, "cluster": pd.Series(self.shock_clusters)})
            var_num_fs = np.sum(df_fs.groupby("cluster")["score"].sum().to_numpy() ** 2)

        denom_fs = np.sum(s_n * g_tilde * z_bar)
        se_fs = np.sqrt(var_num_fs) / np.abs(denom_fs) if np.abs(denom_fs) > 1e-12 else np.nan
        t_fs = pi_fs / se_fs if se_fs > 0 else np.nan
        f_stat_fs = t_fs ** 2 if not np.isnan(t_fs) else np.nan

        self.results_ = {
            "beta": beta_ssiv,
            "beta_regional_exact": beta_regional,
            "se": se_exposure_robust,
            "t_stat": t_stat,
            "p_value": p_val,
            "ci_95": (ci_lower, ci_upper),
            "first_stage_pi": pi_fs,
            "first_stage_se": se_fs,
            "first_stage_F": f_stat_fs,
            "herfindahl": agg["herfindahl"],
            "n_eff": agg["n_eff"],
            "max_share": np.max(s_n),
            "N_shocks": self.N,
            "L_regions": self.L,
            "is_incomplete_shares": self.is_incomplete,
            "agg_data": agg,
        }
        return self

    def summary(self) -> str:
        """Retorna sumário formatado da estimação Shift-Share IV."""
        if not self.results_:
            raise RuntimeError("Execute .fit() antes de chamar .summary()")

        r = self.results_
        eq_str = "Sim" if np.isclose(r['beta'], r['beta_regional_exact']) else "Não"
        lines = [
            "=" * 74,
            "  RESULTADOS DA ESTIMAÇÃO SHIFT-SHARE IV (BORUSYAK, HULL & JARAVEL 2022)  ",
            "=" * 74,
            f"  Coeficiente Causal (beta):          {r['beta']:12.6f}",
            f"  Erro Padrão Robusto à Exposição:    {r['se']:12.6f}",
            f"  Estatística t de Wald:               {r['t_stat']:12.4f}",
            f"  p-valor (bilateral):                {r['p_value']:12.4e}",
            f"  Intervalo de Confiança (95%):       [{r['ci_95'][0]:.6f}, {r['ci_95'][1]:.6f}]",
            "-" * 74,
            f"  Primeiro Estágio pi:                 {r['first_stage_pi']:12.6f}",
            f"  Primeiro Estágio F-stat (Shock IV): {r['first_stage_F']:12.4f}",
            "-" * 74,
            f"  Número de Choques (N):              {r['N_shocks']:12d}",
            f"  Número de Localidades (L):          {r['L_regions']:12d}",
            f"  Concentração Herfindahl (H):        {r['herfindahl']:12.6f}",
            f"  Tamanho Efetivo de Choques (N_eff): {r['n_eff']:12.2f}",
            f"  Peso do Maior Setor (max s_n):      {r['max_share']:12.4%}",
            f"  Shares Incompletos (< 1):           {'Sim (Corrigido com S_l)' if r['is_incomplete_shares'] else 'Não (Soma = 1)'}",
            f"  Equivalência Numérica Exata:        {eq_str:12s} (|diff| = {abs(r['beta'] - r['beta_regional_exact']):.2e})",
            "=" * 74,
        ]
        return "\n".join(lines)

    def compute_rotemberg_weights(self) -> pd.DataFrame:
        """
        Computa a decomposição canônica de pesos de Rotemberg de Goldsmith-Pinkham, Sorkin & Swift (AER 2020).
        Propriedade:
            beta_SSIV = sum_{n=1}^N alpha_n * beta_n
        onde:
            alpha_n = (s_n * g_n * x_bar_n^perp) / [sum_k s_k * g_k * x_bar_k^perp]
            beta_n = y_bar_n^perp / x_bar_n^perp
        """
        if not self.results_:
            self.fit()

        agg = self.results_["agg_data"]
        s_n = agg["s_n"]
        y_bar = agg["y_bar_perp"]
        x_bar = agg["x_bar_perp"]
        g = self.g

        cov_gx = np.sum(s_n * g * x_bar)
        if np.abs(cov_gx) < 1e-12:
            raise ValueError("Covariância ponderada entre choques e tratamento é zero.")

        alpha_n = (s_n * g * x_bar) / cov_gx
        beta_n = np.where(np.abs(x_bar) > 1e-12, y_bar / x_bar, np.nan)

        df_rot = pd.DataFrame({
            "sector": np.arange(self.N),
            "exposure_share_s_n": s_n,
            "shock_g_n": g,
            "rotemberg_weight_alpha_n": alpha_n,
            "just_identified_beta_n": beta_n,
        })
        return df_rot.sort_values(by="rotemberg_weight_alpha_n", ascending=False).reset_index(drop=True)

    def falsification_test(self, y_pre: Union[np.ndarray, pd.Series]) -> Dict[str, float]:
        """
        Realiza o teste de falsificação e pré-tendências de BHJ (2022, Seção 5.2).
        Regride a variável pré-determinada regional y_pre residualizada contra os choques g_n
        no nível setorial, ponderada por s_n.
        """
        y_pre_arr = np.asarray(y_pre, dtype=float).ravel()
        if len(y_pre_arr) != self.L:
            raise ValueError(f"Dimensões incompatíveis: y_pre({len(y_pre_arr)}) e L({self.L})")
        if not np.all(np.isfinite(y_pre_arr)):
            raise ValueError("y_pre contém valores ausentes (NaN) ou infinitos.")

        y_pre_perp = self._weighted_residualize(y_pre_arr)
        s_n = self.results_["agg_data"]["s_n"] if self.results_ else (self.shares.T @ self.e)
        s_n_safe = np.where(s_n > 1e-12, s_n, 1e-12)
        y_pre_bar = (self.shares.T @ (self.e * y_pre_perp)) / s_n_safe

        g_mean = np.sum(s_n * self.g) / np.sum(s_n)
        g_tilde = self.g - g_mean
        denom = np.sum(s_n * (g_tilde ** 2))
        if denom < 1e-12:
            raise ValueError("Variância ponderada dos choques é nula.")

        gamma = np.sum(s_n * g_tilde * y_pre_bar) / denom
        eps_pre = y_pre_bar - gamma * g_tilde

        if self.shock_clusters is None:
            var_num = np.sum((s_n * g_tilde * eps_pre) ** 2)
        else:
            score = s_n * g_tilde * eps_pre
            df_cl = pd.DataFrame({"score": score, "cluster": pd.Series(self.shock_clusters)})
            var_num = np.sum(df_cl.groupby("cluster")["score"].sum().to_numpy() ** 2)

        var_gamma = var_num / (denom ** 2)
        se_gamma = np.sqrt(np.maximum(var_gamma, 1e-14))
        t_stat = gamma / se_gamma
        p_val = 2.0 * (1.0 - stats.norm.cdf(np.abs(t_stat)))

        return {
            "gamma_pre": gamma,
            "se": se_gamma,
            "t_stat": t_stat,
            "p_value": p_val,
            "is_balanced": bool(p_val > 0.05),
        }
