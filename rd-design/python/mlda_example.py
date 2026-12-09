"""
MLDA - Minimum Legal Drinking Age (Angrist & Pischke 2015, Cap 4.1)

Sharp RD:
- Running variable R = age (em anos fracionados ou dias)
- Cutoff c = 21
- Treatment D = 1 se R >= 21 (legalmente pode beber)
- Y = mortality rate
"""
import numpy as np
import pandas as pd
import statsmodels.api as sm

np.random.seed(42)
n = 5000

# Idades centradas no cutoff 21
df = pd.DataFrame({
    'age': np.random.uniform(19, 23, n),  # janela ao redor de 21
})
df['treated'] = (df['age'] >= 21).astype(int)

# Relacao polinomial suave + salto de ~9 mortes/100k no cutoff
true_te = 9.0
df['mortality'] = (5
                  + 0.5*(df['age']-20)**2
                  + true_te*df['treated']
                  + np.random.normal(0, 2, n))

# --- Regressao local: polinomio quadratico separado de cada lado ---
df['centered'] = df['age'] - 21
df['treated_centered'] = df['treated'] * df['centered']
df['centered2'] = df['centered']**2
df['treated_centered2'] = df['treated'] * df['centered2']

X = sm.add_constant(df[['treated', 'centered', 'treated_centered',
                         'centered2', 'treated_centered2']])
ols = sm.OLS(df['mortality'], X).fit(cov_type='HC1')
print("=== RD quadratic ===")
print(ols.summary().tables[1])

# Coeficiente de 'treated' = efeito no cutoff
print(f"\nIntercept jump at cutoff: {ols.params['treated']:.3f}")
print(f"True effect: {true_te}")

# --- Sensibilidade: bandwidth ---
print("\n=== Sensibilidade a bandwidth ===")
for h in [0.5, 1.0, 1.5, 2.0]:
    sub = df[(df['centered'] >= -h) & (df['centered'] <= h)].copy()
    sub['centered2'] = sub['centered']**2
    Xs = sm.add_constant(sub[['treated', 'centered', 'centered2']])
    est = sm.OLS(sub['mortality'], Xs).fit(cov_type='HC1')
    print(f"  h={h}: tau = {est.params['treated']:.3f}")
