/* irq_level.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define PAD_IN              MMIO32(0x1000FFC0u)
#define GPIO_BASE           0x19500000u
#define GPIO_INPUT_FILTER   MMIO32(GPIO_BASE + 0x28u)
#define GPIO_INTR_STATE     MMIO32(GPIO_BASE + 0x40u)
#define GPIO_INTR_ENABLE    MMIO32(GPIO_BASE + 0x44u)
#define GPIO_INTR_RISING    MMIO32(GPIO_BASE + 0x50u)
#define GPIO_INTR_FALLING   MMIO32(GPIO_BASE + 0x54u)
#define GPIO_IRQ_ID         4u
#define UART_DR             0x000u
#define UART_FR             0x018u
#define UART_IBRD_OFF       0x024u
#define UART_FBRD_OFF       0x028u
#define UART_LCRH_OFF       0x02Cu
#define UART_CR_OFF         0x030u
#define UART_IMSC_OFF       0x038u
#define UART_ICR_OFF        0x044u
#define UART_RXIM           (1u << 4)
#define TIMER_CR1_OFF       0x000u
#define TIMER_IMSC_OFF      0x00Cu
#define TIMER_RIS_OFF       0x010u
#define TIMER_ICR_OFF       0x018u
#define TIMER_EGR_OFF       0x020u
#define TIMER_PSC_OFF       0x034u
#define TIMER_ARR_OFF       0x03Cu

static const uint32_t uart_base[4]  = { UART0_BASE_ADDR,  UART1_BASE_ADDR,  UART2_BASE_ADDR,  UART3_BASE_ADDR  };
static const uint32_t uart_irq[4]   = { UART0_IRQ_ID,     UART1_IRQ_ID,     UART2_IRQ_ID,     UART3_IRQ_ID     };
static const uint32_t timer_base[4] = { TIMER0_BASE_ADDR, TIMER1_BASE_ADDR, TIMER2_BASE_ADDR, TIMER3_BASE_ADDR };
static const uint32_t timer_irq[4]  = { TIMER0_IRQ_ID,    TIMER1_IRQ_ID,    TIMER2_IRQ_ID,    TIMER3_IRQ_ID    };

typedef struct {
    uint32_t pend1;
    uint32_t pend_all;
    uint32_t claim1;
    uint32_t pend_claimed;
    uint32_t pend2;
    uint32_t claim2;
    uint32_t data;
    uint32_t pend3;
    uint32_t claim3;
} level_t;

static uint32_t wait_pending(uint32_t mask)
{
    uint32_t p = 0u;
    for (uint32_t i = 0u; i < 200000u; i++) { p = PLIC_PENDING_W0; if ((p & mask) == mask) break; }
    return p;
}

static uint32_t drain(void)
{
    uint32_t n = 0u;
    for (uint32_t k = 0u; k < 8u; k++) { uint32_t c = PLIC_CLAIM_CTX0; if (c == 0u) break; PLIC_CLAIM_CTX0 = c; n++; }
    return n;
}

static void delay(uint32_t n) { for (volatile uint32_t i = 0u; i < n; i++) { } }

static void uart_level(uint32_t n, level_t *r)
{
    uint32_t base = uart_base[n], id = uart_irq[n], mask = 1u << id;
    uint32_t cr = MMIO32(base + UART_CR_OFF), lcrh = MMIO32(base + UART_LCRH_OFF);

    if (n == 0u) uart0_flush();
    MMIO32(base + UART_CR_OFF) = 0u;
    if (n != 0u) { MMIO32(base + UART_IBRD_OFF) = UART_IBRD; MMIO32(base + UART_FBRD_OFF) = UART_FBRD; }
    MMIO32(base + UART_LCRH_OFF) = UART_LCRH_WLEN_8;
    MMIO32(base + UART_CR_OFF)   = (n == 0u) ? (cr | UART_CR_LBE) : (UART_CR_UARTEN | UART_CR_LBE | UART_CR_TXE | UART_CR_RXE);
    MMIO32(base + UART_ICR_OFF)  = 0x7FFu;
    MMIO32(base + UART_IMSC_OFF) = UART_RXIM;
    MMIO32(base + UART_DR)       = 0x5Au;
    r->pend_all     = wait_pending(mask);
    r->pend1        = r->pend_all & mask;
    r->claim1       = PLIC_CLAIM_CTX0;
    r->pend_claimed = PLIC_PENDING_W0 & mask;
    PLIC_CLAIM_CTX0 = r->claim1;
    r->pend2        = wait_pending(mask) & mask;
    r->claim2       = PLIC_CLAIM_CTX0;
    r->data         = MMIO32(base + UART_DR) & 0xFFu;
    MMIO32(base + UART_ICR_OFF) = 0x7FFu;
    PLIC_CLAIM_CTX0 = r->claim2;
    r->pend3        = PLIC_PENDING_W0;
    r->claim3       = PLIC_CLAIM_CTX0;
    MMIO32(base + UART_IMSC_OFF) = 0u;
    MMIO32(base + UART_CR_OFF)   = 0u;
    MMIO32(base + UART_LCRH_OFF) = lcrh;
    MMIO32(base + UART_CR_OFF)   = (n == 0u) ? cr : 0u;
}

static void uart_report(uint32_t n, const level_t *r)
{
    uint32_t id = uart_irq[n];
    uint32_t expect = id;
#ifdef NEG_CONTROL
    if (n == 1u) expect = id + 1u;
#endif
    bkf_printf("  UART%u (PLIC ID %u)\n", n, id);
    bkf_check_u32("only this source is pending after the character", r->pend_all, 1u << id);
    bkf_check_u32("claim returns this source", r->claim1, expect);
    bkf_check_u32("pending drops while the source is claimed", r->pend_claimed, 0u);
    bkf_check_u32("complete with the RX character still there: pending again (level)", r->pend2, 1u << id);
    bkf_check_u32("second claim returns the same ID: no lost interrupt", r->claim2, id);
    bkf_check_u32("the character is intact", r->data, 0x5Au);
    bkf_check_u32("character read, RXIC cleared, complete: nothing pending", r->pend3, 0u);
    bkf_check_u32("next claim returns 0", r->claim3, 0u);
}

static void timer_storm(uint32_t n)
{
    uint32_t base = timer_base[n], id = timer_irq[n], mask = 1u << id, p, c, k, again;

    bkf_printf("  TIMER%u (PLIC ID %u), ARR = 0\n", n, id);
    MMIO32(base + TIMER_CR1_OFF) = 0u; MMIO32(base + TIMER_PSC_OFF) = 0u; MMIO32(base + TIMER_ARR_OFF) = 0u;
    MMIO32(base + TIMER_EGR_OFF) = TIMER_EGR_UG; MMIO32(base + TIMER_ICR_OFF) = 0xFFFFFFFFu;
    drain();
    MMIO32(base + TIMER_IMSC_OFF) = TIMER_INT_UPDATE; MMIO32(base + TIMER_CR1_OFF) = TIMER_CR1_CEN;
    p = wait_pending(mask);
    bkf_check_u32("update every clock: only this source pending", p, mask);
    c = PLIC_CLAIM_CTX0;
    bkf_check_u32("claim returns this timer", c, id);
    PLIC_CLAIM_CTX0 = c;
    bkf_check_u32("complete without clearing: pending again", wait_pending(mask) & mask, mask);
    c = PLIC_CLAIM_CTX0; PLIC_CLAIM_CTX0 = c;
    bkf_check_u32("  and the next claim is the same timer", c, id);
    MMIO32(base + TIMER_ICR_OFF) = TIMER_INT_UPDATE;
    delay(4u);
    bkf_check_u32("RIS cleared while running: the next event sets it again (set wins)", MMIO32(base + TIMER_RIS_OFF) & TIMER_INT_UPDATE, TIMER_INT_UPDATE);
    c = PLIC_CLAIM_CTX0; if (c != 0u) PLIC_CLAIM_CTX0 = c;
    bkf_check_u32("  the PLIC shows it pending again after that clear and complete", wait_pending(mask) & mask, mask);
    MMIO32(base + TIMER_CR1_OFF) = 0u;
    MMIO32(base + TIMER_ICR_OFF) = 0xFFFFFFFFu;
    k = drain();
    bkf_check_u32("timer stopped, RIS cleared: at most one latched claim", k <= 1u, 1u);
    delay(3000u);
    again = PLIC_PENDING_W0;
    bkf_check_u32("  nothing pending 3000 loops later", again, 0u);
    bkf_check_u32("  RIS stays clear", MMIO32(base + TIMER_RIS_OFF) & TIMER_INT_UPDATE, 0u);
    MMIO32(base + TIMER_IMSC_OFF) = 0u;
}

static void gpio_edge(uint32_t rising)
{
    uint32_t p, c;

    bkf_printf("  GPIO pin %s edge\n", rising ? "rising" : "falling");
    GPIO_INTR_STATE = 0xFFFFFFFFu; drain();
    GPIO_INTR_RISING = rising ? (1u << 5) : 0u; GPIO_INTR_FALLING = rising ? 0u : (1u << 5);
    GPIO_INTR_ENABLE = (1u << 5);
    PAD_IN = rising ? 0u : (1u << 5);
    delay(50u);
    GPIO_INTR_STATE = 0xFFFFFFFFu; drain();
    PAD_IN = rising ? (1u << 5) : 0u;
    p = wait_pending(1u << GPIO_IRQ_ID);
    bkf_check_u32("pin edge: exactly PLIC source 4 is pending (not shared)", p, 1u << GPIO_IRQ_ID);
    bkf_check_u32("  INTR_STATE shows pin 5", GPIO_INTR_STATE & (1u << 5), 1u << 5);
    c = PLIC_CLAIM_CTX0;
    bkf_check_u32("  claim returns 4", c, GPIO_IRQ_ID);
    PLIC_CLAIM_CTX0 = c;
    bkf_check_u32("  complete with INTR_STATE still set: pending again (level)", wait_pending(1u << GPIO_IRQ_ID), 1u << GPIO_IRQ_ID);
    c = PLIC_CLAIM_CTX0;
    bkf_check_u32("  second claim returns 4", c, GPIO_IRQ_ID);
    GPIO_INTR_STATE = (1u << 5);
    PLIC_CLAIM_CTX0 = c;
    bkf_check_u32("  INTR_STATE cleared, complete: nothing pending", PLIC_PENDING_W0, 0u);
    bkf_check_u32("  next claim returns 0", PLIC_CLAIM_CTX0, 0u);
    GPIO_INTR_ENABLE = 0u; GPIO_INTR_RISING = 0u; GPIO_INTR_FALLING = 0u; GPIO_INTR_STATE = 0xFFFFFFFFu;
}

int main(void)
{
    static level_t res[4];
    uint32_t n, enable = 0u;

    bkf_printf("\n  irq_level : device interrupts are levels at the PLIC\n");
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    for (n = 0u; n < 4u; n++) {
        PLIC_PRIORITY(uart_irq[n]) = 1u; PLIC_PRIORITY(timer_irq[n]) = 1u;
        enable |= (1u << uart_irq[n]) | (1u << timer_irq[n]);
    }
    PLIC_PRIORITY(GPIO_IRQ_ID) = 1u; enable |= (1u << GPIO_IRQ_ID);
    PLIC_ENABLE_CTX0_W0 = enable;
    PLIC_THRESHOLD_CTX0 = 0u;
    drain();

    uart_level(0u, &res[0]);
    for (n = 1u; n < 4u; n++) uart_level(n, &res[n]);
    for (n = 0u; n < 4u; n++) uart_report(n, &res[n]);
    for (n = 0u; n < 4u; n++) timer_storm(n);
    GPIO_INPUT_FILTER = 0u;
    gpio_edge(1u);
    gpio_edge(0u);

    return bkf_summary("irq_level");
}
