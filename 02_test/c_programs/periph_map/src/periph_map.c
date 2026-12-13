/* periph_map.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CAUSE_LOAD_ACCESS_FAULT     5u
#define CAUSE_STORE_ACCESS_FAULT    7u
#define GPIO_BASE                   0x19500000u
#define SPI_DIV_OFF                 0x08u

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

static void arm(void) { g_trap_count = 0u; g_trap_cause = 0xFFFFFFFFu; g_trap_epc = 0u; g_trap_tval = 0u; }

static uint32_t load_at(uint32_t addr, uint32_t *pc)
{
    uint32_t v = 0xDEADBEEFu, p;
    __asm__ volatile ("1: lw %0, 0(%2)\n\tla %1, 1b\n\t" : "=&r"(v), "=&r"(p) : "r"(addr) : "memory");
    *pc = p;
    return v;
}

static uint32_t store_at(uint32_t addr, uint32_t data)
{
    uint32_t p;
    __asm__ volatile ("1: sw %2, 0(%1)\n\tla %0, 1b\n\t" : "=&r"(p) : "r"(addr), "r"(data) : "memory");
    return p;
}

static const uint32_t uart_base[4] = { UART0_BASE_ADDR, UART1_BASE_ADDR, UART2_BASE_ADDR, UART3_BASE_ADDR };
static const uint32_t spi_base[4]  = { QSPI0_BASE_ADDR, SPI1_BASE_ADDR, SPI2_BASE_ADDR, QSPI1_BASE_ADDR };

static uint32_t state_sum(void)
{
    static const uint32_t uart_off[] = { 0x024u, 0x028u, 0x02Cu, 0x030u, 0x034u, 0x038u };
    static const uint32_t spi_off[]  = { 0x00u, 0x04u, 0x08u, 0x0Cu, 0x18u };
    static const uint32_t gpio_off[] = { 0x04u, 0x14u, 0x24u, 0x28u, 0x2Cu, 0x30u, 0x44u, 0x50u, 0x54u };
    uint32_t sum = 0u, i, j;
    for (i = 0u; i < 4u; i++) for (j = 0u; j < sizeof(uart_off) / 4u; j++) sum = (sum * 31u) + MMIO32(uart_base[i] + uart_off[j]);
    for (i = 0u; i < 4u; i++) for (j = 0u; j < sizeof(spi_off) / 4u; j++)  sum = (sum * 31u) + MMIO32(spi_base[i] + spi_off[j]);
    for (j = 0u; j < sizeof(gpio_off) / 4u; j++) sum = (sum * 31u) + MMIO32(GPIO_BASE + gpio_off[j]);
    return sum;
}

static void expect_fault(const char *what, uint32_t addr, uint32_t is_store, uint32_t cause_expected)
{
    uint32_t pc;
    arm();
    if (is_store) pc = store_at(addr, 0xFFFFFFFFu); else (void)load_at(addr, &pc);
    bkf_check_u32(what, g_trap_count, 1u);
    bkf_check_u32("  cause", g_trap_cause, cause_expected);
    bkf_check_u32("  mepc is the access", g_trap_epc, pc);
    bkf_check_u32("  mtval is its address", g_trap_tval, addr);
}

static uint32_t faults_of(uint32_t addr, uint32_t is_store)
{
    uint32_t pc;
    arm();
    if (is_store) pc = store_at(addr, 0xFFFFFFFFu); else (void)load_at(addr, &pc);
    return ((g_trap_count == 1u) && (g_trap_cause == (is_store ? CAUSE_STORE_ACCESS_FAULT : CAUSE_LOAD_ACCESS_FAULT)) && (g_trap_epc == pc) && (g_trap_tval == addr)) ? 1u : 0u;
}

int main(void)
{
    static const uint32_t gap_first[] = { 0x19040000u, 0x19140000u, 0x192F0000u, 0x19320000u, 0x19510000u };
    uint32_t i, n, pc, v, base_sum, saved_ibrd[4], bad;

    bkf_printf("\n  periph_map : region boundaries of UART, SPI and GPIO\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    for (i = 1u; i < 4u; i++) MMIO32(uart_base[i] + 0x030u) = 0u;

    for (i = 0u; i < 4u; i++) saved_ibrd[i] = MMIO32(uart_base[i] + 0x024u);
    for (i = 1u; i < 4u; i++) MMIO32(uart_base[i] + 0x024u) = 0x20u + i;
    bkf_check_u32("UART0 IBRD is untouched by writes to UART1..3", MMIO32(UART0_BASE_ADDR + 0x024u), saved_ibrd[0]);
    bkf_check_u32("UART1 IBRD holds its own value", MMIO32(UART1_BASE_ADDR + 0x024u), 0x21u);
    bkf_check_u32("UART2 IBRD holds its own value", MMIO32(UART2_BASE_ADDR + 0x024u), 0x22u);
    bkf_check_u32("UART3 IBRD holds its own value", MMIO32(UART3_BASE_ADDR + 0x024u), 0x23u);
    for (i = 1u; i < 4u; i++) MMIO32(uart_base[i] + 0x024u) = saved_ibrd[i];
    for (i = 0u; i < 4u; i++) {
        arm(); v = load_at(uart_base[i], &pc);
        bkf_check_u32("first word of the UART region: no fault", g_trap_count, 0u);
        (void)v;
    }

    base_sum = state_sum();
    for (i = 0u; i < 4u; i++) {
        arm(); v = load_at(uart_base[i] + 0xFFFCu, &pc);
        bkf_check_u32("last word of the UART region: no fault", g_trap_count, 0u);
        bkf_check_u32("  reads 0", v, 0u);
        arm(); (void)store_at(uart_base[i] + 0xFFFCu, 0xFFFFFFFFu);
        bkf_check_u32("  a write there does not fault", g_trap_count, 0u);
    }
    bkf_check_u32("no UART, SPI or GPIO register changed by the last-word writes", state_sum(), base_sum);

#ifdef NEG_CONTROL
    expect_fault("load 0x19040000 (negative control: cause expected wrong)", 0x19040000u, 0u, CAUSE_STORE_ACCESS_FAULT);
#else
    expect_fault("load 0x19040000 (the word after UART3)", 0x19040000u, 0u, CAUSE_LOAD_ACCESS_FAULT);
#endif
    expect_fault("store 0x19040000", 0x19040000u, 1u, CAUSE_STORE_ACCESS_FAULT);
    expect_fault("load 0x192F0000 (a free slot below I2C0)", 0x192F0000u, 0u, CAUSE_LOAD_ACCESS_FAULT);
    expect_fault("store 0x192F0000", 0x192F0000u, 1u, CAUSE_STORE_ACCESS_FAULT);
    expect_fault("load 0x19510000 (the word after the GPIO)", 0x19510000u, 0u, CAUSE_LOAD_ACCESS_FAULT);
    expect_fault("store 0x19510000", 0x19510000u, 1u, CAUSE_STORE_ACCESS_FAULT);
    bad = 0u; n = 0u;
    for (i = 0u; i < sizeof(gap_first) / 4u; i++) {
        bad += 1u - faults_of(gap_first[i], 0u); bad += 1u - faults_of(gap_first[i], 1u);
        bad += 1u - faults_of(gap_first[i] + 0xFFFCu, 0u); bad += 1u - faults_of(gap_first[i] + 0xFFFCu, 1u);
        n += 4u;
    }
    bkf_printf("  %u accesses to the first and last word of the 64 KB after each region\n", (unsigned)n);
    bkf_check_u32("every access past a region faulted exactly as expected", bad, 0u);
    bkf_check_u32("no UART, SPI or GPIO register changed by the refused accesses", state_sum(), base_sum);

    {
        uint32_t saved[4];
        for (i = 0u; i < 4u; i++) saved[i] = MMIO32(spi_base[i] + SPI_DIV_OFF);
        for (i = 0u; i < 4u; i++) MMIO32(spi_base[i] + SPI_DIV_OFF) = 5u + i;
        bkf_check_u32("QSPI0 DIV holds its own value", MMIO32(QSPI0_BASE_ADDR + SPI_DIV_OFF), 5u);
        bkf_check_u32("SPI1 DIV holds its own value", MMIO32(SPI1_BASE_ADDR + SPI_DIV_OFF), 6u);
        bkf_check_u32("SPI2 DIV holds its own value", MMIO32(SPI2_BASE_ADDR + SPI_DIV_OFF), 7u);
        bkf_check_u32("QSPI1 DIV holds its own value", MMIO32(QSPI1_BASE_ADDR + SPI_DIV_OFF), 8u);
        for (i = 0u; i < 4u; i++) MMIO32(spi_base[i] + SPI_DIV_OFF) = saved[i];
    }

    arm(); v = load_at(GPIO_BASE + 0xFFFCu, &pc);
    bkf_check_u32("GPIO last word 0x1950FFFC: no fault", g_trap_count, 0u);
    bkf_check_u32("  reads 0", v, 0u);
    base_sum = state_sum();
    arm(); (void)store_at(GPIO_BASE + 0xFFFCu, 0xFFFFFFFFu);
    bkf_check_u32("  write there: no fault", g_trap_count, 0u);
    bkf_check_u32("  and no register changed", state_sum(), base_sum);

    return bkf_summary("periph_map");
}
