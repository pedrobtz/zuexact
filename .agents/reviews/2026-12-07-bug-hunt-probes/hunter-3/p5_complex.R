source("helper.R"); set.seed(5)
refc <- function(z, narm, mean = FALSE) { z <- as.complex(z); if (narm) z <- z[!(is.na(Re(z)) | is.na(Im(z)))]
  c(ref_sum(Re(z), FALSE, mean), ref_sum(Im(z), FALSE, mean)) }
chkc <- function(got, want, lab) { if (!is.complex(got)) { nfail <<- nfail + 1; cat("FAIL not complex", lab, "\n") } else chk(c(Re(got), Im(got)), want, lab) }
sp <- c(NA, NaN, Inf, -Inf, 1, -0)
for (n in c(1, 2, 127, 128, 4096, 4097)) for (narm in c(FALSE, TRUE)) for (rep in 1:30) {
  re <- illcond(n); im <- illcond(n); k <- sample.int(n, min(n, 3)); re[k] <- sample(sp, length(k), TRUE); k <- sample.int(n, min(n, 3)); im[k] <- sample(sp, length(k), TRUE)
  z <- complex(real = re, imaginary = im); lab <- paste("cplx", n, narm, rep)
  chkc(xsum(z, na.rm = narm), refc(z, narm), lab); chkc(xsum_mean(z, na.rm = narm), refc(z, narm, TRUE), paste("mean", lab))
  h <- sample.int(n, 1); chkc(xsum(z[seq_len(h)], z[-seq_len(h)], na.rm = narm), refc(z, narm), paste("split", lab))
  # mixed with doubles / ints
  d <- sample(c(sp, 3, 4), 2, TRUE); i <- sample(c(NA, 1L, 2L), 2, TRUE)
  want <- if (narm) { zz <- c(z, as.complex(d), as.complex(i)); refc(zz, TRUE) } else refc(c(z, as.complex(d), as.complex(i)), FALSE)
  # an NA integer -> NA in both parts (code comment); double NaN only affects real part
  got <- xsum(d, z, i, na.rm = narm)
  if (!narm && anyNA(i)) want <- c(NA_real_, NA_real_) else { rr <- c(Re(z), d, i); ii <- c(Im(z), 0 * seq_along(d), 0 * i)
    if (narm) { keepz <- !(is.na(Re(z)) | is.na(Im(z))); dd <- d[!is.na(d)]; iv <- i[!is.na(i)]; want <- c(ref_sum(c(Re(z)[keepz], dd, iv)), ref_sum(Im(z)[keepz])) } else want <- c(ref_sum(c(Re(z), d, i)), ref_sum(Im(z))) }
  chkc(got, want, paste("mixed", lab, paste(d, collapse = ","), paste(i, collapse = ",")))
}
show <- function(e) { cat(deparse(substitute(e)), "=> "); r <- e; cat(bits(Re(r)), bits(Im(r)), "\n") }
show(xsum(complex(real = NA, imaginary = 1))); show(xsum(complex(real = 1, imaginary = NA))); show(xsum(complex(real = NaN, imaginary = NA)))
show(xsum(NA_complex_)); show(xsum(NA_complex_, na.rm = TRUE)); show(xsum_mean(NA_complex_, na.rm = TRUE)); show(xsum(complex(real=Inf, imaginary=NaN), complex(real=-Inf, imaginary=1), na.rm = TRUE))
show(xsum(1i, NA_real_)); show(xsum(1i, NaN)); show(xsum(1i, NA)); show(xsum(1i, NA_integer_)); show(xsum(1i, Inf, -Inf)); show(xsum(complex())); show(xsum(complex(real=-0, imaginary=-0)))
show(xsum_mean(complex(real = c(.Machine$double.xmax, .Machine$double.xmax), imaginary = c(1, 2))))
cat("base: "); print(sum(1i, NA_real_)); print(sum(complex(real = 1, imaginary = NA)))
cat("fails:", nfail, "\n")
