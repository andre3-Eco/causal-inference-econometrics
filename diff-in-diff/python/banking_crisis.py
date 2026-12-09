"""
Banking Crisis DiD (Angrist & Pischke 2015, Cap 5.1)

Estima efeito da intervencao do Fed durante a Depressao no 6th District (Atlanta)
em comparacao ao 8th District (St. Louis) que nao interveio.

Data: 1929 (pre) e 1933 (pos).
"""
import numpy as np
import pandas as pd
import statsmodels.api as sm
import statsmodels.formula.api as smf

np.random.seed(99)

# DGP: Sixth District tem menos falhas pos-intervencao
# Eighth District (controle): tendencia secular de aumento de falhas
n_banks_per_district_year = 100

df = pd.DataFrame([
    {'district': 'Sixth', 'year': 1929, 'failures': np.random.normal(20, 5, n_banks_per_district_year)},
    {'district': 'Sixth', 'year': 1933, 'failures': np.random.normal(15 + 0 - 8, 5, n_banks_per_district_year)},  # intervencao reduziu em ~8
    {'district': 'Eighth', 'year': 1929, 'failures': np.random.normal(22, 5, n_banks_per_district_year)},
    {'district': 'Eighth', 'year': 1933, 'failures': np.random.normal(28, 5, n_banks_per_district_year)},  # aumento de ~6 sem interv.
])
df['post'] = (df['year'] == 1933).astype(int)
df['treat'] = (df['district'] == 'Sixth').astype(int)
df['treat_post'] = df['treat'] * df['post']

print("=== Means ===")
print(df.groupby(['district', 'year'])['failures'].mean())

# --- 2x2 DiD manual ---
sixth_pre, sixth_post = df[(df.district=='Sixth')&(df.year==1929)]['failures'].mean(), df[(df.district=='Sixth')&(df.year==1933)]['failures'].mean()
eighth_pre, eighth_post = df[(df.district=='Eighth')&(df.year==1929)]['failures'].mean(), df[(df.district=='Eighth')&(df.year==1933)]['failures'].mean()

di_change = (sixth_post - sixth_pre)
control_change = (eighth_post - eighth_pre)
did = di_change - control_change
print(f"\n2x2 DiD: {did:.3f}")
print(f"(Sixth mudou {di_change:.2f}; Eighth mudou {control_change:.2f})")

# --- Regressao DiD ---
model = smf.ols('failures ~ treat + post + treat_post', data=df)
result = model.fit(cov_type='cluster', cov_kwds={'groups': df['district']})
print("\n=== Regression DiD ===")
print(result.summary().tables[1])
print(f"\nCoeficiente treat_post = efeito DiD: {result.params['treat_post']:.3f}")
