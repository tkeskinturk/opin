
test_that("decompPlot returns a ggplot from valid input", {
  skip_if_not_installed("ggplot2")

  d <- data.frame(
    period = c(1, 1, 2, 2, 3, 3),
    group  = c("a", "b", "a", "b", "a", "b"),
    y      = c(0.4, 0.6, 0.5, 0.5, 0.6, 0.4),
    share  = c(0.5, 0.5, 0.6, 0.4, 0.7, 0.3)
  )
  res <- decomp(d, "period", "group", "y", "share")

  expect_s3_class(decompPlot(res), "ggplot")
})

test_that("decompPlot rejects non-opin_decomp input", {
  expect_error(decompPlot(data.frame(x = 1)), "opin_decomp")
})