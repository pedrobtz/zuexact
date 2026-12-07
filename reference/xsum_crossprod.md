# Exactly rounded cross products

`xsum_crossprod(x, y)` is an exact version of
[`base::crossprod()`](https://rdrr.io/r/base/crossprod.html),
`t(x) %*% y`: every cell is the correctly rounded exact dot product of a
column of `x` and a column of `y`, as
[`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
computes it. One rounding per cell.

## Usage

``` r
xsum_crossprod(x, y = NULL)
```

## Arguments

- x:

  A numeric or logical matrix, a data frame of numeric or logical
  columns, or a vector, which is taken as one column.

- y:

  As `x`, with as many rows as `x`, or `NULL` for `x` itself.

## Value

A double matrix with `ncol(x)` rows and `ncol(y)` columns, with the
dimnames [`base::crossprod()`](https://rdrr.io/r/base/crossprod.html)
gives.

## Details

It is meant for small matrices. Each cell costs a pass over the rows
with TwoProduct and no blocking or BLAS, so the time grows with
`nrow(x) * ncol(x) * ncol(y)`.

With `y = NULL` the result is `xsum_crossprod(x, x)`, computed once per
pair of columns and mirrored, so it is exactly symmetric.

## Special values

Cell by cell, as in
[`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md):
any `NA` in either column gives `NA`; otherwise a `NaN` product gives
`NaN`; infinite products of both signs give `NaN`; infinite products of
one sign give that infinity. The limits of
[`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
on tiny and huge products apply to each cell.

## See also

[`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
for one pair of vectors.

## Examples

``` r
x <- cbind(c(1e8 + 1, 1), c(1, 1))
y <- cbind(c(1e8 - 1, -1e16), c(1e20, -1e20))
crossprod(x, y)
#>        [,1]  [,2]
#> [1,]  0e+00 1e+28
#> [2,] -1e+16 0e+00
xsum_crossprod(x, y)
#>        [,1]  [,2]
#> [1,] -1e+00 1e+28
#> [2,] -1e+16 0e+00
```
