# The oracle itself must round correctly, or every test built on it lies.

test_that("round_bigq() rounds to nearest, ties to even", {
  skip_if_not_installed("gmp")
  q <- function(x) gmp::as.bigq(x)
  expect_identical(round_bigq(q(1) + q(2)^-53), 1)            # tie, even below
  expect_identical(round_bigq(q(1) + q(3) * q(2)^-53), 1 + 2^-51) # tie, even above
  expect_identical(round_bigq(q(1) + q(2)^-53 + q(2)^-80), 1 + 2^-52)
  expect_identical(round_bigq(-(q(1) + q(2)^-53 + q(2)^-80)), -(1 + 2^-52))
  expect_identical(round_bigq(q(1) / q(3)), 1 / 3)
  expect_identical(round_bigq(q(0)), 0)
  expect_identical(round_bigq(q(2)^-1075 * 3), 2 * 2^-1074)   # subnormal tie
})

test_that("round_bigq() finds the binade exactly at its top (bug hunt)", {
  skip_if_not_installed("gmp")
  # log2() of 0x1.ffffffffffffep+9 rounds up to 10, which once doubled the
  # ulp and rounded this sum down.
  q <- gmp::as.bigq(0x1.fffffffffffffp+9) - gmp::as.bigq(2^-743)
  expect_identical(round_bigq(q), 0x1.fffffffffffffp+9)
  for (k in c(-1000, -60, 0, 9, 52, 1000)) {
    top <- 0x1.fffffffffffffp+0 * 2^k
    expect_identical(round_bigq(gmp::as.bigq(top) - gmp::as.bigq(2^(k - 80))), top)
    expect_identical(round_bigq(gmp::as.bigq(top) + gmp::as.bigq(2^(k - 80))), top)
  }
})

test_that("round_bigq() rounds beyond the double range to an infinity", {
  skip_if_not_installed("gmp")
  big <- gmp::as.bigq(2)^1024
  expect_identical(round_bigq(big), Inf)
  expect_identical(round_bigq(-big), -Inf)
  m <- gmp::as.bigq(.Machine$double.xmax)
  half_ulp <- gmp::as.bigq(2)^970
  expect_identical(round_bigq(m + half_ulp - 1), .Machine$double.xmax)
  expect_identical(round_bigq(m + half_ulp), Inf) # the tie rounds to even: Inf
  expect_identical(round_bigq(-(m + half_ulp - 1)), -.Machine$double.xmax)
  expect_identical(round_bigq(-(m + half_ulp)), -Inf)
})

test_that("round_bigq() is exact across the normal/subnormal boundary", {
  skip_if_not_installed("gmp")
  q <- function(x) gmp::as.bigq(x)
  tiny <- 2^-1022
  expect_identical(round_bigq(q(tiny)), tiny)
  expect_identical(round_bigq(q(tiny) - q(2)^-1074), tiny - 2^-1074)
  expect_identical(round_bigq(q(tiny) - q(2)^-1075), tiny) # tie: even
  expect_identical(round_bigq(-(q(tiny) + q(2)^-1074)), -(tiny + 2^-1074))
})
