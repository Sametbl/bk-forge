/* device_fault.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define ERR_DEV                     0x1000FF00u
#define OK_DEV                      0x1000FF40u
#define RAM_WORD                    0x80300000u

#define CAUSE_LOAD_ACCESS_FAULT     5u
#define CAUSE_STORE_ACCESS_FAULT    7u

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;
volatile uint32_t g_trap_epc;
volatile uint32_t g_trap_tval;

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void)
{
    uint32_t epc = CSR_READ(mepc);
    uint16_t lo  = *(volatile uint16_t *)(uintptr_t)epc;

    g_trap_count++;
    g_trap_cause = CSR_READ(mcause);
    g_trap_epc   = epc;
    g_trap_tval  = CSR_READ(mtval);

    CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
}

static void arm(void)
{
    g_trap_count = 0u;
    g_trap_cause = 0xFFFFFFFFu;
    g_trap_epc   = 0u;
    g_trap_tval  = 0u;
}

#define BLOCK(LEADER, ACCESS, ADDR, ACC, PC)                      \
    __asm__ volatile (                                            \
        "li    %0, 0\n\t"                                         \
        "li    t2, 7\n\t"                                         \
        "fence\n\t"                                               \
        LEADER "\n\t"                                             \
        "1: " ACCESS "\n\t"                                       \
        "addi  %0, %0, 1\n\t"                                     \
        "addi  %0, %0, 1\n\t"                                     \
        "addi  %0, %0, 1\n\t"                                     \
        "la    %1, 1b\n\t"                                        \
        : "=&r" (ACC), "=&r" (PC)                                 \
        : "r" (ADDR)                                              \
        : "t0", "t2", "memory")

#define LEAD_ALU    "addi  t2, t2, 1"
#define LEAD_MUL    "mul   t2, t2, t2"
#define LEAD_DIV    "divu  t2, t2, t2"
#define DO_LOAD     "lw    t0, 0(%2)"
#define DO_STORE    "sw    t0, 0(%2)"

static uint32_t g_late_max;

static void check_fault(const char *name, uint32_t acc, uint32_t pc, uint32_t cause)
{
    bkf_check_u32(name, g_trap_count, 1u);
    bkf_check_u32("  cause", g_trap_cause & 0x1Fu, cause);
    bkf_check_u32("  mepc is the access", g_trap_epc, pc);
    bkf_check_u32("  mtval is its address", g_trap_tval, ERR_DEV);
    bkf_check_u32("  precise: no younger increment ran before the trap", acc, 3u);
    if (acc - 3u > g_late_max) g_late_max = acc - 3u;
}

static void check_clean(const char *name, uint32_t acc)
{
    bkf_check_u32(name, g_trap_count, 0u);
    bkf_check_u32("  and its three increments ran once", acc, 3u);
}

int main(void)
{
    uint32_t acc, pc;

    bkf_printf("\n  device_fault : a device error between other instructions\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    g_late_max = 0u;

    for (int pass = 0; pass < 2; pass++) {
        arm(); BLOCK(LEAD_ALU, DO_LOAD,  ERR_DEV, acc, pc); check_fault("alu, device load error",  acc, pc, CAUSE_LOAD_ACCESS_FAULT);
        arm(); BLOCK(LEAD_MUL, DO_LOAD,  ERR_DEV, acc, pc); check_fault("mul, device load error",  acc, pc, CAUSE_LOAD_ACCESS_FAULT);
        arm(); BLOCK(LEAD_DIV, DO_LOAD,  ERR_DEV, acc, pc); check_fault("div, device load error",  acc, pc, CAUSE_LOAD_ACCESS_FAULT);
        arm(); BLOCK(LEAD_ALU, DO_STORE, ERR_DEV, acc, pc); check_fault("alu, device store error", acc, pc, CAUSE_STORE_ACCESS_FAULT);
        arm(); BLOCK(LEAD_MUL, DO_STORE, ERR_DEV, acc, pc); check_fault("mul, device store error", acc, pc, CAUSE_STORE_ACCESS_FAULT);
        arm(); BLOCK(LEAD_DIV, DO_STORE, ERR_DEV, acc, pc); check_fault("div, device store error", acc, pc, CAUSE_STORE_ACCESS_FAULT);

        arm(); BLOCK(LEAD_ALU, DO_LOAD,  OK_DEV,   acc, pc); check_clean("alu, device load",  acc);
        arm(); BLOCK(LEAD_MUL, DO_LOAD,  OK_DEV,   acc, pc); check_clean("mul, device load",  acc);
        arm(); BLOCK(LEAD_DIV, DO_LOAD,  OK_DEV,   acc, pc); check_clean("div, device load",  acc);
        arm(); BLOCK(LEAD_ALU, DO_LOAD,  RAM_WORD, acc, pc); check_clean("alu, RAM load",     acc);
        arm(); BLOCK(LEAD_ALU, DO_STORE, RAM_WORD, acc, pc); check_clean("alu, RAM store",    acc);
    }
    (void)pc;

    bkf_printf("  instructions after a device access that ran before its error trap: at most %u\n",
                (unsigned)g_late_max);
    return bkf_summary("device_fault");
}
