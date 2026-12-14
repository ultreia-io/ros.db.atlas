test_that("loading the package refreshes the report date for the session", {
  # Simulate a package installed on an earlier day without changing the live namespace.
  namespace <- new.env(parent = emptyenv())
  namespace$DEFAULT_TIME_STAMP <- "2025-12-31"
  on_load <- .onLoad
  environment(on_load) <- list2env(list(
    asNamespace = function(pkgname) namespace,
    Sys.Date = function() as.Date("2026-01-01")
  ), parent = environment(on_load))

  on_load(tempdir(), "ros.db.atlas")
  expect_identical(namespace$DEFAULT_TIME_STAMP, "2026-01-01")
})
