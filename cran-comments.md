## Submission

This is an update from 0.1.0. It adds `xsum_crossprod()`, an exact
`crossprod()`, and fixes the bugs listed in NEWS.md, found by an
adversarial review: accumulator bytes are now validated in full, and an
accumulator past its range no longer reads as a finite number. One change
breaks existing code: classed matrices and data-frame columns pass the same
class rule as vectors (NEWS.md, Breaking changes).

## Test environments

GitHub Actions: macOS ARM64, Windows and Ubuntu (R release; Ubuntu also
oldrel-1; Windows also R-devel), all with --as-cran; r-devel with CRAN's clang 23 and GCC 16
flags; R without long doubles; Suggests not installed (NOSUGGESTS); ASan,
UBSan, valgrind, LTO, gctorture, rchk and -fanalyzer.

## R CMD check results

0 errors | 0 warnings | 0 notes

## Reverse dependencies

None on CRAN.
