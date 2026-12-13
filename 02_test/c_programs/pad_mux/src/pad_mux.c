/* pad_mux.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define PAD_IN          MMIO32(0x1000FFC0u)
#define PAD_CAP         MMIO32(0x1000FFC4u)
#define PAD_OUT         MMIO32(0x1000FFC8u)
#define PAD_OE          MMIO32(0x1000FFCCu)
#define PAD_UTX         MMIO32(0x1000FFD0u)
#define GPIO_BASE       0x19500000u
#define GPIO_DATA_OUT   MMIO32(GPIO_BASE + 0x04u)
#define GPIO_OE         MMIO32(GPIO_BASE + 0x14u)
#define GPIO_OE_SET     MMIO32(GPIO_BASE + 0x18u)
#define GPIO_OE_CLEAR   MMIO32(GPIO_BASE + 0x1Cu)
#define GPIO_PINMUX(k)  MMIO32(GPIO_BASE + 0x2Cu + 4u * (k))
#define UART_BIT_CLKS   256u

static uint32_t g_func[32];
static uint32_t g_pad;
static uint32_t g_out, g_oe, g_utx;
static uint32_t g_data;
static uint32_t g_oen;

static inline uint32_t cycles(void) { return CSR_READ(mcycle); }
static void wait_until(uint32_t t) { while ((int32_t)(cycles() - t) < 0) { } }

static void set_func(uint32_t pin, uint32_t f)
{
    uint32_t k = pin >> 3, sh = (pin & 7u) * 4u;
    GPIO_PINMUX(k) = (GPIO_PINMUX(k) & ~(0xFu << sh)) | (f << sh);
    g_func[pin] = f;
}

static void snap(void)
{
    PAD_CAP = 1u;
    g_out = PAD_OUT; g_oe = PAD_OE; g_utx = PAD_UTX;
}

static void model(uint32_t *out, uint32_t *oe)
{
    uint32_t o = 0u, e = 0u;
    for (uint32_t p = 0u; p < 32u; p++) {
        if (g_func[p] == 0u) {
            o |= (g_data & (1u << p)); e |= (g_oen & (1u << p));
        } else if ((g_func[p] == 1u) && (p == 1u)) {
#ifdef NEG_CONTROL
            o |= ((g_utx & 1u) << p);
#else
            o |= ((g_utx & 1u) << p); e |= (1u << p);
#endif
        } else if ((g_func[p] == 1u) && (p == 3u)) {
            o |= (((g_utx >> 1) & 1u) << p); e |= (1u << p);
        }
    }
    *out = o; *oe = e;
}

static uint32_t compare_all(void)
{
    uint32_t mo, me;
    snap();
    model(&mo, &me);
    return ((g_out != mo) || (g_oe != me)) ? 1u : 0u;
}

static void pad_level(uint32_t pin, uint32_t lvl)
{
    g_pad = lvl ? (g_pad | (1u << pin)) : (g_pad & ~(1u << pin));
    PAD_IN = g_pad;
}

static void send_frame(uint32_t pin, uint32_t ch)
{
    uint32_t t = cycles();
    pad_level(pin, 0u); t += UART_BIT_CLKS; wait_until(t);
    for (uint32_t i = 0u; i < 8u; i++) { pad_level(pin, (ch >> i) & 1u); t += UART_BIT_CLKS; wait_until(t); }
    pad_level(pin, 1u); t += 2u * UART_BIT_CLKS; wait_until(t);
}

static void uart_baud_slow(uint32_t base, uint32_t cr_on)
{
    MMIO32(base + 0x030u) = 0u;
    MMIO32(base + 0x024u) = 16u; MMIO32(base + 0x028u) = 0u;
    MMIO32(base + 0x02Cu) = UART_LCRH_WLEN_8;
    MMIO32(base + 0x030u) = cr_on;
}

static void rx_via_pad(uint32_t n, uint32_t base, uint32_t rx_pin, uint32_t cr_on, const char *tag)
{
    uint32_t r_gpio_empty, r_alt_got, r_alt_err;
    (void)n;
    uart_baud_slow(base, cr_on);
    set_func(rx_pin, 0u);
    send_frame(rx_pin, 0xA5u);
    r_gpio_empty = (MMIO32(base + 0x018u) & UART_FR_RXFE) ? 1u : 0u;
    set_func(rx_pin, 1u);
    send_frame(rx_pin, 0xA5u);
    r_alt_err = 0u;
    if (MMIO32(base + 0x018u) & UART_FR_RXFE) { r_alt_got = 0xFFFFu; }
    else { uint32_t d = MMIO32(base + 0x000u); r_alt_got = d & 0xFFu; r_alt_err = (d >> 8) & 0xFu; }
    set_func(rx_pin, 0u);
    bkf_check_u32(tag, r_gpio_empty, 1u);
    bkf_check_u32("  function 1: the character arrives through the pad", r_alt_got, 0xA5u);
    bkf_check_u32("  function 1: no framing, parity, break or overrun error", r_alt_err, 0u);
}

int main(void)
{
    static const uint32_t pins[] = { 0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u, 8u, 15u, 31u };
    uint32_t bad, f, i, p, cr0, ibrd0, fbrd0, lcrh0;

    bkf_printf("\n  pad_mux : UART0 and UART1 on GPIO0..GPIO3\n");
    for (p = 0u; p < 32u; p++) g_func[p] = 0u;
    g_data = 0xAAAAAAAAu; g_oen = 0xFFFFFFFFu;
    GPIO_DATA_OUT = g_data; GPIO_OE = g_oen;
    g_pad = 0xFFFFFFFFu; PAD_IN = g_pad;
    bkf_check_u32("start: every pin in GPIO mode matches the model", compare_all(), 0u);

    for (i = 0u; i < sizeof(pins) / sizeof(pins[0]); i++) {
        bad = 0u;
        for (f = 0u; f < 16u; f++) {
            set_func(pins[i], f);
            bad += compare_all();
        }
        set_func(pins[i], 0u);
        bkf_check_u32("pin sweep over function 0..15: pad out and enable follow the table", bad, 0u);
    }

    for (p = 0u; p < 4u; p++) set_func(p, 1u);
    bkf_check_u32("GPIO0..3 all in function 1 together", compare_all(), 0u);
    snap();
    bkf_check_u32("  UART0 TX pad drives GPIO1 (out)", (g_out >> 1) & 1u, g_utx & 1u);
    bkf_check_u32("  UART0 TX pad drives GPIO1 (enable 1)", (g_oe >> 1) & 1u, 1u);
    bkf_check_u32("  UART1 TX pad drives GPIO3 (out)", (g_out >> 3) & 1u, (g_utx >> 1) & 1u);
    bkf_check_u32("  GPIO0 and GPIO2 are input only (enable 0, out 0)", (g_oe & 0x5u) | (g_out & 0x5u), 0u);
    for (p = 0u; p < 32u; p++) set_func(p, 1u);
    bkf_check_u32("every pin in function 1", compare_all(), 0u);
    for (p = 0u; p < 32u; p++) set_func(p, 15u);
    bkf_check_u32("every pin in function 15: all outputs low and disabled", compare_all(), 0u);
    snap();
    bkf_check_u32("  out word is 0", g_out, 0u);
    bkf_check_u32("  enable word is 0", g_oe, 0u);
    for (p = 0u; p < 32u; p++) set_func(p, 0u);

    GPIO_OE = 0u; set_func(0u, 1u); set_func(2u, 1u); g_oen = 0u;
    GPIO_OE_SET = 0x5u; g_oen = 0x5u;
    snap();
    bkf_check_u32("GPIO0 and GPIO2 function 1: OUTPUT_ENABLE written 1 but pad enable stays 0", g_oe & 0x5u, 0u);
    bkf_check_u32("  and the pad drives 0", g_out & 0x5u, 0u);
    set_func(0u, 0u); set_func(2u, 0u);
    snap();
    bkf_check_u32("back to function 0: the written enable shows at once", g_oe & 0x5u, 0x5u);
    GPIO_OE = 0xFFFFFFFFu; g_oen = 0xFFFFFFFFu;

    {
        uint32_t seen0 = 0u, seen1 = 0u, mism = 0u, oe_bad = 0u;
        set_func(1u, 1u);
        uint32_t sent = 0u;
        for (i = 0u; i < 150u; i++) {
            if ((sent < 8u) && !(UART0_FR & UART_FR_TXFF)) { UART0_DR = 0x55u; sent++; }
            snap();
            if (((g_out >> 1) & 1u) != (g_utx & 1u)) mism++;
            if (((g_oe >> 1) & 1u) != 1u) oe_bad++;
            if (g_utx & 1u) seen1++; else seen0++;
        }
        uart0_flush();
        set_func(1u, 0u);
        bkf_check_u32("UART0 TX: the pad equals the TX pad in every snapshot", mism, 0u);
        bkf_check_u32("  enable is 1 in every snapshot", oe_bad, 0u);
        bkf_check_u32("  the TX line really toggled (both levels seen)", (seen0 > 5u) && (seen1 > 5u), 1u);
    }

    cr0 = UART0_CR; ibrd0 = UART0_IBRD; fbrd0 = UART0_FBRD; lcrh0 = UART0_LCRH;
    uart0_flush();
    rx_via_pad(0u, UART0_BASE_ADDR, 0u, UART_CR_UARTEN | UART_CR_RXE | UART_CR_TXE, "UART0 RX on GPIO0: function 0 ignores the pad");
    UART0_CR = 0u; UART0_IBRD = ibrd0; UART0_FBRD = fbrd0; UART0_LCRH = lcrh0; UART0_CR = cr0;
    rx_via_pad(1u, UART1_BASE_ADDR, 2u, UART_CR_UARTEN | UART_CR_RXE | UART_CR_TXE, "UART1 RX on GPIO2: function 0 ignores the pad");

    uart_baud_slow(UART2_BASE_ADDR, UART_CR_UARTEN | UART_CR_RXE);
    uart_baud_slow(UART3_BASE_ADDR, UART_CR_UARTEN | UART_CR_RXE);
    for (p = 4u; p < 8u; p++) set_func(p, 1u);
    send_frame(4u, 0xC3u); send_frame(5u, 0xC3u); send_frame(6u, 0xC3u); send_frame(7u, 0xC3u);
    bkf_check_u32("UART2 RX stays empty with GPIO4..7 in function 1", MMIO32(UART2_BASE_ADDR + 0x018u) & UART_FR_RXFE, UART_FR_RXFE);
    bkf_check_u32("UART3 RX stays empty with GPIO4..7 in function 1", MMIO32(UART3_BASE_ADDR + 0x018u) & UART_FR_RXFE, UART_FR_RXFE);
    for (p = 4u; p < 8u; p++) set_func(p, 0u);
    MMIO32(UART2_BASE_ADDR + 0x030u) = 0u; MMIO32(UART3_BASE_ADDR + 0x030u) = 0u;

    {
        uint32_t t, out_a, utx_a, out_b, utx_b, oe_b, out_c, utx_c;
        uart_baud_slow(UART1_BASE_ADDR, UART_CR_UARTEN | UART_CR_TXE | UART_CR_RXE);
        set_func(3u, 1u);
        t = cycles();
        MMIO32(UART1_BASE_ADDR + 0x000u) = 0x00u;
        t += 3u * UART_BIT_CLKS + 100u; wait_until(t);
        snap(); out_a = (g_out >> 3) & 1u; utx_a = (g_utx >> 1) & 1u;
        set_func(3u, 0u);
        snap(); out_b = (g_out >> 3) & 1u; utx_b = (g_utx >> 1) & 1u; oe_b = (g_oe >> 3) & 1u;
        t += UART_BIT_CLKS; wait_until(t);
        set_func(3u, 1u);
        snap(); out_c = (g_out >> 3) & 1u; utx_c = (g_utx >> 1) & 1u;
        while (MMIO32(UART1_BASE_ADDR + 0x018u) & UART_FR_BUSY) { }
        bkf_check_u32("mid-character: UART1 is sending a low bit", utx_a, 0u);
        bkf_check_u32("  function 1: the pad follows the UART (low)", out_a, 0u);
        bkf_check_u32("  function 0 written mid-character: the TX line is still low", utx_b, 0u);
        bkf_check_u32("  the pad left the UART at once and shows GPIO data (high)", out_b, 1u);
        bkf_check_u32("  and its enable is the GPIO enable", oe_b, 1u);
        bkf_check_u32("  function 1 again: UART still low", utx_c, 0u);
        bkf_check_u32("  the pad follows the UART again (no sticky state)", out_c, 0u);
        snap();
        bkf_check_u32("character finished: line idle high and the pad follows", ((g_out >> 3) & 1u) & ((g_utx >> 1) & 1u), 1u);
        set_func(3u, 0u);
    }

    return bkf_summary("pad_mux");
}
