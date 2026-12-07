#define R_NO_REMAP
#include <R.h>
#include <Rinternals.h>
#include <zuexact.h>
#include <string.h>
#include <stdlib.h>
static const zuexact_api *Z(void){ static const zuexact_api *z; if(!z) z = zuexact_api_get(); return z; }
SEXP ct_info(void){ const zuexact_api*z=Z(); SEXP o=PROTECT(Rf_allocVector(REALSXP,2)); REAL(o)[0]=z->struct_size; REAL(o)[1]=z->acc_size; UNPROTECT(1); return o; }
/* addv in pieces of given sizes (cycled); mode 0 addv, 1 add1; returns raw acc bytes (payload only) */
SEXP ct_pieces(SEXP x, SEXP sizes, SEXP mode){
  const zuexact_api*z=Z(); double acc[128]; memset(acc,0xAA,sizeof acc); z->init(acc);
  R_xlen_t n=XLENGTH(x), i=0; int ns=LENGTH(sizes), k=0, md=Rf_asInteger(mode);
  while(i<n){ R_xlen_t m=INTEGER(sizes)[k++%ns]; if(m>n-i) m=n-i;
    if(md==0) z->addv(acc, REAL(x)+i, m); else for(R_xlen_t j=0;j<m;j++) z->add1(acc, REAL(x)[i+j]);
    i+=m; }
  SEXP o=PROTECT(Rf_allocVector(RAWSXP, z->acc_size)); memcpy(RAW(o),acc,z->acc_size); UNPROTECT(1); return o; }
SEXP ct_round(SEXP p){ double acc[128]; memcpy(acc,RAW(p),XLENGTH(p)); double r=Z()->round(acc);
  if(memcmp(acc,RAW(p),XLENGTH(p))!=0) Rf_error("round modified acc"); return Rf_ScalarReal(r); }
SEXP ct_div(SEXP p, SEXP n){ double acc[128]; memcpy(acc,RAW(p),XLENGTH(p)); double r=Z()->div(acc,(unsigned)Rf_asReal(n));
  if(memcmp(acc,RAW(p),XLENGTH(p))!=0) Rf_error("div modified acc"); return Rf_ScalarReal(r); }
SEXP ct_merge(SEXP a, SEXP b){ double x[128], y[128]; memcpy(x,RAW(a),XLENGTH(a)); memcpy(y,RAW(b),XLENGTH(b)); Z()->merge(x,y);
  if(memcmp(y,RAW(b),XLENGTH(b))!=0) Rf_error("merge modified other");
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_selfmerge(SEXP a){ double x[128]; memcpy(x,RAW(a),XLENGTH(a)); Z()->merge(x,x);
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_negate(SEXP a){ double x[128]; memcpy(x,RAW(a),XLENGTH(a)); Z()->negate(x);
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_addv(SEXP a, SEXP v, SEXP nn){ double x[128]; memcpy(x,RAW(a),XLENGTH(a)); Z()->addv(x,REAL(v),(ptrdiff_t)Rf_asReal(nn));
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_add1(SEXP a, SEXP v){ double x[128]; memcpy(x,RAW(a),XLENGTH(a)); for(R_xlen_t i=0;i<XLENGTH(v);i++) Z()->add1(x,REAL(v)[i]);
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_adddot(SEXP a, SEXP v, SEXP w, SEXP nn){ double x[128]; memcpy(x,RAW(a),XLENGTH(a)); Z()->add_dot(x,REAL(v),REAL(w),(ptrdiff_t)Rf_asReal(nn));
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,XLENGTH(a))); memcpy(RAW(o),x,XLENGTH(a)); UNPROTECT(1); return o; }
SEXP ct_init(void){ double x[128]; memset(x,0xAA,sizeof x); Z()->init(x); size_t s=Z()->acc_size;
  SEXP o=PROTECT(Rf_allocVector(RAWSXP,s)); memcpy(RAW(o),x,s); UNPROTECT(1); return o; }
/* misaligned accumulator at odd address */
SEXP ct_misaligned(SEXP v){ char *buf = malloc(2048); void *p = buf+1; Z()->init(p); Z()->addv(p, REAL(v), XLENGTH(v)); double r = Z()->round(p); free(buf); return Rf_ScalarReal(r); }
