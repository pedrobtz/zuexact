# A matrix of doubles spread over 80 binades, for exactness tests.
random_matrix <- function(nr, nc) {
  x <- stats::rnorm(nr * nc) * 2^sample(-40:40, nr * nc, TRUE)
  matrix(x, nr, nc)
}

# TRUE under CRAN's settings, by testthat's rule: NOT_CRAN unset or not
# "true". The limit tests keep every boundary there and drop repeats.
on_cran <- function() !identical(Sys.getenv("NOT_CRAN"), "true")
