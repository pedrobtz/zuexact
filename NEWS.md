# zuexact (development version)

## Breaking changes

* Matrices and data-frame columns pass the same class rule as vectors
  (#51, #71). In 0.1.0 any double, integer or logical matrix was summed,
  and any such column but a factor. Now a class other than `AsIs`,
  `difftime`, `table`, `ts`, `mts`, `matrix` or `array` signals
  `zuexact_invalid_argument`: unclass `haven_labelled`, `units` or `zoo`
  data first (`unclass()`, `as.numeric()` or `zoo::coredata()`). A data
  frame with a matrix column is refused too.

## New features

* `xsum_crossprod()` is an exact `crossprod()`: every cell is the
  correctly rounded dot product of two columns, as `xsum_dot()` computes it
  (#49).

## Bug fixes

* `xsum_by()` orders factor groups by their levels, as `rowsum()` does,
  instead of alphabetically (#50), and accepts a one-dimensional array such
  as the result of `tapply()` (#52).

* One rule decides what counts as numeric, for vectors, matrices and
  data-frame columns alike: unclassed, or classed only `AsIs`, `difftime`,
  `table`, `ts`, `mts`, `matrix` or `array`. Classed data whose bits are not its value (`integer64`, a factor
  or `Date` matrix, `I()` around either) is now refused with
  `zuexact_invalid_argument` instead of summed as bits (#51).

* `format()` and `print()` of an accumulator take `digits` (#54).

* `xsum_mean_value(acc, 0)` checks the accumulator and keeps `NA` and `NaN`;
  `xsum_acc(NULL, na.rm = )` checks `na.rm` (#56).

* Errors name the function that was called, and `xsum_by()` refuses a
  group that is not atomic with `zuexact_invalid_argument` (#57).

* An accumulator merged past the top of its range (for example, merged
  with itself 46 times) read as 0 or as a finite value of the wrong sign.
  It now reads as the signed infinity, or signals `zuexact_internal_error`
  where xsum cannot tell (#58, #70).

* `xsum_dot()`, `xsum_sqnorm()`, `xsum_norm()` and `xsum_crossprod()` gave
  `Inf` or `NaN` for some finite products just below the largest double,
  such as `0x1.fffffffffffffp+511` squared, where TwoProduct is computed
  without a hardware `fma()` (x86-64 builds by default) (#59).

* Accumulator bytes are checked in full: undefined flag bits, a non-zero
  reserved byte or padding, chunks out of range, `Inf` or `NaN` fields
  that are neither, and a carry counter out of range now signal
  `zuexact_accumulator_error`. Some of these were undefined behaviour in
  xsum, and in the C table a negative counter read outside the caller's
  vector (#42, #60, #68, #72). An unflagged NaN from the C table reads as `NaN`,
  not as an internal error (#61).

* `xsum_add(acc, NULL)` and `xsum_mean_value()` check the accumulator
  before any shortcut (#56).

* `?xsum_mean` says when a mean is `-0`, and `?xsum_weighted_mean` says
  when its sums overflow and that zero weights are kept (#65).

* The documentation of `xsum_dot()` states its underflow limit correctly:
  a product too small to keep can still decide the rounding of a
  normal-range result (#53).

# zuexact 0.1.0

First release.

* Vendors Radford Neal's 'xsum' (stable version 3), patched so that no
  standard I/O reaches the compiled code; upstream's checker and fuzzer run
  against the vendored copy in CI.

* A vignette, `vignette("exact-summation")`, explains why base `sum()`
  differs between platforms and how to sum in pieces and from C.

* `xsum()` returns the exactly rounded sum of double, integer, logical and
  complex vectors, with `na.rm`, applying the same special-value rules on
  every platform. ALTREP vectors are read in blocks, never materialised.

* `zuexact_info()` reports the vendored 'xsum' version, the accumulator
  threshold, SIMD and FMA support, and whether R has long doubles.

* `xsum_mean()` divides the exact sum by the count with one rounding;
  `xsum_weighted_mean()` divides two exact sums.

* `xsum_dot()`, `xsum_sqnorm()` and `xsum_norm()` include each product's
  rounding error (TwoProduct with `fma()`), so dot products are exactly
  rounded too.

* `xsum_cumsum()` rounds every prefix sum exactly.

* Accumulators as R values: `xsum_acc()`, `xsum_add()`, `xsum_merge()`,
  `xsum_negate()`, `xsum_value()` and `xsum_mean_value()` build exact sums
  in pieces, in any order, and across processes (they serialise).

* `xsum_rowsums()`, `xsum_colsums()` and `xsum_by()` are exact versions of
  `rowSums()`, `colSums()` and `rowsum()`. Row sums work a block of rows at a
  time, so their extra memory does not grow with the number of rows.

* A registered C interface, `zuexact_api_v1` in `inst/include/zuexact.h`,
  gives other packages' C code the same exact accumulators, sums, dot
  products, merges and means, through `LinkingTo: zuexact`.

* Every result is tested against exact rational arithmetic ('gmp'),
  `PreciseSums::fsum()`, the test262 `Math.sumPrecise` vectors and
  ill-conditioned inputs up to condition number 1e40, and must be
  bit-identical on every CI platform.
