/* bkf_soc.h : BK-Forge SoC test support */
#ifndef BKF_SOC_H
#define BKF_SOC_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SOC_IMEM_BASE_ADDR      (0x00000000u)
#define SOC_IMEM_ADDR_SPAN      (0x00200000u)
#define SOC_DMEM_BASE_ADDR      (0x80000000u)
#define SOC_DMEM_ADDR_SPAN      (0x00100000u)

#define SOC_PERIPH_BASE_ADDR    (0x10000000u)

#define PLIC_BASE_ADDR          (0x18000000u)
#define CLINT_BASE_ADDR         (0x18400000u)
#define UART0_BASE_ADDR         (0x19000000u)
#define UART1_BASE_ADDR         (0x19010000u)
#define UART2_BASE_ADDR         (0x19020000u)
#define UART3_BASE_ADDR         (0x19030000u)
#define TIMER0_BASE_ADDR        (0x19100000u)
#define TIMER1_BASE_ADDR        (0x19110000u)
#define TIMER2_BASE_ADDR        (0x19120000u)
#define TIMER3_BASE_ADDR        (0x19130000u)
#define QSPI0_BASE_ADDR         (0x19200000u)
#define SPI0_BASE_ADDR          QSPI0_BASE_ADDR
#define SPI1_BASE_ADDR          (0x19210000u)
#define SPI2_BASE_ADDR          (0x19220000u)
#define QSPI1_BASE_ADDR         (0x19230000u)
#define VID_BASE_ADDR           (0x19240000u)
#define GDMA_BASE_ADDR          (0x19250000u)
#define I2C0_BASE_ADDR          (0x19300000u)
#define I2C1_BASE_ADDR          (0x19310000u)
#define SYSCTL_BASE_ADDR        (0x19600000u)
#define CRC_BASE_ADDR           (0x19700000u)

#define UART0_IRQ_ID            (2u)
#define TIMER0_IRQ_ID           (3u)
#define UART1_IRQ_ID            (5u)
#define UART2_IRQ_ID            (6u)
#define UART3_IRQ_ID            (7u)
#define TIMER1_IRQ_ID           (8u)
#define TIMER2_IRQ_ID           (9u)
#define TIMER3_IRQ_ID           (10u)
#define QSPI0_IRQ_ID            (11u)
#define SPI0_IRQ_ID             QSPI0_IRQ_ID
#define I2C0_IRQ_ID             (12u)
#define SPI1_IRQ_ID             (13u)
#define SPI2_IRQ_ID             (14u)
#define I2C1_IRQ_ID             (15u)
#define SYSCTL_IRQ_ID           (32u)
#define VID_IRQ_ID              (34u)
#define GDMA_IRQ_ID             (35u)
#define QSPI1_IRQ_ID            (33u)

#define MMIO32(a)               (*(volatile uint32_t *)(uintptr_t)(a))
#ifndef MMIO16
#define MMIO16(a)               (*(volatile uint16_t *)(uintptr_t)(a))
#endif
#ifndef MMIO8
#define MMIO8(a)                (*(volatile uint8_t *)(uintptr_t)(a))
#endif

#define UART0_DR                MMIO32(UART0_BASE_ADDR + 0x000u)
#define UART0_RSR               MMIO32(UART0_BASE_ADDR + 0x004u)
#define UART0_FR                MMIO32(UART0_BASE_ADDR + 0x018u)
#define UART0_IBRD              MMIO32(UART0_BASE_ADDR + 0x024u)
#define UART0_FBRD              MMIO32(UART0_BASE_ADDR + 0x028u)
#define UART0_LCRH              MMIO32(UART0_BASE_ADDR + 0x02Cu)
#define UART0_CR                MMIO32(UART0_BASE_ADDR + 0x030u)
#define UART0_IFLS              MMIO32(UART0_BASE_ADDR + 0x034u)
#define UART0_IMSC              MMIO32(UART0_BASE_ADDR + 0x038u)
#define UART0_RIS               MMIO32(UART0_BASE_ADDR + 0x03Cu)
#define UART0_MIS               MMIO32(UART0_BASE_ADDR + 0x040u)
#define UART0_ICR               MMIO32(UART0_BASE_ADDR + 0x044u)

#define UART_FR_CTS             (1u <<  0)
#define UART_FR_BUSY            (1u <<  3)
#define UART_FR_RXFE            (1u <<  4)
#define UART_FR_TXFF            (1u <<  5)
#define UART_FR_RXFF            (1u <<  6)
#define UART_FR_TXFE            (1u <<  7)

#define UART_CR_UARTEN          (1u <<  0)
#define UART_CR_LBE             (1u <<  7)
#define UART_CR_TXE             (1u <<  8)
#define UART_CR_RXE             (1u <<  9)
#define UART_CR_RTS             (1u << 11)
#define UART_CR_RTSEN           (1u << 14)
#define UART_CR_CTSEN           (1u << 15)

#define UART_LCRH_BRK           (1u <<  0)
#define UART_LCRH_PEN           (1u <<  1)
#define UART_LCRH_EPS           (1u <<  2)
#define UART_LCRH_STP2          (1u <<  3)
#define UART_LCRH_FEN           (1u <<  4)
#define UART_LCRH_WLEN_8        (3u <<  5)
#define UART_LCRH_SPS           (1u <<  7)
#define UART_LCRH_WLEN9         (1u <<  8)

#ifndef UART_IBRD
#define UART_IBRD               (1u)
#endif
#ifndef UART_FBRD
#define UART_FBRD               (0u)
#endif

#define TIMER0_CR1              MMIO32(TIMER0_BASE_ADDR + 0x000u)
#define TIMER0_CR2              MMIO32(TIMER0_BASE_ADDR + 0x004u)
#define TIMER0_SMCR             MMIO32(TIMER0_BASE_ADDR + 0x008u)
#define TIMER0_IMSC             MMIO32(TIMER0_BASE_ADDR + 0x00Cu)
#define TIMER0_RIS              MMIO32(TIMER0_BASE_ADDR + 0x010u)
#define TIMER0_MIS              MMIO32(TIMER0_BASE_ADDR + 0x014u)
#define TIMER0_ICR              MMIO32(TIMER0_BASE_ADDR + 0x018u)
#define TIMER0_ISR              MMIO32(TIMER0_BASE_ADDR + 0x01Cu)
#define TIMER0_EGR              MMIO32(TIMER0_BASE_ADDR + 0x020u)
#define TIMER0_CCMR0            MMIO32(TIMER0_BASE_ADDR + 0x024u)
#define TIMER0_CCMR1            MMIO32(TIMER0_BASE_ADDR + 0x028u)
#define TIMER0_CCER             MMIO32(TIMER0_BASE_ADDR + 0x02Cu)
#define TIMER0_CNT              MMIO32(TIMER0_BASE_ADDR + 0x030u)
#define TIMER0_PSC              MMIO32(TIMER0_BASE_ADDR + 0x034u)
#define TIMER0_PSCF             MMIO32(TIMER0_BASE_ADDR + 0x038u)
#define TIMER0_ARR              MMIO32(TIMER0_BASE_ADDR + 0x03Cu)
#define TIMER0_RCR              MMIO32(TIMER0_BASE_ADDR + 0x040u)
#define TIMER0_CCR0             MMIO32(TIMER0_BASE_ADDR + 0x044u)
#define TIMER0_CCR1             MMIO32(TIMER0_BASE_ADDR + 0x048u)
#define TIMER0_CCR2             MMIO32(TIMER0_BASE_ADDR + 0x04Cu)
#define TIMER0_CCR3             MMIO32(TIMER0_BASE_ADDR + 0x050u)
#define TIMER0_STAT             MMIO32(TIMER0_BASE_ADDR + 0x05Cu)

#define TIMER_CR1_CEN           (1u <<  0)
#define TIMER_CR1_UDIS          (1u <<  1)
#define TIMER_CR1_URS           (1u <<  2)
#define TIMER_CR1_OPM           (1u <<  3)
#define TIMER_CR1_DIR_DOWN      (1u <<  4)
#define TIMER_CR1_ARPE          (1u <<  7)

#define TIMER_EGR_UG            (1u <<  0)

#define TIMER_INT_UPDATE        (1u <<  0)
#define TIMER_INT_TRIGGER       (1u <<  1)
#define TIMER_INT_BREAK         (1u <<  2)
#define TIMER_INT_OVF           (1u <<  3)
#define TIMER_INT_UNF           (1u <<  4)
#define TIMER_INT_CC0           (1u <<  8)
#define TIMER_INT_CC1           (1u <<  9)
#define TIMER_INT_CC2           (1u << 10)
#define TIMER_INT_CC3           (1u << 11)

#define SYSCTL_RESET_CAUSE      MMIO32(SYSCTL_BASE_ADDR + 0x000u)
#define SYSCTL_SOFT_RESET       MMIO32(SYSCTL_BASE_ADDR + 0x004u)
#define SYSCTL_WDOG_CTRL        MMIO32(SYSCTL_BASE_ADDR + 0x010u)
#define SYSCTL_WDOG_LOCK        MMIO32(SYSCTL_BASE_ADDR + 0x014u)
#define SYSCTL_WDOG_BARK        MMIO32(SYSCTL_BASE_ADDR + 0x018u)
#define SYSCTL_WDOG_BITE        MMIO32(SYSCTL_BASE_ADDR + 0x01Cu)
#define SYSCTL_WDOG_PET         MMIO32(SYSCTL_BASE_ADDR + 0x020u)
#define SYSCTL_WDOG_COUNT       MMIO32(SYSCTL_BASE_ADDR + 0x024u)
#define SYSCTL_WDOG_STATUS      MMIO32(SYSCTL_BASE_ADDR + 0x028u)
#define SYSCTL_WDOG_PRESCALE    MMIO32(SYSCTL_BASE_ADDR + 0x02Cu)
#define SYSCTL_CLK_FREQ        MMIO32(SYSCTL_BASE_ADDR + 0x030u)
#define SYSCTL_WDOG_PET_KEY     (0xFEEDC0DEu)
#define SYSCTL_CAUSE_POR        (1u << 0)
#define SYSCTL_CAUSE_WDOG       (1u << 1)
#define SYSCTL_CAUSE_NDM        (1u << 2)
#define SYSCTL_CAUSE_SW         (1u << 3)
#define SYSCTL_WDOG_ENABLE      (1u << 0)
#define SYSCTL_WDOG_BARK_IE     (1u << 1)
#define SYSCTL_WDOG_DEBUG_FREEZE (1u << 2)
#define SYSCTL_WDOG_TICK_SEL    (1u << 3)

#define CRC_CTRL                MMIO32(CRC_BASE_ADDR + 0x00u)
#define CRC_INIT                MMIO32(CRC_BASE_ADDR + 0x04u)
#define CRC_POLY                MMIO32(CRC_BASE_ADDR + 0x08u)
#define CRC_XOROUT              MMIO32(CRC_BASE_ADDR + 0x0Cu)
#define CRC_DATA                MMIO32(CRC_BASE_ADDR + 0x10u)
#define CRC_DATA8               MMIO8(CRC_BASE_ADDR + 0x10u)
#define CRC_DATA16              MMIO16(CRC_BASE_ADDR + 0x10u)
#define CRC_VALUE               MMIO32(CRC_BASE_ADDR + 0x14u)
#define CRC_CTRL_RESET          (1u << 0)
#define CRC_CTRL_SIZE_32        (0u << 1)
#define CRC_CTRL_SIZE_16        (1u << 1)
#define CRC_CTRL_SIZE_8         (2u << 1)
#define CRC_CTRL_SIZE_7         (3u << 1)
#define CRC_CTRL_REV_IN         (1u << 3)
#define CRC_CTRL_REV_OUT        (1u << 4)
#define CRC_CTRL_BUSY           (1u << 8)

#define GDMA_GLOBAL             MMIO32(GDMA_BASE_ADDR + 0x000u)
#define GDMA_IRQ_STATUS         MMIO32(GDMA_BASE_ADDR + 0x004u)
#define GDMA_IRQ_ENABLE         MMIO32(GDMA_BASE_ADDR + 0x008u)
#define GDMA_ID                 MMIO32(GDMA_BASE_ADDR + 0x00Cu)
#define GDMA_CONFIG             MMIO32(GDMA_BASE_ADDR + 0x010u)
#define GDMA_OWNERSHIP          MMIO32(GDMA_BASE_ADDR + 0x014u)
#define GDMA_CH_BASE(n)         (GDMA_BASE_ADDR + 0x100u + (0x40u * (n)))
#define GDMA_CH_CTRL(n)         MMIO32(GDMA_CH_BASE(n) + 0x00u)
#define GDMA_CH_SRC(n)          MMIO32(GDMA_CH_BASE(n) + 0x04u)
#define GDMA_CH_DST(n)          MMIO32(GDMA_CH_BASE(n) + 0x08u)
#define GDMA_CH_COUNT(n)        MMIO32(GDMA_CH_BASE(n) + 0x0Cu)
#define GDMA_CH_RESIDUAL(n)     MMIO32(GDMA_CH_BASE(n) + 0x10u)
#define GDMA_CH_STATUS(n)       MMIO32(GDMA_CH_BASE(n) + 0x14u)
#define GDMA_CH_COMMAND(n)      MMIO32(GDMA_CH_BASE(n) + 0x18u)

#define PLIC_PRIORITY(id)       MMIO32(PLIC_BASE_ADDR + 0x000000u + 4u*(id))
#define PLIC_PENDING_W0         MMIO32(PLIC_BASE_ADDR + 0x001000u)
#define PLIC_PENDING_W1         MMIO32(PLIC_BASE_ADDR + 0x001004u)
#define PLIC_TEST_W0            MMIO32(PLIC_BASE_ADDR + 0x001800u)
#define PLIC_TEST_W1            MMIO32(PLIC_BASE_ADDR + 0x001804u)
#define PLIC_ENABLE_CTX0_W0     MMIO32(PLIC_BASE_ADDR + 0x002000u)
#define PLIC_ENABLE_CTX0_W1     MMIO32(PLIC_BASE_ADDR + 0x002004u)
#define PLIC_THRESHOLD_CTX0     MMIO32(PLIC_BASE_ADDR + 0x200000u)
#define PLIC_CLAIM_CTX0         MMIO32(PLIC_BASE_ADDR + 0x200004u)

#define SIM_HALT_ADDR           ((volatile uint32_t *)0x1000FFF0u)

#define SIM_STAT_ADDR           ((volatile uint32_t *)0x1000FFE8u)

#define SIM_QSPI_ADDR           ((volatile uint32_t *)0x1000FFB0u)
#define SIM_HALT_MAGIC          (0x000000AAu)

#ifndef CLOCK_FREQ_HZ
#define CLOCK_FREQ_HZ           (500000000u)
#endif

#ifndef BKF_ARCH_STR
#define BKF_ARCH_STR           "rv32 (-march not passed)"
#endif
#ifndef BKF_OPT_STR
#define BKF_OPT_STR            "(-O not passed)"
#endif

#define MSTATUS_MIE             (1u << 3)
#define MIE_MEIE                (1u << 11)
#define MIE_MTIE                (1u <<  7)

#define C_RESET                 "\033[0m"
#define C_RED                   "\033[1;31m"
#define C_GREEN                 "\033[1;32m"
#define C_YELLOW                "\033[1;33m"
#define C_BLUE                  "\033[1;34m"
#define C_MAGENTA               "\033[1;35m"
#define C_CYAN                  "\033[1;36m"

#define CSR_READ(csr)                                                   \
    ({ uint32_t __v;                                                    \
       __asm__ volatile ("csrr %0, " #csr : "=r"(__v));                 \
       __v; })

#define CSR_WRITE(csr, val)                                             \
    do { __asm__ volatile ("csrw " #csr ", %0" :: "r"((uint32_t)(val))); } while (0)

#define CSR_SET(csr, val)                                               \
    do { __asm__ volatile ("csrs " #csr ", %0" :: "r"((uint32_t)(val))); } while (0)

#define CSR_CLEAR(csr, val)                                             \
    do { __asm__ volatile ("csrc " #csr ", %0" :: "r"((uint32_t)(val))); } while (0)

uint64_t bkf_rd_cycle(void);
uint64_t bkf_rd_instret(void);

void     bkf_platform_init(void);

void     uart0_init(void);
void     uart0_putc(char c);
void     uart0_puts(const char *s);
void     uart0_flush(void);

void     timer0_init(void);
uint64_t timer0_ticks(void);

void     bkf_halt(void) __attribute__((noreturn));

typedef struct {
    uint64_t ticks;
    uint64_t cycles;
    uint64_t instret;
} bkf_stamp_t;

void     bkf_tic(bkf_stamp_t *s);
void     bkf_toc(bkf_stamp_t *s);
void     bkf_report_time(const char *what, const bkf_stamp_t *delta);

extern uint32_t bkf_checks;
extern uint32_t bkf_errors;

void     bkf_banner(const char *test_name);
int      bkf_check_u32(const char *what, uint32_t got, uint32_t exp);
int      bkf_check_u64(const char *what, uint64_t got, uint64_t exp);
int      bkf_check_i32(const char *what, int32_t  got, int32_t  exp);

int      bkf_check_f32_bits(const char *what, float  got, uint32_t exp_bits);
int      bkf_check_f64_bits(const char *what, double got, uint64_t exp_bits);

int      bkf_check_f32(const char *what, float  got, float  exp, float  tol);
int      bkf_check_f64(const char *what, double got, double exp, double tol);
int      bkf_summary(const char *test_name);

uint32_t bkf_f32_bits(float  x);
uint64_t bkf_f64_bits(double x);
float    bkf_bits_f32(uint32_t b);
double   bkf_bits_f64(uint64_t b);

#ifdef __cplusplus
}
#endif

#endif
