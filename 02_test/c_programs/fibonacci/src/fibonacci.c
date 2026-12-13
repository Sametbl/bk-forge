/* fibonacci.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

static volatile uint32_t n32 = 47u;
static volatile uint32_t n64 = 92u;
static volatile uint32_t nrec = 21u;

static uint32_t fib_iter_u32(uint32_t n){
    uint32_t a = 0u, b = 1u, t;
    uint32_t i;

    if (n == 0u) return 0u;
    for (i = 1u; i < n; i++) { t = a + b; a = b; b = t; }
    return b;
}

static uint64_t fib_iter_u64(uint32_t n){
    uint64_t a = 0u, b = 1u, t;
    uint32_t i;

    if (n == 0u) return 0u;
    for (i = 1u; i < n; i++) { t = a + b; a = b; b = t; }
    return b;
}

static uint32_t fib_rec(uint32_t n){
    if (n < 2u) return n;
    return fib_rec(n - 1u) + fib_rec(n - 2u);
}

static void fib_fast(uint32_t n, uint32_t *fk, uint32_t *fk1){
    uint32_t a, b, c, d;

    if (n == 0u) { *fk = 0u; *fk1 = 1u; return; }

    fib_fast(n >> 1, &a, &b);
    c = a * (2u * b - a);
    d = a * a + b * b;

    if (n & 1u) { *fk = d;     *fk1 = c + d; }
    else        { *fk = c;     *fk1 = d;     }
}

int main(void){
    bkf_stamp_t t;
    uint32_t     i, r32, ffk, ffk1;
    uint64_t     r64;

    bkf_banner("fibonacci");

    bkf_printf("  The sequence, unsigned 32 bit:\n");
    {
        uint32_t a = 0u, b = 1u, tmp;
        bkf_printf("    F[ 0] = %-12u", a);
        for (i = 1u; i <= 47u; i++) {
            bkf_printf("F[%2u] = %-12u", i, b);
            if ((i % 4u) == 3u) bkf_printf("\n    ");
            tmp = a + b; a = b; b = tmp;
        }
        bkf_printf("\n\n");
    }

    bkf_tic(&t);
    r32 = fib_iter_u32(n32);
    bkf_toc(&t);
    bkf_check_u32("F(47) iterative, 32 bit ", r32, 2971215073u);
    bkf_check_u32("F(46) iterative, 32 bit ", fib_iter_u32(46u), 1836311903u);
    bkf_report_time("iterative 32", &t);

    bkf_tic(&t);
    r64 = fib_iter_u64(n64);
    bkf_toc(&t);
    bkf_check_u64("F(92) iterative, 64 bit ", r64, 7540113804746346429ull);
    bkf_printf("        F(92) = %llu\n", (unsigned long long)r64);
    bkf_report_time("iterative 64", &t);

    bkf_tic(&t);
    r32 = fib_rec(nrec);
    bkf_toc(&t);
    bkf_check_u32("F(21) recursive         ", r32, 10946u);
    bkf_report_time("recursive", &t);

    bkf_tic(&t);
    fib_fast(n32, &ffk, &ffk1);
    bkf_toc(&t);
    bkf_check_u32("F(47) fast doubling     ", ffk, 2971215073u);
    bkf_report_time("fast doubling", &t);

    bkf_printf("\n  Fast doubling against the iterative reference, F(0..120) mod 2**32:\n");
    {
        int mismatch = 0;
        for (i = 0u; i <= 120u; i++) {
            uint32_t want = fib_iter_u32(i);
            uint32_t got;
            fib_fast(i, &got, &ffk1);
            if (got != want) {
                mismatch++;
                if (mismatch <= 4) {
                    bkf_printf("    %sn = %u : fast 0x%08x  iterative 0x%08x%s\n",
                                C_RED, i, got, want, C_RESET);
                }
            }
        }
        bkf_check_u32("all 121 terms agree     ", (uint32_t)mismatch, 0u);
    }

    return bkf_summary("fibonacci");
}
