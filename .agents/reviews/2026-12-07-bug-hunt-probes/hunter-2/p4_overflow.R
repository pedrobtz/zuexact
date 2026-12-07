source("common.R")
M <- .Machine$double.xmax
top <- function(a) { b <- unclass(a)[(9 + 8 * 66):(16 + 8 * 66)]; paste(rev(as.character(b)), collapse = "") }
for (start in list(M, -M, c(M, -2^970), 2^1023)) {
  a <- xsum_acc(start); cat("start", format(start), "\n")
  last <- ""
  for (k in 1:70) {
    a <- xsum_merge(a, a)
    v <- format(try_(xsum_value(a))); m <- format(try_(xsum_mean_value(a, 2))); n <- format(try_(xsum_value(xsum_negate(a))))
    line <- paste("value", substr(v, 1, 40), "| mean2", substr(m, 1, 40), "| negate", substr(n, 1, 40))
    if (line != last) cat(" doublings", k, "top chunk", top(a), line, "\n")
    last <- line
  }
}
