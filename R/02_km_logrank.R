# 02_km_logrank.R
#
# Kaplan-Meier estimates and log-rank tests.
#
# These are the non-parametric foundation. Everything downstream
# (Cox, parametric fits, insurance metrics) should be consistent with
# what the KM curves show visually.

suppressPackageStartupMessages({
  library(survival)
  library(survminer)
})

km_overall <- function(dat) {
  survfit(Surv(time_years, death) ~ 1, data = dat)
}

km_by_nodes <- function(dat) {
  survfit(Surv(time_years, death) ~ nodes_cat, data = dat)
}

km_by_grade <- function(dat) {
  survfit(Surv(time_years, death) ~ grade, data = dat)
}

logrank_by_nodes <- function(dat) {
  survdiff(Surv(time_years, death) ~ nodes_cat, data = dat)
}

logrank_by_grade <- function(dat) {
  survdiff(Surv(time_years, death) ~ grade, data = dat)
}
