"""
KIPP Charter Schools (Angrist & Pischke 2015, Cap 3.1)

IV setup:
- Z = ganhar na lottery de admissao
- D = frequentar KIPP
- Y = math score

LATE = Wald estimator = reduced form / first stage
"""
import numpy as np
import pandas as pd
import statsmodels.api as sm
from linearmodels.iv import IV2SLS

np.random.seed(7)
n = 1000

# DGP: lottery afeta frequencia, frequentar afeta score
df = pd.DataFrame({
    'lottery_won': np.random.binomial(1, 0.5, n),
})
# Compliance imperfect: ~78% dos winners frequentam, ~0% dos losers
df['kipp_attend'] = (df['lottery_won'] == 1).astype(int) & (np.random.uniform(size=n) < 0.78)
# Lastres que conseguiram por outros meios
df.loc[(df['lottery_won'] == 0) & (np.random.uniform(size=n) < 0.05), 'kipp_attend'] = 1

true_late = 0.48  # efeito causal para compliers (0.48 SD em math scores)
df['math_score'] = (0.0 + true_late * df['kipp_attend'] + np.random.normal(0, 1, n))

# --- Wald estimator (variação simples) ---
winners = df[df['lottery_won'] == 1]
losers = df[df['lottery_won'] == 0]
first_stage = winners['kipp_attend'].mean() - losers['kipp_attend'].mean()
reduced_form = winners['math_score'].mean() - losers['math_score'].mean()
wald = reduced_form / first_stage
print(f"First stage: {first_stage:.4f}")
print(f"Reduced form: {reduced_form:.4f}")
print(f"Wald estimator (LATE): {wald:.4f}")
print(f"True LATE: {true_late}")

# --- 2SLS via linearmodels ---
formula = IV2SLS.from_formula('math_score ~ 1 + [kipp_attend ~ lottery_won]', data=df)
result = formula.fit(cov_type='clustered', clusters=df['lottery_won'])
print("\n=== 2SLS ===")
print(result.summary.tables[1])
