# Tests for data loading and metric calculations.
#
# Run with: testthat::test_dir("tests/testthat")
# Or inside RStudio: devtools::test()

library(testthat)

source("../../R/01_load_data.R")
source("../../R/04_parametric_fits.R")
source("../../R/05_insurance_metrics.R")

test_that("rotterdam loads with expected shape and derived variables", {
  dat <- load_rotterdam()
  expect_s3_class(dat, "tbl_df")
  expect_gt(nrow(dat), 2500)
  expect_true(all(c("time_years", "nodes_cat", "size", "grade", "age_c") %in%
                  names(dat)))
  expect_setequal(levels(dat$nodes_cat), c("0", "1-3", "4+"))
  expect_setequal(levels(dat$size), c("<=20", "20-50", ">50"))
  expect_true(all(dat$time_years >= 0))
  expect_true(all(dat$death %in% c(0, 1)))
})

test_that("build_strata returns the full pre-specified set", {
  s <- build_strata()
  expect_equal(nrow(s), 6)
  expect_true("Reference (best case)" %in% s$label)
  expect_true(all(c("age_c", "size", "nodes_cat", "grade", "hormon", "chemo")
                  %in% names(s)))
})

test_that("mortality ratio is 1 for the reference stratum", {
  dat <- load_rotterdam()
  fit <- fit_parametric(dat, "gompertz")
  mr <- mortality_ratio(fit, build_strata(), horizon = 10)
  ref <- mr$MR[mr$label == "Reference (best case)"]
  expect_equal(ref, 1, tolerance = 1e-6)
})

test_that("EDR is zero for the reference stratum and non-negative elsewhere", {
  dat <- load_rotterdam()
  fit <- fit_parametric(dat, "gompertz")
  edr <- excess_death_rate(fit, build_strata(), horizon = 10)
  ref <- edr$EDR_per_1000[edr$label == "Reference (best case)"]
  others <- edr$EDR_per_1000[edr$label != "Reference (best case)"]
  expect_equal(ref, 0, tolerance = 1e-6)
  expect_true(all(others >= -1e-6))
})

test_that("YLL is non-negative for all strata relative to reference", {
  dat <- load_rotterdam()
  fit <- fit_parametric(dat, "gompertz")
  yll <- years_life_lost(fit, build_strata(), horizon = 15)
  ref <- yll$YLL[yll$label == "Reference (best case)"]
  expect_equal(ref, 0, tolerance = 1e-6)
  expect_true(all(yll$YLL >= -1e-6))
})
