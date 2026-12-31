# Changelog

## zuexact (development version)

## zuexact 0.2.0

CRAN release: 2026-12-07

### Breaking changes

- Matrices and data-frame columns pass the same class rule as vectors
  ([\#51](https://github.com/pedrobtz/zuexact/issues/51),
  [\#71](https://github.com/pedrobtz/zuexact/issues/71)). In 0.1.0 any
  double, integer or logical matrix was summed, and any such column but
  a factor. Now a class other than `AsIs`, `difftime`, `table`, `ts`,
  `mts`, `matrix` or `array` signals `zuexact_invalid_argument`: strip
  the class from `haven_labelled`, `units` or `zoo` data first
  ([`unclass()`](https://rdrr.io/r/base/class.html),
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html) or
  `zoo::coredata()`). A data frame with a matrix column is refused too.

### New features

- [`xsum_crossprod()`](https://pedrobtz.github.io/zuexact/reference/xsum_crossprod.md)
  is an exact [`crossprod()`](https://rdrr.io/r/base/crossprod.html):
  every cell is the correctly rounded dot product of two columns, as
  [`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  computes it ([\#49](https://github.com/pedrobtz/zuexact/issues/49)).

### Bug fixes

- Classed vectors whose bits are not their value, such as
  `I(bit64::as.integer64(5))`, a factor or a `Date`, are refused with
  `zuexact_invalid_argument` instead of summed as bits
  ([\#51](https://github.com/pedrobtz/zuexact/issues/51)). The same rule
  now covers matrices and data-frame columns (see Breaking changes).

- [`xsum_by()`](https://pedrobtz.github.io/zuexact/reference/xsum_rowsums.md)
  orders factor groups by their levels, as
  [`rowsum()`](https://rdrr.io/r/base/rowsum.html) does, instead of
  alphabetically
  ([\#50](https://github.com/pedrobtz/zuexact/issues/50)); accepts a
  one-dimensional array such as the result of
  [`tapply()`](https://rdrr.io/r/base/tapply.html)
  ([\#52](https://github.com/pedrobtz/zuexact/issues/52)); and refuses a
  group that is not atomic with `zuexact_invalid_argument`
  ([\#57](https://github.com/pedrobtz/zuexact/issues/57)).

- Errors name the function that was called
  ([\#57](https://github.com/pedrobtz/zuexact/issues/57)).

- An accumulator merged past the top of its range (for example, merged
  with itself 46 times) read as 0 or as a finite value of the wrong
  sign. It now reads as the signed infinity, or signals
  `zuexact_internal_error` beyond the range xsum can hold
  ([\#58](https://github.com/pedrobtz/zuexact/issues/58),
  [\#70](https://github.com/pedrobtz/zuexact/issues/70)).

- [`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md),
  [`xsum_sqnorm()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  and
  [`xsum_norm()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  gave `Inf` or `NaN` for some finite products just below the largest
  double, such as `0x1.fffffffffffffp+511` squared, where TwoProduct is
  computed without a hardware `fma()` (x86-64 builds by default)
  ([\#59](https://github.com/pedrobtz/zuexact/issues/59)).

- Accumulator bytes are checked in full: undefined flag bits, a non-zero
  reserved byte or padding, chunks out of range, `Inf` or `NaN` fields
  that are neither, an infinity flag without an infinity, and a carry
  counter out of range now signal `zuexact_accumulator_error`. Some of
  these were undefined behaviour in xsum, and in the C table a negative
  counter read outside the caller’s vector
  ([\#42](https://github.com/pedrobtz/zuexact/issues/42),
  [\#60](https://github.com/pedrobtz/zuexact/issues/60),
  [\#68](https://github.com/pedrobtz/zuexact/issues/68),
  [\#72](https://github.com/pedrobtz/zuexact/issues/72)). A NaN from the
  C table that no flag explains reads as `NaN`, not as an internal error
  ([\#61](https://github.com/pedrobtz/zuexact/issues/61)).

- `xsum_add(acc, NULL)`,
  [`xsum_mean_value()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md)
  (with `n = 0` too) and `xsum_acc(NULL, na.rm = )` check their
  arguments before any shortcut, and `xsum_mean_value(acc, 0)` keeps
  `NA` and `NaN`
  ([\#56](https://github.com/pedrobtz/zuexact/issues/56)).

- [`format()`](https://rdrr.io/r/base/format.html) and
  [`print()`](https://rdrr.io/r/base/print.html) of an accumulator take
  `digits` ([\#54](https://github.com/pedrobtz/zuexact/issues/54)).

- [`?xsum_mean`](https://pedrobtz.github.io/zuexact/reference/xsum_mean.md)
  says when a mean is `-0`, and
  [`?xsum_weighted_mean`](https://pedrobtz.github.io/zuexact/reference/xsum_weighted_mean.md)
  says when its sums overflow and that zero weights are kept
  ([\#65](https://github.com/pedrobtz/zuexact/issues/65)).

- [`?xsum_dot`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  states its underflow limit correctly: a product too small to keep can
  still decide the rounding of a normal-range result
  ([\#53](https://github.com/pedrobtz/zuexact/issues/53)).

## zuexact 0.1.0

CRAN release: 2026-10-22

First release.

- Vendors Radford Neal’s ‘xsum’ (stable version 3), patched so that no
  standard I/O reaches the compiled code; upstream’s checker and fuzzer
  run against the vendored copy in CI.

- A vignette,
  [`vignette("exact-summation")`](https://pedrobtz.github.io/zuexact/articles/exact-summation.md),
  explains why base [`sum()`](https://rdrr.io/r/base/sum.html) differs
  between platforms and how to sum in pieces and from C.

- [`xsum()`](https://pedrobtz.github.io/zuexact/reference/xsum.md)
  returns the exactly rounded sum of double, integer, logical and
  complex vectors, with `na.rm`, applying the same special-value rules
  on every platform. ALTREP vectors are read in blocks, never
  materialised.

- [`zuexact_info()`](https://pedrobtz.github.io/zuexact/reference/zuexact_info.md)
  reports the vendored ‘xsum’ version, the accumulator threshold, SIMD
  and FMA support, and whether R has long doubles.

- [`xsum_mean()`](https://pedrobtz.github.io/zuexact/reference/xsum_mean.md)
  divides the exact sum by the count with one rounding;
  [`xsum_weighted_mean()`](https://pedrobtz.github.io/zuexact/reference/xsum_weighted_mean.md)
  divides two exact sums.

- [`xsum_dot()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md),
  [`xsum_sqnorm()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  and
  [`xsum_norm()`](https://pedrobtz.github.io/zuexact/reference/xsum_dot.md)
  include each product’s rounding error (TwoProduct with `fma()`), so
  dot products are exactly rounded too.

- [`xsum_cumsum()`](https://pedrobtz.github.io/zuexact/reference/xsum_cumsum.md)
  rounds every prefix sum exactly.

- Accumulators as R values:
  [`xsum_acc()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md),
  [`xsum_add()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md),
  [`xsum_merge()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md),
  [`xsum_negate()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md),
  [`xsum_value()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md)
  and
  [`xsum_mean_value()`](https://pedrobtz.github.io/zuexact/reference/xsum_acc.md)
  build exact sums in pieces, in any order, and across processes (they
  serialise).

- [`xsum_rowsums()`](https://pedrobtz.github.io/zuexact/reference/xsum_rowsums.md),
  [`xsum_colsums()`](https://pedrobtz.github.io/zuexact/reference/xsum_rowsums.md)
  and
  [`xsum_by()`](https://pedrobtz.github.io/zuexact/reference/xsum_rowsums.md)
  are exact versions of
  [`rowSums()`](https://rdrr.io/r/base/colSums.html),
  [`colSums()`](https://rdrr.io/r/base/colSums.html) and
  [`rowsum()`](https://rdrr.io/r/base/rowsum.html). Row sums work a
  block of rows at a time, so their extra memory does not grow with the
  number of rows.

- A registered C interface, `zuexact_api_v1` in
  `inst/include/zuexact.h`, gives other packages’ C code the same exact
  accumulators, sums, dot products, merges and means, through
  `LinkingTo: zuexact`.

- Every result is tested against exact rational arithmetic (‘gmp’),
  [`PreciseSums::fsum()`](https://rdrr.io/pkg/PreciseSums/man/fsum.html),
  the test262 `Math.sumPrecise` vectors and ill-conditioned inputs up to
  condition number 1e40, and must be bit-identical on every CI platform.
