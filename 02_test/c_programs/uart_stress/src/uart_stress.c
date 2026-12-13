/* uart_stress.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define N               160u
#define ITER_LIMIT      400000u
#define ARR_WORDS       16384u

#define UART_DR         0x000u
#define UART_FR         0x018u
#define UART_IBRD_OFF   0x024u
#define UART_FBRD_OFF   0x028u
#define UART_LCRH_OFF   0x02Cu
#define UART_CR_OFF     0x030u
#define UART_RIS_OFF    0x03Cu
#define UART_ICR_OFF    0x044u

static volatile uint32_t walk[ARR_WORDS];
static const uint32_t uart_base[4] = { UART0_BASE_ADDR, UART1_BASE_ADDR, UART2_BASE_ADDR, UART3_BASE_ADDR };

static uint32_t sent[4], got[4], bad[4], ris[4];

static uint8_t send_char(uint32_t n, uint32_t k)
{
    return (uint8_t)((n * 37u) + (k * 5u) + 1u);
}

static uint8_t expect_char(uint32_t n, uint32_t k)
{
    uint8_t v = send_char(n, k);
#ifdef NEG_CONTROL
    if ((n == 2u) && (k == 100u)) v ^= 1u;
#endif
    return v;
}

int main(void)
{
    uint32_t n, i, idx = 0u, sum = 0u, iter = 0u, done;
    uint32_t cr0, lcrh0, ibrd0, fbrd0;

    bkf_printf("\n  uart_stress : four UARTs in loopback with the caches busy\n");
    for (i = 0u; i < ARR_WORDS; i++) walk[i] = i;

    uart0_flush();
    cr0 = UART0_CR; lcrh0 = UART0_LCRH; ibrd0 = UART0_IBRD; fbrd0 = UART0_FBRD;
    for (n = 0u; n < 4u; n++) {
        uint32_t b = uart_base[n];
        MMIO32(b + UART_CR_OFF)   = 0u;
        MMIO32(b + UART_IBRD_OFF) = UART_IBRD; MMIO32(b + UART_FBRD_OFF) = UART_FBRD;
        MMIO32(b + UART_LCRH_OFF) = UART_LCRH_WLEN_8 | UART_LCRH_FEN;
        MMIO32(b + UART_ICR_OFF)  = 0x7FFu;
        MMIO32(b + UART_CR_OFF)   = UART_CR_UARTEN | UART_CR_LBE | UART_CR_TXE | UART_CR_RXE;
    }
    do {
        done = 1u;
        for (n = 0u; n < 4u; n++) {
            uint32_t b = uart_base[n];
            if ((sent[n] < N) && !(MMIO32(b + UART_FR) & UART_FR_TXFF)) { MMIO32(b + UART_DR) = send_char(n, sent[n]); sent[n]++; }
            if (!(MMIO32(b + UART_FR) & UART_FR_RXFE)) {
                uint32_t d = MMIO32(b + UART_DR);
                if (((d & 0xFFu) != expect_char(n, got[n])) || (((d >> 8) & 0xFu) != 0u)) bad[n]++;
                got[n]++;
            }
            if (got[n] < N) done = 0u;
        }
        for (i = 0u; i < 8u; i++) { idx = (idx + 97u) & (ARR_WORDS - 1u); sum += walk[idx]; }
        iter++;
    } while ((!done) && (iter < ITER_LIMIT));
    for (n = 0u; n < 4u; n++) ris[n] = MMIO32(uart_base[n] + UART_RIS_OFF);
    for (n = 0u; n < 4u; n++) MMIO32(uart_base[n] + UART_CR_OFF) = 0u;
    UART0_LCRH = lcrh0; UART0_IBRD = ibrd0; UART0_FBRD = fbrd0; UART0_CR = cr0;

    bkf_printf("  %u polling rounds, walk sum %u\n", (unsigned)iter, (unsigned)sum);
    bkf_check_u32("finished inside the iteration budget (no hang)", iter < ITER_LIMIT, 1u);
    for (n = 0u; n < 4u; n++) {
        bkf_printf("  UART%u\n", n);
        bkf_check_u32("all characters sent", sent[n], N);
        bkf_check_u32("all characters received", got[n], N);
        bkf_check_u32("none wrong, no error bits in DR", bad[n], 0u);
        bkf_check_u32("no framing, parity, break or overrun flag", ris[n] & 0x780u, 0u);
    }
    return bkf_summary("uart_stress");
}
