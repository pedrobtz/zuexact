source("common.R")
dyn.load("ct/ct.so")
pay <- function(a) unclass(a)[9:568]
setb <- function(a, idx, val) { b <- unclass(a); b[idx] <- as.raw(val); structure(b, class = "xsum_acc") }
int4 <- function(v) writeBin(as.integer(v), raw(), size = 4)
a <- xsum_acc()
for (adds in c(2046, 0, -1, -2, -3)) { b <- setb(a, 561:564, int4(adds)); cat("R says valid, value", xsum_value(b), "; adds", adds, "-> C addv(acc, c(0,0), 2) then round =", sprintf("%a", .Call("ct_round", .Call("ct_addv", pay(b), c(0, 0), 2))), "(want 0)\n") }
# before the error: invalid in the middle of a Reduce
accs <- list(xsum_acc(1), xsum_acc(2), setb(xsum_acc(3), 5, 9), xsum_acc(4))
cat(format(try_(Reduce(xsum_merge, accs))), "\n")
x <- xsum_acc(1); r <- try_(xsum_merge(x, accs[[3]])); cat("x after failed merge:", xsum_value(x), " result:", format(r), "\n")
cat(format(try_(xsum_add(xsum_acc(1), "a"))), "\n", format(try_(xsum_add(setb(xsum_acc(3), 5, 9), "a"))), "\n", format(try_(xsum_add(setb(xsum_acc(3), 5, 9), NULL) |> class())), "\n")
cat("add NULL to invalid acc returns it unvalidated; print of invalid:", format(try_(format(setb(xsum_acc(3), 5, 9)))), "\n")
