source("common.R")
x <- c(0x1.fffffffffffffp+9, -0x1p-743)
cat(sprintf("%a", c(xsum(x), round_bigq(sum(gmp::as.bigq(x))), helper_round_bigq(sum(gmp::as.bigq(x))))), "\n")
# sanity for own oracle
for (v in c(1, 3, 0.1, 2^-1074, 3*2^-1074, .Machine$double.xmax, 2^-1022, 1e-310, 2^1023)) stopifnot(round_bigq(gmp::as.bigq(v)) == v)
stopifnot(round_bigq(gmp::as.bigq(2^-1074)/2) == 0, round_bigq(gmp::as.bigq(2^-1074)*3/2) == 2^-1073, round_bigq(gmp::as.bigq(.Machine$double.xmax)*2) == Inf,
 round_bigq(gmp::as.bigq(.Machine$double.xmax) + gmp::as.bigq(2^969)) == .Machine$double.xmax, round_bigq(gmp::as.bigq(.Machine$double.xmax) + gmp::as.bigq(2^970)) == Inf)
cat("ok\n")
