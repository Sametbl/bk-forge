/* sysctl_reset.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define SIM_SYSCTL_ADDR     0x1000FFD8u
#define SIM_SYSCTL_NDM      1u
#define SIM_SYSCTL_POR      2u
#define SIM_SYSCTL_START    3u

#define CAUSE_POR           SYSCTL_CAUSE_POR
#define CAUSE_WDOG          SYSCTL_CAUSE_WDOG
#define CAUSE_SW            SYSCTL_CAUSE_SW
#define CAUSE_NDM           SYSCTL_CAUSE_NDM
#define CAUSE_MEI           0x8000000Bu
#define BARK_AT             600u
#define LOCK_BARK           0x00050000u
#define LOCK_BITE           0x00060000u
#define WAIT_LOOPS          0x00090000u
#ifndef NEG_CONTROL
#define NEG_CONTROL         0
#endif

volatile uint32_t g_traps;
volatile uint32_t g_cause;
volatile uint32_t g_claim;
volatile uint32_t g_status;
volatile uint32_t g_count;

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void) {
    g_cause = CSR_READ(mcause);
    g_claim = PLIC_CLAIM_CTX0;
    g_count = SYSCTL_WDOG_COUNT;
    g_status = SYSCTL_WDOG_STATUS;
    SYSCTL_WDOG_PET = SYSCTL_WDOG_PET_KEY;
    SYSCTL_WDOG_STATUS = 1u;
    for (uint32_t k = 0u; k < 16u; k++) {
        __asm__ volatile ("nop");
    }
    PLIC_CLAIM_CTX0 = g_claim;
    g_traps++;
}

static void wait_for_reset(void) {
    for (uint32_t k = 0u; k < WAIT_LOOPS; k++) {
        __asm__ volatile ("nop");
    }
}

static int finish(void) {
    return bkf_summary("sysctl_reset");
}

static int phase_power_on(void) {
    uint32_t count_a;
    uint32_t count_b;
    uint32_t count_c;
    uint32_t status_after;
    uint32_t lock_a;
    uint32_t lock_b;
    uint32_t ctrl_now;
    uint32_t bark_now;
    uint32_t bite_now;
    MMIO32(SIM_SYSCTL_ADDR) = SIM_SYSCTL_START;
    bkf_printf("  power on: cause, reset values\n");
    bkf_check_u32("RESET_CAUSE after the pad reset is POR only", SYSCTL_RESET_CAUSE, (NEG_CONTROL == 1) ? (CAUSE_POR | SYSCTL_CAUSE_WDOG) : CAUSE_POR);
    bkf_check_u32("WDOG_CTRL resets to 0 (disabled)", SYSCTL_WDOG_CTRL, 0u);
    bkf_check_u32("WDOG_LOCK resets to 0", SYSCTL_WDOG_LOCK, 0u);
    bkf_check_u32("WDOG_BARK resets to all ones", SYSCTL_WDOG_BARK, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_BITE resets to all ones", SYSCTL_WDOG_BITE, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_COUNT is 0 while disabled", SYSCTL_WDOG_COUNT, 0u);
    bkf_check_u32("WDOG_STATUS resets to 0", SYSCTL_WDOG_STATUS, 0u);
    bkf_check_u32("SOFT_RESET reads 0", SYSCTL_SOFT_RESET, 0u);
    if (bkf_errors != 0u) return finish();

    bkf_printf("  sub-word writes\n");
    SYSCTL_WDOG_BARK = 0x11223344u;
    *(volatile uint8_t *)(SYSCTL_BASE_ADDR + 0x19u) = 0xAAu;
    bkf_check_u32("a byte write changes one byte of WDOG_BARK", SYSCTL_WDOG_BARK, 0x1122AA44u);
    *(volatile uint16_t *)(SYSCTL_BASE_ADDR + 0x1Au) = 0xBEEFu;
    bkf_check_u32("a half-word write changes two bytes of WDOG_BARK", SYSCTL_WDOG_BARK, 0xBEEFAA44u);
    *(volatile uint8_t *)(SYSCTL_BASE_ADDR + 0x1Cu) = 0x5Au;
    bkf_check_u32("a byte write changes byte 0 of WDOG_BITE only", SYSCTL_WDOG_BITE, 0xFFFFFF5Au);
    *(volatile uint8_t *)(SYSCTL_BASE_ADDR + 0x11u) = 0xFFu;
    bkf_check_u32("a write to byte 1 of WDOG_CTRL changes nothing", SYSCTL_WDOG_CTRL, 0u);
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    count_a = SYSCTL_WDOG_COUNT;
    *(volatile uint16_t *)(SYSCTL_BASE_ADDR + 0x20u) = 0xC0DEu;
    *(volatile uint8_t *)(SYSCTL_BASE_ADDR + 0x23u) = 0xFEu;
    count_b = SYSCTL_WDOG_COUNT;
    bkf_check_u32("sub-word writes to WDOG_PET do not pet", (count_b > count_a) ? 1u : 0u, 1u);
    SYSCTL_WDOG_CTRL = 0u;
    SYSCTL_WDOG_BARK = 0xFFFFFFFFu;
    SYSCTL_WDOG_BITE = 0xFFFFFFFFu;
    if (bkf_errors != 0u) return finish();

    bkf_printf("  bark interrupt through the PLIC\n");
    g_traps = 0u;
    SYSCTL_WDOG_BARK = BARK_AT;
    SYSCTL_WDOG_BITE = 0x7FFFFFFFu;
    PLIC_PRIORITY(SYSCTL_IRQ_ID) = 1u;
    PLIC_ENABLE_CTX0_W1 = (1u << (SYSCTL_IRQ_ID - 32u));
    PLIC_THRESHOLD_CTX0 = 0u;
    CSR_SET(mie, MIE_MEIE);
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE | SYSCTL_WDOG_BARK_IE;
    CSR_SET(mstatus, MSTATUS_MIE);
    for (uint32_t k = 0u; (k < 100000u) && (g_traps == 0u); k++) {
        __asm__ volatile ("nop");
    }
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    status_after = SYSCTL_WDOG_STATUS;
    SYSCTL_WDOG_CTRL = 0u;
    bkf_check_u32("one trap", g_traps, 1u);
    bkf_check_u32("mcause is machine external interrupt", g_cause, CAUSE_MEI);
    bkf_check_u32("the PLIC claim is the watchdog source 32", g_claim, SYSCTL_IRQ_ID);
    bkf_check_u32("WDOG_STATUS bark flag was set in the handler", g_status & 1u, 1u);
    bkf_check_u32("the count had reached the bark threshold", (g_count >= BARK_AT) ? 1u : 0u, 1u);
    bkf_check_u32("WDOG_STATUS bark flag cleared by writing 1", status_after, 0u);
    bkf_check_u32("no reset yet: RESET_CAUSE is still POR only", SYSCTL_RESET_CAUSE, CAUSE_POR);

    bkf_printf("  pet, disable\n");
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    count_a = SYSCTL_WDOG_COUNT;
    SYSCTL_WDOG_PET = 0x12345678u;
    count_b = SYSCTL_WDOG_COUNT;
    bkf_check_u32("a write of a wrong key does not restart the count", (count_b > count_a) ? 1u : 0u, 1u);
    SYSCTL_WDOG_PET = SYSCTL_WDOG_PET_KEY;
    count_c = SYSCTL_WDOG_COUNT;
    bkf_check_u32("a write of the key restarts the count", (count_c < count_b) ? 1u : 0u, 1u);
    SYSCTL_WDOG_CTRL = 0u;
    count_a = SYSCTL_WDOG_COUNT;
    count_b = SYSCTL_WDOG_COUNT;
    bkf_check_u32("disabled: the count holds", count_b, count_a);
    SYSCTL_WDOG_PET = SYSCTL_WDOG_PET_KEY;
    bkf_check_u32("pet while disabled restarts it from 0", SYSCTL_WDOG_COUNT, 0u);
    if (bkf_errors != 0u) return finish();

    bkf_printf("  enable restarts the count\n");
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    for (uint32_t k = 0u; k < 40u; k++) {
        __asm__ volatile ("nop");
    }
    SYSCTL_WDOG_CTRL = 0u;
    count_a = SYSCTL_WDOG_COUNT;
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    count_b = SYSCTL_WDOG_COUNT;
    SYSCTL_WDOG_CTRL = 0u;
    bkf_check_u32("the count was stale before the enable", (count_a > 40u) ? 1u : 0u, 1u);
    bkf_check_u32("switching the watchdog on restarts the count", (count_b < count_a) ? 1u : 0u, 1u);
    if (bkf_errors != 0u) return finish();

    bkf_printf("  enable, lock, wait for the bite\n");
    SYSCTL_WDOG_BARK = LOCK_BARK;
    SYSCTL_WDOG_BITE = LOCK_BITE;
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    if (NEG_CONTROL != 2) SYSCTL_WDOG_LOCK = 1u;
    lock_a = SYSCTL_WDOG_LOCK;
    SYSCTL_WDOG_CTRL = 0u;
    SYSCTL_WDOG_BARK = 0x100u;
    SYSCTL_WDOG_BITE = 0x200u;
    SYSCTL_WDOG_LOCK = 0u;
    lock_b = SYSCTL_WDOG_LOCK;
    ctrl_now = SYSCTL_WDOG_CTRL;
    bark_now = SYSCTL_WDOG_BARK;
    bite_now = SYSCTL_WDOG_BITE;
    count_a = SYSCTL_WDOG_COUNT;
    bkf_check_u32("WDOG_LOCK reads 1 after the write", lock_a, (NEG_CONTROL == 2) ? 0u : 1u);
    bkf_check_u32("locked: a write of 0 to WDOG_CTRL is ignored, still enabled", ctrl_now, SYSCTL_WDOG_ENABLE);
    bkf_check_u32("locked: WDOG_BARK unchanged", bark_now, LOCK_BARK);
    bkf_check_u32("locked: WDOG_BITE unchanged", bite_now, LOCK_BITE);
    bkf_check_u32("locked: WDOG_LOCK cannot be cleared", lock_b, (NEG_CONTROL == 2) ? 0u : 1u);
    bkf_check_u32("the count is running", (count_a != 0u) ? 1u : 0u, 1u);
    if (bkf_errors != 0u) return finish();
    bkf_printf("  waiting for the bite\n");
    wait_for_reset();
    bkf_check_u32("the watchdog bit the hart (this line is never reached)", 0u, 1u);
    return finish();
}

static int phase_after_bite(void) {
    bkf_printf("  after the bite\n");
    bkf_check_u32("RESET_CAUSE: WDOG set, POR kept", SYSCTL_RESET_CAUSE, CAUSE_POR | CAUSE_WDOG);
    bkf_check_u32("WDOG_CTRL back to 0 (disabled)", SYSCTL_WDOG_CTRL, 0u);
    bkf_check_u32("WDOG_LOCK back to 0 (unlocked)", SYSCTL_WDOG_LOCK, 0u);
    bkf_check_u32("WDOG_BARK back to all ones", SYSCTL_WDOG_BARK, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_BITE back to all ones", SYSCTL_WDOG_BITE, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_COUNT back to 0", SYSCTL_WDOG_COUNT, 0u);
    bkf_check_u32("WDOG_STATUS back to 0", SYSCTL_WDOG_STATUS, 0u);
    SYSCTL_RESET_CAUSE = CAUSE_POR;
    bkf_check_u32("write 1 to POR clears only POR", SYSCTL_RESET_CAUSE, CAUSE_WDOG);
    if (bkf_errors != 0u) return finish();
    bkf_printf("  bite below bark\n");
    SYSCTL_WDOG_BITE = 0x2000u;
    SYSCTL_WDOG_BARK = 0x6000u;
    SYSCTL_WDOG_CTRL = SYSCTL_WDOG_ENABLE;
    wait_for_reset();
    bkf_check_u32("the bite below the bark reset the SoC (this line is never reached)", 0u, 1u);
    return finish();
}

static int phase_after_bite_below_bark(void) {
    bkf_printf("  after the bite below the bark\n");
    bkf_check_u32("RESET_CAUSE: WDOG only, POR stayed clear across the reset", SYSCTL_RESET_CAUSE, CAUSE_WDOG);
    bkf_check_u32("WDOG_CTRL back to 0", SYSCTL_WDOG_CTRL, 0u);
    bkf_check_u32("WDOG_BARK back to all ones", SYSCTL_WDOG_BARK, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_BITE back to all ones", SYSCTL_WDOG_BITE, 0xFFFFFFFFu);
    bkf_check_u32("WDOG_STATUS back to 0", SYSCTL_WDOG_STATUS, 0u);
    if (bkf_errors != 0u) return finish();
    bkf_printf("  software reset\n");
    SYSCTL_SOFT_RESET = 0u;
    bkf_check_u32("a write of 0 to SOFT_RESET does not reset", SYSCTL_RESET_CAUSE, CAUSE_WDOG);
    if (bkf_errors != 0u) return finish();
    SYSCTL_SOFT_RESET = (NEG_CONTROL == 3) ? 0u : 1u;
    wait_for_reset();
    bkf_check_u32("the software reset happened (this line is never reached)", 0u, 1u);
    return finish();
}

static int phase_after_soft(void) {
    bkf_printf("  after the software reset\n");
    bkf_check_u32("RESET_CAUSE: SW set, WDOG kept", SYSCTL_RESET_CAUSE, CAUSE_WDOG | CAUSE_SW);
    bkf_check_u32("SOFT_RESET request is gone", SYSCTL_SOFT_RESET, 0u);
    if (bkf_errors != 0u) return finish();
    bkf_printf("  asking the testbench for an ndmreset\n");
    MMIO32(SIM_SYSCTL_ADDR) = SIM_SYSCTL_NDM;
    wait_for_reset();
    bkf_check_u32("the ndmreset happened (this line is never reached)", 0u, 1u);
    return finish();
}

static int phase_after_ndm(void) {
    bkf_printf("  after the ndmreset\n");
    bkf_check_u32("RESET_CAUSE: WDOG, SW and NDM", SYSCTL_RESET_CAUSE, CAUSE_WDOG | CAUSE_SW | CAUSE_NDM);
    SYSCTL_RESET_CAUSE = CAUSE_WDOG;
    bkf_check_u32("write 1 to WDOG clears only WDOG", SYSCTL_RESET_CAUSE, CAUSE_SW | CAUSE_NDM);
    SYSCTL_RESET_CAUSE = 0u;
    bkf_check_u32("write 0 changes nothing", SYSCTL_RESET_CAUSE, CAUSE_SW | CAUSE_NDM);
    SYSCTL_RESET_CAUSE = 0xFFFFFFFFu;
    bkf_check_u32("write 1 to every bit: cause is 0", SYSCTL_RESET_CAUSE, 0u);
    if (bkf_errors != 0u) return finish();
    bkf_printf("  pad reset: the testbench pulses i_rstn next\n");
    (void)finish();
    MMIO32(SIM_SYSCTL_ADDR) = SIM_SYSCTL_POR;
    wait_for_reset();
    return 1;
}

int main(void) {
    uint32_t cause = SYSCTL_RESET_CAUSE;
    bkf_printf("\n  sysctl_reset : reset cause = 0x%x\n", cause);
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    CSR_WRITE(mie, 0u);
    if (cause == CAUSE_POR) return phase_power_on();
    if (cause == (CAUSE_POR | CAUSE_WDOG)) return phase_after_bite();
    if (cause == CAUSE_WDOG) return phase_after_bite_below_bark();
    if (cause == (CAUSE_WDOG | CAUSE_SW)) return phase_after_soft();
    if (cause == (CAUSE_WDOG | CAUSE_SW | CAUSE_NDM)) return phase_after_ndm();
    bkf_check_u32("RESET_CAUSE is one of the four phase values", cause, CAUSE_POR);
    return finish();
}
