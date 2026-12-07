# Assurance

How this package meets the shared `assurance.md` rules. CI checks this
file (r-actions `assurance.yml`), so keep the headings and table
columns as they are.

- **Statuses:** a cell is a fact, `gap #<issue>` or `n/a: <reason>`.

## Kinds

`compiled` `untrusted-input` `spec` `emits`

Not lifecycle: no external pointer, connection or handle outlives a
call; an accumulator is a plain raw vector, and ALTREP vectors are only
read.

## Required checks

`Where` names the workflow file under `.github/workflows/` that runs the
check. Add `(own)` when that workflow is the package's own rather than a
call to r-actions.

| Check         | Status   | Where              |
| ------------- | -------- | ------------------ |
| sanitizers    | done     | native-checks.yaml |
| valgrind      | done     | native-checks.yaml |
| rchk          | done     | native-checks.yaml |
| gctorture     | done     | native-checks.yaml |
| analyzers     | done     | native-checks.yaml |
| alloc-failure | done     | alloc-failure.yaml |
| mutation      | gap #40  |                    |
| fuzz          | done     | fuzz.yaml          |
| fuzz-reach    | done     | fuzz.yaml          |

## Boundaries

One row per boundary the package crosses. An oracle knows the answer:

- a conformance suite or test vectors;
- a reference implementation;
- a round trip;
- equivalent inputs compared;
- the bytes the other side received.

"No crash" is not an oracle.

<!-- markdownlint-disable MD013 -->
| Boundary | Oracle | Carried by |
| --- | --- | --- |
| Sum of doubles, correctly rounded | test262 `Math.sumPrecise` vectors (bit patterns); exact rationals (gmp); `PreciseSums::fsum()`; Ogita–Rump–Oishi ill-conditioned sums | tests/testthat/test-oracle.R |
| Sum of doubles, order independence | equivalent inputs: 50 permutations of each vector compared bit for bit | tests/testthat/test-oracle.R |
| Small vs large accumulator | equivalent inputs: both paths around the threshold compared bit for bit; the fuzz harness also compares small with large and split-and-merge with whole on every input | tests/testthat/test-xsum.R, tests/testthat/test-acc.R, tools/fuzz/fuzz_xsum.c |
| Vendored xsum | upstream's own checker and fuzzer against the vendored copy | xsum-check.yaml (own) |
| Dot products, squared norms (TwoProduct) | exact rationals (`exact_dot()`); ill-conditioned dot products | tests/testthat/test-dot.R, tests/testthat/test-oracle.R |
| Exact means | exact rationals | tests/testthat/test-oracle.R, tests/testthat/test-limits.R |
| Weighted means (three roundings) | exact rationals: each sum and the quotient rounded from gmp values | tests/testthat/test-mean.R |
| Accumulator differences (merge with a negation) | exact rationals; `xsum()` of `c(x, -x)` for every accumulator zuexact makes | tests/testthat/test-acc.R |
| Cross products (`xsum_crossprod()`) | exact rationals per cell; equivalent inputs: `xsum_dot()` of each pair of columns, symmetry bit for bit | tests/testthat/test-crossprod.R |
| Cumulative sums | equivalent inputs: `xsum()` of every prefix | tests/testthat/test-dot.R |
| Row, column and grouped sums | equivalent inputs: `xsum()` of each slice and of `split()`; both grouped-sum paths compared | tests/testthat/test-matrix.R |
| Complex input | equivalent inputs: two exact sums of `Re()` and `Im()` | tests/testthat/test-xsum.R, tests/testthat/test-mean.R |
| Special values (design §6) | the §6 table as test vectors, per element, per prefix and per cell | tests/testthat/test-xsum.R, tests/testthat/test-acc.R, tests/testthat/test-matrix.R |
| Results across platforms | recorded bit patterns (`fixtures/bits.txt`) compared on every CI leg | tests/testthat/test-bits.R |
| Accumulator bytes, decoding the header | magic, version, byte order and length each rejected with `zuexact_accumulator_error` | tests/testthat/test-acc.R |
| Accumulator bytes, decoding the payload | the validity rule of design §4, straddled field by field (flags, reserved byte, padding, each chunk bound, Inf/NaN fields, carry counter), and every accumulator zuexact makes accepted, extremes included | tests/testthat/test-acc.R |
| Accumulator bytes, fuzzed | gap #63 | gap #63 |
| Accumulator beyond xsum's range | each outcome pinned at 2^1068, 2^1069 and 2^1070 of both signs (signed infinity inside xsum's range, `zuexact_internal_error` outside), through value, negate and mean | tests/testthat/test-acc.R |
| Accumulator bytes, encoding | round trip through `serialize()`; accumulators built on parallel workers merged on the caller equal `xsum()` | tests/testthat/test-acc.R |
| C table `zuexact_api_v1` | the bytes the other side received: a consumer package's results equal zuexact's R functions; it rounds an `xsum_acc`'s bytes, and an accumulator it builds in C reads in R as `xsum()` of the same values | tools/zuexacttest (consumer.yaml) |
<!-- markdownlint-enable MD013 -->

## Limits

One row per limit the package enforces. "Straddled by" is the test of
`limit - 1`, `limit` and `limit + 1` on every path that reaches it.

<!-- markdownlint-disable MD013 -->
| Limit | Unit | Straddled by |
| --- | --- | --- |
| `ZXE_LARGE_MIN`, small vs large accumulator (`large_threshold`) | items | tests/testthat/test-xsum.R, tests/testthat/test-acc.R |
| `ZXE_ROW_BLOCK` (1,024 rows per block) | rows | tests/testthat/test-matrix.R |
| `ZXE_BLOCK` (4,096 elements per block: ALTREP regions, `na.rm` compaction, complex) | items | tests/testthat/test-limits.R |
| `ZXE_DIRECT_CELLS` (16,384 cells, grouped-sum path switch) | group × column cells | tests/testthat/test-limits.R |
| Mean count, 2^32 − 1 (`zuexact_count_error`) | items | tests/testthat/test-limits.R (`xsum_mean()` at 2^32 − 1 under `ZUEXACT_SLOW_TESTS`) |
| Accumulator length, 568 bytes | bytes | tests/testthat/test-limits.R |
| `XSUM_SMALL_CARRY_TERMS`, adds before carry propagation (vendored) | items | tests/testthat/test-limits.R |
<!-- markdownlint-enable MD013 -->
