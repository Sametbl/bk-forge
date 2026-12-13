/* matrix.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define N 16

typedef int32_t mat_t[N][N];

static mat_t A, B, C, T1, T2, T3, T4, I;

static uint32_t rng_state;

static uint32_t rng(void){
    uint32_t x = rng_state;
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    rng_state = x;
    return x;
}

static void fill(mat_t m, uint32_t seed){
    uint32_t i, j;
    rng_state = seed;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            m[i][j] = (int32_t)(rng() % 2001u) - 1000;
}

static void identity(mat_t m){
    uint32_t i, j;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            m[i][j] = (i == j) ? 1 : 0;
}

static void mul(mat_t r, const mat_t a, const mat_t b){
    uint32_t i, j, k;
    for (i = 0u; i < N; i++) {
        for (j = 0u; j < N; j++) {
            uint32_t acc = 0u;
            for (k = 0u; k < N; k++) {
                acc += (uint32_t)a[i][k] * (uint32_t)b[k][j];
            }
            r[i][j] = (int32_t)acc;
        }
    }
}

static void add(mat_t r, const mat_t a, const mat_t b){
    uint32_t i, j;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            r[i][j] = (int32_t)((uint32_t)a[i][j] + (uint32_t)b[i][j]);
}

static void transpose(mat_t r, const mat_t a){
    uint32_t i, j;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            r[i][j] = a[j][i];
}

static int equal(const mat_t a, const mat_t b){
    uint32_t i, j;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            if (a[i][j] != b[i][j]) return 0;
    return 1;
}

static uint32_t checksum(const mat_t a){
    uint32_t i, j, h = 0x811C9DC5u;
    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            h = (h ^ (uint32_t)a[i][j]) * 16777619u;
    return h;
}

static void show(const char *what, const mat_t a){
    uint32_t i, j;
    bkf_printf("  %s, top left 6x6:\n", what);
    for (i = 0u; i < 6u; i++) {
        bkf_printf("   ");
        for (j = 0u; j < 6u; j++) bkf_printf(" %12d", a[i][j]);
        bkf_printf("\n");
    }
    bkf_printf("    checksum 0x%08x\n\n", checksum(a));
}

#define P 65521u

static uint32_t mpow(uint32_t b, uint32_t e){
    uint32_t r = 1u;
    b %= P;
    while (e != 0u) {
        if (e & 1u) r = (r * b) % P;
        b = (b * b) % P;
        e >>= 1;
    }
    return r;
}

static uint32_t minv(uint32_t a){ return mpow(a, P - 2u); }

static uint32_t MA[N][N], MI[N][N], MP[N][N];

static int mod_invert(void){
    uint32_t i, j, k;

    for (i = 0u; i < N; i++)
        for (j = 0u; j < N; j++)
            MI[i][j] = (i == j) ? 1u : 0u;

    for (k = 0u; k < N; k++) {
        uint32_t piv = 0u, inv;

        for (i = k; i < N; i++) {
            if (MA[i][k] != 0u) { piv = i; break; }
            if (i == N - 1u)    return 0;
        }
        if (piv != k) {
            for (j = 0u; j < N; j++) {
                uint32_t t;
                t = MA[k][j]; MA[k][j] = MA[piv][j]; MA[piv][j] = t;
                t = MI[k][j]; MI[k][j] = MI[piv][j]; MI[piv][j] = t;
            }
        }

        inv = minv(MA[k][k]);
        for (j = 0u; j < N; j++) {
            MA[k][j] = (MA[k][j] * inv) % P;
            MI[k][j] = (MI[k][j] * inv) % P;
        }

        for (i = 0u; i < N; i++) {
            uint32_t f = MA[i][k];
            if (i == k || f == 0u) continue;
            for (j = 0u; j < N; j++) {
                MA[i][j] = (MA[i][j] + P - (f * MA[k][j]) % P) % P;
                MI[i][j] = (MI[i][j] + P - (f * MI[k][j]) % P) % P;
            }
        }
    }
    return 1;
}

int main(void){
    bkf_stamp_t t;
    uint32_t     i, j;

    bkf_banner("matrix");
    bkf_printf("  %ux%u signed 32 bit, arithmetic modulo 2**32 throughout.\n\n",
                (unsigned)N, (unsigned)N);

    fill(A, 0x1234ABCDu);
    fill(B, 0x0BADC0DEu);
    fill(C, 0xFEEDFACEu);
    identity(I);

    show("A", A);
    show("B", B);

    bkf_tic(&t);
    mul(T1, A, B);
    bkf_toc(&t);
    show("A * B", T1);
    bkf_report_time("16x16 multiply", &t);

    mul(T2, A, I);
    bkf_check_u32("A * I == A              ", (uint32_t)equal(T2, A), 1u);
    mul(T2, I, A);
    bkf_check_u32("I * A == A              ", (uint32_t)equal(T2, A), 1u);

    transpose(T2, T1);
    transpose(T3, B);
    transpose(T4, A);
    mul(T1, T3, T4);
    bkf_check_u32("(A*B)^T == B^T * A^T    ", (uint32_t)equal(T2, T1), 1u);

    bkf_tic(&t);
    add(T2, B, C);
    mul(T3, A, T2);
    mul(T2, A, B);
    mul(T4, A, C);
    add(T2, T2, T4);
    bkf_toc(&t);
    bkf_check_u32("A*(B+C) == A*B + A*C    ", (uint32_t)equal(T3, T2), 1u);
    bkf_report_time("distributivity", &t);

    bkf_tic(&t);
    mul(T2, A, B);
    mul(T3, T2, C);
    mul(T2, B, C);
    mul(T4, A, T2);
    bkf_toc(&t);
    bkf_check_u32("(A*B)*C == A*(B*C)      ", (uint32_t)equal(T3, T4), 1u);
    bkf_report_time("associativity", &t);

    {
        uint32_t prod = 1u;
        for (i = 0u; i < N; i++) {
            for (j = 0u; j < N; j++) T2[i][j] = (j > i) ? 0 : A[i][j];
            prod *= (uint32_t)T2[i][i];
        }

        mul(T3, T2, I);
        {
            uint32_t prod2 = 1u;
            for (i = 0u; i < N; i++) prod2 *= (uint32_t)T3[i][i];
            bkf_check_u32("triangular determinant  ", prod2, prod);
        }
    }

    bkf_tic(&t);
    {
        int ok;

        rng_state = 0x5EED1234u;
        for (i = 0u; i < N; i++)
            for (j = 0u; j < N; j++)
                MA[i][j] = MP[i][j] = rng() % P;

        ok = mod_invert();
        bkf_check_u32("GF(65521) inverse exists", (uint32_t)ok, 1u);

        if (ok) {
            uint32_t bad = 0u;
            for (i = 0u; i < N; i++) {
                for (j = 0u; j < N; j++) {
                    uint32_t acc = 0u, k;
                    for (k = 0u; k < N; k++) {
                        acc = (acc + (MP[i][k] * MI[k][j]) % P) % P;
                    }
                    if (acc != ((i == j) ? 1u : 0u)) bad++;
                }
            }
            bkf_check_u32("A * A^-1 == I mod 65521 ", bad, 0u);
        }

        {
            uint32_t bad = 0u;
            for (i = 1u; i <= 120u; i++) {
                if (mpow(i, P - 1u) != 1u) bad++;
                if ((i * minv(i)) % P != 1u) bad++;
            }
            bkf_check_u32("Fermat, a^(p-1)==1      ", bad, 0u);
        }
    }
    bkf_toc(&t);
    bkf_report_time("modular inverse", &t);

    return bkf_summary("matrix");
}
