/* pmp_check.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;
volatile uint32_t g_trap_epc;

void pmp_trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void pmp_trap_handler(void)
{
    uint32_t epc = CSR_READ(mepc);

    uint16_t lo  = *(volatile uint16_t *)(uintptr_t)epc;

    g_trap_count++;
    g_trap_cause = CSR_READ(mcause);
    g_trap_epc   = epc;

    CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
}

static void trap_init(void)
{
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&pmp_trap_handler);
    g_trap_count = 0u;
}

static void trap_arm(void)
{
    g_trap_count = 0u;
    g_trap_cause = 0xFFFFFFFFu;
    g_trap_epc   = 0u;
}

#define PMP_R       (1u << 0)
#define PMP_W       (1u << 1)
#define PMP_X       (1u << 2)
#define PMP_A_NAPOT (3u << 3)
#define PMP_L       (1u << 7)

static inline uint32_t napot(uint32_t base, uint32_t size_log2)
{
    return (base >> 2) | ((1u << (size_log2 - 3u)) - 1u);
}

#define PMP_REGION_BASE   (0x80300000u)
#define PMP_REGION_SIZE   (12u)

int main(void)
{
    volatile uint32_t *guarded = (volatile uint32_t *)(uintptr_t)PMP_REGION_BASE;
    uint32_t readback;

    bkf_banner("pmp_check");
    trap_init();

    CSR_WRITE(pmpaddr0, napot(PMP_REGION_BASE, PMP_REGION_SIZE));
    readback = CSR_READ(pmpaddr0);
    bkf_check_u32("pmpaddr0 reads back what was written",
                   readback, napot(PMP_REGION_BASE, PMP_REGION_SIZE));

    CSR_WRITE(pmpcfg0, PMP_A_NAPOT | PMP_R);
    readback = CSR_READ(pmpcfg0);
    bkf_check_u32("pmpcfg0 reads back R|NAPOT", readback & 0xFFu, PMP_A_NAPOT | PMP_R);

    trap_arm();
    guarded[0] = 0x1234ABCDu;
    bkf_check_u32("unlocked entry: M mode store is allowed", g_trap_count, 0u);
    bkf_check_u32("unlocked entry: the store landed",       guarded[0],   0x1234ABCDu);

    CSR_WRITE(pmpcfg0, PMP_L | PMP_A_NAPOT | PMP_R);

    trap_arm();
    readback = guarded[0];
    bkf_check_u32("locked R entry: M mode load is still allowed", g_trap_count, 0u);
    bkf_check_u32("locked R entry: the load returned the data",   readback, 0x1234ABCDu);

    trap_arm();
    guarded[0] = 0xDEADBEEFu;
    bkf_check_u32("locked R entry: M mode store FAULTS", g_trap_count, 1u);
    bkf_check_u32("locked R entry: cause is store access fault",
                   g_trap_cause, 7u);
    bkf_check_u32("locked R entry: the store did NOT land", guarded[0], 0x1234ABCDu);

    CSR_WRITE(pmpcfg0, PMP_A_NAPOT | PMP_R | PMP_W);
    readback = CSR_READ(pmpcfg0);
    bkf_check_u32("locked cfg refuses to change",
                   readback & 0xFFu, PMP_L | PMP_A_NAPOT | PMP_R);

    CSR_WRITE(pmpaddr0, 0u);
    readback = CSR_READ(pmpaddr0);
    bkf_check_u32("locked addr refuses to change",
                   readback, napot(PMP_REGION_BASE, PMP_REGION_SIZE));

    trap_arm();
    guarded[0] = 0xDEADBEEFu;
    bkf_check_u32("still denied after the unlock attempt", g_trap_count, 1u);

    {
        volatile uint32_t *outside =
            (volatile uint32_t *)(uintptr_t)(PMP_REGION_BASE + 0x10000u);
        trap_arm();
        *outside = 0x55AA55AAu;
        bkf_check_u32("outside the region: store is allowed", g_trap_count, 0u);
        bkf_check_u32("outside the region: the store landed", *outside, 0x55AA55AAu);
    }

    return bkf_summary("pmp_check");
}
