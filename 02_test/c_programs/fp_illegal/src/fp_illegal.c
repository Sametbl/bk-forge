/* fp_illegal.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define LOG_MAX 8u
volatile uint32_t g_n;
volatile uint32_t g_cause[LOG_MAX];
volatile uint32_t g_mtval[LOG_MAX];
volatile uint32_t g_mem = 0x13572468u;

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));
void trap_handler(void)
{
    uint32_t i = g_n;
    if (i < LOG_MAX) { g_cause[i] = CSR_READ(mcause); g_mtval[i] = CSR_READ(mtval); }
    g_n = i + 1u;
    CSR_WRITE(mepc, CSR_READ(mepc) + 4u);
}

#define ENC(f7, rs2, rs1, rm, rd, op)  ((uint32_t)(((f7) << 25) | ((rs2) << 20) | ((rs1) << 15) | ((rm) << 12) | ((rd) << 7) | (op)))
#define OPFP 0x53u

#define FADD_S(rm)    ENC(0x00u, 2u, 1u, rm, 3u, OPFP)
#define FMUL_S(rm)    ENC(0x08u, 2u, 1u, rm, 3u, OPFP)
#define FDIV_S(rm)    ENC(0x0Cu, 2u, 1u, rm, 3u, OPFP)
#define FSQRT_S(rm)   ENC(0x2Cu, 0u, 1u, rm, 3u, OPFP)
#define FMADD_S(rm)   ((uint32_t)((4u << 27) | (0u << 25) | (2u << 20) | (1u << 15) | ((rm) << 12) | (3u << 7) | 0x43u))
#define FCVT_W_S(rm)  ENC(0x60u, 0u, 1u, rm, 28u, OPFP)
#define FCVT_S_W(rm)  ENC(0x68u, 0u, 28u, rm, 3u, OPFP)

#define FADD_D        ENC(0x01u, 2u, 1u, 0u, 3u, OPFP)
#define FMUL_D        ENC(0x09u, 2u, 1u, 0u, 3u, OPFP)
#define FDIV_D        ENC(0x0Du, 2u, 1u, 0u, 3u, OPFP)
#define FSQRT_D       ENC(0x2Du, 0u, 1u, 0u, 3u, OPFP)
#define FMADD_D       ((uint32_t)((4u << 27) | (1u << 25) | (2u << 20) | (1u << 15) | (0u << 12) | (3u << 7) | 0x43u))
#define FCVT_S_D      ENC(0x20u, 1u, 1u, 0u, 3u, OPFP)
#define FCVT_D_S      ENC(0x21u, 0u, 1u, 0u, 3u, OPFP)
#define FCVT_W_D      ENC(0x61u, 0u, 1u, 0u, 28u, OPFP)
#define FCVT_D_W      ENC(0x69u, 0u, 28u, 0u, 3u, OPFP)
#define FEQ_D         ENC(0x51u, 2u, 1u, 2u, 28u, OPFP)
#define FCLASS_D      ENC(0x71u, 0u, 1u, 1u, 28u, OPFP)
#define FMIN_D        ENC(0x15u, 2u, 1u, 0u, 3u, OPFP)
#define FSGNJ_D       ENC(0x11u, 2u, 1u, 0u, 3u, OPFP)
#define FLD           ((uint32_t)((0u << 20) | (10u << 15) | (3u << 12) | (3u << 7) | 0x07u))
#define FSD           ((uint32_t)((0u << 25) | (3u << 20) | (10u << 15) | (3u << 12) | (0u << 7) | 0x27u))

#define SENT_F3  0x11111111u
#define SENT_X28 0x22222222u

#define RUN_WORD(W, a, b, c, xin, f3p, x28p)                                   \
    do {                                                                         \
        uint32_t r3_, r28_;                                                      \
        __asm__ volatile (                                                       \
            ".option push\n.option norvc\n"                                     \
            "fmv.w.x f1, %[fa]\n fmv.w.x f2, %[fb]\n fmv.w.x f4, %[fc]\n"       \
            "fmv.w.x f3, %[s3]\n mv t3, %[x]\n mv a0, %[addr]\n"                \
            ".word %[w]\n"                                                       \
            "fmv.x.w %[r3], f3\n mv %[r28], t3\n"                                \
            ".option pop\n"                                                      \
            : [r3] "=&r"(r3_), [r28] "=&r"(r28_)                                 \
            : [fa] "r"(a), [fb] "r"(b), [fc] "r"(c), [s3] "r"(SENT_F3), [x] "r"(xin), [addr] "r"(&g_mem), [w] "i"(W) \
            : "t3", "a0", "memory");                                             \
        *(f3p) = r3_; *(x28p) = r28_;                                            \
    } while (0)

static uint32_t fflags_now(void) { return CSR_READ(fflags); }

#define ONE   0x3F800000u
#define THREE 0x40400000u
#define OnePointFive 0x3FC00000u
#define TwoPointFive 0x40200000u

#define ILLEGAL(what, W, a, b, xin)                                                                         \
    do {                                                                                                     \
        uint32_t f3_, x28_, ok_;                                                                             \
        g_n = 0u; g_cause[0] = 0xFFFFu; g_mtval[0] = 0xFFFFFFFFu;                                            \
        CSR_WRITE(fflags, 0u);                                                                               \
        RUN_WORD(W, a, b, a, xin, &f3_, &x28_);                                                              \
        ok_ = (g_n == 1u) && (g_cause[0] == 2u) && (f3_ == SENT_F3) && (x28_ == (xin)) && (fflags_now() == 0u); \
        bkf_check_u32(what, ok_, 1u);                                                                       \
        if (!ok_) bkf_printf("    traps %u cause %x f3 %x x28 %x fflags %x\n", g_n, g_cause[0], f3_, x28_, fflags_now()); \
        if (g_n == 1u && g_mtval[0] != (W) && g_mtval[0] != 0u) bkf_printf("    note: mtval %x is neither the instruction %x nor 0\n", g_mtval[0], (uint32_t)(W)); \
    } while (0)

#define LEGAL(what, W, a, b, xin, ef3, ex28)                                                                 \
    do {                                                                                                     \
        uint32_t f3_, x28_, ok_;                                                                             \
        g_n = 0u;                                                                                            \
        RUN_WORD(W, a, b, a, xin, &f3_, &x28_);                                                              \
        ok_ = (g_n == 0u) && (f3_ == (ef3)) && (x28_ == (ex28));                                             \
        bkf_check_u32(what, ok_, 1u);                                                                       \
        if (!ok_) bkf_printf("    traps %u cause %x f3 %x (want %x) x28 %x (want %x)\n", g_n, g_cause[0], f3_, (uint32_t)(ef3), x28_, (uint32_t)(ex28)); \
    } while (0)

#define RM_CASES(m) m(5u) m(6u)
#define RESERVED_RM(R)                                                                                      \
    ILLEGAL("fadd.s reserved rm is illegal", FADD_S(R), OnePointFive, TwoPointFive, SENT_X28);              \
    ILLEGAL("fmul.s reserved rm is illegal", FMUL_S(R), OnePointFive, TwoPointFive, SENT_X28);              \
    ILLEGAL("fdiv.s reserved rm is illegal and raises no flag", FDIV_S(R), ONE, THREE, SENT_X28);           \
    ILLEGAL("fsqrt.s reserved rm is illegal", FSQRT_S(R), TwoPointFive, 0u, SENT_X28);                      \
    ILLEGAL("fmadd.s reserved rm is illegal", FMADD_S(R), OnePointFive, TwoPointFive, SENT_X28);            \
    ILLEGAL("fcvt.w.s reserved rm is illegal, x28 untouched", FCVT_W_S(R), TwoPointFive, 0u, SENT_X28);     \
    ILLEGAL("fcvt.s.w reserved rm is illegal, f3 untouched", FCVT_S_W(R), 0u, 0u, 0x00000007u);

#define FADD_LEGAL(msg, R) LEGAL(msg, FADD_S(R), OnePointFive, TwoPointFive, SENT_X28, 0x40800000u, SENT_X28);

int main(void)
{
    uint32_t fm;

    bkf_printf("\n  fp_illegal : reserved rounding modes and absent D\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    CSR_WRITE(frm, 0u);

    bkf_check_u32("misa.F set", (CSR_READ(misa) >> 5) & 1u, 1u);
    bkf_check_u32("misa.D clear", (CSR_READ(misa) >> 3) & 1u, 0u);

    FADD_LEGAL("fadd.s rm=0 (RNE) runs: 1.5 + 2.5 = 4.0", 0u)
    FADD_LEGAL("fadd.s rm=1 runs", 1u)
    FADD_LEGAL("fadd.s rm=2 runs", 2u)
    FADD_LEGAL("fadd.s rm=3 runs", 3u)
    FADD_LEGAL("fadd.s rm=4 runs", 4u)
    for (fm = 0u; fm <= 4u; fm++) {
        CSR_WRITE(frm, fm);
        FADD_LEGAL("fadd.s rm=7 with frm 0..4 runs", 7u)
    }
    CSR_WRITE(frm, 0u);
#ifdef NEG_CONTROL
    ILLEGAL("negative control: a legal fadd.s expected to trap", FADD_S(0u), OnePointFive, TwoPointFive, SENT_X28);
#endif
    CSR_WRITE(fflags, 0u);
    { uint32_t f3, x28; RUN_WORD(FDIV_S(0u), ONE, THREE, ONE, SENT_X28, &f3, &x28); bkf_check_u32("control: legal 1/3 sets fflags.NX", fflags_now(), 1u); }

    RESERVED_RM(5u)
    RESERVED_RM(6u)

    for (fm = 5u; fm <= 7u; fm++) {
        CSR_WRITE(frm, fm);
        bkf_printf("  frm written %u, reads back %u\n", fm, CSR_READ(frm));
        ILLEGAL("fadd.s rm=7 with invalid frm is illegal", FADD_S(7u), OnePointFive, TwoPointFive, SENT_X28);
        ILLEGAL("fdiv.s rm=7 with invalid frm is illegal", FDIV_S(7u), ONE, THREE, SENT_X28);
        ILLEGAL("fcvt.w.s rm=7 with invalid frm is illegal", FCVT_W_S(7u), TwoPointFive, 0u, SENT_X28);
        ILLEGAL("fmadd.s rm=7 with invalid frm is illegal", FMADD_S(7u), OnePointFive, TwoPointFive, SENT_X28);
        FADD_LEGAL("a static rm=0 instruction still runs with frm invalid", 0u)
    }
    CSR_WRITE(frm, 0u);
    FADD_LEGAL("frm restored to 0: rm=7 runs again", 7u)

    ILLEGAL("fadd.d", FADD_D, ONE, ONE, SENT_X28);
    ILLEGAL("fmul.d", FMUL_D, ONE, ONE, SENT_X28);
    ILLEGAL("fdiv.d", FDIV_D, ONE, THREE, SENT_X28);
    ILLEGAL("fsqrt.d", FSQRT_D, TwoPointFive, 0u, SENT_X28);
    ILLEGAL("fmadd.d", FMADD_D, ONE, ONE, SENT_X28);
    ILLEGAL("fcvt.s.d", FCVT_S_D, ONE, ONE, SENT_X28);
    ILLEGAL("fcvt.d.s", FCVT_D_S, ONE, ONE, SENT_X28);
    ILLEGAL("fcvt.w.d (x28 untouched)", FCVT_W_D, ONE, ONE, SENT_X28);
    ILLEGAL("fcvt.d.w", FCVT_D_W, ONE, ONE, 5u);
    ILLEGAL("feq.d (x28 untouched)", FEQ_D, ONE, ONE, SENT_X28);
    ILLEGAL("fclass.d (x28 untouched)", FCLASS_D, ONE, ONE, SENT_X28);
    ILLEGAL("fmin.d", FMIN_D, ONE, THREE, SENT_X28);
    ILLEGAL("fsgnj.d", FSGNJ_D, ONE, THREE, SENT_X28);
    ILLEGAL("fld", FLD, ONE, ONE, SENT_X28);
    g_mem = 0x13572468u;
    ILLEGAL("fsd", FSD, ONE, ONE, SENT_X28);
    bkf_check_u32("fsd wrote nothing to memory", g_mem, 0x13572468u);

    return bkf_summary("fp_illegal");
}
