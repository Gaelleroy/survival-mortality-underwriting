# Protocol: Mortality Rating from a Breast Cancer Cohort

**Version 1.0.** Pre-specified before any results were inspected.

## Objective

Produce, from the public Rotterdam breast cancer cohort, a set of
mortality metrics directly usable by a life underwriting manual:
hazard ratio (adjusted), mortality ratio, excess death rate per 1,000
person-years, and years of life lost, for a clinically meaningful
risk-factor stratification.

## Data

- Source: `survival::rotterdam` (R package `survival`, version 3.5 or
  later).
- No exclusions beyond those already present in the packaged dataset.
- Time origin: date of primary surgery (as packaged).
- Primary outcome: all-cause death (`death`), with follow-up time
  `dtime` in days, converted to years for reporting.

## Covariates

Pre-specified covariate set for the multivariable model:

- `age` at diagnosis (continuous, centred at 55).
- `size` (3 categories: <= 20 mm, 21-50 mm, > 50 mm).
- `nodes` number of positive nodes (modelled with a restricted cubic
  spline, 3 knots at the 10th, 50th, and 90th percentiles).
- `grade` (2 vs 3).
- `hormon` (yes/no).
- `chemo` (yes/no).

## Analysis ladder (pre-specified order)

1. Non-parametric: Kaplan-Meier overall, and stratified by nodes
   category (0, 1-3, >= 4) and by grade. Log-rank test for each.
2. Cox PH, univariable for each covariate, then multivariable with the
   pre-specified set above.
3. Proportional hazards check: `cox.zph` globally and per covariate;
   if any covariate violates PH at p < 0.05, refit stratified on that
   covariate (sensitivity analysis), not the primary.
4. Parametric alternative: fit Weibull, log-normal, and Gompertz using
   `flexsurv::flexsurvreg`, each with the same covariate set. Rank by
   AIC and report the winner as the primary extrapolation model.
5. Insurance metric translation on the primary parametric model:
   - **Mortality ratio (MR)** = h_stratum / h_reference, averaged
     over the follow-up window. Reference stratum: node-negative,
     grade 2, size <= 20 mm, age 55, no hormone or chemo (i.e. the
     best-prognosis applicant).
   - **Excess death rate (EDR)** = (events_stratum / PY_stratum) minus
     (events_reference / PY_reference), scaled per 1,000 person-years.
     Computed empirically from the data and from the parametric
     extrapolation at 5, 10, 15 years.
   - **Years of life lost (YLL)** = restricted mean survival time
     (reference) minus restricted mean survival time (stratum), over
     a 15-year horizon from the parametric fit.

## Decision rules (pre-specified)

- If multiple parametric models land within 2 AIC of each other,
  prefer Gompertz (industry convention for life mortality tables).
- If PH is grossly violated (global p < 0.001), the primary HR table
  becomes stratified, and the unstratified result moves to the
  appendix.
- No covariate is added or removed after seeing the mortality numbers.
  New hypotheses are logged in a `DEVIATIONS.md` file if any arise.

## Deliverables

- `reports/survival-analysis.qmd` (rendered to HTML).
- A one-page table summarising HR, MR, EDR, and YLL by risk stratum
  ("manual-ready table").
- `tests/testthat/` passing on data prep and metric calculations.

## Not in scope

- Reference mortality tables from population life tables (would be
  the next step in a real underwriting submission; here we reference
  within-cohort).
- Competing-risks analysis (future extension; all-cause death only).
- Individual-patient-data synthesis across multiple cohorts.
