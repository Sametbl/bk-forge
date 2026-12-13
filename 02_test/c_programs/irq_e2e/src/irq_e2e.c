/* irq_e2e.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define GPIO_BASE           0x19500000u
#define GPIO_INTR_STATE     MMIO32(GPIO_BASE + 0x40u)
#define GPIO_INTR_ENABLE    MMIO32(GPIO_BASE + 0x44u)
#define GPIO_INTR_FORCE     MMIO32(GPIO_BASE + 0x60u)
#define CLINT_MSIP          MMIO32(CLINT_BASE_ADDR + 0x0000u)
#define CLINT_MTIMECMP_LO   MMIO32(CLINT_BASE_ADDR + 0x4000u)
#define CLINT_MTIMECMP_HI   MMIO32(CLINT_BASE_ADDR + 0x4004u)
#define GPIO_IRQ_ID         4u
#define SPI_CTRL_OFF        0x00u
#define SPI_DIV_OFF         0x08u
#define SPI_TXDATA_OFF      0x10u
#define SPI_RXDATA_OFF      0x14u
#define SPI_INT_EN_OFF      0x18u
#define SPI_INT_STATUS_OFF  0x1Cu
#define SPI_FIFO_CMD_OFF    0x28u
#define SPI_CTRL_EN_LOOP    0x311u
#define SPI_INT_DONE        (1u << 4)
#define SPI_INT_STICKY      0x70u
#define I2C_CTRL_OFF        0x000u
#define I2C_STATUS_OFF      0x004u
#define I2C_CMD_OFF         0x008u
#define I2C_TXDATA_OFF      0x00Cu
#define I2C_SCL_LOW_OFF     0x014u
#define I2C_SCL_HIGH_OFF    0x018u
#define I2C_INT_STAT_OFF    0x01Cu
#define I2C_INT_EN_OFF      0x020u
#define I2C_ST_ACTIVE       (1u << 1)
#define I2C_INT_DONE        (1u << 0)
#define I2C_CMD_PROBE       0x0Bu
#define EEPROM_WRITE_ADDR   0xA0u
#define UART1_BASE          UART1_BASE_ADDR
#define MIE_MSIE            (1u << 3)
#define MIP_MSIP            (1u << 3)
#define MIP_MTIP            (1u << 7)
#define MIP_MEIP            (1u << 11)
#define CAUSE_MEI           0x8000000Bu
#define CAUSE_MSI           0x80000003u
#define CAUSE_MTI           0x80000007u
#define LOG_MAX             8u

volatile uint32_t g_n;
volatile uint32_t g_cause[LOG_MAX];
volatile uint32_t g_id[LOG_MAX];
volatile uint32_t g_mtval[LOG_MAX];
volatile uint32_t g_mepc[LOG_MAX];
volatile uint32_t g_mip_after[LOG_MAX];

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

static void spi_service(uint32_t base)
{
    MMIO32(base + SPI_INT_STATUS_OFF) = SPI_INT_STICKY; MMIO32(base + SPI_INT_EN_OFF) = 0u; MMIO32(base + SPI_CTRL_OFF) = 0u;
    MMIO32(base + SPI_FIFO_CMD_OFF) = 3u;
}

static void i2c_service(uint32_t base)
{
    for (uint32_t k = 0u; (k < 200000u) && (MMIO32(base + I2C_STATUS_OFF) & I2C_ST_ACTIVE); k++) { }
    MMIO32(base + I2C_INT_STAT_OFF) = 0xFu; MMIO32(base + I2C_INT_EN_OFF) = 0u;
}

static void service(uint32_t id)
{
    if (id == TIMER0_IRQ_ID) { TIMER0_CR1 = 0u; TIMER0_IMSC = 0u; TIMER0_ICR = 0xFFFFFFFFu; }
    if (id == UART0_IRQ_ID)  { (void)UART0_DR; UART0_ICR = 0x7FFu; }
    if (id == UART1_IRQ_ID)  { (void)MMIO32(UART1_BASE + 0x000u); MMIO32(UART1_BASE + 0x044u) = 0x7FFu; }
    if (id == GPIO_IRQ_ID)   { GPIO_INTR_STATE = 0xFFFFFFFFu; }
    if (id == QSPI0_IRQ_ID)  spi_service(QSPI0_BASE_ADDR);
    if (id == SPI1_IRQ_ID)   spi_service(SPI1_BASE_ADDR);
    if (id == SPI2_IRQ_ID)   spi_service(SPI2_BASE_ADDR);
    if (id == I2C0_IRQ_ID)   i2c_service(I2C0_BASE_ADDR);
    if (id == I2C1_IRQ_ID)   i2c_service(I2C1_BASE_ADDR);
    if (id == QSPI1_IRQ_ID)  spi_service(QSPI1_BASE_ADDR);
}

void trap_handler(void)
{
    uint32_t cause = CSR_READ(mcause);
    uint32_t i = g_n;
    uint32_t id = 0u;

    if (i < LOG_MAX) { g_cause[i] = cause; g_mepc[i] = CSR_READ(mepc); g_mtval[i] = CSR_READ(mtval); }
    if (cause == CAUSE_MEI) {
        id = PLIC_CLAIM_CTX0;
        service(id);
        PLIC_CLAIM_CTX0 = id;
    }
    if (cause == CAUSE_MSI) CLINT_MSIP = 0u;
    if (cause == CAUSE_MTI) { CLINT_MTIMECMP_HI = 0xFFFFFFFFu; CLINT_MTIMECMP_LO = 0xFFFFFFFFu; }
    if (i < LOG_MAX) { g_id[i] = id; g_mip_after[i] = CSR_READ(mip); }
    g_n = i + 1u;
}

static uint32_t run_until(uint32_t want)
{
    uint32_t spin = 0u;
    CSR_SET(mstatus, MSTATUS_MIE);
    while (g_n < want && spin < 20000u) spin++;
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    return g_n;
}

static void reset_log(void)
{
    uint32_t i;
    g_n = 0u;
    for (i = 0u; i < LOG_MAX; i++) { g_cause[i] = 0u; g_id[i] = 0u; g_mtval[i] = 0u; g_mepc[i] = 0u; g_mip_after[i] = 0u; }
}

static void trigger_timer0(void)
{
    TIMER0_CR1 = 0u; TIMER0_PSC = 0u; TIMER0_ARR = 100u; TIMER0_EGR = TIMER_EGR_UG;
    TIMER0_ICR = 0xFFFFFFFFu; TIMER0_IMSC = TIMER_INT_UPDATE; TIMER0_CR1 = TIMER_CR1_CEN;
}

static void trigger_spi(uint32_t base)
{
    MMIO32(base + SPI_DIV_OFF) = 2u; MMIO32(base + SPI_INT_STATUS_OFF) = SPI_INT_STICKY; MMIO32(base + SPI_INT_EN_OFF) = SPI_INT_DONE;
    MMIO32(base + SPI_TXDATA_OFF) = 0x5Au; MMIO32(base + SPI_CTRL_OFF) = SPI_CTRL_EN_LOOP;
}

static void trigger_i2c(uint32_t base)
{
    MMIO32(base + I2C_SCL_LOW_OFF) = 72u; MMIO32(base + I2C_SCL_HIGH_OFF) = 48u; MMIO32(base + I2C_CTRL_OFF) = 1u;
    MMIO32(base + I2C_INT_STAT_OFF) = 0xFu; MMIO32(base + I2C_INT_EN_OFF) = I2C_INT_DONE;
    MMIO32(base + I2C_TXDATA_OFF) = EEPROM_WRITE_ADDR; MMIO32(base + I2C_CMD_OFF) = I2C_CMD_PROBE;
}

static void trigger_gpio(void) { GPIO_INTR_ENABLE = 1u; GPIO_INTR_FORCE = 1u; }

static void uart_setup(uint32_t base)
{
    MMIO32(base + 0x030u) = 0u;
    MMIO32(base + 0x024u) = UART_IBRD; MMIO32(base + 0x028u) = UART_FBRD;
    MMIO32(base + 0x02Cu) = UART_LCRH_WLEN_8;
    MMIO32(base + 0x030u) = UART_CR_UARTEN | UART_CR_LBE | UART_CR_TXE | UART_CR_RXE;
    MMIO32(base + 0x038u) = (1u << 4);
}

static void trigger_uart1(void) { uart_setup(UART1_BASE); MMIO32(UART1_BASE + 0x000u) = 0xA5u; }

static uint32_t wait_pending_all(uint32_t mask)
{
    uint32_t i, p = 0u;
    for (i = 0u; i < 200000u; i++) { p = PLIC_PENDING_W0; if ((p & mask) == mask) break; }
    return p & mask;
}

static void quiesce(void)
{
    TIMER0_CR1 = 0u; TIMER0_IMSC = 0u; TIMER0_ICR = 0xFFFFFFFFu;
    GPIO_INTR_STATE = 0xFFFFFFFFu;
    MMIO32(UART1_BASE + 0x038u) = 0u; MMIO32(UART1_BASE + 0x044u) = 0x7FFu; (void)MMIO32(UART1_BASE);
    for (uint32_t k = 0; k < 8u; k++) { uint32_t c = PLIC_CLAIM_CTX0; if (c == 0u) break; PLIC_CLAIM_CTX0 = c; }
}

static void one_source(const char *name, uint32_t id, uint32_t expect_id)
{
    reset_log();
    bkf_printf("  %s\n", name);
    if (id == TIMER0_IRQ_ID) trigger_timer0();
    if (id == GPIO_IRQ_ID)   trigger_gpio();
    if (id == QSPI0_IRQ_ID)  trigger_spi(QSPI0_BASE_ADDR);
    if (id == SPI1_IRQ_ID)   trigger_spi(SPI1_BASE_ADDR);
    if (id == SPI2_IRQ_ID)   trigger_spi(SPI2_BASE_ADDR);
    if (id == I2C0_IRQ_ID)   trigger_i2c(I2C0_BASE_ADDR);
    if (id == I2C1_IRQ_ID)   trigger_i2c(I2C1_BASE_ADDR);
    if (id == QSPI1_IRQ_ID)  trigger_spi(QSPI1_BASE_ADDR);
    if (id == UART0_IRQ_ID) {
        uint32_t cr = UART0_CR, lcrh = UART0_LCRH;
        uart0_flush();
        UART0_LCRH = UART_LCRH_WLEN_8;
        UART0_CR = cr | UART_CR_LBE; UART0_IMSC = (1u << 4);
        UART0_DR = 0x5Au;
        run_until(1u);
        UART0_IMSC = 0u; UART0_CR = cr; UART0_LCRH = lcrh;
    }
    else run_until(1u);
    bkf_check_u32("one trap taken", g_n, 1u);
    bkf_check_u32("mcause is machine external interrupt", g_cause[0], CAUSE_MEI);
    bkf_check_u32("claim returned this source", g_id[0], expect_id);
    bkf_check_u32("mtval is 0", g_mtval[0], 0u);
    bkf_check_u32("mepc is a code address", (g_mepc[0] >= 0x80002000u) && (g_mepc[0] < 0x80040000u), 1u);
    bkf_check_u32("mip.MEIP low after claim and service", g_mip_after[0] & MIP_MEIP, 0u);
    bkf_check_u32("PLIC has nothing pending after complete", PLIC_PENDING_W0, 0u);
    bkf_check_u32("a second claim returns 0 (no duplicate)", PLIC_CLAIM_CTX0, 0u);
}

int main(void)
{
    uint32_t p, i;

    bkf_printf("\n  irq_e2e : interrupts end to end\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    CSR_WRITE(mie, 0u);
    CLINT_MTIMECMP_HI = 0xFFFFFFFFu; CLINT_MTIMECMP_LO = 0xFFFFFFFFu; CLINT_MSIP = 0u;
    PLIC_PRIORITY(TIMER0_IRQ_ID) = 2u;
    PLIC_PRIORITY(GPIO_IRQ_ID)   = 3u;
    PLIC_PRIORITY(UART1_IRQ_ID)  = 5u;
    PLIC_PRIORITY(UART0_IRQ_ID)  = 1u;
    PLIC_ENABLE_CTX0_W0 = (1u << TIMER0_IRQ_ID) | (1u << GPIO_IRQ_ID) | (1u << UART1_IRQ_ID) | (1u << UART0_IRQ_ID);
    PLIC_THRESHOLD_CTX0 = 0u;
    CSR_SET(mie, MIE_MEIE);
    quiesce();

#ifdef NEG_CONTROL
    one_source("TIMER0 (negative control: wrong expected ID)", TIMER0_IRQ_ID, TIMER0_IRQ_ID + 1u);
#else
    one_source("TIMER0", TIMER0_IRQ_ID, TIMER0_IRQ_ID);
#endif
    one_source("UART0 receive", UART0_IRQ_ID, UART0_IRQ_ID);
    one_source("GPIO INTR_FORCE", GPIO_IRQ_ID, GPIO_IRQ_ID);

    bkf_printf("  priority order\n");
    reset_log();
    trigger_timer0(); trigger_gpio(); trigger_uart1();
    p = wait_pending_all((1u << TIMER0_IRQ_ID) | (1u << GPIO_IRQ_ID) | (1u << UART1_IRQ_ID));
    bkf_check_u32("three sources pending together", p, (1u << TIMER0_IRQ_ID) | (1u << GPIO_IRQ_ID) | (1u << UART1_IRQ_ID));
    bkf_check_u32("mip.MEIP is set while pending", (CSR_READ(mip) & MIP_MEIP) != 0u, 1u);
    run_until(3u);
    bkf_check_u32("three traps", g_n, 3u);
    bkf_check_u32("first claim is the highest priority", g_id[0], UART1_IRQ_ID);
    bkf_check_u32("second claim is the middle priority", g_id[1], GPIO_IRQ_ID);
    bkf_check_u32("third claim is the lowest priority", g_id[2], TIMER0_IRQ_ID);
    bkf_check_u32("mip.MEIP still set after the first (others pending)", (g_mip_after[0] & MIP_MEIP) != 0u, 1u);
    bkf_check_u32("mip.MEIP low after the last", g_mip_after[2] & MIP_MEIP, 0u);
    quiesce();

    bkf_printf("  threshold\n");
    reset_log();
    PLIC_THRESHOLD_CTX0 = 3u;
    trigger_timer0(); trigger_gpio(); trigger_uart1();
    wait_pending_all((1u << TIMER0_IRQ_ID) | (1u << GPIO_IRQ_ID) | (1u << UART1_IRQ_ID));
    run_until(1u);
    for (i = 0u; i < 2000u; i++) { __asm__ volatile ("nop"); }
    bkf_check_u32("threshold 3: only priority 5 delivered", g_n, 1u);
    bkf_check_u32("threshold 3: it is UART1", g_id[0], UART1_IRQ_ID);
    bkf_check_u32("threshold 3: priority 3 and 2 held back, MEIP low", CSR_READ(mip) & MIP_MEIP, 0u);
    bkf_check_u32("held sources stay pending", PLIC_PENDING_W0 & ((1u << GPIO_IRQ_ID) | (1u << TIMER0_IRQ_ID)), (1u << GPIO_IRQ_ID) | (1u << TIMER0_IRQ_ID));
    PLIC_THRESHOLD_CTX0 = 2u;
    run_until(2u);
    bkf_check_u32("threshold 2: GPIO (3) delivered", g_id[1], GPIO_IRQ_ID);
    for (i = 0u; i < 2000u; i++) { __asm__ volatile ("nop"); }
    bkf_check_u32("threshold 2: TIMER0 (2) still held", g_n, 2u);
    PLIC_THRESHOLD_CTX0 = 0u;
    run_until(3u);
    bkf_check_u32("threshold 0: TIMER0 delivered", g_id[2], TIMER0_IRQ_ID);
    quiesce();

    bkf_printf("  enable and priority 0\n");
    reset_log();
    PLIC_ENABLE_CTX0_W0 = (1u << TIMER0_IRQ_ID) | (1u << UART1_IRQ_ID) | (1u << UART0_IRQ_ID);
    trigger_gpio();
    for (i = 0u; i < 2000u; i++) { __asm__ volatile ("nop"); }
    run_until(1u);
    bkf_check_u32("GPIO enable bit clear: no trap", g_n, 0u);
    bkf_check_u32("GPIO enable bit clear: MEIP low", CSR_READ(mip) & MIP_MEIP, 0u);
    PLIC_ENABLE_CTX0_W0 |= (1u << GPIO_IRQ_ID);
    run_until(1u);
    bkf_check_u32("GPIO enabled: delivered", g_id[0], GPIO_IRQ_ID);
    quiesce();
    reset_log();
    PLIC_PRIORITY(TIMER0_IRQ_ID) = 0u;
    trigger_timer0();
    for (i = 0u; i < 3000u; i++) { __asm__ volatile ("nop"); }
    run_until(1u);
    bkf_check_u32("priority 0: never delivered", g_n, 0u);
    PLIC_PRIORITY(TIMER0_IRQ_ID) = 2u;
    run_until(1u);
    bkf_check_u32("priority 2: delivered", g_id[0], TIMER0_IRQ_ID);
    quiesce();

    bkf_printf("  MSIP\n");
    reset_log();
    CSR_SET(mie, MIE_MSIE);
    CLINT_MSIP = 1u;
    for (i = 0u; i < 20u; i++) { __asm__ volatile ("nop"); }
    bkf_check_u32("MSIP=1 sets mip.MSIP", (CSR_READ(mip) & MIP_MSIP) != 0u, 1u);
    bkf_check_u32("no trap while MIE is 0", g_n, 0u);
    run_until(1u);
    bkf_check_u32("MSIP: one trap", g_n, 1u);
    bkf_check_u32("MSIP: mcause 0x80000003", g_cause[0], CAUSE_MSI);
    bkf_check_u32("MSIP: mtval 0", g_mtval[0], 0u);
    bkf_check_u32("MSIP register cleared by the handler", CLINT_MSIP & 1u, 0u);
    bkf_check_u32("mip.MSIP low after the handler", CSR_READ(mip) & MIP_MSIP, 0u);
    run_until(2u);
    bkf_check_u32("no second MSIP trap", g_n, 1u);

    bkf_printf("  MEI + MSI + MTI together\n");
    reset_log();
    CSR_SET(mie, MIE_MTIE | MIE_MSIE | MIE_MEIE);
    CLINT_MTIMECMP_HI = 0u;
    CLINT_MSIP = 1u;
    trigger_gpio();
    wait_pending_all(1u << GPIO_IRQ_ID);
    CLINT_MTIMECMP_LO = 0u;
    for (i = 0u; i < 40u; i++) { __asm__ volatile ("nop"); }
    p = CSR_READ(mip);
    bkf_check_u32("MEIP, MSIP and MTIP all pending", p & (MIP_MEIP | MIP_MSIP | MIP_MTIP), MIP_MEIP | MIP_MSIP | MIP_MTIP);
    run_until(3u);
    bkf_check_u32("three traps", g_n, 3u);
    bkf_check_u32("first: external", g_cause[0], CAUSE_MEI);
    bkf_check_u32("second: software", g_cause[1], CAUSE_MSI);
    bkf_check_u32("third: timer", g_cause[2], CAUSE_MTI);
    bkf_check_u32("GPIO claim in the first trap", g_id[0], GPIO_IRQ_ID);
    bkf_check_u32("MSI still pending during the first trap", (g_mip_after[0] & MIP_MSIP) != 0u, 1u);
    bkf_check_u32("MTI still pending during the second trap", (g_mip_after[1] & MIP_MTIP) != 0u, 1u);
    bkf_check_u32("nothing pending at the end", CSR_READ(mip) & (MIP_MEIP | MIP_MSIP | MIP_MTIP), 0u);

    bkf_printf("  SPI and I2C DONE\n");
    PLIC_PRIORITY(QSPI0_IRQ_ID) = 1u; PLIC_PRIORITY(SPI1_IRQ_ID) = 1u; PLIC_PRIORITY(SPI2_IRQ_ID) = 1u;
    PLIC_PRIORITY(I2C0_IRQ_ID) = 1u; PLIC_PRIORITY(I2C1_IRQ_ID) = 1u; PLIC_PRIORITY(QSPI1_IRQ_ID) = 1u;
    PLIC_ENABLE_CTX0_W0 = (1u << QSPI0_IRQ_ID) | (1u << SPI1_IRQ_ID) | (1u << SPI2_IRQ_ID) | (1u << I2C0_IRQ_ID) | (1u << I2C1_IRQ_ID);
    PLIC_ENABLE_CTX0_W1 = (1u << (QSPI1_IRQ_ID - 32u));
    one_source("QSPI0 DONE", QSPI0_IRQ_ID, QSPI0_IRQ_ID);
    one_source("SPI1 DONE", SPI1_IRQ_ID, SPI1_IRQ_ID);
    one_source("SPI2 DONE", SPI2_IRQ_ID, SPI2_IRQ_ID);
    one_source("I2C0 DONE", I2C0_IRQ_ID, I2C0_IRQ_ID);
    one_source("QSPI1 DONE", QSPI1_IRQ_ID, QSPI1_IRQ_ID);
#ifdef NEG_CONTROL
    one_source("I2C1 DONE (negative control: wrong expected ID)", I2C1_IRQ_ID, SPI2_IRQ_ID);
#else
    one_source("I2C1 DONE", I2C1_IRQ_ID, I2C1_IRQ_ID);
#endif

    return bkf_summary("irq_e2e");
}
