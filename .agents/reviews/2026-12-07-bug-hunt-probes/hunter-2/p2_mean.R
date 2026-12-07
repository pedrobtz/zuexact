source("common.R")
library(gmp)
exact_mean <- function(x, n) round_bigq(sum(as.bigq(x)) / as.bigq(n))
set.seed(2)
rd <- function(k, lo = -1074, hi = 1023) { e <- sample(lo:hi, k, replace = TRUE); s <- sample(c(-1, 1), k, replace = TRUE)
  m <- sample(c(1, 1 + runif(1), 2 - 2^-52, 1 + 2^-52), k, replace = TRUE); v <- s * m * 2^pmax(e, -1022); ifelse(e < -1022, s * floor(m * 2^(e + 1074)) * 2^-1074, v) }
bad <- 0; negzero <- 0
for (it in 1:30000) {
  mode <- sample(1:4, 1)
  k <- sample(1:6, 1)
  x <- switch(mode, rd(k), rd(k, -1074, -1000), rd(k, 1000, 1023), rd(k, -60, 60))
  n <- sample(c(1, 2, 3, 5, 7, k, 10, 2^31 - 1, 2^31, 2^31 + 1, 2^32 - 1, 2^32 - 2, sample(2^32 - 1, 1), 2^16, 2^20 + 1), 1)
  a <- xsum_acc(x)
  got <- xsum_mean_value(a, n)
  want <- exact_mean(x, n)
  if (got == 0 && 1 / got < 0) negzero <- negzero + 1
  if (!(got == want)) { bad <- bad + 1; if (bad <= 10) cat("MEAN MISMATCH n=", n, " x=", paste(sprintf("%a", x), collapse = ","), " got ", sprintf("%a", got), " want ", sprintf("%a", want), "\n") }
  v <- xsum_value(a); w <- exact_sum(x)
  # exact_sum overflow handling: round_bigq of huge?
  if (is.finite(w) && !(v == w)) { bad <- bad + 1; cat("SUM MISMATCH", paste(sprintf("%a", x), collapse = ","), sprintf("%a", v), sprintf("%a", w), "\n") }
}
cat("bad", bad, "negzero results", negzero, "\n")
# overflow sum, finite mean
M <- .Machine$double.xmax
a <- xsum_acc(c(M, M)); cat("value", xsum_value(a), " mean2 ", sprintf("%a", xsum_mean_value(a, 2)), same(xsum_mean_value(a, 2), M), " xsum_mean ", sprintf("%a", xsum_mean(c(M, M))), "\n")
a <- xsum_acc(rep(M, 5000)); cat("mean 5000 M:", same(xsum_mean_value(a, 5000), M), " 4999:", sprintf("%a", xsum_mean_value(a, 4999)), "\n")
# negative zero
d <- 2^-1074
for (xx in list(-d, c(-d, -d), -3 * d)) for (n in c(2, 3, 4, 7, 2^32 - 1)) {
  a <- xsum_acc(xx); cat("sum", sprintf("%a", sum(xx)), "n", n, "acc-mean", bits(xsum_mean_value(a, n)), "oracle", bits(exact_mean(xx, n)), "\n") }
cat("xsum_mean(c(-d,0,0)):", bits(xsum_mean(c(-d, 0, 0))), " mean_value:", bits(xsum_mean_value(xsum_acc(c(-d,0,0)), 3)), " base:", bits(mean(c(-d,0,0))), bits(-d/3), "\n")
cat("xsum_mean(c(-0,-0)):", bits(xsum_mean(c(-0, -0))), bits(xsum_mean_value(xsum_acc(c(-0,-0)), 2)), "\n")
# n edge
for (n in list(0, -0, 0.5, -1, 2^32 - 1, 2^32, 1e300, Inf, NA, NaN, 1L, "1", TRUE, c(1, 2), NULL, 4294967295.5, bit = structure(1, class = "foo")))
  cat(deparse(n), "->", format(try_(xsum_mean_value(xsum_acc(c(1, 2)), n))), "\n")
cat("invalid acc, n=0:", format(try_(xsum_mean_value(structure(raw(3), class = "xsum_acc"), 0))), "\n")
cat("invalid acc, n=2^33:", format(try_(xsum_mean_value(structure(raw(3), class = "xsum_acc"), 2^33))), "\n")
cat("invalid acc, n=1:", format(try_(xsum_mean_value(structure(raw(3), class = "xsum_acc"), 1))), "\n")
