"""
Pseudo-replicacao: RAND Health Insurance Experiment (Angrist & Pischke 2015, Cap 1.1)

Estrutura: comparar outcomes entre grupos com diferentes niveis de cost-sharing.
Dados reais: `causaldata` (não incluido, instalar separadamente).
"""
import numpy as np
import pandas as pd
import statsmodels.api as sm

# Simular estrutura equivalente a um experimento randomizado
np.random.seed(42)
n = 4000

# Randomizacao perfeita
group = np.random.choice(['catastrophic', 'deductible', 'coinsurance', 'free'],
                         size=n, p=[0.25, 0.25, 0.25, 0.25])

df = pd.DataFrame({
    'group': group,
    'is_treated': (group != 'catastrophic').astype(int),  # tratamento = qualquer seguro
    'health_baseline': np.random.normal(3.5, 1, n),  # pretratamento
    'age': np.random.normal(40, 10, n),
    'female': np.random.binomial(1, 0.5, n)
})

# Efeito causal pequeno (kappa ~ 0.05), mais uso para treated
kappa = 0.05
df['health_post'] = (df['health_baseline']
                     + kappa * df['is_treated']
                     + np.random.normal(0, 1, n))

# Balance check (deve mostrar grupos similares)
print("=== Balance ===")
print(df.groupby('group')[['age', 'female', 'health_baseline']].mean())

# Estimativa de ATE via diff-in-means
treated = df.loc[df.is_treated == 1, 'health_post']
control = df.loc[df.is_treated == 0, 'health_post']
ate = treated.mean() - control.mean()
se = np.sqrt(treated.var()/len(treated) + control.var()/len(control))
print(f"\nATE estimate: {ate:.4f}  (true kappa = {kappa})")
print(f"SE: {se:.4f}")
print(f"95% CI: [{ate - 1.96*se:.4f}, {ate + 1.96*se:.4f}]")

# Regressao com controle
X = sm.add_constant(df[['is_treated', 'age', 'female']])
ols = sm.OLS(df['health_post'], X).fit(cov_type='HC1')
print("\n=== OLS ===")
print(ols.summary().tables[1])
