/* periph_deny.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define WIN_BASE                    0x10000000u
#ifdef CHIP_CONFIG
#define WIN_LAST                    0x1000FFFCu
#else
#define WIN_LAST                    0x1000FEFCu
#endif
#define STRIDE                      0x104u

#define CAUSE_FETCH_ACCESS_FAULT    1u
#define CAUSE_ILLEGAL_INSTRUCTION   2u
#define CAUSE_LOAD_ACCESS_FAULT     5u
#define CAUSE_STORE_ACCESS_FAULT    7u

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;
volatile uint32_t g_trap_epc;
volatile uint32_t g_trap_tval;

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void)
{
    uint32_t epc   = CSR_READ(mepc);
    uint32_t cause = CSR_READ(mcause);
    uint32_t ra_value;

    __asm__ volatile ("mv %0, ra" : "=r"(ra_value));
    g_trap_count++;
    g_trap_cause = cause;
    g_trap_epc   = epc;
    g_trap_tval  = CSR_READ(mtval);

    if ((cause == CAUSE_FETCH_ACCESS_FAULT) || (cause == CAUSE_ILLEGAL_INSTRUCTION)) CSR_WRITE(mepc, ra_value);
    else {
        uint16_t lo = *(volatile uint16_t *)(uintptr_t)epc;
        CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
    }
}

static void arm(void)
{
    g_trap_count = 0u;
    g_trap_cause = 0xFFFFFFFFu;
    g_trap_epc   = 0u;
    g_trap_tval  = 0u;
}

#define ACCESS(INSN, ADDR, ACC, PC)                               \
    __asm__ volatile (                                            \
        "li    %0, 0\n\t"                                         \
        "1: " INSN "\n\t"                                         \
        "addi  %0, %0, 1\n\t"                                     \
        "addi  %0, %0, 1\n\t"                                     \
        "addi  %0, %0, 1\n\t"                                     \
        "la    %1, 1b\n\t"                                        \
        : "=&r" (ACC), "=&r" (PC)                                 \
        : "r" (ADDR)                                              \
        : "t0", "memory")

static int fault_ok(uint32_t acc, uint32_t pc, uint32_t cause, uint32_t addr)
{
    return (g_trap_count == 1u) && ((g_trap_cause & 0x8000001Fu) == cause) && (g_trap_epc == pc) && (g_trap_tval == addr) && (acc == 3u);
}

static void report(const char *name, uint32_t acc, uint32_t pc, uint32_t cause, uint32_t addr)
{
    bkf_check_u32(name, g_trap_count, 1u);
    bkf_check_u32("  cause", g_trap_cause & 0x8000001Fu, cause);
    bkf_check_u32("  mepc is the access", g_trap_epc, pc);
    bkf_check_u32("  mtval is its address", g_trap_tval, addr);
    bkf_check_u32("  precise: no younger increment ran before the trap", acc, 3u);
}

static inline void call_at(uint32_t address)
{
    __asm__ volatile ("jalr ra, %0, 0" :: "r"(address) : "ra", "memory");
}

int main(void)
{
    uint32_t acc, pc, addr, bad = 0u, n = 0u;
    uint32_t load_cause = CAUSE_LOAD_ACCESS_FAULT;

    bkf_printf("\n  periph_deny : the external peripheral window refuses every access\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
#ifdef NEG_CONTROL
    load_cause = CAUSE_STORE_ACCESS_FAULT;
#endif

    arm(); ACCESS("lw   t0, 0(%2)", WIN_BASE, acc, pc);              report("lw  window base",          acc, pc, load_cause,                WIN_BASE);
    arm(); ACCESS("lw   t0, 0(%2)", WIN_BASE + 0x7FFCu, acc, pc);    report("lw  window middle",        acc, pc, CAUSE_LOAD_ACCESS_FAULT,   WIN_BASE + 0x7FFCu);
    arm(); ACCESS("lw   t0, 0(%2)", WIN_LAST, acc, pc);              report("lw  last word",            acc, pc, CAUSE_LOAD_ACCESS_FAULT,   WIN_LAST);
    arm(); ACCESS("lh   t0, 0(%2)", WIN_BASE + 2u, acc, pc);         report("lh  halfword",             acc, pc, CAUSE_LOAD_ACCESS_FAULT,   WIN_BASE + 2u);
    arm(); ACCESS("lbu  t0, 0(%2)", WIN_BASE + 3u, acc, pc);         report("lbu byte",                 acc, pc, CAUSE_LOAD_ACCESS_FAULT,   WIN_BASE + 3u);
    arm(); ACCESS("sw   t0, 0(%2)", WIN_BASE, acc, pc);              report("sw  window base",          acc, pc, CAUSE_STORE_ACCESS_FAULT,  WIN_BASE);
    arm(); ACCESS("sw   t0, 0(%2)", WIN_BASE + 0x7FFCu, acc, pc);    report("sw  window middle",        acc, pc, CAUSE_STORE_ACCESS_FAULT,  WIN_BASE + 0x7FFCu);
    arm(); ACCESS("sw   t0, 0(%2)", WIN_LAST, acc, pc);              report("sw  last word",            acc, pc, CAUSE_STORE_ACCESS_FAULT,  WIN_LAST);
    arm(); ACCESS("sh   t0, 0(%2)", WIN_BASE + 2u, acc, pc);         report("sh  halfword",             acc, pc, CAUSE_STORE_ACCESS_FAULT,  WIN_BASE + 2u);
    arm(); ACCESS("sb   t0, 0(%2)", WIN_BASE + 3u, acc, pc);         report("sb  byte",                 acc, pc, CAUSE_STORE_ACCESS_FAULT,  WIN_BASE + 3u);

#ifdef CHIP_CONFIG

    {
        static const uint32_t hook[5] = { 0x1000FF00u, 0x1000FF80u, 0x1000FFE0u, 0x1000FFE8u, 0x1000FFF0u };
        for (uint32_t k = 0u; k < 5u; k++) {
            arm(); ACCESS("lw   t0, 0(%2)", hook[k], acc, pc); report("lw  hook word", acc, pc, CAUSE_LOAD_ACCESS_FAULT, hook[k]);
            arm(); ACCESS("sw   t0, 0(%2)", hook[k], acc, pc); report("sw  hook word", acc, pc, CAUSE_STORE_ACCESS_FAULT, hook[k]);
        }
    }
#endif

    arm(); call_at(WIN_BASE);
    bkf_check_u32("jalr window base: one trap", g_trap_count, 1u);
    bkf_check_u32("  cause is instruction access fault, not illegal instruction", g_trap_cause, CAUSE_FETCH_ACCESS_FAULT);
    bkf_check_u32("  mepc is the target", g_trap_epc, WIN_BASE);
    bkf_check_u32("  mtval is the target", g_trap_tval, WIN_BASE);
    arm(); call_at(WIN_BASE + 0x7F00u);
    bkf_check_u32("jalr window middle: one trap", g_trap_count, 1u);
    bkf_check_u32("  cause is instruction access fault", g_trap_cause, CAUSE_FETCH_ACCESS_FAULT);
    bkf_check_u32("  mtval is the target", g_trap_tval, WIN_BASE + 0x7F00u);
    arm(); call_at(WIN_LAST - 0x4u);
    bkf_check_u32("jalr last words: one trap", g_trap_count, 1u);
    bkf_check_u32("  cause is instruction access fault", g_trap_cause, CAUSE_FETCH_ACCESS_FAULT);
    bkf_check_u32("  mtval is the target", g_trap_tval, WIN_LAST - 0x4u);

    for (addr = WIN_BASE + 0x40u; addr <= WIN_LAST; addr += STRIDE) {
        arm(); ACCESS("lw   t0, 0(%2)", addr, acc, pc);
        if (!fault_ok(acc, pc, CAUSE_LOAD_ACCESS_FAULT, addr)) bad++;
        arm(); ACCESS("sw   t0, 0(%2)", addr, acc, pc);
        if (!fault_ok(acc, pc, CAUSE_STORE_ACCESS_FAULT, addr)) bad++;
        arm(); call_at(addr & ~0x3u);
        if ((g_trap_count != 1u) || (g_trap_cause != CAUSE_FETCH_ACCESS_FAULT) || (g_trap_epc != (addr & ~0x3u)) || (g_trap_tval != (addr & ~0x3u))) bad++;
        n++;
    }
    bkf_printf("  sweep: %u addresses, load + store + jump each\n", (unsigned)n);
    bkf_check_u32("sweep: every access faulted exactly as expected", bad, 0u);
    bkf_check_u32("sweep: it covered the window", n > 200u, 1u);

    return bkf_summary("periph_deny");
}
