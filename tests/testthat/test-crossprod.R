# xsum_crossprod() (design §5, D13): every cell is an exactly rounded dot
# product of two columns.

test_that("every cell equals the gmp rational oracle", {
  skip_if_not_installed("gmp")
  withr::local_seed(41)
  x <- random_matrix(30, 4)
  y <- random_matrix(30, 3)
  out <- xsum_crossprod(x, y)
  for (i in 1:4) {
    for (j in 1:3) {
      expect_identical(out[i, j], exact_dot(x[, i], y[, j]), info = paste(i, j))
    }
  }
})

test_that("every cell equals xsum_dot() of the two columns", {
  withr::local_seed(42)
  x <- random_matrix(200, 3)
  y <- random_matrix(200, 5)
  out <- xsum_crossprod(x, y)
  ref <- outer(1:3, 1:5, Vectorize(function(i, j) xsum_dot(x[, i], y[, j])))
  expect_identical(out, ref)
})

test_that("exact where crossprod() is not", {
  skip_if_not_installed("gmp")
  x <- cbind(c(1e8 + 1, 1), c(1, 1))
  y <- cbind(c(1e8 - 1, -1e16), c(1e20, -1e20))
  out <- xsum_crossprod(x, y)
  expect_identical(out[1, 1], -1)
  expect_identical(out[2, 2], 0)
  expect_identical(out[1, 2], exact_dot(x[, 1], y[, 2]))
})

test_that("crossprod(x) is symmetric bit for bit and equals crossprod(x, x)", {
  withr::local_seed(43)
  x <- random_matrix(50, 6)
  s <- xsum_crossprod(x)
  expect_identical(s, t(s))
  expect_identical(s, xsum_crossprod(x, x))
  expect_identical(diag(s), apply(x, 2, xsum_sqnorm))
})

test_that("shape and dimnames follow crossprod()", {
  x <- matrix(
    as.double(1:6),
    3,
    dimnames = list(c("r1", "r2", "r3"), c("a", "b"))
  )
  y <- matrix(as.double(1:9), 3, dimnames = list(NULL, c("u", "v", "w")))
  expect_identical(xsum_crossprod(x, y), crossprod(x, y))
  expect_identical(xsum_crossprod(x), crossprod(x))
  expect_identical(xsum_crossprod(1:3), crossprod(1:3) + 0)
  expect_identical(xsum_crossprod(x, c(1, 2, 3)), crossprod(x, c(1, 2, 3)))
  expect_identical(xsum_crossprod(c(1, 2, 3), y), crossprod(c(1, 2, 3), y))
  df <- data.frame(a = c(1, 2), b = c(TRUE, FALSE), c = 3:4)
  expect_identical(xsum_crossprod(df), crossprod(as.matrix(df)) + 0)
})

test_that("integer and logical input give doubles", {
  x <- matrix(1:6, 3)
  expect_identical(typeof(xsum_crossprod(x)), "double")
  expect_identical(xsum_crossprod(x), crossprod(x) + 0)
  expect_identical(
    xsum_crossprod(matrix(c(TRUE, NA, FALSE), 3)),
    matrix(NA_real_)
  )
})

test_that("empty dimensions", {
  expect_identical(xsum_crossprod(matrix(0, 0, 2)), matrix(0, 2, 2))
  expect_identical(xsum_crossprod(matrix(0, 3, 0)), matrix(0, 0, 0))
  expect_identical(
    xsum_crossprod(matrix(0, 3, 2), matrix(0, 3, 0)),
    matrix(0, 2, 0)
  )
  # Zero rows of integer and logical: converted through an empty buffer,
  # which was a null pointer offset under UBSan (bug hunt 2026-12-07).
  expect_identical(xsum_crossprod(matrix(integer(), 0, 3)), matrix(0, 3, 3))
  expect_identical(
    xsum_crossprod(matrix(logical(), 0, 2), matrix(double(), 0, 1)),
    matrix(0, 2, 1)
  )
})

test_that("special values per cell follow xsum_dot()", {
  x <- cbind(c(1, NA), c(1, NaN), c(Inf, 1), c(Inf, -Inf), c(0, 1), c(1, 1))
  y <- cbind(c(1, 1), c(Inf, 1))
  out <- xsum_crossprod(x, y)
  ref <- outer(1:6, 1:2, Vectorize(function(i, j) xsum_dot(x[, i], y[, j])))
  expect_identical(out, ref)
  expect_true(is.na(out[1, 1]) && !is.nan(out[1, 1]))
  expect_true(is.nan(out[2, 1]))
  expect_identical(out[3, 1], Inf)
  expect_true(is.nan(out[4, 1]))
  expect_true(is.nan(out[5, 2])) # 0 * Inf
  expect_identical(out[6, 2], Inf)
})

test_that("invalid arguments signal zuexact_invalid_argument", {
  m <- matrix(1, 3, 2)
  expect_error(
    xsum_crossprod(m, matrix(1, 4, 2)),
    class = "zuexact_invalid_argument"
  )
  expect_error(
    xsum_crossprod(matrix(1i, 2, 2)),
    class = "zuexact_invalid_argument"
  )
  expect_error(xsum_crossprod("a"), class = "zuexact_invalid_argument")
  expect_error(xsum_crossprod(m, "a"), class = "zuexact_invalid_argument")
  expect_error(
    xsum_crossprod(data.frame(a = "x")),
    class = "zuexact_invalid_argument"
  )
  expect_error(xsum_crossprod(list(1, 2)), class = "zuexact_invalid_argument")
})

test_that("a 1-d array is one column, as in crossprod() (#76)", {
  a <- array(c(1, 2, 3), 3)
  expect_identical(xsum_crossprod(a), crossprod(a))
  tp <- tapply(c(1, 2, 3, 4), c("a", "b", "c", "a"), sum)
  expect_identical(xsum_crossprod(tp), crossprod(tp))
})

test_that("memory does not grow with the number of cells (#69)", {
  skip_on_cran()
  withr::local_seed(44)
  x <- random_matrix(200, 100) # 5,050 cells on the large accumulator
  bytes <- c(56, 8) # per cons cell and per vector cell (64-bit)
  before <- sum(gc(reset = TRUE)[, "used"] * bytes)
  s <- xsum_crossprod(x)
  grew <- (sum(gc()[, "max used"] * bytes) - before) / 2^20
  # One large accumulator per cell retained would be about 200 MB; the
  # session's own baseline differs between builds (rcnst), so measure the
  # growth. Measured 2026-12-07: 56 MB fixed, 203 MB before #69.
  expect_lt(grew, 120)
  expect_identical(s[3, 7], xsum_dot(x[, 3], x[, 7]))
})
