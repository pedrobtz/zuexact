source("common.R")
dyn.load("ct/ct.so")
dd <- function(x, y) .Call("ct_round", .Call("ct_adddot", .Call("ct_init"), x, y, length(x)))
a <- (2 - 2^-52) * 2^511
for (p in list(c(a, a), c(a, -a), c((2 - 2^-52) * 2^600, (2 - 2^-52) * 2^422), c((2 - 2^-52) * 2^995, (2 - 2^-52) * 2^27), c((2 - 2^-52) * 2^996, (2 - 2^-52) * 2^26), c(0x1.fffffffp511, 0x1.fffffffp511))) {
  x <- p[1]; y <- p[2]
  cat(sprintf("x=%a y=%a  x*y=%a  C add_dot=%a  xsum_dot=%a  xsum_sqnorm(x)=%a oracle=%a\n", x, y, x * y, dd(x, y), xsum_dot(x, y), xsum_sqnorm(x), exact_dot(x, y)))
}
# with cancellation: x*y + (-x*y) should be 0
cat("dot(c(a,a), c(a,-a)) =", xsum_dot(c(a, a), c(a, -a)), " C:", dd(c(a, a), c(a, -a)), " oracle 0\n")
cat("crossprod:", format(try_(xsum_crossprod(matrix(a, 1, 1)))), " norm:", format(try_(xsum_norm(a)), digits = 17), "\n")
# how wide is the band? random near-top products
set.seed(1); n <- 0; bad <- 0
for (i in 1:20000) { e <- sample(30:994, 1); x <- runif(1, 1, 2) * 2^e; y <- runif(1, 1.9, 2) * 2^(1022 - e); if (is.finite(x * y)) { n <- n + 1; if (!same(dd(x, y), exact_dot(x, y))) { bad <- bad + 1; if (bad < 4) cat(sprintf("  bad: %a * %a -> %a want %a\n", x, y, dd(x, y), exact_dot(x, y))) } } }
cat("random finite near-top products:", n, "wrong:", bad, "\n")
