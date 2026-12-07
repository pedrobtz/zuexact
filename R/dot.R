#' Exactly rounded dot products and norms
#'
#' `xsum_dot()` returns the correctly rounded value of the exact dot product
#' `sum(x * y)`, products included: each product is split into its rounded
#' value and its exact rounding error with `fma()`, and both are added
#' exactly. One rounding.
#'
#' `xsum_sqnorm()` is `xsum_dot(x, x)`, the exactly rounded squared
#' Euclidean norm. `xsum_norm()` is its square root, so it has **two**
#' roundings: the squared norm and the square root.
#'
#' @section Limits:
#' The product error is exact only while each product is above about
#' 2^-970 in magnitude (about 1e-292). Below that, the low bits of the error
#' are lost to underflow, and a product below the smallest subnormal
#' (about 5e-324) is lost entirely. Usually that changes nothing, but when
#' such a lost amount is what decides a rounding tie of the other products,
#' the result can be one unit in the last place off, even if it is a normal
#' number. Data whose products all stay above about 1e-292 is unaffected.
#' A product whose magnitude exceeds the largest double is `Inf` even if the
#' exact dot product would be finite.
#'
#' @section Special values:
#' Any `NA` in `x` or `y` gives `NA`. Otherwise a `NaN` product (a `NaN`
#' input, or `0 * Inf`) gives `NaN`; infinite products of both signs give
#' `NaN`; infinite products of one sign give that infinity.
#'
#' @param x,y Numeric or logical vectors of the same length.
#' @return A double of length one.
#' @export
#' @examples
#' # (1e8 + 1) * (1e8 - 1) is 1e16 - 1, which rounds to 1e16 as a double.
#' x <- c(1e8 + 1, 1)
#' y <- c(1e8 - 1, -1e16)
#' sum(x * y)
#' xsum_dot(x, y)
#'
#' xsum_norm(c(3, 4))
xsum_dot <- function(x, y) {
  check_real(x, "x")
  check_real(y, "y")
  check_same_length(x, y, "x", "y")
  .Call(zxe_dot, x, y)
}

#' @rdname xsum_dot
#' @export
xsum_sqnorm <- function(x) {
  check_real(x, "x")
  .Call(zxe_dot, x, x)
}

#' @rdname xsum_dot
#' @export
xsum_norm <- function(x) {
  check_real(x, "x")
  sqrt(.Call(zxe_dot, x, x))
}

#' Exactly rounded cross products
#'
#' `xsum_crossprod(x, y)` is an exact version of [base::crossprod()],
#' `t(x) %*% y`: every cell is the correctly rounded exact dot product of a
#' column of `x` and a column of `y`, as [xsum_dot()] computes it. One
#' rounding per cell.
#'
#' It is meant for small matrices. Each cell costs a pass over the rows with
#' TwoProduct and no blocking or BLAS, so the time grows with
#' `nrow(x) * ncol(x) * ncol(y)`.
#'
#' With `y = NULL` the result is `xsum_crossprod(x, x)`, computed once per
#' pair of columns and mirrored, so it is exactly symmetric.
#'
#' @section Special values:
#' Cell by cell, as in [xsum_dot()]: any `NA` in either column gives `NA`;
#' otherwise a `NaN` product gives `NaN`; infinite products of both signs
#' give `NaN`; infinite products of one sign give that infinity. The limits
#' of [xsum_dot()] on tiny and huge products apply to each cell.
#'
#' @param x A numeric or logical matrix, a data frame of numeric or logical
#'   columns, or a vector, which is taken as one column.
#' @param y As `x`, with as many rows as `x`, or `NULL` for `x` itself.
#' @return A double matrix with `ncol(x)` rows and `ncol(y)` columns, with
#'   the dimnames [base::crossprod()] gives.
#' @seealso [xsum_dot()] for one pair of vectors.
#' @export
#' @examples
#' x <- cbind(c(1e8 + 1, 1), c(1, 1))
#' y <- cbind(c(1e8 - 1, -1e16), c(1e20, -1e20))
#' crossprod(x, y)
#' xsum_crossprod(x, y)
xsum_crossprod <- function(x, y = NULL) {
  x <- as_cross_matrix(x, "x")
  if (!is.null(y)) {
    y <- as_cross_matrix(y, "y")
    if (nrow(x) != nrow(y)) {
      zuexact_abort(
        sprintf(
          "`x` and `y` must have the same number of rows, not %.0f and %.0f.",
          as.double(nrow(x)),
          as.double(nrow(y))
        ),
        "zuexact_invalid_argument"
      )
    }
  }
  out <- .Call(
    zxe_crossprod,
    x,
    y,
    as.double(nrow(x)),
    as.double(ncol(x)),
    as.double(if (is.null(y)) ncol(x) else ncol(y))
  )
  cx <- colnames(x)
  cy <- if (is.null(y)) cx else colnames(y)
  if (!is.null(cx) || !is.null(cy)) {
    dimnames(out) <- list(cx, cy)
  }
  out
}

# A vector becomes one column, as in crossprod(); matrices and data frames
# are checked as in xsum_rowsums().
as_cross_matrix <- function(x, arg, call = sys.call(-1)) {
  if (length(dim(x)) <= 1L && !is.data.frame(x)) {
    check_real(x, arg, call = call)
    return(matrix(x, ncol = 1L, dimnames = NULL))
  }
  as_sum_matrix(x, arg, call = call)
}
