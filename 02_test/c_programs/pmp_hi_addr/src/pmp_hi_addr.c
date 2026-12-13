/* pmp_hi_addr.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CAUSE_LOAD_FAULT   (5u)

#define PMP_A_TOR     (1u << 3)
#define PMP_A_NA4     (2u << 3)
#define PMP_A_NAPOT   (3u << 3)
#define PMP_L         (1u << 7)

#define REGION_NA4    (0x80310000u)
#define REGION_NAPOT  (0x80311000u)
#define REGION_CTRL   (0x80312000u)
#define REGION_TOR_LO (0x80330000u)
#define REGION_TOR_HI (0x80330100u)

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;

void pmp_trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void pmp_trap_handler(void)
{
    uint32_t epc = CSR_READ(mepc);
    uint16_t lo  = *(volatile uint16_t *)(uintptr_t)epc;

    g_trap_count++;
    g_trap_cause = CSR_READ(mcause);
    CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
}

static void trap_arm(void)
{
    g_trap_count = 0u;
    g_trap_cause = 0xFFFFFFFFu;
}

static inline uint32_t napot(uint32_t base, uint32_t size_log2)
{
    return (base >> 2) | ((1u << (size_log2 - 3u)) - 1u);
}

int main(void)
{
    volatile uint32_t *na4   = (volatile uint32_t *)(uintptr_t)REGION_NA4;
    volatile uint32_t *napo0 = (volatile uint32_t *)(uintptr_t)REGION_NAPOT;
    volatile uint32_t *napo1 = (volatile uint32_t *)(uintptr_t)(REGION_NAPOT + 0xFFCu);
    volatile uint32_t *ctrl  = (volatile uint32_t *)(uintptr_t)REGION_CTRL;
    volatile uint32_t *tor   = (volatile uint32_t *)(uintptr_t)(REGION_TOR_LO + 0x40u);
    uint32_t readback;

    bkf_banner("pmp_hi_addr");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&pmp_trap_handler);

    *na4 = 0x11110000u;  *napo0 = 0x22220000u;  *napo1 = 0x33330000u;  *ctrl = 0x44440000u;  *tor = 0x55550000u;

    CSR_WRITE(pmpaddr0, 0x40000000u | (REGION_NA4 >> 2));
    CSR_WRITE(pmpaddr1, 0x80000000u | napot(REGION_NAPOT, 12u));
    CSR_WRITE(pmpaddr2, 0xC0000000u | (REGION_TOR_LO >> 2));
    CSR_WRITE(pmpaddr3, REGION_TOR_HI >> 2);
    CSR_WRITE(pmpaddr4, REGION_CTRL >> 2);
    CSR_WRITE(pmpcfg0, ((PMP_L | PMP_A_NA4)   <<  0) | ((PMP_L | PMP_A_NAPOT) <<  8) |
                       (0u                    << 16) | ((PMP_L | PMP_A_TOR)   << 24));
    CSR_WRITE(pmpcfg1, (PMP_L | PMP_A_NA4) << 0);

    readback = CSR_READ(pmpaddr0);
    bkf_check_u32("pmpaddr0 keeps its top bits",          readback, 0x40000000u | (REGION_NA4 >> 2));
    readback = CSR_READ(pmpaddr2);
    bkf_check_u32("pmpaddr2 keeps its top bits",          readback, 0xC0000000u | (REGION_TOR_LO >> 2));

    trap_arm();  readback = *ctrl;
    bkf_check_u32("control: locked entry without R, load faults",   g_trap_count, 1u);
    bkf_check_u32("control: cause is load access fault",            g_trap_cause, CAUSE_LOAD_FAULT);

    trap_arm();  readback = *na4;
    bkf_check_u32("NA4 above 4 GB: low alias is not matched",       g_trap_count, 0u);
    bkf_check_u32("NA4 above 4 GB: the load returns the data",      readback, 0x11110000u);

    trap_arm();  readback = *napo0;
    bkf_check_u32("NAPOT above 4 GB: low alias, first word",        g_trap_count, 0u);
    bkf_check_u32("NAPOT above 4 GB: the load returns the data",    readback, 0x22220000u);
    trap_arm();  readback = *napo1;
    bkf_check_u32("NAPOT above 4 GB: low alias, last word",         g_trap_count, 0u);
    bkf_check_u32("NAPOT above 4 GB: the load returns the data",    readback, 0x33330000u);

    trap_arm();  readback = *tor;
    bkf_check_u32("TOR with a base above 4 GB: no match",           g_trap_count, 0u);
    bkf_check_u32("TOR with a base above 4 GB: the load returns the data", readback, 0x55550000u);

    return bkf_summary("pmp_hi_addr");
}
