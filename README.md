# Copper Prices, the Zambian Kwacha and Inflation (2000–2024)

**A multivariate time series analysis of macrofinancial transmission in a commodity-dependent economy**

BSc Statistics final-year research project (MAT4044), Department of Mathematics & Statistics, University of Zambia, 2026
Author: **Tapiwanashe Dzimba** · Supervisors: Dr. Taonaziso Chowa, Dr. Stanley Jere

---

## Overview

Copper makes up roughly 65–75% of Zambia's export earnings, so world copper prices can feed through to the Kwacha and from there to domestic prices. This project uses monthly data from January 2000 to December 2024 (T = 300) to study the links between:

- the international **copper price** (World Bank Pink Sheet),
- the **ZMW/USD exchange rate** (Bank of Zambia), and
- headline **CPI** (Zambia Statistics Agency).

It also tests whether those links got stronger during the 2008 financial crisis, the 2014–16 commodity slump and the 2020 COVID-19 shock.

![Conceptual framework](figures/fig2-1_conceptual_framework.svg)

## Methods

The analysis runs in R in five stages:

| Stage | What | Tools |
|---|---|---|
| 1 | Stationarity, order of integration, structural breaks | ADF, KPSS, Zivot–Andrews (`urca`) |
| 2 | Distributional properties of returns and inflation | Moments, Jarque–Bera (`tseries`) |
| 3 | Lag selection, VAR(3), Johansen cointegration, VECM | `vars`, `urca::ca.jo` |
| 4 | Predictive causality without pre-testing bias | Toda–Yamamoto VAR(p + d_max) Wald tests, HC3 robust |
| 5 | Stability under stress | Crisis vs non-crisis subsample correlations |

## Key results

- **Integration:** all three log series have unit roots in levels (ADF), and differencing removes them. Zivot–Andrews puts the most likely breaks at 2005-05 for copper, 2010-06 for FX and 2020-08 for CPI.
- **Cointegration:** the Johansen trace test finds one cointegrating vector (r = 0 rejected: 31.42 vs a 5% critical value of 29.68), so the three series share a long-run equilibrium.
- **Causality:** the exchange rate Granger-causes CPI (robust p = 0.0021). The test of copper Granger-causing the exchange rate is significant with classic standard errors (p = 0.0098) but not with robust ones (p = 0.1124).
- **Crisis amplification:** during crisis windows, the copper–FX correlation goes from −0.09 to −0.32 and the FX–inflation correlation from +0.14 to +0.29.

![Impulse response to a copper price shock](figures/fig4-3_impulse_response_copper_shock.png)

All result tables are in [`results/`](results/).

## Repository structure

```
├── R/analysis.R          # full five-stage analysis script
├── data/                 # monthly dataset, 2000–2024 (see data/README.md)
├── results/              # result tables (CSV)
└── figures/              # figures used in the report
```

## Reproducing the analysis

1. Install R (version 4.0 or later) and the packages:
   ```r
   install.packages(c("urca", "tseries", "vars", "strucchange", "sandwich"))
   ```
2. From the repository root, run:
   ```bash
   Rscript R/analysis.R
   ```
   The script writes its outputs to `results/`.

## Policy implications

- The **Bank of Zambia** can use foreign-exchange reserve buffers to smooth sharp depreciation when copper prices fall, and build those buffers up during copper booms.
- The **Ministry of Finance** can speed up diversification into non-mining exports to reduce the economy's exposure to copper.

## Limitations

The model has three variables, so other influences on inflation (monetary policy, fuel prices, agriculture) are left in the error terms. Granger causality measures predictive power, not structural cause. The Cholesky impulse responses depend on the variable ordering (copper → FX → CPI).
