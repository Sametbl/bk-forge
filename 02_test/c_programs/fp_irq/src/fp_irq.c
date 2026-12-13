/* fp_irq.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CLINT_BASE          0x18400000u
#define CLINT_MTIMECMP_LO   (CLINT_BASE + 0x00004000u)
#define CLINT_MTIMECMP_HI   (CLINT_BASE + 0x00004004u)
#define CLINT_MTIME_LO      (CLINT_BASE + 0x0000BFF8u)
#define CLINT_MTIME_HI      (CLINT_BASE + 0x0000BFFCu)
#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#define MSTATUS_MIE         (1u << 3)
#define MIE_MTIE            (1u << 7)
#define CAUSE_M_TIMER_IRQ   0x80000007u

#define FF_NX               0x01u
#define FF_UF               0x02u
#define FF_OF               0x04u
#define FF_DZ               0x08u
#define FF_NV               0x10u
#define FF_ALL              0x1Fu

#define RESULTS             4u
#define SWEEP               200u

volatile uint32_t g_irq_count;
volatile uint32_t g_irq_inside;
volatile uint32_t g_bad_cause;
volatile uint32_t g_bad_flags;
volatile uint32_t g_windows;
extern char fpi_begin[], fpi_op1[], fpi_op2[], fpi_op3[], fpi_op4[], fpi_end[];

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

static inline __attribute__((always_inline)) uint32_t expected_flags(uint32_t epc, uint32_t *window)
{
    uint32_t flags = 0u;

    *window = 0u;
    if (epc > (uint32_t)(uintptr_t)fpi_op1) { flags |= FF_DZ;          *window = 1u; }
    if (epc > (uint32_t)(uintptr_t)fpi_op2) { flags |= FF_NV;          *window = 2u; }
    if (epc > (uint32_t)(uintptr_t)fpi_op3) { flags |= FF_OF | FF_NX;  *window = 3u; }
    if (epc > (uint32_t)(uintptr_t)fpi_op4) { flags |= FF_UF | FF_NX;  *window = 4u; }
    return flags;
}

void trap_handler(void)
{
    uint32_t cause = CSR_READ(mcause);
    uint32_t epc   = CSR_READ(mepc);
    uint32_t flags = CSR_READ(fflags);
    uint32_t window;

    if (cause == CAUSE_M_TIMER_IRQ) {
        P32(CLINT_MTIMECMP_HI) = 0xFFFFFFFFu;
        P32(CLINT_MTIMECMP_LO) = 0xFFFFFFFFu;
        g_irq_count++;
        if ((epc >= (uint32_t)(uintptr_t)fpi_begin) && (epc < (uint32_t)(uintptr_t)fpi_end)) {
            g_irq_inside++;
            if (flags != expected_flags(epc, &window)) g_bad_flags++;
            g_windows |= (1u << window);
        }
    }
    else {
        g_bad_cause++;
        CSR_WRITE(mepc, epc + 4u);
    }
}

#define INT_WORK                    \
    "slli  t0, %[acc], 5\n\t"       \
    "sub   t0, t0, %[acc]\n\t"      \
    "addi  t1, t0, 17\n\t"          \
    "xor   %[acc], t1, t0\n\t"      \
    "srli  t1, %[acc], 7\n\t"       \
    "add   %[acc], %[acc], t1\n\t"

static uint32_t __attribute__((noinline)) block(uint32_t *res)
{
    uint32_t acc = 0x9E3779B9u;

    __asm__ volatile (
        "fmv.w.x  ft0, %[one]\n\t"
        "fmv.w.x  ft1, x0\n\t"
        "fmv.w.x  ft2, %[neg]\n\t"
        "fmv.w.x  ft3, %[big]\n\t"
        "fmv.w.x  ft4, %[tiny]\n\t"
        "csrw     fflags, x0\n\t"
        ".globl fpi_begin\n"
        "fpi_begin:\n\t"
        INT_WORK
        ".globl fpi_op1\n"
        "fpi_op1:\n\t"
        "fdiv.s   ft5, ft0, ft1\n\t"
        INT_WORK
        ".globl fpi_op2\n"
        "fpi_op2:\n\t"
        "fsqrt.s  ft6, ft2\n\t"
        INT_WORK
        ".globl fpi_op3\n"
        "fpi_op3:\n\t"
        "fmul.s   ft7, ft3, ft3\n\t"
        INT_WORK
        ".globl fpi_op4\n"
        "fpi_op4:\n\t"
        "fmul.s   ft8, ft4, ft4\n\t"
        INT_WORK
        ".globl fpi_end\n"
        "fpi_end:\n\t"
        "fsw      ft5, 0(%[res])\n\t"
        "fsw      ft6, 4(%[res])\n\t"
        "fsw      ft7, 8(%[res])\n\t"
        "fsw      ft8, 12(%[res])\n\t"
        : [acc] "+r" (acc)
        : [one] "r" (0x3F800000u), [neg] "r" (0xBF800000u),
          [big] "r" (0x7F000000u), [tiny] "r" (0x0D800000u), [res] "r" (res)
        : "t0", "t1", "ft0", "ft1", "ft2", "ft3", "ft4", "ft5", "ft6", "ft7", "ft8", "memory");

    return acc;
}

static void arm_timer(uint32_t delay)
{
    uint32_t lo = P32(CLINT_MTIME_LO);
    uint32_t hi = P32(CLINT_MTIME_HI);
    uint32_t at = lo + delay;

    P32(CLINT_MTIMECMP_HI) = 0xFFFFFFFFu;
    P32(CLINT_MTIMECMP_LO) = at;
    P32(CLINT_MTIMECMP_HI) = hi + ((at < lo) ? 1u : 0u);
}

int main(void)
{
    uint32_t ref, acc, ref_flags, i, k, bad_sum = 0u, bad_res = 0u, bad_end = 0u;
    uint32_t ref_res[RESULTS], res[RESULTS];

    bkf_printf("\n  fp_irq : interrupts while an older FP instruction is still in the FPU\n");

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    P32(CLINT_MTIMECMP_HI) = 0xFFFFFFFFu;
    P32(CLINT_MTIMECMP_LO) = 0xFFFFFFFFu;
    CSR_SET(mie, MIE_MTIE);

    ref = block(ref_res);
    ref_flags = CSR_READ(fflags);

    g_irq_count = 0u; g_irq_inside = 0u; g_bad_cause = 0u; g_bad_flags = 0u; g_windows = 0u;
    for (i = 0u; i < SWEEP; i++) {
        for (k = 0u; k < RESULTS; k++) res[k] = 0u;
        arm_timer(i);
        CSR_SET(mstatus, MSTATUS_MIE);
        acc = block(res);
        while (g_irq_count != i + 1u) { }
        CSR_CLEAR(mstatus, MSTATUS_MIE);
        if (acc != ref) bad_sum++;
        for (k = 0u; k < RESULTS; k++) if (res[k] != ref_res[k]) { bad_res++; break; }
        if (CSR_READ(fflags) != FF_ALL) bad_end++;
    }

    bkf_printf("  interrupts taken inside the block: %u of %u, windows hit 0x%x\n",
                (unsigned)g_irq_inside, (unsigned)SWEEP, (unsigned)g_windows);
    bkf_check_u32("reference run raised all five flags", ref_flags, FF_ALL);
    bkf_check_u32("every armed interrupt was taken once", g_irq_count, SWEEP);
    bkf_check_u32("no unexpected trap", g_bad_cause, 0u);
    bkf_check_u32("fflags in the handler matches the retired FP ops", g_bad_flags, 0u);
    bkf_check_u32("FP results identical in every run", bad_res, 0u);
    bkf_check_u32("checksum identical in every run", bad_sum, 0u);
    bkf_check_u32("all five flags at the end of every run", bad_end, 0u);
    bkf_check_u32("interrupts landed in all five windows", g_windows, 0x1Fu);
    return bkf_summary("fp_irq");
}
