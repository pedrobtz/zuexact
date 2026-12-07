# Every limit in .agents/assurance.md straddled at limit - 1, limit and
# limit + 1 on each path that reaches it (shared correctness.md rules).

test_that("4,096-element blocks: every read path is exact at the edges (#43)", {
  skip_if_not_installed("gmp")
  withr::local_seed(51)
  # Every edge on CRAN; the second block edge where time allows.
  sizes <- if (on_cran()) c(4095, 4096, 4097) else c(4095, 4096, 4097, 8191, 8192, 8193)
  for (n in sizes) {
    x <- stats::rnorm(n) * 2^sample(-60:60, n, TRUE)
    info <- paste("n =", n)
    expect_identical(xsum(x), exact_sum(x), info = info)
    # ALTREP (a wrapper from sort()) and integer input read by region.
    expect_identical(xsum(sort(x)), exact_sum(x), info = info)
    xi <- sample(-2^30:2^30, n, TRUE)
    expect_identical(xsum(xi), exact_sum(as.double(xi)), info = info)
    # na.rm compacts each block; NAs at the block edges.
    y <- x
    edges <- unique(pmin(c(1, 4095, 4096, 4097, n), n))
    y[edges] <- c(NA, NaN)[seq_along(edges) %% 2 + 1]
    expect_identical(xsum(y, na.rm = TRUE), exact_sum(y[!is.na(y)]), info = info)
    expect_identical(
      xsum_value(xsum_add(xsum_acc(), y, na.rm = TRUE)),
      exact_sum(y[!is.na(y)]),
      info = info
    )
    expect_identical(
      xsum_mean(y, na.rm = TRUE),
      round_bigq(sum(gmp::as.bigq(y[!is.na(y)])) / sum(!is.na(y))),
      info = info
    )
    # Complex input is read in blocks of real and imaginary parts.
    z <- complex(real = x, imaginary = rev(x))
    expect_identical(xsum(z), complex(real = exact_sum(x), imaginary = exact_sum(x)), info = info)
    expect_identical(xsum_dot(x, rev(x)), exact_dot(x, rev(x)), info = info)
  }
})

test_that("grouped sums switch paths at 16,384 cells exactly (#44)", {
  withr::local_seed(52)
  for (cells in c(16383, 16384, 16385)) {
    ng <- cells
    n <- 2 * ng
    x <- stats::rnorm(n) * 2^sample(-40:40, n, TRUE)
    g <- c(seq_len(ng), sample(seq_len(ng), n - ng, TRUE))
    out <- xsum_by(x, g)[, 1]
    ref <- vapply(split(x, g), xsum, double(1))
    expect_identical(out, ref, info = paste("cells", cells))
  }
  # Two columns: 8,192 groups make 16,384 cells; 8,193 make 16,386.
  for (ng in c(8191, 8192, 8193)) {
    n <- 2 * ng
    m <- matrix(stats::rnorm(2 * n) * 2^sample(-40:40, 2 * n, TRUE), n, 2)
    g <- c(seq_len(ng), sample(seq_len(ng), n - ng, TRUE))
    out <- xsum_by(m, g)
    expect_identical(out[, 1], vapply(split(m[, 1], g), xsum, double(1)))
    expect_identical(out[, 2], vapply(split(m[, 2], g), xsum, double(1)))
  }
})

test_that("an exact mean takes up to 2^32 - 1 terms, not 2^32 (#45)", {
  skip_if_not_installed("gmp")
  acc <- xsum_acc(c(1e15, -1e15, 0.1, 2^-60))
  s <- gmp::as.bigq(0.1) + gmp::as.bigq(2^-60)
  for (n in c(2^32 - 2, 2^32 - 1)) {
    expect_identical(xsum_mean_value(acc, n), round_bigq(s / gmp::as.bigq(n)))
  }
  expect_error(xsum_mean_value(acc, 2^32), class = "zuexact_count_error")
  skip_if_not(identical(Sys.getenv("ZUEXACT_SLOW_TESTS"), "true"))
  n <- 2^32 - 1
  expect_identical(xsum_mean(seq_len(n)), (n + 1) / 2)
})

test_that("an accumulator is exactly 568 bytes on every entry point (#46)", {
  bytes <- unclass(xsum_acc(1))
  expect_length(bytes, 568L)
  short <- new_acc(bytes[-568])
  long <- new_acc(c(bytes, as.raw(0)))
  for (bad in list(short, long)) {
    expect_error(xsum_value(bad), class = "zuexact_accumulator_error")
    expect_error(xsum_mean_value(bad, 2), class = "zuexact_accumulator_error")
    expect_error(xsum_add(bad, 1), class = "zuexact_accumulator_error")
    expect_error(xsum_negate(bad), class = "zuexact_accumulator_error")
    expect_error(xsum_merge(xsum_acc(), bad), class = "zuexact_accumulator_error")
    expect_error(xsum_merge(bad, xsum_acc()), class = "zuexact_accumulator_error")
  }
  expect_identical(xsum_value(new_acc(bytes)), 1)
})

test_that("sums are exact across xsum's carry propagation (#47)", {
  skip_if_not_installed("gmp")
  # XSUM_SMALL_CARRY_TERMS is 2^11 - 1: the chunks are closest to overflow
  # just before a carry pass, with maximal mantissas of one sign.
  terms <- 2^11 - 1
  big <- (2 - 2^-52) * 2^c(0, 40, 300, -900)
  if (on_cran()) big <- big[1:2] # one chunk boundary and one interior
  for (b in big) {
    for (n in c(terms - 1, terms, terms + 1, 2 * terms + 1)) {
      x <- rep(b, n)
      info <- paste(b, n)
      expect_identical(xsum(x), exact_sum(x), info = info)
      expect_identical(xsum(-x), exact_sum(-x), info = info)
      alt <- x * rep_len(c(1, -1, 1), n)
      expect_identical(xsum(alt), exact_sum(alt), info = info)
      # Through accumulators in pieces that end at the boundary.
      acc <- xsum_add(xsum_add(xsum_acc(), x[seq_len(terms - 1)]), x[-seq_len(terms - 1)])
      expect_identical(xsum_value(acc), exact_sum(x), info = info)
      if (n == terms + 1 && b == big[1]) {
        # One add at a time across the propagation (slow: one R call each).
        acc <- Reduce(xsum_add, as.list(x), xsum_acc())
        expect_identical(xsum_value(acc), exact_sum(x), info = info)
      }
    }
  }
})
