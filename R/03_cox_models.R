# 03_cox_models.R
#
# Cox proportional hazards regression and PH diagnostics.
#
# We fit (a) univariable models for each pre-specified covariate and
# (b) the full multivariable model from the protocol. The `rms::rcs`
# term handles the non-linear effect of number of nodes.

suppressPackageStartupMessages({
  library(survival)
  library(rms)
})

cox_univariable <- function(dat) {
  covariates <- c("age_c", "size", "nodes_cat", "grade", "hormon", "chemo")
  lapply(covariates, function(v) {
    f <- as.formula(paste0("Surv(time_years, death) ~ ", v))
    coxph(f, data = dat)
  }) |>
    setNames(covariates)
}

cox_multivariable <- function(dat) {
  coxph(
    Surv(time_years, death) ~ age_c + size + rcs(nodes, 3) +
      grade + hormon + chemo,
    data = dat
  )
}

ph_diagnostics <- function(fit) {
  cox.zph(fit)
}
