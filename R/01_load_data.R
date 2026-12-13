# 01_load_data.R
#
# Load the Rotterdam breast cancer cohort and derive the analysis
# variables we will use throughout the project.
#
# The Rotterdam data ships with the base `survival` package, so there is
# no external download. See ?survival::rotterdam for the data dictionary.

suppressPackageStartupMessages({
  library(survival)
  library(dplyr)
})

load_rotterdam <- function() {
  data("rotterdam", package = "survival", envir = environment())
  rotterdam |>
    as_tibble() |>
    mutate(
      # Time in years is friendlier for reporting than days.
      time_years = dtime / 365.25,

      # Nodal-status categories are what underwriters actually use.
      nodes_cat = cut(
        nodes,
        breaks = c(-Inf, 0, 3, Inf),
        labels = c("0", "1-3", "4+")
      ),

      # Size as already coded in the packaged data (<=20, 20-50, >50 mm).
      # Make it an ordered factor with a clean reference level.
      size = factor(size, levels = c("<=20", "20-50", ">50")),

      # Grade as factor (2 vs 3 in the packaged data).
      grade = factor(grade),

      # Age centred at 55 keeps the intercept interpretable.
      age_c = age - 55
    )
}
