source("helper.R"); set.seed(6)
M <- .Machine$double.xmax
# mean straddles: sum overflows, mean finite; large vs small acc
for (n in c(2, 3, 127, 128, 129, 5000)) { x <- rep(M, n); chk(xsum_mean(x), M, paste("mean M", n)); chk(xsum_mean(-x), -M, paste("mean -M", n))
  x2 <- c(rep(M, n - 1), 1); chk(xsum_mean(x2), ref_sum(x2, mean = TRUE), paste("mean M 1", n))
  x3 <- c(x, NA); chk(xsum_mean(x3, na.rm = TRUE), M, paste("mean M narm", n)); chk(xsum_mean(x3), NA_real_, paste("mean M NA", n))
  x4 <- c(x, NaN, Inf); chk(xsum_mean(x4, na.rm = TRUE), Inf, "mean inf narm"); chk(xsum_mean(c(x, Inf, -Inf)), NaN, "mean infinf"); chk(xsum_mean(c(x, -Inf)), -Inf, "mean -inf") }
for (rep in 1:300) { n <- sample(c(1:10, 127:129, 1000), 1); x <- rwide(n, -1074, 1023); chk(xsum_mean(x), ref_sum(x, mean = TRUE), paste("mean wide", n)); xi <- sample(-9:9, n, TRUE); chk(xsum_mean(xi), ref_sum(xi, mean = TRUE), "mean int") 
  s <- sample(c(1,3,5,7) * 2^-1074, n, TRUE); chk(xsum_mean(s), ref_sum(s, mean = TRUE), "mean subnormal") }
chk(xsum_mean(c(2^-1074, 0)), 0, "mean tie subnormal -> even 0"); chk(xsum_mean(c(3 * 2^-1074, 0)), 2^-1073, "mean tie 1.5 -> 2"); chk(xsum_mean(c(-2^-1074, 0)), 0, "mean -tie: +0?")
cat("mean(c(-2^-1074,0)) bits:", bits(xsum_mean(c(-2^-1074, 0))), " mean(-0):", bits(xsum_mean(-0)), " mean(c(-2^-1074,0,0)):", bits(xsum_mean(c(-2^-1074, 0, 0))), "\n")
# ALTREP wrappers with specials
w <- sort(c(3, 1, NA, Inf, 2), na.last = TRUE); cat("altrep:", is.element("wrap_real", tryCatch(.Internal(inspect(w)), error = function(e) "")), "\n")
chk(xsum(w), NA_real_, "wrap NA"); chk(xsum(w, na.rm = TRUE), Inf, "wrap narm"); chk(xsum_mean(w, na.rm = TRUE), Inf, "wrap mean narm")
big <- sort(c(illcond(10000), NaN, -Inf, Inf)); chk(xsum(big, na.rm = TRUE), NaN, "wrap inf-inf"); chk(xsum(big[is.finite(big)]), ref_sum(big[is.finite(big)]), "subset")
s <- seq(1, 1e5); chk(xsum(s, s, 1:10, na.rm = TRUE), ref_sum(c(s, s, 1:10)), "compact x2"); chk(xsum_mean(100000:1), 50000.5, "revseq mean")
chk(xsum_dot(1:100000, 100000:1), ref_dot(1:100000, 100000:1), "dot altrep ints"); chk(xsum_sqnorm(seq(1, 1e5)), ref_dot(1:1e5, 1:1e5), "sqnorm altrep real")
chk(unname(xsum_cumsum(1:10)), cumsum(1:10) + 0, "cumsum altrep")
# attributes: factor, Date, difftime in xsum?
print(try(xsum(factor(c("a", "b"))))); print(try(xsum(Sys.Date()))); print(try(xsum(as.difftime(1, units = "secs")))); print(try(xsum(matrix(1:4, 2)))); print(try(xsum(1, na.rm = NA))); print(try(xsum(1, na.rm = c(TRUE, FALSE)))); print(try(xsum(list(1,2))))
print(try(xsum(na.rm = TRUE))); print(try(xsum(1, NULL, "x"))); print(try(xsum_mean(1:3, 4))); print(try(xsum_dot(1:3, 1:2))); print(try(xsum_dot(1i, 1))); print(try(xsum_cumsum(1i))); print(try(xsum_dot(NULL, NULL))); print(try(xsum_sqnorm(NULL)))
print(try(xsum(x = 1, y = 2))); print(try(xsum(c(a = 1), TRUE, 2L, 3+0i)))
# weighted mean
wm <- function(x, w) xsum_weighted_mean(x, w)
print(c(wm(c(1, 2, 3), c(1, 1, 1)), wm(c(1, NA, 3), c(1, 1, 1)), xsum_weighted_mean(c(1, NA, 3), c(1, 1, 1), na.rm = TRUE), xsum_weighted_mean(c(1, 2, 3), c(1, NA, 1), na.rm = TRUE), weighted.mean(c(1,2,3), c(1,NA,1), na.rm=TRUE),
  wm(double(), double()), wm(1, 0), wm(c(1, 2), c(1, -1)), wm(c(Inf, 1), c(0, 1)), weighted.mean(c(Inf, 1), c(0, 1)), xsum_weighted_mean(c(NaN, 1), c(NA, 1), na.rm = TRUE), wm(1:3, c(TRUE, FALSE, TRUE)), wm(M, 2), wm(c(M, M), c(0.5, 0.5)), wm(c(1,2), c(M, M))))
for (rep in 1:200) { n <- sample(1:50, 1); x <- rwide(n); w <- abs(rwide(n)); chk(xsum_weighted_mean(x, w), exact_dot(x, w) / exact_sum(w), "wmean three roundings") }
cat("fails:", nfail, "\n")
