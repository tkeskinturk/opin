
# --- hand-computed example: 
## 2 groups, 2 periods. does `decomp` return correct values?

test_that("decomp returns correct structure and values", {
  d <- data.frame(
    period = c(1, 1, 2, 2),
    group  = c("a", "b", "a", "b"),
    y      = c(0.4, 0.6, 0.5, 0.5),
    share  = c(0.5, 0.5, 0.6, 0.4)
  )
  res <- decomp(d, "period", "group", "y", "share")

  expect_s3_class(res, "opin_decomp")
  expect_equal(nrow(res), 1L)
  expect_equal(res$C, -0.02)
  expect_equal(res$W, 0.00)
  expect_equal(res$R, 0.02)
  expect_equal(res$delta_ybar, res$C + res$W + res$R)
})

# --- multiple periods and group entry/exit
## does the accounting identity hold across periods and groups?

test_that("accounting identity holds across periods and group turnover", {
  d <- data.frame(
    period = c(1, 1, 2, 2, 3, 3),
    group  = c("a", "b", "a", "b", "a", "b"),
    y      = c(0.4, 0.6, 0.5, 0.5, 0.6, 0.4),
    share  = c(0.5, 0.5, 0.6, 0.4, 0.7, 0.3)
  )
  res <- decomp(d, "period", "group", "y", "share")
  expect_equal(res$delta_ybar, res$C + res$W + res$R)
})

# --- input validation
## does the input validation stage properly handle the data?
test_that("decomp rejects bad inputs", {
  expect_error(decomp(list(), 
                      "t", "g", "y", "s"), 
               "data frame")
  expect_error(decomp(data.frame(x = 1), 
                      "t", "g", "y", "s"), 
               "not found")
  expect_error(
    decomp(
      data.frame(period = 1:2, 
                 group = "a", 
                 y = c("x", "y"), 
                 share = 1),
      "period", "group", "y", "share"
    ),
    "numeric"
  )
  expect_error(
    decomp(
      data.frame(period = c(1, 1), 
                 group = c("a", "b"), 
                 y = c(.4, .6), 
                 share = c(.5, .5)),
      "period", "group", "y", "share"
    ),
    "2 time periods"
  )
})
