/* float_math.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define FFLAG_NX  (1u << 0)
#define FFLAG_UF  (1u << 1)
#define FFLAG_OF  (1u << 2)
#define FFLAG_DZ  (1u << 3)
#define FFLAG_NV  (1u << 4)

#define FRM_RNE   0u
#define FRM_RTZ   1u
#define FRM_RDN   2u
#define FRM_RUP   3u
#define FRM_RMM   4u

static inline uint32_t rd_fflags(void){
    uint32_t v;
    __asm__ volatile ("frflags %0" : "=r"(v));
    return v;
}

static inline void clr_fflags(void){
    __asm__ volatile ("fsflags x0" ::: "memory");
}

static inline uint32_t rd_frm(void){
    uint32_t v;
    __asm__ volatile ("frrm %0" : "=r"(v));
    return v;
}

static inline void wr_frm(uint32_t m){
    __asm__ volatile ("fsrm %0" :: "r"(m) : "memory");
}

static inline uint32_t fclass_s(float x){
    uint32_t v;
    __asm__ volatile ("fclass.s %0, %1" : "=r"(v) : "f"(x));
    return v;
}

#define FCLASS_NEG_INF     (1u << 0)
#define FCLASS_NEG_NORMAL  (1u << 1)
#define FCLASS_NEG_SUBNORM (1u << 2)
#define FCLASS_NEG_ZERO    (1u << 3)
#define FCLASS_POS_ZERO    (1u << 4)
#define FCLASS_POS_SUBNORM (1u << 5)
#define FCLASS_POS_NORMAL  (1u << 6)
#define FCLASS_POS_INF     (1u << 7)
#define FCLASS_SNAN        (1u << 8)
#define FCLASS_QNAN        (1u << 9)

#if __riscv_flen >= 64
#define SPILL_BINOP(op, x, y, lo, hi)                                          \
    do {                                                                       \
        volatile uint32_t _t[2];                                               \
        __asm__ volatile (op " ft0, %1, %2 \n\t"                               \
                          "fsd ft0, 0(%0)"                                     \
                          :: "r"(_t), "f"(x), "f"(y) : "ft0", "memory");       \
        (lo) = _t[0]; (hi) = _t[1];                                            \
    } while (0)

#define SPILL_UNOP(op, x, lo, hi)                                              \
    do {                                                                       \
        volatile uint32_t _t[2];                                               \
        __asm__ volatile (op " ft0, %1 \n\t"                                   \
                          "fsd ft0, 0(%0)"                                     \
                          :: "r"(_t), "f"(x) : "ft0", "memory");               \
        (lo) = _t[0]; (hi) = _t[1];                                            \
    } while (0)
#endif

static inline float div_rtz(float a, float b){
    float r;
    __asm__ volatile ("fdiv.s %0, %1, %2, rtz" : "=f"(r) : "f"(a), "f"(b));
    return r;
}
static inline float div_rdn(float a, float b){
    float r;
    __asm__ volatile ("fdiv.s %0, %1, %2, rdn" : "=f"(r) : "f"(a), "f"(b));
    return r;
}
static inline float div_rup(float a, float b){
    float r;
    __asm__ volatile ("fdiv.s %0, %1, %2, rup" : "=f"(r) : "f"(a), "f"(b));
    return r;
}
static inline float div_rmm(float a, float b){
    float r;
    __asm__ volatile ("fdiv.s %0, %1, %2, rmm" : "=f"(r) : "f"(a), "f"(b));
    return r;
}
static inline float div_dyn(float a, float b){
    float r;
    __asm__ volatile ("fdiv.s %0, %1, %2" : "=f"(r) : "f"(a), "f"(b));
    return r;
}

static volatile float fa = 3.14159265f;
static volatile float fb = 2.71828182f;
static volatile float fc = 1.41421356f;
static volatile float f1 = 1.0f;
static volatile float f3 = 3.0f;
static volatile float fz = 0.0f;
static volatile float fm1 = -1.0f;
static volatile float fbig = 3.0e38f;
static volatile float ftiny = 1.0e-40f;

static void section(const char *s){
    bkf_printf("\n%s  --- %s ---%s\n", C_YELLOW, s, C_RESET);
}

int main(void){
    bkf_stamp_t t;
    uint32_t     i;

    bkf_banner("float_math");
    bkf_printf("  FLEN as the compiler sees it : %d bits\n", (int)__riscv_flen);

    {
        uint32_t fs = (CSR_READ(mstatus) >> 13) & 3u;
        bkf_printf("  mstatus.FS                   : %u (0 = Off, 1 = Initial, "
                    "2 = Clean, 3 = Dirty)\n", fs);
        bkf_check_u32("mstatus.FS is not Off   ", (uint32_t)(fs != 0u), 1u);
    }

    section("the five operations, bit exact");
    bkf_printf("  a = %.9g   b = %.9g   c = %.9g\n", (double)fa, (double)fb, (double)fc);

    clr_fflags();
    wr_frm(FRM_RNE);

    bkf_check_f32_bits("a         (0x40490fdb)  ", fa,       0x40490FDBu);
    bkf_check_f32_bits("b         (0x402df854)  ", fb,       0x402DF854u);
    bkf_check_f32_bits("a + b                   ", fa + fb,  0x40BB8418u);
    bkf_check_f32_bits("a - b                   ", fa - fb,  0x3ED8BC38u);
    bkf_check_f32_bits("a * b                   ", fa * fb,  0x4108A2C0u);
    bkf_check_f32_bits("a / b                   ", fa / fb,  0x3F93EEE0u);
    bkf_check_f32_bits("sqrt(a)                 ", __builtin_sqrtf(fa), 0x3FE2DFC5u);
    bkf_check_f32_bits("1.0f / 3.0f             ", f1 / f3,  0x3EAAAAABu);

    section("fused multiply add");

    {
        volatile float prod = fa * fb;
        bkf_check_f32_bits("fmaf(a, b, c)  fused    ",
                            __builtin_fmaf(fa, fb, fc), 0x411F435Fu);
        bkf_check_f32_bits("(a*b) + c      unfused  ", prod + fc, 0x411F435Eu);
    }

    {
        float r;
        __asm__ volatile ("fmsub.s  %0, %1, %2, %3" : "=f"(r)
                          : "f"(fa), "f"(fb), "f"(fc));
        bkf_check_f32_bits("fmsub.s  a*b - c        ", r, 0x40E40444u);
        __asm__ volatile ("fnmadd.s %0, %1, %2, %3" : "=f"(r)
                          : "f"(fa), "f"(fb), "f"(fc));
        bkf_check_f32_bits("fnmadd.s -(a*b + c)     ", r, 0xC11F435Fu);
        __asm__ volatile ("fnmsub.s %0, %1, %2, %3" : "=f"(r)
                          : "f"(fa), "f"(fb), "f"(fc));
        bkf_check_f32_bits("fnmsub.s -(a*b - c)     ", r, 0xC0E40444u);
    }

    section("all five rounding modes, on 1.0 / 3.0");

    bkf_check_f32_bits("static rm : rtz         ", div_rtz(f1, f3), 0x3EAAAAAAu);
    bkf_check_f32_bits("static rm : rdn         ", div_rdn(f1, f3), 0x3EAAAAAAu);
    bkf_check_f32_bits("static rm : rup         ", div_rup(f1, f3), 0x3EAAAAABu);
    bkf_check_f32_bits("static rm : rmm         ", div_rmm(f1, f3), 0x3EAAAAABu);

    bkf_check_f32_bits("static rm : rtz, -1/3   ", div_rtz(fm1, f3), 0xBEAAAAAAu);
    bkf_check_f32_bits("static rm : rdn, -1/3   ", div_rdn(fm1, f3), 0xBEAAAAABu);
    bkf_check_f32_bits("static rm : rup, -1/3   ", div_rup(fm1, f3), 0xBEAAAAAAu);
    bkf_check_f32_bits("static rm : rmm, -1/3   ", div_rmm(fm1, f3), 0xBEAAAAABu);

    {
        static const uint32_t want[5] = { 0x3EAAAAABu, 0x3EAAAAAAu, 0x3EAAAAAAu,
                                          0x3EAAAAABu, 0x3EAAAAABu };
        static const char    *name[5] = { "rne", "rtz", "rdn", "rup", "rmm" };
        uint32_t bad = 0u;

        for (i = 0u; i < 5u; i++) {
            wr_frm(i);
            if (rd_frm() != i) {
                bkf_printf("    %sfrm wrote %u, reads %u%s\n", C_RED, i, rd_frm(), C_RESET);
                bad++;
            }
            if (bkf_f32_bits(div_dyn(f1, f3)) != want[i]) {
                bkf_printf("    %sdynamic %s : 0x%08x, expected 0x%08x%s\n",
                            C_RED, name[i], bkf_f32_bits(div_dyn(f1, f3)), want[i], C_RESET);
                bad++;
            }
        }
        wr_frm(FRM_RNE);
        bkf_check_u32("dynamic frm, five modes ", bad, 0u);
    }

    section("the accrued exception flags");
    {
        volatile float r;

        clr_fflags();
        r = f1 / fz;
        bkf_check_f32_bits("1.0 / 0.0 == +inf       ", r, 0x7F800000u);
        bkf_check_u32("...raises DZ            ", rd_fflags() & FFLAG_DZ, FFLAG_DZ);

        clr_fflags();
        r = fz / fz;

        bkf_check_f32_bits("0.0 / 0.0 == canonical  ", r, 0x7FC00000u);
        bkf_check_u32("...raises NV            ", rd_fflags() & FFLAG_NV, FFLAG_NV);

        clr_fflags();
        r = __builtin_sqrtf(fm1);
        bkf_check_f32_bits("sqrt(-1.0) == canonical ", r, 0x7FC00000u);
        bkf_check_u32("...raises NV            ", rd_fflags() & FFLAG_NV, FFLAG_NV);

        clr_fflags();
        r = fbig * fbig;
        bkf_check_f32_bits("3e38 * 3e38 == +inf     ", r, 0x7F800000u);
        bkf_check_u32("...raises OF            ", rd_fflags() & FFLAG_OF, FFLAG_OF);
        bkf_check_u32("...and NX with it       ", rd_fflags() & FFLAG_NX, FFLAG_NX);

        clr_fflags();
        r = fa + fb;
        bkf_check_u32("a + b raises NX only    ", rd_fflags(), FFLAG_NX);

        clr_fflags();
        r = f1 + f1;
        bkf_check_u32("1.0 + 1.0 raises nothing", rd_fflags(), 0u);

        clr_fflags();
        r = f1 * fz;
        bkf_check_u32("1.0 * 0.0 raises nothing", rd_fflags(), 0u);
    }

    section("zeros, infinities, NaNs, subnormals");
    {
        float pz  = bkf_bits_f32(0x00000000u);
        float nz  = bkf_bits_f32(0x80000000u);
        float pi_ = bkf_bits_f32(0x7F800000u);
        float ni  = bkf_bits_f32(0xFF800000u);
        float qn  = bkf_bits_f32(0x7FC00000u);
        float sn  = bkf_bits_f32(0x7F800001u);
        float sub = bkf_bits_f32(0x00000001u);

        bkf_check_u32("fclass(+0)              ", fclass_s(pz),  FCLASS_POS_ZERO);
        bkf_check_u32("fclass(-0)              ", fclass_s(nz),  FCLASS_NEG_ZERO);
        bkf_check_u32("fclass(+inf)            ", fclass_s(pi_), FCLASS_POS_INF);
        bkf_check_u32("fclass(-inf)            ", fclass_s(ni),  FCLASS_NEG_INF);
        bkf_check_u32("fclass(qNaN)            ", fclass_s(qn),  FCLASS_QNAN);
        bkf_check_u32("fclass(sNaN)            ", fclass_s(sn),  FCLASS_SNAN);
        bkf_check_u32("fclass(subnormal)       ", fclass_s(sub), FCLASS_POS_SUBNORM);
        bkf_check_u32("fclass(a)               ", fclass_s(fa),  FCLASS_POS_NORMAL);
        bkf_check_u32("fclass(-1.0)            ", fclass_s(fm1), FCLASS_NEG_NORMAL);

        clr_fflags();
        wr_frm(FRM_RNE);
        bkf_check_f32_bits("-0.0 + +0.0 (rne) = +0.0", nz + pz, 0x00000000u);
        wr_frm(FRM_RDN);
        {
            float r;
            __asm__ volatile ("fadd.s %0, %1, %2" : "=f"(r) : "f"(nz), "f"(pz));
            bkf_check_f32_bits("-0.0 + +0.0 (rdn) = -0.0", r, 0x80000000u);
        }
        wr_frm(FRM_RNE);

        bkf_check_f32_bits("+0.0 * -1.0 = -0.0      ", pz * fm1, 0x80000000u);
        bkf_check_f32_bits("inf - inf = canonical   ", pi_ + ni, 0x7FC00000u);
        bkf_check_f32_bits("1.0 / inf = +0.0        ", f1 / pi_, 0x00000000u);
        bkf_check_f32_bits("1.0 / -inf = -0.0       ", f1 / ni,  0x80000000u);

        clr_fflags();
        bkf_check_f32_bits("2 * smallest subnormal  ", sub + sub, 0x00000002u);
        clr_fflags();
        {
            volatile float half = 0.5f;
            float          r    = sub * half;
            bkf_check_f32_bits("smallest subnorm / 2 = 0", r, 0x00000000u);
            bkf_check_u32("...raises UF and NX     ",
                           rd_fflags() & (FFLAG_UF | FFLAG_NX), FFLAG_UF | FFLAG_NX);
        }
        bkf_check_f32_bits("1e-40f is subnormal     ", ftiny, 0x000116C2u);
    }

    section("fmin, fmax, fsgnj");
    {
        float qn = bkf_bits_f32(0x7FC00000u);
        float r;

        __asm__ volatile ("fmin.s %0, %1, %2" : "=f"(r) : "f"(qn), "f"(f1));
        bkf_check_f32_bits("fmin(NaN, 1.0) = 1.0    ", r, 0x3F800000u);
        __asm__ volatile ("fmax.s %0, %1, %2" : "=f"(r) : "f"(f1), "f"(qn));
        bkf_check_f32_bits("fmax(1.0, NaN) = 1.0    ", r, 0x3F800000u);
        __asm__ volatile ("fmin.s %0, %1, %2" : "=f"(r) : "f"(qn), "f"(qn));
        bkf_check_f32_bits("fmin(NaN, NaN) = canon  ", r, 0x7FC00000u);

        {
            float pz = bkf_bits_f32(0x00000000u);
            float nz = bkf_bits_f32(0x80000000u);
            __asm__ volatile ("fmin.s %0, %1, %2" : "=f"(r) : "f"(pz), "f"(nz));
            bkf_check_f32_bits("fmin(+0, -0) = -0.0     ", r, 0x80000000u);
            __asm__ volatile ("fmax.s %0, %1, %2" : "=f"(r) : "f"(nz), "f"(pz));
            bkf_check_f32_bits("fmax(-0, +0) = +0.0     ", r, 0x00000000u);
        }

        __asm__ volatile ("fsgnj.s  %0, %1, %2" : "=f"(r) : "f"(fa), "f"(fm1));
        bkf_check_f32_bits("fsgnj (a, -1)  = -a     ", r, 0xC0490FDBu);
        __asm__ volatile ("fsgnjn.s %0, %1, %2" : "=f"(r) : "f"(fa), "f"(fm1));
        bkf_check_f32_bits("fsgnjn(a, -1)  = +a     ", r, 0x40490FDBu);
        __asm__ volatile ("fsgnjx.s %0, %1, %2" : "=f"(r) : "f"(fa), "f"(fm1));
        bkf_check_f32_bits("fsgnjx(a, -1)  = -a     ", r, 0xC0490FDBu);
        __asm__ volatile ("fsgnjx.s %0, %1, %2" : "=f"(r) : "f"(fa), "f"(fa));
        bkf_check_f32_bits("fsgnjx(a,  a)  = |a|    ", r, 0x40490FDBu);
    }

    section("comparisons, and what a NaN does to them");
    {
        float qn = bkf_bits_f32(0x7FC00000u);
        float pz = bkf_bits_f32(0x00000000u);
        float nz = bkf_bits_f32(0x80000000u);

        bkf_check_u32("a > b                   ", (uint32_t)(fa >  fb), 1u);
        bkf_check_u32("b < a                   ", (uint32_t)(fb <  fa), 1u);
        bkf_check_u32("a == a                  ", (uint32_t)(fa == fa), 1u);
        bkf_check_u32("a <= a                  ", (uint32_t)(fa <= fa), 1u);

        bkf_check_u32("+0.0 == -0.0            ", (uint32_t)(pz == nz), 1u);

        bkf_check_u32("NaN == NaN is false     ", (uint32_t)(qn == qn), 0u);
        bkf_check_u32("NaN != NaN is true      ", (uint32_t)(qn != qn), 1u);
        bkf_check_u32("NaN <  1.0 is false     ", (uint32_t)(qn <  f1), 0u);
        bkf_check_u32("NaN >  1.0 is false     ", (uint32_t)(qn >  f1), 0u);
        bkf_check_u32("NaN <= 1.0 is false     ", (uint32_t)(qn <= f1), 0u);

        uint32_t cmp_sink;

        clr_fflags();
        __asm__ volatile ("feq.s %0, %1, %2" : "=r"(cmp_sink) : "f"(qn), "f"(f1));
        bkf_check_u32("feq(qNaN,x) is quiet    ", rd_fflags() & FFLAG_NV, 0u);
        clr_fflags();
        __asm__ volatile ("flt.s %0, %1, %2" : "=r"(cmp_sink) : "f"(qn), "f"(f1));
        bkf_check_u32("flt(qNaN,x) raises NV   ", rd_fflags() & FFLAG_NV, FFLAG_NV);
    }

    section("conversions to and from the integer registers");
    {
        volatile float  v;
        volatile int32_t  si;
        volatile uint32_t ui;

        v = 2.5f;   bkf_check_i32("(int)  2.5f  ==  2      ", (int32_t)v,  2);
        v = -2.5f;  bkf_check_i32("(int) -2.5f  == -2      ", (int32_t)v, -2);
        v = 2.999f; bkf_check_i32("(int)  2.999f ==  2     ", (int32_t)v,  2);
        v = -0.5f;  bkf_check_i32("(int) -0.5f  ==  0      ", (int32_t)v,  0);

        clr_fflags();
        v  = 1.0e30f;
        si = (int32_t)v;
        bkf_check_i32("(int) 1e30 saturates    ", si, 2147483647);
        bkf_check_u32("...raises NV            ", rd_fflags() & FFLAG_NV, FFLAG_NV);

        clr_fflags();
        v  = -1.0e30f;
        si = (int32_t)v;
        bkf_check_i32("(int) -1e30 saturates   ", si, (int32_t)0x80000000);

        clr_fflags();
        v  = bkf_bits_f32(0x7FC00000u);
        si = (int32_t)v;

        bkf_check_i32("(int) NaN -> INT_MAX    ", si, 2147483647);
        bkf_check_u32("...raises NV            ", rd_fflags() & FFLAG_NV, FFLAG_NV);

        clr_fflags();
        v  = -1.0f;
        ui = (uint32_t)v;

        {
            uint32_t r;
            __asm__ volatile ("fcvt.wu.s %0, %1, rtz" : "=r"(r) : "f"(v));
            bkf_check_u32("(unsigned) -1.0f -> 0   ", r, 0u);
        }
        v = 1.0e30f;
        {
            uint32_t r;
            __asm__ volatile ("fcvt.wu.s %0, %1, rtz" : "=r"(r) : "f"(v));
            bkf_check_u32("(unsigned) 1e30 -> UMAX ", r, 0xFFFFFFFFu);
        }

        wr_frm(FRM_RNE);
        clr_fflags();
        {
            volatile int32_t big = 16777217;
            bkf_check_f32_bits("(float) 2**24+1 rounds  ", (float)big, 0x4B800000u);
            bkf_check_u32("...raises NX            ", rd_fflags() & FFLAG_NX, FFLAG_NX);
        }
        clr_fflags();
        {
            volatile int32_t exact = 16777216;
            bkf_check_f32_bits("(float) 2**24 is exact  ", (float)exact, 0x4B800000u);
            bkf_check_u32("...raises nothing       ", rd_fflags(), 0u);
        }
        {
            volatile int32_t  neg = -1;
            volatile uint32_t umx = 0xFFFFFFFFu;
            bkf_check_f32_bits("(float) -1              ", (float)neg, 0xBF800000u);
            bkf_check_f32_bits("(float) 0xffffffffu     ", (float)umx, 0x4F800000u);
        }
    }

#if __riscv_flen >= 64

    section("NaN boxing in a 64 bit float register file");

    {
        uint32_t lo = 0u, hi = 0u, bad = 0u;
        float    va = fa, vb = fb, vc = fc;

        SPILL_BINOP("fadd.s", va, vb, lo, hi);
        if (lo != 0x40BB8418u || hi != 0xFFFFFFFFu) {
            bkf_printf("    %sfadd.s spills 0x%08x_%08x, want 0xffffffff_40bb8418%s\n",
                        C_RED, hi, lo, C_RESET);
            bad++;
        }
        SPILL_BINOP("fmul.s", va, vb, lo, hi);
        if (hi != 0xFFFFFFFFu) { bkf_printf("    %sfmul.s upper half 0x%08x%s\n",
                                             C_RED, hi, C_RESET); bad++; }
        SPILL_BINOP("fdiv.s", va, vb, lo, hi);
        if (hi != 0xFFFFFFFFu) { bkf_printf("    %sfdiv.s upper half 0x%08x%s\n",
                                             C_RED, hi, C_RESET); bad++; }
        SPILL_UNOP ("fsqrt.s", va, lo, hi);
        if (hi != 0xFFFFFFFFu) { bkf_printf("    %sfsqrt.s upper half 0x%08x%s\n",
                                             C_RED, hi, C_RESET); bad++; }
        SPILL_BINOP("fmin.s", va, vb, lo, hi);
        if (hi != 0xFFFFFFFFu) { bkf_printf("    %sfmin.s upper half 0x%08x%s\n",
                                             C_RED, hi, C_RESET); bad++; }
        SPILL_BINOP("fsgnj.s", va, vc, lo, hi);
        if (hi != 0xFFFFFFFFu) { bkf_printf("    %sfsgnj.s upper half 0x%08x%s\n",
                                             C_RED, hi, C_RESET); bad++; }

        {
            volatile uint32_t _t[2];
            __asm__ volatile ("flw ft0, 0(%1)  \n\t"
                              "fsd ft0, 0(%0)"
                              :: "r"(_t), "r"(&fc) : "ft0", "memory");
            if (_t[1] != 0xFFFFFFFFu) {
                bkf_printf("    %sflw upper half 0x%08x%s\n", C_RED, _t[1], C_RESET);
                bad++;
            }
        }

        bkf_check_u32("single results NaN boxed", bad, 0u);
    }
#endif

    section("a computation, not a corner case");

    bkf_tic(&t);
    {
        uint32_t bad = 0u;
        for (i = 1u; i <= 400u; i++) {
            float x    = (float)i;
            float want = __builtin_sqrtf(x);
            float g    = x * 0.5f + 0.5f;
            uint32_t k;

            for (k = 0u; k < 12u; k++) g = 0.5f * (g + x / g);

            if (bkf_f32_bits(g) != bkf_f32_bits(want)) {
                uint32_t d = (bkf_f32_bits(g) > bkf_f32_bits(want))
                           ? bkf_f32_bits(g) - bkf_f32_bits(want)
                           : bkf_f32_bits(want) - bkf_f32_bits(g);
                if (d > 1u) {
                    if (bad < 4u) {
                        bkf_printf("    %ssqrt(%u): Newton 0x%08x, fsqrt 0x%08x%s\n",
                                    C_RED, i, bkf_f32_bits(g), bkf_f32_bits(want), C_RESET);
                    }
                    bad++;
                }
            }
        }
        bkf_check_u32("Newton sqrt, n = 1..400 ", bad, 0u);
    }
    bkf_toc(&t);
    bkf_report_time("Newton sqrt x400", &t);

    bkf_tic(&t);
    {
        static float v[400];
        float    dot = 0.0f;
        uint64_t want;

        for (i = 0u; i < 300u; i++) v[i] = (float)(i + 1u);
        for (i = 0u; i < 300u; i++) dot += v[i] * v[i];

        want = (300ull * 301ull * 601ull) / 6ull;
        bkf_check_u32("dot(v,v) == 9045050     ", (uint32_t)dot, (uint32_t)want);
        bkf_check_f32_bits("...and bit exact        ", dot, bkf_f32_bits((float)want));
    }
    bkf_toc(&t);
    bkf_report_time("300 element dot", &t);

    return bkf_summary("float_math");
}
