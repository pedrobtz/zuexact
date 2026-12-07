source("helper.R")
d <- 2^-1074
for (x in list(c(-d, 0), c(-d, 0, 0), c(rep(0, 200), -d), c(-d, -d, -d, 0, 0, 0, 0), c(-3*d, 0,0,0,0,0,0))) cat(length(x), "mean bits:", bits(xsum_mean(x)), " acc route:", bits(xsum_mean_value(xsum_acc(x), length(x))), " base:", bits(mean(x)), "\n")
z <- xsum_mean(complex(real = c(-d, 0), imaginary = c(0, -d))); cat(bits(Re(z)), bits(Im(z)), "\n")
cat("1/xsum_mean(c(-d,0)) =", 1 / xsum_mean(c(-d, 0)), "\n")
