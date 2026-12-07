# Stage 4: accumulator values (design §4, §5, D9).

test_that("a new accumulator is zero and 568 bytes", {
  acc <- xsum_acc()
  expect_s3_class(acc, "xsum_acc")
  expect_identical(typeof(acc), "raw")
  expect_length(unclass(acc), 568L)
  expect_identical(xsum_value(acc), 0)
  expect_identical(as.double(acc), 0)
})

test_that("chunked adds equal xsum() of the whole, across the threshold", {
  withr::local_seed(10)
  t <- zuexact_info()$large_threshold
  x <- stats::rnorm(5 * t) * 2^sample(-50:50, 5 * t, TRUE)
  for (size in c(1L, t - 1L, t, t + 1L, 3L * t)) {
    pieces <- split(x, ceiling(seq_along(x) / size))
    acc <- Reduce(xsum_add, pieces, xsum_acc())
    expect_identical(xsum_value(acc), xsum(x), info = paste("size", size))
  }
})

test_that("merging in any order gives the same bits", {
  withr::local_seed(11)
  x <- c(stats::rnorm(1000) * 10^sample(-20:20, 1000, TRUE), 1e300, -1e300)
  accs <- lapply(split(x, rep(1:7, length.out = length(x))), xsum_acc)
  ref <- xsum_value(Reduce(xsum_merge, accs))
  expect_identical(ref, xsum(x))
  for (i in 1:10) {
    expect_identical(xsum_value(Reduce(xsum_merge, sample(accs))), ref)
  }
})

test_that("operations return new values and leave arguments unchanged", {
  a <- xsum_acc(1)
  b <- xsum_add(a, 2)
  expect_identical(xsum_value(a), 1)
  expect_identical(xsum_value(b), 3)
  m <- xsum_merge(a, b)
  expect_identical(xsum_value(a), 1)
  expect_identical(xsum_value(m), 4)
  expect_identical(xsum_value(xsum_negate(a)), -1)
  expect_identical(xsum_value(a), 1)
})

test_that("merge with a negation is the exact difference", {
  a <- xsum_acc(c(0.1, 0.2))
  b <- xsum_acc(0.3)
  expect_identical(xsum_value(xsum_merge(a, xsum_negate(b))), 2^-55)
  skip_if_not_installed("gmp")
  withr::local_seed(12)
  x <- stats::rnorm(300)
  y <- stats::rnorm(200)
  expect_identical(
    xsum_value(xsum_merge(xsum_acc(x), xsum_negate(xsum_acc(y)))),
    round_bigq(sum(gmp::as.bigq(x)) - sum(gmp::as.bigq(y)))
  )
})

test_that("the mean value divides exactly by the count given", {
  acc <- xsum_acc(c(1e15, -1e15, 0.1))
  expect_identical(xsum_mean_value(acc, 3), 0.1 / 3)
  expect_identical(xsum_mean_value(acc, 3L), 0.1 / 3)
  expect_identical(xsum_mean_value(xsum_acc(), 0), NaN)
  expect_error(xsum_mean_value(acc, -1), class = "zuexact_invalid_argument")
  expect_error(xsum_mean_value(acc, 1.5), class = "zuexact_invalid_argument")
  expect_error(xsum_mean_value(acc, 2^32), class = "zuexact_count_error")
})

test_that("special values follow design §6 and survive merges", {
  expect_identical(xsum_value(xsum_acc(c(1, NA))), NA_real_)
  expect_identical(xsum_value(xsum_acc(c(1, NaN))), NaN)
  expect_identical(xsum_value(xsum_acc(c(NaN, NA))), NA_real_)
  expect_identical(xsum_value(xsum_acc(c(Inf, 1))), Inf)
  expect_identical(xsum_value(xsum_acc(c(1L, NA))), NA_real_)
  inf <- xsum_acc(Inf)
  ninf <- xsum_acc(-Inf)
  expect_identical(xsum_value(xsum_merge(inf, ninf)), NaN)
  expect_identical(xsum_value(xsum_negate(inf)), -Inf)
  expect_identical(xsum_value(xsum_merge(inf, xsum_negate(inf))), NaN)
  na <- xsum_acc(NA_real_)
  expect_identical(xsum_value(xsum_negate(na)), NA_real_)
  expect_identical(xsum_value(xsum_merge(xsum_acc(NaN), na)), NA_real_)
  expect_identical(xsum_value(xsum_acc(c(1, NA, NaN), na.rm = TRUE)), 1)
  expect_identical(xsum_value(xsum_acc(c(NA, Inf), na.rm = TRUE)), Inf)
  long <- c(rep(1, 1000), NA)
  expect_identical(xsum_value(xsum_acc(long)), NA_real_)
  expect_identical(xsum_value(xsum_acc(long, na.rm = TRUE)), 1000)
})

test_that("accumulators serialise and unserialise unchanged", {
  acc <- xsum_acc(c(1e20, 1, -1e20, 2^-1074))
  back <- unserialize(serialize(acc, NULL))
  expect_identical(back, acc)
  expect_identical(xsum_value(back), 1)
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(acc, path)
  expect_identical(xsum_value(readRDS(path)), xsum_value(acc))
})

test_that("accumulators built on parallel workers merge on the caller", {
  skip_on_cran()
  skip_if_not_installed("parallel")
  # Workers load the installed package; under devtools::load_all() there is
  # none (R CMD check and CI install it).
  pkg <- find.package("zuexact")
  skip_if(!dir.exists(file.path(pkg, "libs")), "zuexact is not installed")
  withr::local_seed(13)
  x <- stats::rnorm(4000) * 10^sample(-15:15, 4000, TRUE)
  chunks <- split(x, rep(1:4, each = 1000))
  cl <- parallel::makePSOCKcluster(2)
  on.exit(parallel::stopCluster(cl), add = TRUE)
  lib <- dirname(pkg)
  parallel::clusterCall(cl, function(lib) .libPaths(c(lib, .libPaths())), lib)
  accs <- parallel::parLapply(cl, chunks, function(v) zuexact::xsum_acc(v))
  expect_identical(xsum_value(Reduce(xsum_merge, accs)), xsum(x))
})

test_that("invalid accumulators signal zuexact_accumulator_error", {
  acc <- xsum_acc(1)
  bytes <- unclass(acc)
  bad_magic <- bytes
  bad_magic[1] <- as.raw(0)
  expect_error(xsum_value(new_acc(bad_magic)), class = "zuexact_accumulator_error")
  bad_order <- bytes
  bad_order[6] <- as.raw(if (bytes[6] == as.raw(1)) 2 else 1)
  expect_error(xsum_value(new_acc(bad_order)), class = "zuexact_accumulator_error")
  bad_version <- bytes
  bad_version[5] <- as.raw(99)
  expect_error(xsum_merge(acc, new_acc(bad_version)), class = "zuexact_accumulator_error")
  expect_error(xsum_value(new_acc(bytes[1:10])), class = "zuexact_accumulator_error")
  expect_error(xsum_value(new_acc(bytes[1:10])), class = "zuexact_error")
})

test_that("non-accumulators and bad input signal zuexact_invalid_argument", {
  expect_error(xsum_value(1), class = "zuexact_invalid_argument")
  expect_error(xsum_add(xsum_acc(), "a"), class = "zuexact_invalid_argument")
  expect_error(xsum_add(xsum_acc(), 1i), class = "zuexact_invalid_argument")
  expect_error(xsum_merge(xsum_acc(), raw(568)), class = "zuexact_invalid_argument")
  expect_error(xsum_acc(1, na.rm = NA), class = "zuexact_invalid_argument")
})

test_that("print and format show the rounded value", {
  acc <- xsum_acc(c(1e20, 1, -1e20))
  expect_identical(format(acc), "<xsum_acc> 1")
  expect_output(print(acc), "<xsum_acc> 1", fixed = TRUE)
})

test_that("format() and print() take digits (bug hunt 2026-12-07)", {
  acc <- xsum_acc(1 / 3)
  expect_identical(format(acc, digits = 5), "<xsum_acc> 0.33333")
  expect_output(print(acc, digits = 3), "<xsum_acc> 0.333", fixed = TRUE)
  expect_identical(format(acc), paste0("<xsum_acc> ", format(1 / 3, digits = 17)))
})

test_that("no shortcut skips validation (bug hunt 2026-12-07)", {
  bytes <- unclass(xsum_acc(1))
  bytes[5] <- as.raw(99)
  expect_error(xsum_mean_value(new_acc(bytes), 0), class = "zuexact_accumulator_error")
  expect_identical(xsum_mean_value(xsum_acc(NA), 0), NA_real_)
  expect_identical(xsum_mean_value(xsum_acc(), 0), NaN)
  expect_error(xsum_acc(NULL, na.rm = "x"), class = "zuexact_invalid_argument")
  expect_error(xsum_acc(NULL, na.rm = NA), class = "zuexact_invalid_argument")
})

test_that("errors name the function the user called (bug hunt)", {
  bytes <- unclass(xsum_acc(1))
  bytes[1] <- as.raw(0)
  bad <- new_acc(bytes)
  cnd <- tryCatch(xsum_value(bad), error = identity)
  expect_identical(conditionCall(cnd)[[1]], quote(xsum_value))
  cnd <- tryCatch(xsum_merge(bad, xsum_acc()), error = identity)
  expect_identical(conditionCall(cnd)[[1]], quote(xsum_merge))
  cnd <- tryCatch(xsum_acc("a"), error = identity)
  expect_identical(conditionCall(cnd)[[1]], quote(xsum_acc))
  cnd <- tryCatch(xsum_norm("a"), error = identity)
  expect_identical(conditionCall(cnd)[[1]], quote(xsum_norm))
})

test_that("an accumulator beyond its range is never read as finite (bug hunt)", {
  # 46 doublings take the exact sum to about 2^1069, at the top of xsum's
  # chunks. Where xsum can still hold it the value is the signed infinity
  # (design §6); where it cannot, an internal error. Never 0 or a finite
  # value of either sign, which is what these gave before.
  read <- function(acc, n = NULL) {
    tryCatch(
      if (is.null(n)) xsum_value(acc) else xsum_mean_value(acc, n),
      zuexact_internal_error = function(e) "internal"
    )
  }
  for (start in c(2^1023, -.Machine$double.xmax, .Machine$double.xmax)) {
    a <- xsum_acc(start)
    for (i in 1:46) a <- xsum_merge(a, a)
    for (case in list(list(a, sign(start)), list(xsum_negate(a), -sign(start)))) {
      r <- read(case[[1]])
      expect_true(identical(r, "internal") || identical(r, case[[2]] * Inf),
        info = sprintf("%a: %s", start, format(r))
      )
    }
    expect_identical(read(a, 2), "internal")
  }
})

test_that("a payload xsum cannot produce is refused (#42)", {
  bytes <- unclass(xsum_acc(c(1.5, 2^-40)))
  set <- function(b, at, value) {
    b[at] <- value
    new_acc(b)
  }
  # Little-endian int64 bytes: 2^k for k < 63, or INT64_MIN.
  pow2 <- function(k) {
    b <- raw(8)
    b[k %/% 8 + 1] <- as.raw(2^(k %% 8))
    b
  }
  int64_min <- c(raw(7), as.raw(0x80))
  # Header: undefined flag bits and the reserved byte.
  expect_error(xsum_value(set(bytes, 7, as.raw(0x10))), class = "zuexact_accumulator_error")
  expect_error(xsum_value(set(bytes, 8, as.raw(1))), class = "zuexact_accumulator_error")
  # Payload: 67 chunks of 8 bytes from byte 9, then Inf, NaN, the counter.
  chunk <- function(i) 9 + 8 * i + 0:7
  expect_error(xsum_value(set(bytes, chunk(0), int64_min)), class = "zuexact_accumulator_error")
  expect_error(xsum_value(set(bytes, chunk(66), pow2(62))), class = "zuexact_accumulator_error")
  expect_error(xsum_merge(xsum_acc(), set(bytes, chunk(30), pow2(51))), class = "zuexact_accumulator_error")
  inf_at <- 9 + 8 * 67 + 0:7
  nan_at <- inf_at + 8
  counter_at <- nan_at[8] + 1:4
  expect_error(xsum_value(set(bytes, inf_at, writeBin(42, raw()))), class = "zuexact_accumulator_error")
  expect_error(xsum_value(set(bytes, nan_at, writeBin(42, raw()))), class = "zuexact_accumulator_error")
  for (bad in c(-1L, -.Machine$integer.max, 2048L, .Machine$integer.max)) {
    expect_error(
      xsum_add(set(bytes, counter_at, writeBin(bad, raw(), size = 4)), 1),
      class = "zuexact_accumulator_error"
    )
  }
  if (length(bytes) > counter_at[4]) {
    pad <- (counter_at[4] + 1):length(bytes)
    expect_error(xsum_value(set(bytes, pad[1], as.raw(1))), class = "zuexact_accumulator_error")
  }
  # Every accumulator zuexact makes is accepted, at the extremes too.
  for (x in list(numeric(0), 1, c(Inf, -Inf), NA, NaN, -.Machine$double.xmax,
                 rep(.Machine$double.xmax, 2047), rep(-(2 - 2^-52), 4096))) {
    a <- xsum_acc(x)
    expect_identical(xsum_value(xsum_merge(a, xsum_negate(a))), xsum_value(xsum_merge(a, xsum_negate(a))))
    expect_identical(xsum_value(a), xsum(x))
  }
  b <- xsum_acc(2^1023)
  for (i in 1:45) b <- xsum_merge(b, b) # 2^1068: in range, chunks as large as they get
  expect_identical(xsum_value(xsum_merge(b, xsum_negate(b))), 0)
})

test_that("invalid accumulators are refused on the NULL and count shortcuts too", {
  bad <- new_acc(raw(3))
  expect_error(xsum_add(bad, NULL), class = "zuexact_accumulator_error")
  expect_error(xsum_mean_value(bad, 2^33), class = "zuexact_accumulator_error")
})
