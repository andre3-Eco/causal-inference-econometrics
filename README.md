# Causal Inference & Applied Econometrics Toolbox

A curated collection of reusable **R** and **Python** econometric templates, publication-grade visualization themes (AER style), and empirical replications for causal inference and impact evaluation.

| Event Study & DiD | Instrumental Variables (2SLS) | Matching & Covariate Balance | Regression Discontinuity (RDD) |
| :---: | :---: | :---: | :---: |
| ![Event Study](showcase-top-journals/fig_did_event_study.png) | ![IV Estimates](iv-2sls/r/plot_iv_coef.png) | ![Covariate Balance](matching-ipw/r/plot_match_love.png) | ![RDD Canonical](showcase-top-journals/fig_rdd_canonical.png) |

---

## Modules

| Directory | Method / Component | Languages | Key Outputs |
| :--- | :--- | :--- | :--- |
| [`diff-in-diff/`](diff-in-diff/) | Difference-in-Differences & Event Studies | `R` · `Python` | Two-way FE, staggered adoption templates & scripts |
| [`iv-2sls/`](iv-2sls/) | Instrumental Variables & Two-Stage Least Squares | `R` · `Python` | First-stage, reduced-form & 2SLS plots + LaTeX tables |
| [`matching-ipw/`](matching-ipw/) | Propensity Score Matching & Inverse Probability Weighting | `R` | Love plots, propensity overlap & balance diagnostics |
| [`rd-design/`](rd-design/) | Regression Discontinuity Design | `R` · `Python` | Local polynomial continuity & bandwidth routines |
| [`randomized-trials/`](randomized-trials/) | Randomized Controlled Trials (RCTs) | `R` · `Python` | Balance checks & treatment effect estimators |
| [`regression/`](regression/) | OLS, Fixed Effects & Robust Inference | `R` · `Python` | Baseline specifications & diagnostic tables |
| [`shift-share/`](shift-share/) | Shift-Share (Bartik) Designs | `Python` | Rotemberg/BHJ-ready empirical templates |
| [`themes/`](themes/) | Top-Journal Plotting Themes | `R` · `Python` | `theme_aer.R` & `theme_aer.py` (clean AER-style charts) |
| [`showcase-top-journals/`](showcase-top-journals/) | Integrated Top-Journal Showcase | `R` | Publication-ready DiD, IV, and RDD figures & tables |

---

## Visualization Standards (`themes/`)
Both [`themes/theme_aer.R`](themes/theme_aer.R) (`ggplot2`) and [`themes/theme_aer.py`](themes/theme_aer.py) (`matplotlib`) provide clean typography, subtle gridlines, and high-DPI export defaults inspired by *American Economic Review* / *Quarterly Journal of Economics* empirical graphics.

---

## License
Released under the [MIT License](LICENSE).
