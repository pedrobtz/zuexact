.libPaths(c("/private/tmp/claude-501/-Users-pbtz-src-github-com-pedrobtz-zuexact/e91bf346-4e94-44f6-9e21-b9212143697a/scratchpad/hunt/lib", .libPaths()))
library(zuexact)
source("/private/tmp/claude-501/-Users-pbtz-src-github-com-pedrobtz-zuexact/e91bf346-4e94-44f6-9e21-b9212143697a/scratchpad/hunt/src/tests/testthat/helper-oracle.R")
bits <- function(x) sprintf("%a%s", x, ifelse(is.na(x) & !is.nan(x), "(NA)", ""))
tr <- function(expr) {
  lab <- paste(deparse(substitute(expr)), collapse = " ")
  r <- tryCatch(withCallingHandlers(expr, warning = function(w) { cat("  [warning:", conditionMessage(w), "]\n"); invokeRestart("muffleWarning") }),
    error = function(e) structure(list(e), class = "err"))
  if (inherits(r, "err")) cat(lab, "=> ERROR <", paste(class(r[[1]]), collapse = ","), ">", conditionMessage(r[[1]]), "\n")
  else { cat(lab, "=> "); if (is.double(r) && is.null(dim(r)) && length(r) <= 8) cat(typeof(r), bits(r), if (!is.null(names(r))) paste0("names=", paste(names(r), collapse = ",")), "\n") else { cat("\n"); print(r) } }
  invisible(r)
}
