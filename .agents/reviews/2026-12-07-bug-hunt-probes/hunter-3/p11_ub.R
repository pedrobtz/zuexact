B <- "/private/tmp/claude-501/-Users-pbtz-src-github-com-pedrobtz-zuexact/e91bf346-4e94-44f6-9e21-b9212143697a/scratchpad/hunt3"
.libPaths(c(file.path(B, "hunt-3/ubsan/lib"), .libPaths())); library(zuexact)
cat("int 0x3\n"); print(xsum_crossprod(matrix(integer(), 0, 3)))
cat("dbl 0x3\n"); print(xsum_crossprod(matrix(double(), 0, 3)))
cat("lgl 0x2 vs dbl 0x1\n"); print(xsum_crossprod(matrix(logical(), 0, 2), matrix(double(), 0, 1)))
