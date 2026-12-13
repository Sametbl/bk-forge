/* periph_x4.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#define UART_DR             0x000u
#define UART_FR             0x018u
#define UART_OFF_IBRD       0x024u
#define UART_OFF_FBRD       0x028u
#define UART_LCRH           0x02Cu
#define UART_CR             0x030u
#define UART_IMSC           0x038u
#define UART_MIS            0x040u
#define UART_ICR            0x044u
#define UART_RXIM           (1u << 4)

#define TIMER_CR1           0x000u
#define TIMER_IMSC          0x00Cu
#define TIMER_MIS           0x014u
#define TIMER_ICR           0x018u
#define TIMER_EGR           0x020u
#define TIMER_CNT           0x030u
#define TIMER_PSC           0x034u
#define TIMER_ARR           0x03Cu

#define PLIC_PRIO(n)        (PLIC_BASE_ADDR + 4u * (n))
#define PLIC_PENDING        (PLIC_BASE_ADDR + 0x1000u)
#define PLIC_ENABLE_M       (PLIC_BASE_ADDR + 0x2000u)
#define PLIC_THRESHOLD_M    (PLIC_BASE_ADDR + 0x200000u)
#define PLIC_CLAIM_M        (PLIC_BASE_ADDR + 0x200004u)

static const uint32_t uart_base[4]  = { UART0_BASE_ADDR,  UART1_BASE_ADDR,  UART2_BASE_ADDR,  UART3_BASE_ADDR  };
static const uint32_t uart_irq[4]   = { UART0_IRQ_ID,     UART1_IRQ_ID,     UART2_IRQ_ID,     UART3_IRQ_ID     };
static const uint32_t timer_base[4] = { TIMER0_BASE_ADDR, TIMER1_BASE_ADDR, TIMER2_BASE_ADDR, TIMER3_BASE_ADDR };
static const uint32_t timer_irq[4]  = { TIMER0_IRQ_ID,    TIMER1_IRQ_ID,    TIMER2_IRQ_ID,    TIMER3_IRQ_ID    };

static uint32_t wait_pending(uint32_t limit)
{
    for (uint32_t i = 0; i < limit; i++) {
        uint32_t pending = P32(PLIC_PENDING);
        if (pending != 0u) return pending;
    }
    return 0u;
}

static void claim_and_complete(const char *what, uint32_t id)
{
    bkf_check_u32(what, P32(PLIC_CLAIM_M), id);
    P32(PLIC_CLAIM_M) = id;
}

static void test_uart0_quiet(void)
{
    bkf_printf("  UART0 (console, no loopback)\n");
    bkf_check_u32("UART0 IBRD reads back what the console set", P32(UART0_BASE_ADDR + UART_OFF_IBRD), UART_IBRD);
    bkf_check_u32("UART0 is enabled with TX and RX", P32(UART0_BASE_ADDR + UART_CR) & (UART_CR_UARTEN | UART_CR_TXE | UART_CR_RXE | UART_CR_LBE), UART_CR_UARTEN | UART_CR_TXE | UART_CR_RXE);
    bkf_check_u32("UART0 masked interrupt status is clear", P32(UART0_BASE_ADDR + UART_MIS), 0u);
    bkf_check_u32("UART0 source is not pending", (P32(PLIC_PENDING) >> UART0_IRQ_ID) & 1u, 0u);
}

static void test_uart(uint32_t n)
{
    uint32_t base = uart_base[n];
    uint32_t id   = uart_irq[n];
    static const uint8_t pattern[3] = { 0x5Au, 0xA5u, 0x3Cu };

    bkf_printf("  UART%u\n", n);
    P32(base + UART_CR)       = 0u;
    P32(base + UART_OFF_IBRD) = UART_IBRD;
    P32(base + UART_OFF_FBRD) = UART_FBRD;
    P32(base + UART_LCRH)     = UART_LCRH_WLEN_8;
    P32(base + UART_CR)       = UART_CR_UARTEN | UART_CR_LBE | UART_CR_TXE | UART_CR_RXE;
    P32(base + UART_IMSC)     = UART_RXIM;

    for (uint32_t i = 0; i < 3u; i++) {
        P32(base + UART_DR) = pattern[i];
        bkf_check_u32("only this UART's source is pending", wait_pending(100000u), 1u << id);
        bkf_check_u32("MIS shows the receive interrupt", P32(base + UART_MIS) & UART_RXIM, UART_RXIM);
        bkf_check_u32("received byte equals sent byte", P32(base + UART_DR) & 0xFFu, pattern[i]);
        P32(base + UART_ICR) = 0x7FFu;
        claim_and_complete("claim returns this UART", id);
        bkf_check_u32("nothing pending afterwards", P32(PLIC_PENDING), 0u);
    }
    P32(base + UART_IMSC) = 0u;
    P32(base + UART_CR)   = 0u;
}

static const char *const timer_mis_msg[4] = { "TIMER0 MIS shows the update event", "TIMER1 MIS shows the update event", "TIMER2 MIS shows the update event", "TIMER3 MIS shows the update event" };
static const char *const timer_cnt_msg[4] = { "TIMER0 counter is inside the period", "TIMER1 counter is inside the period", "TIMER2 counter is inside the period", "TIMER3 counter is inside the period" };

static void test_timer(uint32_t n)
{
    uint32_t base = timer_base[n];
    uint32_t id   = timer_irq[n];

    bkf_printf("  TIMER%u\n", n);
    P32(base + TIMER_CR1)  = 0u;
    P32(base + TIMER_PSC)  = 0u;
    P32(base + TIMER_ARR)  = 100u;
    P32(base + TIMER_EGR)  = TIMER_EGR_UG;
    P32(base + TIMER_ICR)  = 0xFFFFFFFFu;
    P32(base + TIMER_IMSC) = TIMER_INT_UPDATE;
    P32(base + TIMER_CR1)  = TIMER_CR1_CEN;

    bkf_check_u32("only this timer's source is pending", wait_pending(100000u), 1u << id);
    bkf_check_u32(timer_mis_msg[n], P32(base + TIMER_MIS) & TIMER_INT_UPDATE, TIMER_INT_UPDATE);
    bkf_check_u32(timer_cnt_msg[n], P32(base + TIMER_CNT) <= 100u, 1u);
    P32(base + TIMER_CR1)  = 0u;
    P32(base + TIMER_IMSC) = 0u;
    P32(base + TIMER_ICR)  = 0xFFFFFFFFu;
    claim_and_complete("claim returns this timer", id);
    bkf_check_u32("nothing pending afterwards", P32(PLIC_PENDING), 0u);
}

int main(void)
{
    uint32_t enable = 0u;

    bkf_printf("\n  periph_x4 : four UARTs and four timers\n");
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, 1u << 3);

    for (uint32_t n = 0; n < 4u; n++) {
        P32(PLIC_PRIO(uart_irq[n]))  = 1u;
        P32(PLIC_PRIO(timer_irq[n])) = 1u;
        enable |= (1u << uart_irq[n]) | (1u << timer_irq[n]);
    }
    P32(PLIC_ENABLE_M)    = enable;
    P32(PLIC_THRESHOLD_M) = 0u;

    test_uart0_quiet();
    for (uint32_t n = 1; n < 4u; n++) test_uart(n);
    for (uint32_t n = 0; n < 4u; n++) test_timer(n);

    return bkf_summary("periph_x4");
}
