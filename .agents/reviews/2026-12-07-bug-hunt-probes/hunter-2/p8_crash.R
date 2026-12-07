source("common.R"); dyn.load("ct/ct.so")
b <- unclass(xsum_acc()); b[561:564] <- writeBin(-.Machine$integer.max, raw(), size = 4)
cat("R value of crafted acc:", xsum_value(structure(b, class = "xsum_acc")), "\n")
print(.Call("ct_round", .Call("ct_addv", b[9:568], c(1, 2), 2)))
