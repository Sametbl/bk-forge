/* pmp_m_lock.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CAUSE_FETCH_FAULT   (1u)
#define CAUSE_LOAD_FAULT    (5u)
#define CAUSE_STORE_FAULT   (7u)

#define PMP_R         (1u << 0)
#define PMP_W         (1u << 1)
#define PMP_X         (1u << 2)
#define PMP_A_TOR     (1u << 3)
#define PMP_A_NA4     (2u << 3)
#define PMP_A_NAPOT   (3u << 3)
#ifdef PMP_NO_LOCK
#define PMP_L         (0u)
#else
#define PMP_L         (1u << 7)
#endif

#define REGION_E0     (0x80300000u)
#define REGION_TOR_LO (0x80301100u)
#define REGION_TOR_HI (0x80301200u)
#define REGION_NA4    (0x80302000u)
#define REGION_NOPERM (0x80303000u)
#define REGION_EXEC   (0x80304000u)
#define REGION_PRIO_A (0x80305000u)
#define REGION_PRIO_B (0x80306000u)

volatile uint32_t g_trap_count;
volatile uint32_t g_trap_cause;
volatile uint32_t g_trap_tval;

void pmp_trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void pmp_trap_handler(void)
{
    uint32_t epc   = CSR_READ(mepc);
    uint32_t cause = CSR_READ(mcause);
    uint32_t ra_value;

    __asm__ volatile ("mv %0, ra" : "=r"(ra_value));

    g_trap_count++;
    g_trap_cause = cause;
    g_trap_tval  = CSR_READ(mtval);

    if (cause == CAUSE_FETCH_FAULT) {
        CSR_WRITE(mepc, ra_value);
    } else {
        uint16_t lo = *(volatile uint16_t *)(uintptr_t)epc;
        CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
    }
}

static void trap_arm(void)
{
    g_trap_count = 0u;
    g_trap_cause = 0xFFFFFFFFu;
    g_trap_tval  = 0u;
}

static inline uint32_t napot(uint32_t base, uint32_t size_log2)
{
    return (base >> 2) | ((1u << (size_log2 - 3u)) - 1u);
}

static inline uint32_t na4(uint32_t base)
{
    return base >> 2;
}

static inline void call_at(uint32_t address)
{
    __asm__ volatile ("jalr ra, %0, 0" :: "r"(address) : "ra", "memory");
}

int main(void)
{
    volatile uint32_t *e0       = (volatile uint32_t *)(uintptr_t)REGION_E0;
    volatile uint32_t *tor_in   = (volatile uint32_t *)(uintptr_t)(REGION_TOR_LO + 0xFCu);
    volatile uint32_t *tor_out  = (volatile uint32_t *)(uintptr_t)(REGION_TOR_HI);
    volatile uint32_t *tor_prev = (volatile uint32_t *)(uintptr_t)(REGION_TOR_LO - 4u);
    volatile uint32_t *tor_low  = (volatile uint32_t *)(uintptr_t)(REGION_TOR_LO);
    volatile uint32_t *na4_in   = (volatile uint32_t *)(uintptr_t)(REGION_NA4);
    volatile uint32_t *na4_out  = (volatile uint32_t *)(uintptr_t)(REGION_NA4 + 4u);
    volatile uint32_t *noperm   = (volatile uint32_t *)(uintptr_t)(REGION_NOPERM);
    volatile uint32_t *prio_a0  = (volatile uint32_t *)(uintptr_t)(REGION_PRIO_A);
    volatile uint32_t *prio_a1  = (volatile uint32_t *)(uintptr_t)(REGION_PRIO_A + 4u);
    volatile uint32_t *prio_b0  = (volatile uint32_t *)(uintptr_t)(REGION_PRIO_B);
    volatile uint32_t *prio_b1  = (volatile uint32_t *)(uintptr_t)(REGION_PRIO_B + 4u);
    volatile uint16_t *code     = (volatile uint16_t *)(uintptr_t)REGION_EXEC;
    uint32_t readback;
    uint32_t cfg0_final;

    bkf_banner("pmp_m_lock");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&pmp_trap_handler);

    *e0 = 0x11110000u;  *tor_in = 0x22220000u;  *na4_in = 0x33330000u;  *noperm = 0x44440000u;
    *prio_a0 = 0u;  *prio_a1 = 0u;  *prio_b0 = 0u;  *prio_b1 = 0u;
    *tor_out = 0u;  *tor_prev = 0u;  *tor_low = 0u;  *na4_out = 0u;

    CSR_WRITE(pmpaddr5, napot(REGION_EXEC, 12u));
    CSR_WRITE(pmpcfg1, (PMP_A_NAPOT | PMP_R | PMP_W | PMP_X) << 8);
    *code = 0x8082u;
    __asm__ volatile ("fence.i" ::: "memory");
    trap_arm();
    call_at(REGION_EXEC);
    bkf_check_u32("unlocked X entry: code in the region runs", g_trap_count, 0u);

    CSR_WRITE(pmpaddr0, napot(REGION_E0, 12u));
    CSR_WRITE(pmpaddr1, na4(REGION_TOR_LO));
    CSR_WRITE(pmpaddr2, na4(REGION_TOR_HI));
    CSR_WRITE(pmpaddr3, na4(REGION_NA4));
    CSR_WRITE(pmpaddr4, napot(REGION_NOPERM, 12u));
    CSR_WRITE(pmpaddr5, napot(REGION_EXEC, 12u));
    CSR_WRITE(pmpaddr6, na4(REGION_PRIO_A));
    CSR_WRITE(pmpaddr7, napot(REGION_PRIO_A, 12u));
    CSR_WRITE(pmpaddr8, na4(REGION_PRIO_B));
    CSR_WRITE(pmpaddr9, napot(REGION_PRIO_B, 12u));

    cfg0_final = ((PMP_L | PMP_A_NAPOT | PMP_R) <<  0) | (0u << 8) |
                 ((PMP_L | PMP_A_TOR   | PMP_R) << 16) | ((PMP_L | PMP_A_NA4 | PMP_R) << 24);
    CSR_WRITE(pmpcfg0, cfg0_final);
    CSR_WRITE(pmpcfg1, ((PMP_L | PMP_A_NAPOT)                    <<  0) |
                       ((PMP_L | PMP_A_NAPOT | PMP_R | PMP_W)    <<  8) |
                       ((PMP_L | PMP_A_NA4   | PMP_R | PMP_W)    << 16) |
                       ((PMP_L | PMP_A_NAPOT | PMP_R)            << 24));
    CSR_WRITE(pmpcfg2, ((PMP_L | PMP_A_NA4   | PMP_R)            <<  0) |
                       ((PMP_L | PMP_A_NAPOT | PMP_R | PMP_W)    <<  8));

    readback = CSR_READ(pmpcfg0);
    bkf_check_u32("pmpcfg0 holds the locked bytes", readback, cfg0_final);

    trap_arm();  readback = *e0;
    bkf_check_u32("NAPOT R: load is allowed",         g_trap_count, 0u);
    bkf_check_u32("NAPOT R: load returns the data",   readback, 0x11110000u);
    trap_arm();  *e0 = 0xDEADBEEFu;
    bkf_check_u32("NAPOT R: store faults",            g_trap_count, 1u);
    bkf_check_u32("NAPOT R: cause is store access fault", g_trap_cause, CAUSE_STORE_FAULT);
    bkf_check_u32("NAPOT R: mtval is the address",    g_trap_tval, REGION_E0);
    bkf_check_u32("NAPOT R: store did not land",      *e0, 0x11110000u);

    trap_arm();  *tor_in = 0xDEADBEEFu;
    bkf_check_u32("TOR R: last word inside, store faults", g_trap_count, 1u);
    bkf_check_u32("TOR R: cause is store access fault",    g_trap_cause, CAUSE_STORE_FAULT);
    trap_arm();  *tor_low = 0xDEADBEEFu;
    bkf_check_u32("TOR R: lower bound word, store faults", g_trap_count, 1u);
    trap_arm();  *tor_out = 0xA5A5A5A5u;
    bkf_check_u32("TOR R: first word past the top, store allowed", g_trap_count, 0u);
    trap_arm();  *tor_prev = 0x5A5A5A5Au;
    bkf_check_u32("TOR R: word below the bottom, store allowed", g_trap_count, 0u);
    trap_arm();  readback = *tor_in;
    bkf_check_u32("TOR R: load inside is allowed",    g_trap_count, 0u);
    bkf_check_u32("TOR R: load returns the data",     readback, 0x22220000u);

    trap_arm();  *na4_in = 0xDEADBEEFu;
    bkf_check_u32("NA4 R: the word, store faults",    g_trap_count, 1u);
    bkf_check_u32("NA4 R: cause is store access fault", g_trap_cause, CAUSE_STORE_FAULT);
    trap_arm();  *na4_out = 0x0F0F0F0Fu;
    bkf_check_u32("NA4 R: the next word, store allowed", g_trap_count, 0u);
    bkf_check_u32("NA4 R: the next word landed",      *na4_out, 0x0F0F0F0Fu);

    trap_arm();  readback = *noperm;
    bkf_check_u32("no permission: load faults",       g_trap_count, 1u);
    bkf_check_u32("no permission: cause is load access fault", g_trap_cause, CAUSE_LOAD_FAULT);
    trap_arm();  *noperm = 0xDEADBEEFu;
    bkf_check_u32("no permission: store faults",      g_trap_count, 1u);
    bkf_check_u32("no permission: cause is store access fault", g_trap_cause, CAUSE_STORE_FAULT);

    trap_arm();  *(volatile uint32_t *)(uintptr_t)(REGION_EXEC + 0x100u) = 0x12345678u;
    bkf_check_u32("R W entry: store is allowed",      g_trap_count, 0u);
    trap_arm();  call_at(REGION_EXEC);
    bkf_check_u32("R W entry: fetch faults",          g_trap_count, 1u);
    bkf_check_u32("R W entry: cause is instruction access fault", g_trap_cause, CAUSE_FETCH_FAULT);
    bkf_check_u32("R W entry: mtval is the fetch address", g_trap_tval, REGION_EXEC);

    trap_arm();  *prio_a0 = 0xCAFE0001u;
    bkf_check_u32("priority: low index R W beats later R, store allowed", g_trap_count, 0u);
    bkf_check_u32("priority: that store landed",      *prio_a0, 0xCAFE0001u);
    trap_arm();  *prio_a1 = 0xCAFE0002u;
    bkf_check_u32("priority: only the later R entry matches, store faults", g_trap_count, 1u);
    trap_arm();  *prio_b0 = 0xCAFE0003u;
    bkf_check_u32("priority: low index R beats later R W, store faults", g_trap_count, 1u);
    bkf_check_u32("priority: cause is store access fault", g_trap_cause, CAUSE_STORE_FAULT);
    trap_arm();  *prio_b1 = 0xCAFE0004u;
    bkf_check_u32("priority: only the later R W entry matches, store allowed", g_trap_count, 0u);

    CSR_WRITE(pmpcfg0, 0u);
    readback = CSR_READ(pmpcfg0);
    bkf_check_u32("lock: pmpcfg0 locked bytes ignore a clear", readback, cfg0_final);
    CSR_WRITE(pmpaddr0, 0u);
    readback = CSR_READ(pmpaddr0);
    bkf_check_u32("lock: pmpaddr0 ignores a write",   readback, napot(REGION_E0, 12u));
    CSR_WRITE(pmpaddr2, 0u);
    readback = CSR_READ(pmpaddr2);
    bkf_check_u32("lock: pmpaddr2 (TOR top) ignores a write", readback, na4(REGION_TOR_HI));
    CSR_WRITE(pmpaddr1, 0u);
    readback = CSR_READ(pmpaddr1);
    bkf_check_u32("lock: pmpaddr1 (below a locked TOR) ignores a write", readback, na4(REGION_TOR_LO));
    trap_arm();  *e0 = 0xDEADBEEFu;
    bkf_check_u32("lock: still denied after the rewrite attempts", g_trap_count, 1u);

    return bkf_summary("pmp_m_lock");
}
