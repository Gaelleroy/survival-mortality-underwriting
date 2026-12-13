# Entry point so that testthat::test_dir() or devtools::test() picks up
# the tests under tests/testthat/.

library(testthat)
test_dir("testthat")
