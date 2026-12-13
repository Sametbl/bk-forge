/* irq_pairs.c : BK-Forge SoC test program */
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

#define WORDS               16u
#define SWEEP               400u

#define DCACHE_WAY_BYTES    4096u
#define DCACHE_LINE_BYTES   16u
#define EVICT_COPIES        3u

static uint32_t g_table[WORDS];
static uint32_t g_out[WORDS];
static uint32_t g_ref_out[WORDS];
static volatile uint32_t g_evict[EVICT_COPIES][DCACHE_WAY_BYTES / 4u] __attribute__((aligned(4096)));

volatile uint32_t g_irq_count;
volatile uint32_t g_irq_inside;
volatile uint32_t g_bad_cause;
extern char irqp_begin[], irqp_end[];

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void)
{
    uint32_t cause = CSR_READ(mcause);
    uint32_t epc   = CSR_READ(mepc);

    if (cause == CAUSE_M_TIMER_IRQ) {
        P32(CLINT_MTIMECMP_HI) = 0xFFFFFFFFu;
        P32(CLINT_MTIMECMP_LO) = 0xFFFFFFFFu;
        g_irq_count++;
        if ((epc >= (uint32_t)(uintptr_t)irqp_begin) && (epc < (uint32_t)(uintptr_t)irqp_end))
            g_irq_inside++;
    }
    else {
        g_bad_cause++;
        CSR_WRITE(mepc, epc + 4u);
    }
}

static uint32_t __attribute__((noinline)) block(void)
{
    uint32_t acc = 0x12345678u;

    __asm__ volatile (
        "li    t2, 16\n\t"
        "mv    t3, %[tab]\n\t"
        "mv    t4, %[out]\n\t"
        ".globl irqp_begin\n"
        "irqp_begin:\n\t"
        "1:\n\t"
        "lw    t0, 0(t3)\n\t"
        "addi  t3, t3, 4\n\t"
        "slli  t1, %[acc], 5\n\t"
        "sub   t1, t1, %[acc]\n\t"
        "add   %[acc], t1, t0\n\t"
        "xori  t5, %[acc], 0x5a\n\t"
        "mul   t6, t5, t0\n\t"
        "sw    t6, 0(t4)\n\t"
        "addi  t4, t4, 4\n\t"
        "srli  t5, t6, 3\n\t"
        "xor   %[acc], %[acc], t5\n\t"
        "addi  t2, t2, -1\n\t"
        "bnez  t2, 1b\n\t"
        ".globl irqp_end\n"
        "irqp_end:\n\t"
        : [acc] "+r" (acc)
        : [tab] "r" (g_table), [out] "r" (g_out)
        : "t0", "t1", "t2", "t3", "t4", "t5", "t6", "memory");

    return acc;
}

static void evict(const uint32_t *p, uint32_t bytes)
{
    uint32_t a, c, word;

    for (a = 0u; a < bytes; a += DCACHE_LINE_BYTES) {
        word = (((uint32_t)(uintptr_t)p + a) & (DCACHE_WAY_BYTES - 1u)) / 4u;
        for (c = 0u; c < EVICT_COPIES; c++) (void)g_evict[c][word];
    }
}

static void make_cold(void)
{
    evict(g_table, sizeof(g_table));
    evict(g_out, sizeof(g_out));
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
    uint32_t ref, acc, i, w, cold, bad_sum = 0u, bad_mem = 0u, seed = 0x2468ACE1u;
    uint32_t t0, warm_cycles, cold_cycles, inside_before, inside_cold = 0u;

    bkf_printf("\n  irq_pairs : a timer interrupt at every position inside paired code\n");

    for (i = 0u; i < WORDS; i++) {
        seed = seed * 1103515245u + 12345u;
        g_table[i] = seed;
    }

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    P32(CLINT_MTIMECMP_HI) = 0xFFFFFFFFu;
    P32(CLINT_MTIMECMP_LO) = 0xFFFFFFFFu;
    CSR_SET(mie, MIE_MTIE);

    ref = block();
    for (w = 0u; w < WORDS; w++) g_ref_out[w] = g_out[w];

    t0 = CSR_READ(mcycle);  acc = block();  warm_cycles = CSR_READ(mcycle) - t0;
    if (acc != ref) bad_sum++;
    make_cold();
    t0 = CSR_READ(mcycle);  acc = block();  cold_cycles = CSR_READ(mcycle) - t0;
    if (acc != ref) bad_sum++;

    g_irq_count = 0u; g_irq_inside = 0u; g_bad_cause = 0u;
    for (i = 0u; i < 2u * SWEEP; i++) {
        cold = i & 1u;
        for (w = 0u; w < WORDS; w++) g_out[w] = 0u;
        if (cold) make_cold();
        inside_before = g_irq_inside;
        arm_timer(i >> 1);
        CSR_SET(mstatus, MSTATUS_MIE);
        acc = block();
        while (g_irq_count != i + 1u) { }
        CSR_CLEAR(mstatus, MSTATUS_MIE);
        if (cold) inside_cold += g_irq_inside - inside_before;
        if (acc != ref) bad_sum++;
        for (w = 0u; w < WORDS; w++) if (g_out[w] != g_ref_out[w]) { bad_mem++; break; }
    }

    bkf_printf("  block cycles: warm %u, cold %u\n", (unsigned)warm_cycles, (unsigned)cold_cycles);
    bkf_printf("  interrupts taken inside the block: warm %u, cold %u, of %u each\n",
                (unsigned)(g_irq_inside - inside_cold), (unsigned)inside_cold, (unsigned)SWEEP);
    bkf_check_u32("every armed interrupt was taken once", g_irq_count, 2u * SWEEP);
    bkf_check_u32("no unexpected trap", g_bad_cause, 0u);
    bkf_check_u32("checksum identical in every run", bad_sum, 0u);
    bkf_check_u32("stored words identical in every run", bad_mem, 0u);
    bkf_check_u32("the cold block waits on memory", cold_cycles > warm_cycles + 16u, 1u);
    bkf_check_u32("interrupts landed inside the warm block", (g_irq_inside - inside_cold) >= SWEEP / 8u, 1u);
    bkf_check_u32("interrupts landed inside the cold block", inside_cold >= SWEEP / 4u, 1u);
    return bkf_summary("irq_pairs");
}
