H <- "/private/tmp/claude-501/-Users-pbtz-src-github-com-pedrobtz-zuexact/e91bf346-4e94-44f6-9e21-b9212143697a/scratchpad/hunt"
.libPaths(c(file.path(H, "lib"), .libPaths()))
library(zuexact)
source(file.path(H, "src/tests/testthat/helper-oracle.R"))
bits <- function(x) paste(rev(as.character(writeBin(x, raw(), endian = "little"))), collapse = "")
same <- function(a, b) identical(bits(a), bits(b))
try_ <- function(expr) tryCatch(expr, error = function(e) paste0("<", class(e)[1], ": ", conditionMessage(e), ">"))
.rb <- round_bigq
round_bigq <- function(q) {
  lim <- gmp::as.bigq(gmp::as.bigz(2)^1024 - gmp::as.bigz(2)^970)
  if (abs(q) >= lim) return(if (q < 0) -Inf else Inf)
  .rb(q)
}
# Own oracle: integer arithmetic only.
helper_round_bigq <- .rb
two <- gmp::as.bigz(2)
round_bigq <- function(q) {
  if (q == 0) return(0)
  neg <- q < 0; aq <- abs(q)
  num <- gmp::numerator(aq); den <- gmp::denominator(aq)
  e <- gmp::sizeinbase(num, 2) - gmp::sizeinbase(den, 2) - 53L   # guess
  f <- function(e) if (e >= 0) gmp::as.bigz(num %/% (den * two^e)) else gmp::as.bigz((num * two^(-e)) %/% den)
  repeat { m <- f(e); if (m >= two^53) e <- e + 1L else if (m < two^52 && e > -1074L) e <- e - 1L else break }
  if (e < -1074L) { e <- -1074L; m <- f(e) }
  # remainder: aq - m*2^e compared to 2^(e-1)
  r <- aq - gmp::as.bigq(m) * (if (e >= 0) gmp::as.bigq(two^e) else 1 / gmp::as.bigq(two^(-e)))
  half <- (if (e >= 1) gmp::as.bigq(two^(e - 1)) else 1 / gmp::as.bigq(two^(1 - e)))
  if (r > half || (r == half && gmp::mod.bigz(m, 2) == 1)) m <- m + 1
  # m to double exactly: m < 2^53+1
  md <- as.double(gmp::as.bigz(m))
  v <- if (e > 970 && md * 2^970 * 2^(e - 970) == Inf) Inf else md * 2^e
  if (e < -1022) v <- md * 2^-1074 * 2^(e + 1074)
  if (e + 52 >= 1024) v <- Inf
  if (neg) -v else v
}
exact_sum <- function(x) round_bigq(sum(gmp::as.bigq(x)))
