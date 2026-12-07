/* Design §9: exact dot products by TwoProduct (zxe_twoprod.h). Each
   product x*y is split into its rounded value p and its exact error e, and
   both go into the accumulator, so the result is the correctly rounded
   exact dot product (upstream's add_dot sums only the rounded products).
   R CMD check reports -ffp-contract as a non-portable flag, so the pragma
   and the canary and oracle tests are the guard. */
#pragma STDC FP_CONTRACT OFF

#include "zxe_acc.h"
#include "zxe_twoprod.h"
#include <math.h>

#define ZXE_BLOCK 2048

typedef struct {
  int na, nan, pinf, ninf;
} dot_flags;

/* Add x[i]*y[i] for i in [0, n) exactly. A non-finite product contributes
   only itself (its fma "error" would be NaN); the special-value pass in
   zxe_dot() decides what such products mean. */
static void add_products(zxe_acc *a, const double *x, const double *y,
                         R_xlen_t n) {
  double p[ZXE_BLOCK], e[ZXE_BLOCK];
  for (R_xlen_t i = 0; i < n; i += ZXE_BLOCK) {
    R_xlen_t m = n - i < ZXE_BLOCK ? n - i : ZXE_BLOCK;
    for (R_xlen_t j = 0; j < m; j++) {
      zxe_two_prod(x[i + j], y[i + j], &p[j], &e[j]);
    }
    zxe_acc_addv(a, p, m);
    zxe_acc_addv(a, e, m);
  }
}

/* Coerce to double without copying when already double. Never NULL:
   R_alloc(0, ...) is, and xsum_crossprod() offsets the pointer by column,
   which is undefined behaviour on a null pointer even by 0. */
static const double *as_doubles(SEXP x, R_xlen_t n) {
  static const double none[1] = {0.0};
  if (TYPEOF(x) == REALSXP) return REAL_RO(x);
  if (n == 0) return none;
  double *d = (double *) R_alloc(n, sizeof(double));
  const int *p = TYPEOF(x) == LGLSXP ? LOGICAL_RO(x) : INTEGER_RO(x);
  for (R_xlen_t i = 0; i < n; i++) {
    d[i] = p[i] == NA_INTEGER ? NA_REAL : (double) p[i];
  }
  return d;
}

static void flag(dot_flags *f, double v) {
  if (ISNAN(v)) {
    if (R_IsNA(v)) f->na = 1; else f->nan = 1;
  } else if (v == R_PosInf) {
    f->pinf = 1;
  } else if (v == R_NegInf) {
    f->ninf = 1;
  }
}

/* The exactly rounded sum of px[i]*py[i] for i in [0, n). Special values
   follow design §6, applied to the products: any NA in x or y gives NA;
   otherwise a NaN product (NaN input, or 0 * Inf) gives NaN; products of
   both infinite signs give NaN; one infinite sign gives it. */
static double dot_value(const double *px, const double *py, R_xlen_t n) {
  zxe_acc acc;
  zxe_acc_init(&acc, 2 * n);
  add_products(&acc, px, py, n);
  double r = zxe_acc_round(&acc);
  if (!isfinite(r)) {
    dot_flags f = {0, 0, 0, 0};
    for (R_xlen_t i = 0; i < n; i++) {
      if (R_IsNA(px[i]) || R_IsNA(py[i])) {
        f.na = 1;
        break;
      }
      flag(&f, px[i] * py[i]);
    }
    if (f.na) r = NA_REAL;
    else if (f.nan) r = R_NaN;
    else if (f.pinf && f.ninf) r = R_NaN;
    else if (ISNAN(r)) r = R_NaN;   /* cannot happen without an input NaN */
  }
  return r;
}

/* .Call entry: the exactly rounded dot product of x and y (y == x for the
   squared norm). x and y are double, integer or logical of equal length
   (checked in R). */
SEXP zxe_dot(SEXP x, SEXP y) {
  R_xlen_t n = XLENGTH(x);
  const double *px = as_doubles(x, n);
  const double *py = y == x ? px : as_doubles(y, n);
  return Rf_ScalarReal(dot_value(px, py, n));
}

/* .Call entry (design D13): t(x) %*% y with every cell an exactly rounded
   dot product of a column of x and a column of y. x is n by p and y n by q,
   column-major, double, integer or logical (checked in R); y == NULL means
   x, and then only the upper triangle is computed and mirrored, which is
   the same value because the exact dot product is symmetric. */
SEXP zxe_crossprod(SEXP x, SEXP y, SEXP n_, SEXP p_, SEXP q_) {
  R_xlen_t n = (R_xlen_t) Rf_asReal(n_);
  R_xlen_t p = (R_xlen_t) Rf_asReal(p_), q = (R_xlen_t) Rf_asReal(q_);
  int sym = Rf_isNull(y);
  const double *px = as_doubles(x, XLENGTH(x));
  const double *py = sym ? px : as_doubles(y, XLENGTH(y));
  SEXP out = PROTECT(Rf_allocMatrix(REALSXP, (int) p, (int) q));
  double *po = REAL(out);
  for (R_xlen_t j = 0; j < q; j++) {
    R_CheckUserInterrupt();
    for (R_xlen_t i = 0; i < (sym ? j + 1 : p); i++) {
      /* Each cell's large accumulator is released after it (#69), as in
         zxe_colsums() and zxe_by(). */
      const void *vmax = vmaxget();
      double v = dot_value(px + i * n, py + j * n, n);
      vmaxset(vmax);
      po[i + j * p] = v;
      if (sym) po[j + i * p] = v;
    }
  }
  UNPROTECT(1);
  return out;
}

/* .Call entry: every prefix sum of x exactly rounded, with the rules of
   design §6 applied to each prefix. x is double, integer or logical. */
SEXP zxe_cumsum(SEXP x) {
  R_xlen_t n = XLENGTH(x);
  const double *px = as_doubles(x, n);
  SEXP out = PROTECT(Rf_allocVector(REALSXP, n));
  double *po = REAL(out);
  xsum_small_accumulator sacc;
  xsum_small_init(&sacc);
  dot_flags f = {0, 0, 0, 0};
  for (R_xlen_t i = 0; i < n; i++) {
    double v = px[i];
    flag(&f, v);
    if (f.na) {
      po[i] = NA_REAL;
    } else if (f.nan || (f.pinf && f.ninf)) {
      po[i] = R_NaN;
    } else {
      xsum_small_add1(&sacc, v);
      po[i] = zxe_small_round(&sacc);
    }
  }
  UNPROTECT(1);
  return out;
}
