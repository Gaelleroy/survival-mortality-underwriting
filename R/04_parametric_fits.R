# 04_parametric_fits.R
#
# Parametric survival fits via flexsurv. Three distributions:
#
#   - Weibull: a general-purpose parametric survival model.
#   - Log-normal: often fits cancer survival well because of long tails.
#   - Gompertz: hazard rises exponentially; the standard distribution
#     for human all-cause mortality in life insurance work.
#
# The point of fitting a parametric model (versus staying with Cox) is
# that we need to extrapolate mortality beyond the observed follow-up
# window. Cox gives hazard ratios; parametric models give a full hazard
# curve we can integrate out to any horizon.

suppressPackageStartupMessages({
  library(flexsurv)
  library(dplyr)
})

fit_parametric <- function(dat, dist = c("weibull", "lnorm", "gompertz")) {
  dist <- match.arg(dist)
  flexsurvreg(
    Surv(time_years, death) ~ age_c + size + nodes_cat + grade + hormon + chemo,
    data = dat,
    dist = dist
  )
}

fit_all_parametric <- function(dat) {
  list(
    weibull  = fit_parametric(dat, "weibull"),
    lnorm    = fit_parametric(dat, "lnorm"),
    gompertz = fit_parametric(dat, "gompertz")
  )
}

compare_aic <- function(fits) {
  tibble::tibble(
    model = names(fits),
    AIC   = vapply(fits, AIC, numeric(1)),
    logLik = vapply(fits, function(f) as.numeric(logLik(f)), numeric(1))
  ) |>
    dplyr::arrange(AIC)
}
