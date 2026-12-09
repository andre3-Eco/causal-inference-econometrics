"""
Tale of Two Colleges (Angrist & Pischke 2015, Cap 2.1)

Comparacao de salarios entre alunos de faculdades privadas e publicas:
- OLS bruto
- Adicionar controls (SAT, selectivity)
- Demonstrar OVB formula
"""
import numpy as np
import pandas as pd
import statsmodels.api as sm

np.random.seed(123)
n = 5000

# Efeito causal: selectivity importa, private nao
df = pd.DataFrame({
    'ability': np.random.normal(0, 1, n),
    'sat_score': np.random.normal(1200, 100, n),
})
df['private'] = (0.5*df['ability'] + 0.3*(df['sat_score']-1200)/100 + np.random.normal(0, 1, n) > 0.3).astype(int)
df['selectivity'] = 0.7*df['ability'] + 0.3*(df['sat_score']-1200)/100 + np.random.normal(0, 0.5, n)

# Outcome (log earnings): efeito de ability + selectivity, mas nao do "private" em si
df['log_earnings'] = (10
                      + 0.5*df['ability']
                      + 0.4*df['selectivity']
                      + 0.05*df['private']  # retorno causal de PRIVADO e zero
                      + np.random.normal(0, 1, n))

# 1) Regressao curta (sem controls): vies via omitted variables
X_short = sm.add_constant(df[['private']])
print("=== Curta (sem controls) ===")
print(sm.OLS(df['log_earnings'], X_short).fit(cov_type='HC1').summary().tables[1])

# 2) Regressao longa: controlando por ability e selectivity
X_long = sm.add_constant(df[['private', 'ability', 'selectivity']])
print("\n=== Longa (com controls) ===")
print(sm.OLS(df['log_earnings'], X_long).fit(cov_type='HC1').summary().tables[1])

# 3) Demonstrar OVB formula
# OVB = efeito de omitted (ability) em Y * coef regressao ability em (private, ...)
print("\n=== OVB diagnosis ===")
# Regrida ability em private (o efeito "includido" da omitida)
print("Regressao ability ~ private:")
X_ovb = sm.add_constant(df[['private']])
print(sm.OLS(df['ability'], X_ovb).fit().params)
