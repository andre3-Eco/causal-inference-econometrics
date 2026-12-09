---
title: "Randomized Trials in R — Practical Guide"
tags: [r, randomized-trials, practical]
---

# Randomized Trials in R

Practical walkthrough for analyzing a randomized trial (RCT) end-to-end in R.

## Canonical References (memory-based, didactic)

- **R Gerald (J-PAL Stata manual) — using `lm`/`feols` for ATE/ITT/ATET estimation.** Reference: https://www.povertyactionlab.org/methodology-evaluation-notes (general method notes)
- **Cunningham, S. (2021).** *Causal Inference: The Mixtape*. Chapter 1 (Randomized Trials).  https://mixtape.scunning.com/
- **Imai, K. (2018).** *Quantitative Social Science*. Chapter on experiments with `estimatr` package.
- **Blair, G.; Cooper, J.; Coppock, A.; Humphreys, M.; Sonnet, L. (2024).** *Declining Democracy and Declining Data Quality* and other estimatr docs. https://declaredesign.org/r/estimatr/

We follow **estimatr + fixest + modelsummary + ggplot2** because they are the canonical modern stack for RCT analysis.

## Repos canonicales (knowledge-level)
- **Cunningham mixtape (ch1)**: code at https://github.com/scunning/mixtape (uses lm_robust for ITT/cluster-robust).
- **J-PAL reference Stata/R materials**: https://www.povertyactionlab.org/training/evaluations-workshops
- **blair cooper coppock estimatr repo**: https://declaredesign.org/r/estimatr/

## Stack used here
- `fixest` — `feols` (with `~ i(...)`, cluster-robust SEs)
- `estimatr` — `lm_robust`, `difference_in_means`, `horvitz_thompson` estimators
- `modelsummary` — LaTeX/HTML tables with cluster-robust SEs from fixest/estimatr
- `ggplot2` — balance plots, distributions

## Files
1. `data-format.md` — expected columns
2. `01_basic.R` — ITT, TOT, balance, common pitfalls
3. `02_results_table.R` — modelsummary export
4. `03_visualization.R` — balance plot, ATE plot

## Until we have the real data
We simulate a simple RCT aligned with the Mastering 'Metrics RAND HIE example. Replace with `haven::read_dta("yourfile.dta")` once you have real data.
