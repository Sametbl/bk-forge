/* precise_fault.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define NOWHERE         0x40000000u

#define CAUSE_LOAD_ACCESS_FAULT     5u
#define CAUSE_STORE_ACCESS_FAULT    7u

#define P32(a)          (*(volatile uint32_t *)(uintptr_t)(a))

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;
volatile uint32_t g_trap_epc;
volatile uint32_t g_after_count;

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void)
{
    uint32_t epc = CSR_READ(mepc);
    uint16_t lo  = *(volatile uint16_t *)(uintptr_t)epc;

    g_trap_count++;
    g_trap_cause = CSR_READ(mcause);
    g_trap_epc   = epc;

    CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
}

static void arm(void)
{
    g_trap_count  = 0u;
    g_trap_cause  = 0xFFFFFFFFu;
    g_trap_epc    = 0u;
    g_after_count = 0u;
}

int main(void)
{
    volatile uint32_t sink;

    bkf_printf("\n  precise_fault : a bad address must refuse the instruction, not the past\n");

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);

    arm();

    {
        uint32_t acc;

        __asm__ volatile (
            "li    %0, 0\n\t"
            "lw    t0, 0(%1)\n\t"
            "addi  %0, %0, 1\n\t"
            "addi  %0, %0, 1\n\t"
            "addi  %0, %0, 1\n\t"
            : "=&r" (acc)
            : "r" (NOWHERE)
            : "t0", "memory");

        g_after_count = acc;
    }
    (void)sink;

    bkf_check_u32("load from an unowned address faults", g_trap_count, 1u);
    bkf_check_u32("load fault cause is 5", g_trap_cause & 0x1Fu, CAUSE_LOAD_ACCESS_FAULT);
    bkf_check_u32("the three instructions after it ran exactly once each",
                   g_after_count, 3u);

    arm();
    {
        uint32_t acc;

        __asm__ volatile (
            "li    %0, 0\n\t"
            "li    t0, 0x12345678\n\t"
            "sw    t0, 0(%1)\n\t"
            "addi  %0, %0, 1\n\t"
            "addi  %0, %0, 1\n\t"
            "addi  %0, %0, 1\n\t"
            : "=&r" (acc)
            : "r" (NOWHERE)
            : "t0", "memory");

        g_after_count = acc;
    }

    bkf_check_u32("store to an unowned address faults", g_trap_count, 1u);
    bkf_check_u32("store fault cause is 7", g_trap_cause & 0x1Fu, CAUSE_STORE_ACCESS_FAULT);
    bkf_check_u32("the three after the store ran exactly once each", g_after_count, 3u);

    bkf_check_u32("mepc points into this program's text",
                   (g_trap_epc >= 0x80002000u) && (g_trap_epc < 0x80040000u), 1u);

    arm();
    P32(0x80300000u) = 0xC0FFEEu;
    bkf_check_u32("a normal store still works", P32(0x80300000u), 0xC0FFEEu);
    bkf_check_u32("and it did not trap", g_trap_count, 0u);

    return bkf_summary("precise_fault");
}
