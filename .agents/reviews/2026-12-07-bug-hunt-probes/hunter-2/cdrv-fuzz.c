#include "xsum.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <limits.h>
#include <math.h>
static uint64_t s = 88172645463325252ULL;
static uint64_t rnd(void){ s ^= s<<13; s ^= s>>7; s ^= s<<17; return s; }
static int64_t rchunk(void){
  switch (rnd()%8){ case 0: return 0; case 1: return (int64_t)rnd(); case 2: return INT64_MAX; case 3: return INT64_MIN;
    case 4: return -1; case 5: return (int64_t)(rnd() & 0xffffffff); case 6: return -(int64_t)(rnd() & 0xffffffffff); default: return (int64_t)(rnd()>>(rnd()%64)); } }
int main(int argc, char **argv){
  int mode = argc > 1 ? atoi(argv[1]) : 0; long iters = argc > 2 ? atol(argv[2]) : 200000;
  double vec[5000]; for (int i = 0; i < 5000; i++) vec[i] = (double)(i % 7) - 3;
  for (long it = 0; it < iters; it++){
    xsum_small_accumulator w, v, c;
    memset(&w, 0, sizeof w); xsum_small_init(&w);
    int dens = rnd()%4;
    for (int i = 0; i < XSUM_SCHUNKS; i++) if (dens == 0 || rnd()%(dens*8) == 0) w.chunk[i] = rchunk();
    if (rnd()%4 == 0) w.Inf = (int64_t)rnd();
    if (rnd()%4 == 0) w.NaN = (int64_t)rnd();
    switch (rnd()%6){ case 0: w.adds_until_propagate = 0; break; case 1: w.adds_until_propagate = -1; break; case 2: w.adds_until_propagate = INT_MAX; break; case 3: w.adds_until_propagate = INT_MIN; break; case 4: w.adds_until_propagate = -(int)(rnd()%3000); break; default: break; }
    if (mode == 0) { /* R path: value */ c = w; volatile double r = xsum_small_round(&c); (void)r; c = w; r = xsum_small_div_unsigned(&c, (unsigned)(rnd()|1)); }
    if (mode == 1) { /* R path: merge(empty, w), merge(w, w2), negate, add part */
      memset(&v, 0, sizeof v); xsum_small_init(&v); c = w; xsum_small_add_accumulator(&v, &c); volatile double r = xsum_small_round(&v); (void)r;
      c = w; xsum_small_negate(&c); r = xsum_small_round(&c);
      c = w; xsum_small_accumulator part; memset(&part,0,sizeof part); xsum_small_init(&part); xsum_small_addv(&part, vec, 3000); xsum_small_add_accumulator(&c, &part); r = xsum_small_round(&c); }
    if (mode == 2) { /* C table path on R bytes: add1/addv directly */
      c = w; for (int i = 0; i < 3000; i++) xsum_small_add1(&c, vec[i]); volatile double r = xsum_small_round(&c); (void)r; }
    if (mode == 3) { c = w; double *hv = malloc(100*sizeof(double)); for (int i=0;i<100;i++) hv[i]=1; xsum_small_addv(&c, hv, 100); free(hv); volatile double r = xsum_small_round(&c); (void)r; }
  }
  printf("mode %d done\n", mode); return 0; }
