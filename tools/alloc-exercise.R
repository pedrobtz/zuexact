# Driver for the alloc-failure workflow (#39): one call to every entry point
# that allocates, small enough to rerun once per allocation. An injected
# failure must surface as an R error ("cannot allocate"), never a crash or a
# wrong value.
library(zuexact)
x <- c(1e20, 1, -1e20, 0.5)
long <- rep(x, 64) # past the large-accumulator threshold
m <- matrix(c(x, rev(x)), 4)
stopifnot(
  identical(xsum(x), 1.5),
  identical(xsum(long, na.rm = TRUE), 96),
  identical(xsum(complex(real = x, imaginary = x)), complex(real = 1.5, imaginary = 1.5)),
  identical(xsum_mean(x), 0.375),
  identical(xsum_cumsum(x)[4], 1.5),
  identical(xsum_dot(x, x), xsum_sqnorm(x)),
  identical(xsum_rowsums(m)[1], 1e20 + 0.5),
  identical(unname(xsum_colsums(m)), c(1.5, 1.5)),
  identical(xsum_by(x, c(1, 2, 1, 2))[, 1], c(`1` = 0, `2` = 1.5)),
  identical(xsum_crossprod(m)[1, 2], xsum_dot(m[, 1], m[, 2])),
  identical(xsum_value(xsum_merge(xsum_add(xsum_acc(x), long), xsum_negate(xsum_acc(long)))), 1.5),
  identical(xsum_mean_value(xsum_acc(x), 4), 0.375)
)
