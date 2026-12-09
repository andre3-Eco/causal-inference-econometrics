"""
Retorno a educacao via IV (Angrist & Pischke 2015, Cap 6.3)

IV strategy (Angrist & Krueger 1991):
- Z = quarter of birth (1=Q1, 4=Q4)
- D = anos de escolaridade
- Y = log earnings
- Premissa: nascidos no Q1 sao forçados a entrar na escola mais cedo (regra escolar) e tendem a sair mais cedo.

LATE estimado: ~7-8% por ano de schooling.
"""
import numpy as np
import pandas as pd
from linearmodels.iv import IV2SLS

np.random.seed(13)
n = 5000

df = pd.DataFrame({
    'qob': np.random.choice([1, 2, 3, 4], size=n),
    'ability': np.random.normal(0, 1, n),
})

# First stage: Q4 -> 0.1 ano a menos de schooling (violando estatal)
df['education'] = (12 + 7*df['ability']
                  - 0.04*(df['qob'] - 1)  # rule of thumb: escolares por estado
                  + np.random.normal(0, 1, n))

# True returns: ~7% por ano
true_return = 0.07
df['log_earnings'] = (5
                     + true_return * df['education']
                     + 0.05 * df['ability']
                     + np.random.normal(0, 0.5, n))

# --- 2SLS ---
dummies = pd.get_dummies(df['qob'], prefix='qob', drop_first=True)
exog = sm.add_constant(dummies) if False else None

formula = IV2SLS.from_formula('log_earnings ~ 1 + [education ~ qob]', data=df)
result = formula.fit(cov_type='robust')
print("=== IV (quarter of birth) ===")
print(result.summary.tables[1])
print(f"\nIV estimate: {result.params['education']:.4f}  (true: ~{true_return})")
print("Compare with OLS:")
import statsmodels.formula.api as smf
ols = smf.ols('log_earnings ~ education + qob', data=df).fit()
print(f"OLS: {ols.params['education']:.4f}")
