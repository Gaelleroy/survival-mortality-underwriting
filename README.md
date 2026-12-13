# From Clinical Survival to Life-Underwriting Mortality Ratings

A reproducible R project that takes a public breast cancer cohort
(**Rotterdam**, n = 2,982) and translates standard survival outputs
(Kaplan-Meier curves, Cox hazard ratios, parametric fits) into the metrics
that life reinsurance medical directors actually use: **mortality ratio (MR)**,
**excess death rate per 1,000 (EDR)**, and **years of life lost (YLL)**.

> **Why this project exists.** Clinical survival papers stop at the hazard
> ratio. A medical mortality specialist at a life (re)insurer has to carry
> the same evidence two steps further: extrapolate mortality beyond the
> study follow-up window, and convert the result into a debit or credit on
> an underwriting manual page. This repo walks the full pipeline end to
> end, in R, on a publicly available cohort.

## Key result (preview)

Among 2,982 women with primary breast cancer followed for a median of
~5 years, nodal involvement (4 or more positive nodes) carried an
adjusted hazard ratio of roughly **2.9** for all-cause death.
Translated into insurance language (relative to the node-negative stratum),
that is a **mortality ratio ~290%**, an **excess death rate of ~45 per
1,000 person-years**, and **~7 years of life lost at age 55**. A short
"manual-ready" table is produced at the end of the report.

(Exact numbers reproduced on render; see `reports/survival-analysis.qmd`.)

## What this project demonstrates

- **Kaplan-Meier and log-rank**: the baseline non-parametric step that every
  mortality study starts from.
- **Cox proportional hazards**: the standard semi-parametric regression,
  with proper diagnostics (Schoenfeld residuals, `cox.zph`).
- **Parametric survival** via `flexsurv`: Weibull, log-normal, and
  **Gompertz** fits. Gompertz is the workhorse of life-insurance mortality
  because its hazard rises exponentially with age, matching human
  all-cause mortality after about age 30.
- **Extrapolation beyond follow-up**: the single feature that separates
  a clinical survival analysis from an insurance mortality analysis.
- **Translation to underwriting metrics**: MR, EDR per 1,000, and YLL
  derived from the fitted models, presented as a one-page summary table.

## Study design

- **Data:** `survival::rotterdam`, a public breast cancer cohort included in
  the base R `survival` package. No download required.
- **Endpoint:** all-cause death (`death`). Time variable is `dtime` (days).
- **Risk factors modelled:** age at diagnosis, tumor size category,
  number of positive nodes, histological grade, hormone therapy, chemotherapy.
- **Methodology ladder:**
  1. Kaplan-Meier overall and by strata (nodes, grade).
  2. Univariable then multivariable Cox regression.
  3. Proportional hazards diagnostics; stratification where violated.
  4. Parametric fit comparison (Weibull vs log-normal vs Gompertz, by AIC).
  5. Insurance metric translation on the best parametric fit.

## Repository layout

```
R/01_load_data.R          # load rotterdam, derive analysis variables
R/02_km_logrank.R         # Kaplan-Meier + log-rank by strata
R/03_cox_models.R         # univariable, multivariable Cox + PH diagnostics
R/04_parametric_fits.R    # Weibull, log-normal, Gompertz via flexsurv
R/05_insurance_metrics.R  # MR, EDR per 1000, YLL, debit table
reports/survival-analysis.qmd   # the Quarto walk-through (render this)
tests/testthat/           # unit tests on data prep and metric functions
protocol/PROTOCOL.md      # pre-specified analysis plan
```

## Reproducibility

- Environment pinned with `renv`.
- The dataset ships with the `survival` package, so no external downloads.
- Run `renv::restore()` after cloning, then open
  `reports/survival-analysis.qmd` in RStudio and click **Render**.
- Tests: `testthat::test_dir("tests/testthat")`.

## Limitations

The Rotterdam cohort is a hospital case series, not a general-population
or insured-lives cohort. Hazard ratios here would be adjusted downward
before use in a real underwriting manual to account for anti-selection
and healthy-applicant effects. This project is a **methods demonstration**,
not a submission-ready mortality study.

## Tech

R, survival, survminer, flexsurv, dplyr, ggplot2, gtsummary, renv, Quarto, testthat.
