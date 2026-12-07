source("common.R")
for (cs in readRDS("dot_cases.rds")) { x <- cs$x; y <- cs$y; cat("x", sprintf("%a", x), "\ny", sprintf("%a", y), "\np", sprintf("%a", x*y), "\n got", bits(xsum_dot(x, y)), " ref", bits(exact_dot(x, y)), " naive", bits(sum(x*y)), "\n")
 keep <- x != 0 & y != 0; cat(" reduced got", bits(xsum_dot(x[keep], y[keep])), "\n") }
