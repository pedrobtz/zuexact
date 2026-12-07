# zuexact Stage 6 exit criteria, from a consumer's side.

test_that("the table has the expected size and accumulator size", {
  info <- ct_info()
  expect_identical(info[[2]], 560)
  expect_gte(info[[1]], 10 * 8)   # two size_t and eight function pointers
})

test_that("sums and dot products through the table equal zuexact's", {
  set.seed(1)
  for (n in c(0, 1, 10, 1000, 100000)) {
    x <- stats::rnorm(n) * 2^sample(-40:40, n, TRUE)
    y <- stats::rnorm(n)
    expect_identical(ct_sum(x), zuexact::xsum(x))
    expect_identical(ct_dot(x, y), zuexact::xsum_dot(x, y))
  }
  expect_identical(ct_sum(c(1e20, 1, -1e20)), 1)
  expect_identical(ct_dot(c(1e8 + 1, 1), c(1e8 - 1, -1e16)), -1)
})

test_that("negate and merge give exact differences; div gives exact means", {
  expect_identical(ct_diff(c(0.1, 0.2), 0.3), 2^-55)
  expect_identical(ct_mean(c(1e15, -1e15, 0.1)), 0.1 / 3)
})

test_that("merged partial accumulators equal one accumulator", {
  set.seed(2)
  x <- stats::rnorm(5000) * 10^sample(-15:15, 5000, TRUE)
  for (p in c(1L, 2L, 7L, 64L)) {
    expect_identical(ct_sum_parts(x, p), zuexact::xsum(x))
  }
})

test_that("an xsum_acc's bytes are a table accumulator", {
  acc <- zuexact::xsum_acc(c(1e20, 1, -1e20, 0.5))
  expect_identical(ct_round_acc(acc), 1.5)
})

test_that("IEEE special values through the table", {
  expect_identical(ct_sum(c(1, Inf)), Inf)
  expect_true(is.nan(ct_sum(c(Inf, -Inf))))
  expect_true(is.nan(ct_sum(c(1, NaN))))
})

test_that("a carry counter out of range is reset, not followed (zuexact #60)", {
  bytes <- unclass(zuexact::xsum_acc(c(1e20, 0.5)))
  counter_at <- 8 + 67 * 8 + 16 + 1:4 # after the header, chunks, Inf, NaN
  x <- c(-1e20, 0.25, 2^-60)
  for (bad in c(-1L, -2L, -.Machine$integer.max, 2048L, .Machine$integer.max)) {
    b <- bytes
    b[counter_at] <- writeBin(bad, raw(), size = 4)
    expect_identical(ct_add_acc(b, x), zuexact::xsum(c(1e20, 0.5), x), info = bad)
    expect_identical(ct_add_acc(b, x, one = TRUE), zuexact::xsum(c(1e20, 0.5), x), info = bad)
  }
})

test_that("an accumulator built in C is a valid xsum_acc in R (zuexact #68)", {
  near_two <- 2 - 2^-52
  cases <- list(1, c(1e20, 1, -1e20), rep(near_two, 2046), rep(near_two, 2047),
                rep(-near_two, 2048), c(2^1023, 2^1023, -2^1023), NaN)
  for (x in cases) {
    for (one in c(TRUE, FALSE)) {
      acc <- ct_acc_bytes(x, one)
      expect_identical(zuexact::xsum_value(acc), zuexact::xsum(x), info = length(x))
      # And back through R's own operations.
      merged <- zuexact::xsum_merge(acc, zuexact::xsum_acc(1))
      expect_identical(zuexact::xsum_value(merged), zuexact::xsum(c(x, 1)))
    }
  }
})

test_that("the table rounds an accumulator past its range as zuexact does (zuexact #58)", {
  doubled <- function(m) {
    a <- zuexact::xsum_acc(2^1023)
    for (i in seq_len(m)) a <- zuexact::xsum_merge(a, a)
    a
  }
  expect_identical(ct_round_acc(doubled(45)), Inf)
  expect_identical(ct_round_acc(zuexact::xsum_negate(doubled(45))), -Inf)
  # 2^1069 is outside xsum's range: the all-ones NaN, never 0 or finite.
  r <- ct_round_acc(doubled(46))
  expect_true(is.nan(r))
  bits <- writeBin(r, raw(), endian = "little")
  expect_identical(bits[1:7], as.raw(rep(0xff, 7)))
  expect_identical(bits[8] | as.raw(0x80), as.raw(0xff)) # sign aside
  expect_identical(ct_round_acc(zuexact::xsum_negate(doubled(46))), -Inf)
})
