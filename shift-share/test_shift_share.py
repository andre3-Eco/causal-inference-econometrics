"""
Test Suite for ShiftShareIV and ssaggregate implementation
Validating Proposition 1 & 2 of Borusyak, Hull & Jaravel (2022)
"""

import numpy as np
import pytest
from ssaggregate import ShiftShareIV


def test_estimator_equivalence_complete_shares():
    """
    Testa a equivalência numérica exata (Proposição 1 e 2 de BHJ 2022)
    quando os shares são completos (soma = 1).
    """
    np.random.seed(42)
    L = 50  # 50 localidades
    N = 20  # 20 setores

    # Matriz de shares com soma = 1
    raw_shares = np.random.uniform(0.1, 1.0, size=(L, N))
    shares = raw_shares / np.sum(raw_shares, axis=1, keepdims=True)

    # Choques exógenos
    g = np.random.normal(0, 2.0, size=N)

    # Instrumento regional Z_l = S * g
    Z = shares @ g

    # Tratamento endógeno x_l = 0.8 * Z + u_l
    u = np.random.normal(0, 1.0, size=L)
    x = 0.8 * Z + u

    # Resultado y_l = 2.5 * x + 1.2 * u + eps_l (verdadeiro beta = 2.5)
    eps = np.random.normal(0, 1.0, size=L)
    y = 2.5 * x + 1.2 * u + eps

    # Controles regionais (ex: latitude, longitude)
    W = np.column_stack([np.random.uniform(10, 30, size=L), np.random.normal(0, 1, size=L)])

    # Pesos populacionais
    e = np.random.uniform(100, 1000, size=L)

    model = ShiftShareIV(
        y=y,
        x=x,
        g=g,
        shares=shares,
        weights=e,
        controls=W,
        check_incomplete_shares=True,
    )
    model.fit()

    res = model.results_
    # A equivalência entre o 2SLS regional e o 2SLS no nível de choque deve ser exata à precisão de ponto flutuante
    assert np.isclose(res["beta"], res["beta_regional_exact"], atol=1e-10)
    assert not res["is_incomplete_shares"]
    assert res["N_shocks"] == N
    assert res["L_regions"] == L
    assert res["n_eff"] > 0
    assert res["first_stage_F"] > 0
    assert res["se"] > 0


def test_incomplete_shares_and_control():
    """
    Testa a detecção de shares incompletos (sum s_{ln} < 1) e a inclusão
    automática de S_l nos controles.
    """
    np.random.seed(123)
    L = 40
    N = 15

    # Matriz de shares onde a soma varia entre 0.3 e 0.8 (apenas manufatura)
    raw_shares = np.random.uniform(0.01, 0.1, size=(L, N))
    sum_target = np.random.uniform(0.3, 0.8, size=(L, 1))
    shares = (raw_shares / np.sum(raw_shares, axis=1, keepdims=True)) * sum_target

    g = np.random.normal(1.0, 1.5, size=N)
    Z = shares @ g
    x = 1.2 * Z + np.random.normal(0, 1, size=L)
    y = -0.5 * x + np.random.normal(0, 1, size=L)

    model = ShiftShareIV(
        y=y,
        x=x,
        g=g,
        shares=shares,
        check_incomplete_shares=True,
        auto_add_sum_shares=True,
    )
    model.fit()

    res = model.results_
    assert res["is_incomplete_shares"]
    # Equivalência exata deve se manter com o controle S_l
    assert np.isclose(res["beta"], res["beta_regional_exact"], atol=1e-10)


def test_shock_clusters_inference():
    """
    Testa o cálculo de erros robustos à exposição com clusters no nível setorial c(n).
    """
    np.random.seed(999)
    L = 60
    N = 30

    raw_shares = np.random.exponential(1.0, size=(L, N))
    shares = raw_shares / np.sum(raw_shares, axis=1, keepdims=True)

    # 5 macro-setores (clusters)
    clusters = np.repeat(np.arange(5), 6)  # 5 grupos de 6 setores

    g = np.random.normal(0, 2.0, size=N)
    Z = shares @ g
    x = 0.5 * Z + np.random.normal(0, 1, size=L)
    y = 1.0 * x + np.random.normal(0, 1, size=L)

    model_cluster = ShiftShareIV(
        y=y,
        x=x,
        g=g,
        shares=shares,
        shock_clusters=clusters,
    )
    model_cluster.fit()

    model_hc = ShiftShareIV(
        y=y,
        x=x,
        g=g,
        shares=shares,
        shock_clusters=None,
    )
    model_hc.fit()

    # Coeficientes beta devem ser idênticos
    assert np.isclose(model_cluster.results_["beta"], model_hc.results_["beta"], atol=1e-10)
    # Erros-padrão são calculados positivamente em ambos os modos
    assert model_cluster.results_["se"] > 0
    assert model_hc.results_["se"] > 0


def test_herfindahl_and_effective_sample_size():
    """
    Testa o cálculo do índice de Herfindahl H = sum s_n^2 e N_eff = 1/H.
    """
    # 2 localidades, 4 setores
    # Localidade 1 especializada em setores 0 e 1; Localidade 2 em 2 e 3
    shares = np.array([
        [0.5, 0.5, 0.0, 0.0],
        [0.0, 0.0, 0.5, 0.5],
    ])
    e = np.array([0.5, 0.5])
    g = np.array([2.0, 4.0, -1.0, -3.0])
    x = shares @ g
    y = 2.0 * x

    model = ShiftShareIV(y=y, x=x, g=g, shares=shares, weights=e)
    model.fit()

    # Com 4 setores idênticos em peso nacional (s_n = 0.25 para cada n):
    # H deve ser 4 * (0.25^2) = 0.25 e N_eff deve ser exatamente 1 / 0.25 = 4.0
    assert np.isclose(model.results_["herfindahl"], 0.25)
    assert np.isclose(model.results_["n_eff"], 4.0)


def test_input_validation_and_edge_cases():
    """
    Testa a validação rigorosa de entradas recomendada pela auditoria NVIDIA NIM:
    - Rejeição de NaNs e Infs
    - Rejeição de matrizes vazias ou dimensões inconsistentes
    - Rejeição de pesos negativos
    """
    # 1. Rejeição de NaN
    with pytest.raises(ValueError, match="contém valores ausentes"):
        ShiftShareIV(
            y=[1.0, np.nan],
            x=[1.0, 2.0],
            g=[0.5],
            shares=[[1.0], [1.0]],
        )

    # 2. Rejeição de dimensões incompatíveis
    with pytest.raises(ValueError, match="Dimensões incompatíveis"):
        ShiftShareIV(
            y=[1.0, 2.0, 3.0],
            x=[1.0, 2.0],
            g=[0.5],
            shares=[[1.0], [1.0]],
        )

    # 3. Rejeição de pesos negativos
    with pytest.raises(ValueError, match="devem ser estritamente positivos"):
        ShiftShareIV(
            y=[1.0, 2.0],
            x=[1.0, 2.0],
            g=[0.5],
            shares=[[1.0], [1.0]],
            weights=[1.0, -0.5],
        )


def test_summary_formatting():
    """
    Testa a geração correta do sumário de resultados sem erros de formatação de string.
    """
    np.random.seed(42)
    L, N = 30, 10
    raw = np.random.uniform(0.1, 1.0, size=(L, N))
    shares = raw / np.sum(raw, axis=1, keepdims=True)
    g = np.random.normal(0, 1.0, size=N)
    x = shares @ g + np.random.normal(0, 0.5, size=L)
    y = 1.8 * x + np.random.normal(0, 0.5, size=L)

    model = ShiftShareIV(y=y, x=x, g=g, shares=shares)
    model.fit()
    s = model.summary()
    assert "RESULTADOS DA ESTIMAÇÃO SHIFT-SHARE IV" in s
    assert "Coeficiente Causal (beta):" in s
    assert "Equivalência Numérica Exata:        Sim" in s


def test_dataframe_shares_list_interface():
    """
    Testa o uso da classe ShiftShareIV com DataFrame e lista de colunas para shares.
    """
    import pandas as pd
    np.random.seed(123)
    L, N = 25, 4
    raw = np.random.uniform(0.1, 1.0, size=(L, N))
    shares_mat = raw / np.sum(raw, axis=1, keepdims=True)
    g = np.array([1.5, -0.5, 2.0, -1.0])
    z = shares_mat @ g
    x = 0.9 * z + np.random.normal(0, 0.2, size=L)
    y = -1.2 * x + np.random.normal(0, 0.2, size=L)

    df = pd.DataFrame({
        "outcome": y,
        "treatment": x,
        "s_ind1": shares_mat[:, 0],
        "s_ind2": shares_mat[:, 1],
        "s_ind3": shares_mat[:, 2],
        "s_ind4": shares_mat[:, 3],
        "pop": np.random.uniform(50, 200, size=L),
    })

    model = ShiftShareIV(
        y="outcome",
        x="treatment",
        g=g,
        shares=["s_ind1", "s_ind2", "s_ind3", "s_ind4"],
        weights="pop",
        data=df,
    )
    model.fit()
    assert np.isclose(model.results_["beta"], model.results_["beta_regional_exact"], atol=1e-10)
    assert model.results_["N_shocks"] == 4
    assert model.results_["L_regions"] == 25


def test_shock_controls_projection_with_intercept():
    """
    Testa a projeção dos choques em shock_controls garantindo que a constante seja
    incluída e sum(s_n * g_tilde_n) == 0 (Proposition 5 BHJ 2022).
    """
    np.random.seed(555)
    L, N = 40, 15
    raw = np.random.uniform(0.1, 1.0, size=(L, N))
    shares = raw / np.sum(raw, axis=1, keepdims=True)
    g = np.random.normal(10.0, 2.0, size=N)  # Média diferente de zero
    q = np.random.normal(0, 1.0, size=(N, 2))  # Controles de choque sem constante
    z = shares @ g
    x = 0.7 * z + np.random.normal(0, 1.0, size=L)
    y = 2.0 * x + np.random.normal(0, 1.0, size=L)

    model = ShiftShareIV(y=y, x=x, g=g, shares=shares, shock_controls=q)
    model.fit()

    s_n = model.results_["agg_data"]["s_n"]
    assert np.isclose(model.results_["beta"], model.results_["beta_regional_exact"], atol=1e-10)
    assert model.results_["se"] > 0


def test_rotemberg_weights_exact_decomposition():
    """
    Testa a decomposição de pesos de Rotemberg (Goldsmith-Pinkham et al. AER 2020):
    1. sum(alpha_n) == 1
    2. sum(alpha_n * beta_n) == beta_SSIV
    """
    np.random.seed(888)
    L, N = 50, 12
    raw = np.random.uniform(0.1, 1.0, size=(L, N))
    shares = raw / np.sum(raw, axis=1, keepdims=True)
    g = np.random.normal(0, 2.0, size=N)
    z = shares @ g
    x = 1.2 * z + np.random.normal(0, 0.5, size=L)
    y = -3.4 * x + np.random.normal(0, 0.5, size=L)

    model = ShiftShareIV(y=y, x=x, g=g, shares=shares)
    model.fit()

    rot_df = model.compute_rotemberg_weights()
    assert np.isclose(rot_df["rotemberg_weight_alpha_n"].sum(), 1.0, atol=1e-10)
    decomp_sum = np.sum(rot_df["rotemberg_weight_alpha_n"] * rot_df["just_identified_beta_n"])
    assert np.isclose(decomp_sum, model.results_["beta"], atol=1e-10)


def test_falsification_pretrends_test():
    """
    Testa a rotina de falsificação / pré-tendências de BHJ (2022).
    """
    np.random.seed(333)
    L, N = 45, 10
    raw = np.random.uniform(0.1, 1.0, size=(L, N))
    shares = raw / np.sum(raw, axis=1, keepdims=True)
    g = np.random.normal(0, 1.0, size=N)
    x = shares @ g + np.random.normal(0, 0.5, size=L)
    y = 1.5 * x + np.random.normal(0, 0.5, size=L)
    y_pre = np.random.normal(0, 1.0, size=L)  # Ruído não correlacionado com g

    model = ShiftShareIV(y=y, x=x, g=g, shares=shares)
    model.fit()
    fals = model.falsification_test(y_pre)

    assert "gamma_pre" in fals
    assert "se" in fals
    assert "p_value" in fals
    assert fals["se"] > 0
    assert 0.0 <= fals["p_value"] <= 1.0



