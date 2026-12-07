source("common.R")
dyn.load("ct/ct.so")
print(zuexact_info()[1:4]); print(.Call("ct_info"))
LM <- zuexact_info()[[3]]; cat("LARGE_MIN", LM, "\n")
hdr <- unclass(xsum_acc())[1:8]
toacc <- function(p, flags = 0) structure(c(hdr[1:6], as.raw(flags), as.raw(0), p), class = "xsum_acc")
pay <- function(a) unclass(a)[9:568]
set.seed(5)
rd <- function(k) { e <- sample(-1074:1023, k, replace = TRUE); s <- sample(c(-1, 1), k, replace = TRUE)
  m <- sample(c(1, 1 + runif(1), 2 - 2^-52, 1 + 2^-52), k, replace = TRUE); as.double(ifelse(e < -1022, s * floor(m * 2^(e + 1074)) * 2^-1074, s * m * 2^pmax(e, -1022))) }
illc <- function(k) { x <- rd(k %/% 2); x <- c(x, -x); x[sample(length(x), 3)] <- rd(3); sample(c(x, rd(k - length(x)))) }
# init bytes vs R empty acc
cat("init == R empty payload:", identical(.Call("ct_init"), pay(xsum_acc())), "\n")
bad <- 0
chk <- function(got, want, what) if (!same(got, want)) { bad <<- bad + 1; if (bad < 20) cat("MISMATCH", what, sprintf("%a %a", got, want), "\n") }
ns <- c(0, 1, 2, LM - 1, LM, LM + 1, 1023, 1024, 1025, 2045, 2046, 2047, 2048, 2049, 4095, 4096, 4097, 2 * LM - 1, 2 * LM, 6000)
for (n in ns) for (rep in 1:6) {
  x <- if (rep %% 2 && n >= 8) illc(n) else rd(n)
  if (n < 8) x <- rd(n)
  want <- if (n <= 2049) exact_sum(x) else xsum(x)
  chk(xsum(x), want, paste("xsum n", n))
  for (sz in list(n + 1L, 1L, c(LM - 1L, 1L), c(LM, 1L, LM + 1L), 2047L, 2046L, c(2045L, 1L, 1L), c(1L, LM), 1024L)) for (md in 0:1) {
    p <- .Call("ct_pieces", x, as.integer(sz), md)
    chk(.Call("ct_round", p), want, paste("ct_pieces n", n, "sz", paste(sz, collapse = ","), "mode", md))
    chk(xsum_value(toacc(p)), want, "R reads C bytes")
  }
  # R acc -> C
  a <- xsum_acc(x); chk(.Call("ct_round", pay(a)), want, "C reads R bytes")
  # R acc then C add1 2047.. then R merge
  y <- rd(sample(c(1, 2044, 2045, 2046, 2047, 2048, 5000), 1))
  w2 <- xsum(c(x, y))
  chk(.Call("ct_round", .Call("ct_add1", pay(a), y)), w2, "R acc + C add1")
  chk(.Call("ct_round", .Call("ct_addv", pay(a), y, length(y))), w2, "R acc + C addv")
  chk(xsum_value(xsum_add(toacc(.Call("ct_add1", pay(a), y)), x)), xsum(c(x, y, x)), "R acc + C add1 + R add")
  # merge then add1 2047 (no propagate between)
  b <- xsum_acc(y)
  m <- .Call("ct_merge", pay(a), pay(b)); chk(.Call("ct_round", m), w2, "ct_merge")
  z <- rd(2050); chk(.Call("ct_round", .Call("ct_add1", m, z)), xsum(c(x, y, z)), "merge then add1 x2050")
  chk(.Call("ct_round", .Call("ct_add1", .Call("ct_negate", m), z)), xsum(c(-x, -y, z)), "merge negate add1")
  chk(.Call("ct_round", .Call("ct_selfmerge", m)), xsum(c(x, y, x, y)), "self merge")
  if (n > 0) { chk(.Call("ct_div", pay(a), n), xsum_mean(x), "div vs xsum_mean"); chk(xsum_mean_value(a, n), xsum_mean(x), "mean_value vs xsum_mean") }
  # dot
  y2 <- rd(n) ; x2 <- x
  ok <- is.finite(x2 * y2) & (x2 * y2 == 0 | abs(x2 * y2) > 2^-900); x2 <- x2[ok]; y2 <- y2[ok]
  d <- .Call("ct_adddot", .Call("ct_init"), x2, y2, length(x2))
  chk(.Call("ct_round", d), xsum_dot(x2, y2), "add_dot vs xsum_dot")
  if (length(x2) <= 1100) chk(.Call("ct_round", d), exact_dot(x2, y2), "add_dot vs oracle")
}
cat("bad", bad, "\n")
# n <= 0
a <- pay(xsum_acc(c(1, 2)))
cat("addv n=0:", identical(.Call("ct_addv", a, c(5, 6), 0), a), " n=-1:", identical(.Call("ct_addv", a, c(5, 6), -1), a), " dot n=-3:", identical(.Call("ct_adddot", a, c(5, 6), c(1, 1), -3), a), " dot n=0:", identical(.Call("ct_adddot", a, c(5, 6), c(1, 1), 0), a), "\n")
# specials via C
for (v in list(NA_real_, NaN, Inf, -Inf, c(Inf, -Inf), c(NA, NaN), c(NaN, NA), c(Inf, NA), c(-0, -0), -0, numeric(0))) {
  p <- .Call("ct_pieces", v, 10L, 0L); p1 <- .Call("ct_pieces", v, 10L, 1L); big <- c(v, rep(0, 300)); pb <- .Call("ct_pieces", big, 1000L, 0L)
  cat(format(v), ": C round", bits(.Call("ct_round", p)), bits(.Call("ct_round", p1)), "large", bits(.Call("ct_round", pb)), " div2 ", bits(.Call("ct_div", p, 2)), " div0 ", bits(.Call("ct_div", p, 0)), " negate ", bits(.Call("ct_round", .Call("ct_negate", p))), " | R reads C bytes (flags 0):", format(try_(xsum_value(toacc(p)))), "\n") }
cat("div0 of 1, -1:", .Call("ct_div", pay(xsum_acc(1)), 0), .Call("ct_div", pay(xsum_acc(-1)), 0), "\n")
cat("misaligned:", format(try_(.Call("ct_misaligned", c(1, 2, 3)))), "\n")
# dot overflow/underflow
dd <- function(x, y) .Call("ct_round", .Call("ct_adddot", .Call("ct_init"), x, y, length(x)))
cat("dot overflow pair: C", dd(c(1e200, -1e200, 1), c(1e200, 1e200, 1)), " R", xsum_dot(c(1e200, -1e200, 1), c(1e200, 1e200, 1)), "\n")
cat("dot one-side overflow, true finite: C", dd(c(1e200, -1e200), c(1e200, 0.5e200)), "R", xsum_dot(c(1e200, -1e200), c(1e200, 0.5e200)), "\n")
cat("dot underflow: C", sprintf("%a", dd(c(2^-600, 1), c(2^-500 * (1 + 2^-52), 0))), "R", sprintf("%a", xsum_dot(c(2^-600 * (1+2^-52), 1), c(2^-500 * (1 + 2^-52), 0))), "\n")
cat("dot Inf*0: C", dd(c(Inf, 1), c(0, 1)), "R", xsum_dot(c(Inf, 1), c(0, 1)), "\n")
cat("dot NA: C", bits(dd(c(NA, 1), c(1, 1))), "R", bits(xsum_dot(c(NA, 1), c(1, 1))), "\n")
