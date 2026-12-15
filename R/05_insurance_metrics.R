# 05_insurance_metrics.R
#
# Translation layer: convert survival estimates into the three metrics
# a life underwriting manual cares about.
#
#   mortality_ratio(): ratio of stratum hazard to reference-stratum
#     hazard, averaged over a horizon. In insurance language this is
#     the MR; ratings of 150% mean "1.5x the expected deaths".
#
#   excess_death_rate(): (deaths per 1000 PY in stratum) minus
#     (deaths per 1000 PY in reference). Positive values are extra
#     deaths attributable to the risk factor. This is the number
#     actuaries price against.
#
#   years_life_lost(): RMST (reference) - RMST (stratum) over a
#     horizon (default 15 years). Direct translation to a "debit of
#     N years" on the manual.
#
# These are *within-cohort* metrics. A real underwriting submission
# would anchor to a population life table instead of the best-prognosis
# stratum. We flag this explicitly in the report.

suppressPackageStartupMessages({
  library(flexsurv)
  library(dplyr)
  library(tibble)
})

# Build a small "applicant" grid representing distinct risk strata.
build_strata <- function() {
  tibble::tribble(
    ~label,                   ~age_c, ~size,    ~nodes_cat, ~grade, ~hormon, ~chemo,
    "Reference (best case)",       0, "<=20",   "0",        "2",    0,       0,
    "Node 1-3, grade 2",            0, "20-50",  "1-3",      "2",    0,       0,
    "Node 1-3, grade 3",            0, "20-50",  "1-3",      "3",    0,       0,
    "Node 4+, grade 2",             0, "20-50",  "4+",       "2",    0,       0,
    "Node 4+, grade 3",             0, "20-50",  "4+",       "3",    0,       0,
    "Node 4+, >50mm, grade 3",      0, ">50",    "4+",       "3",    0,       0
  ) |>
    mutate(
      size      = factor(size, levels = c("<=20", "20-50", ">50")),
      nodes_cat = factor(nodes_cat, levels = c("0", "1-3", "4+")),
      grade     = factor(grade, levels = c("2", "3"))
    )
}

# summary.flexsurvreg(..., tidy = TRUE) returns a long data frame but
# only carries over model covariates from `newdata`. Our `label` column
# is a descriptive identifier (not in the model), so it is dropped. We
# re-attach it based on the known row ordering: for each newdata row,
# all requested t values appear in sequence.
surv_by_strata <- function(fit, strata, t) {
  # ci = FALSE skips the parametric bootstrap, which otherwise balloons
  # memory at 200 timepoints x 6 strata x 1000 bootstrap samples.
  s <- summary(fit, newdata = strata, t = t, type = "survival",
               tidy = TRUE, ci = FALSE)
  s$label <- rep(strata$label, each = length(t))
  tibble::as_tibble(s)
}

# RMST from a flexsurv fit, by stratum, integrating the survival
# curve to the horizon.
rmst_by_stratum <- function(fit, strata, horizon = 15) {
  times <- seq(0, horizon, length.out = 200)
  surv <- surv_by_strata(fit, strata, times)
  surv |>
    dplyr::group_by(.data$label) |>
    dplyr::summarise(
      rmst = pracma::trapz(.data$time, .data$est),
      .groups = "drop"
    )
}

# Mortality ratio: average hazard ratio over the horizon.
# Equivalent to -log(S_stratum)/-log(S_ref) at the horizon, which is
# the ratio of cumulative hazards.
mortality_ratio <- function(fit, strata, horizon = 15) {
  surv_h <- surv_by_strata(fit, strata, horizon)
  ref_s <- surv_h$est[surv_h$label == "Reference (best case)"]
  ref_H <- -log(ref_s)

  surv_h |>
    dplyr::mutate(
      cum_hazard = -log(.data$est),
      MR         = .data$cum_hazard / ref_H
    ) |>
    dplyr::select(.data$label, .data$est, .data$cum_hazard, .data$MR)
}

# Excess death rate per 1,000 person-years, at the horizon.
# (Deaths per 1000 PY in stratum) - (deaths per 1000 PY in reference).
excess_death_rate <- function(fit, strata, horizon = 15) {
  surv_h <- surv_by_strata(fit, strata, horizon)
  # deaths per PY at the horizon approximated by -log(S)/horizon * 1000
  surv_h <- surv_h |>
    dplyr::mutate(deaths_per_1000 = (-log(.data$est) / horizon) * 1000)
  ref <- surv_h$deaths_per_1000[surv_h$label == "Reference (best case)"]
  surv_h |>
    dplyr::mutate(EDR_per_1000 = .data$deaths_per_1000 - ref) |>
    dplyr::select(.data$label, .data$deaths_per_1000, .data$EDR_per_1000)
}

# Years of life lost at the horizon relative to the reference stratum.
years_life_lost <- function(fit, strata, horizon = 15) {
  r <- rmst_by_stratum(fit, strata, horizon = horizon)
  ref <- r$rmst[r$label == "Reference (best case)"]
  r |>
    dplyr::mutate(YLL = ref - .data$rmst)
}

# One-stop summary table for the underwriting-manual-style output.
underwriting_table <- function(fit, horizon = 15) {
  strata <- build_strata()
  mr  <- mortality_ratio(fit, strata, horizon)
  edr <- excess_death_rate(fit, strata, horizon)
  yll <- years_life_lost(fit, strata, horizon)

  mr |>
    dplyr::left_join(edr, by = "label") |>
    dplyr::left_join(yll, by = "label") |>
    dplyr::mutate(
      survival_pct  = round(100 * est, 1),
      MR_pct        = round(100 * MR, 0),
      EDR_per_1000  = round(EDR_per_1000, 1),
      YLL_years     = round(YLL, 1)
    ) |>
    dplyr::select(label, survival_pct, MR_pct, EDR_per_1000, YLL_years)
}
