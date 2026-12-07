# Exact rational oracle (design §11). gmp's as.double() on a bigq truncates
# toward zero, so round_bigq() rounds a rational to the nearest double,
# ties to even, by comparing exactly with the two candidate doubles.

ulp_up <- function(a) {
  # Spacing of doubles just above a >= 0 (a finite). log2() can round up
  # near the top of a binade (log2(0x1.ffffffffffffep+9) is 10), so the
  # exponent is corrected exactly; that once doubled the ulp (bug hunt
  # 2026-12-07).
  if (a < 2^-1022) {
    return(2^-1074)
  }
  e <- floor(log2(a))
  if (2^e > a) e <- e - 1
  if (e < 1023 && 2^(e + 1) <= a) e <- e + 1
  2^(e - 52)
}

round_bigq <- function(q) {
  if (q == 0) {
    return(0)
  }
  neg <- q < 0
  aq <- abs(q)
  # Beyond the largest double plus half its ulp, round to nearest gives an
  # infinity (the tie too: it rounds to the even 2^1024).
  if (aq >= gmp::as.bigq(.Machine$double.xmax) + gmp::as.bigq(2)^970) {
    return(if (neg) -Inf else Inf)
  }
  lo <- as.double(aq) # truncated: lo <= |q|
  if (lo == .Machine$double.xmax) {
    return(if (neg) -lo else lo) # below the overflow threshold checked above
  }
  # as.double() may land exactly on a power-of-two boundary from below;
  # recompute the binade from lo itself.
  if (gmp::as.bigq(lo) == aq) {
    return(if (neg) -lo else lo)
  }
  u <- ulp_up(lo)
  hi <- lo + u
  dlo <- aq - gmp::as.bigq(lo)
  dhi <- gmp::as.bigq(hi) - aq
  r <- if (dlo < dhi) {
    lo
  } else if (dhi < dlo) {
    hi
  } else if ((lo / u) %% 2 == 0) {
    lo
  } else {
    hi
  }
  if (neg) -r else r
}

exact_sum <- function(x) {
  round_bigq(sum(gmp::as.bigq(x)))
}

exact_dot <- function(x, y) {
  round_bigq(sum(gmp::as.bigq(x) * gmp::as.bigq(y)))
}
