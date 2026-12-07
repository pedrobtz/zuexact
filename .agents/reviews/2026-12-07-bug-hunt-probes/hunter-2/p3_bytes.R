source("common.R")
hx <- function(a) paste(as.character(unclass(a)), collapse = "")
a0 <- xsum_acc(); a1 <- xsum_acc(c(1, 2^-1074, 1e300))
cat("empty header:", as.character(unclass(a0)[1:8]), " tail:", as.character(unclass(a0)[545:568]), "\n")
cat("a1 tail:", as.character(unclass(a1)[545:568]), "\n")
cat("specials tails\n"); for (v in list(NA_real_, NaN, Inf, -Inf, c(Inf, -Inf), c(NA, Inf))) { a <- xsum_acc(v); cat(format(v), "flags", as.character(unclass(a)[7]), "Inf", as.character(unclass(a)[545:552]), "NaN", as.character(unclass(a)[553:560]), "\n") }
setb <- function(a, idx, val) { b <- unclass(a); b[idx] <- as.raw(val); structure(b, class = "xsum_acc") }
i64 <- function(v) writeBin(v, raw(), size = 8)  # double bits
int4 <- function(v) writeBin(as.integer(v), raw(), size = 4)
rep_all <- function(a) c(value = format(try_(xsum_value(a)), digits = 17), mean3 = format(try_(xsum_mean_value(a, 3))), neg = format(try_(xsum_value(xsum_negate(a)))), merge = format(try_(xsum_value(xsum_merge(a, a1)))), add = format(try_(xsum_value(xsum_add(a, 5)))),
  flagsout = format(try_(as.character(unclass(xsum_merge(a, a0))[7:8]))))
cat("\n-- header\n")
for (f in c(0x10, 0x20, 0x40, 0x80, 0xf0, 0xff)) { a <- setb(a1, 7, f); cat(sprintf("flags %02x:", f)); print(rep_all(a)); cat("  negate flags:", as.character(unclass(xsum_negate(a))[7]), "add flags:", as.character(unclass(xsum_add(a, 1))[7]), "\n") }
a <- setb(a1, 8, 0xab); cat("reserved ab:"); print(rep_all(a)); cat(" identical after add0:", identical(xsum_add(a, numeric(0)), xsum_add(a1, numeric(0))), "\n")
for (i in 1:6) for (val in c(0, 2, 255)) { a <- setb(a1, i, val); r <- try_(xsum_value(a)); if (!grepl("accumulator_error", format(r))) cat("header byte", i, "=", val, "accepted:", format(r), "\n") }
for (len in c(0, 7, 8, 567, 569, 560, 1136)) { a <- structure(c(unclass(a1), raw(600))[seq_len(len)], class = "xsum_acc"); cat("len", len, format(try_(xsum_value(a))), "|", format(try_(xsum_merge(a1, a)))[1], "\n") }
cat("\n-- flags inconsistent with payload\n")
# flag PINF but no Inf in payload
a <- setb(a1, 7, 4); print(rep_all(a))
a <- setb(a1, 7, 8); print(rep_all(a))
# Inf in payload, no flag
ainf <- xsum_acc(Inf); a <- setb(ainf, 7, 0); print(rep_all(a))
a <- setb(ainf, 7, 8); cat("payload +Inf, flag -Inf:\n"); print(rep_all(a))
# NaN payload no flag
ann <- xsum_acc(NaN); a <- setb(ann, 7, 0); print(rep_all(a))
# Inf field holding an ordinary double
a <- setb(a1, 545:552, i64(42)); cat("Inf field = bits of 42:\n"); print(rep_all(a))
a <- setb(a1, 553:560, i64(42)); cat("NaN field = bits of 42:\n"); print(rep_all(a))
cat("\n-- adds_until_propagate\n")
for (v in c(0, -1, .Machine$integer.max, -.Machine$integer.max, 1)) { a <- setb(a1, 561:564, int4(v)); cat("adds", v, ":"); r <- rep_all(a); cat(r, "\n"); cat("   add 5000 ones:", format(try_(xsum_value(xsum_add(a, rep(1, 5000)))), digits = 17), "\n") }
a <- setb(a1, 565:568, 0xff); cat("padding ff: value", format(xsum_value(a), digits = 17), " out pad:", as.character(unclass(xsum_add(a, 1))[565:568]), " out pad negate:", as.character(unclass(xsum_negate(a))[565:568]), " merge(other=a) pad:", as.character(unclass(xsum_merge(a1, a))[565:568]), "\n")
cat("\n-- chunks at extremes\n")
ch <- function(a, k, bytes) setb(a, (9 + 8 * k):(16 + 8 * k), bytes)
maxb <- as.raw(c(rep(0xff, 7), 0x7f)); minb <- as.raw(c(rep(0, 7), 0x80)); m1 <- as.raw(rep(0xff, 8))
for (k in c(0, 1, 33, 65, 66)) for (nm in c("maxb", "minb", "m1")) { a <- ch(a0, k, get(nm)); cat("chunk", k, nm, ":", rep_all(a), "\n") }
a <- a0; for (k in 0:66) a <- ch(a, k, maxb); cat("all max:", rep_all(a), "\n")
a <- a0; for (k in 0:66) a <- ch(a, k, minb); cat("all min:", rep_all(a), "\n")
a <- a0; for (k in 0:66) a <- ch(a, k, m1); cat("all -1:", rep_all(a), "\n")
