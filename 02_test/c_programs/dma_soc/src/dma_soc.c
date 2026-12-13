/* dma_soc.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#ifndef GDMA_BASE_ADDR
#define GDMA_BASE_ADDR      0x19250000u
#endif
#ifndef GDMA_IRQ_ID
#define GDMA_IRQ_ID         35u
#endif

#define G_GLOBAL            MMIO32(GDMA_BASE_ADDR + 0x000u)
#define G_IRQ_STATUS        MMIO32(GDMA_BASE_ADDR + 0x004u)
#define G_IRQ_ENABLE        MMIO32(GDMA_BASE_ADDR + 0x008u)
#define G_ID                MMIO32(GDMA_BASE_ADDR + 0x00Cu)
#define G_CONFIG            MMIO32(GDMA_BASE_ADDR + 0x010u)
#define G_OWNERSHIP         MMIO32(GDMA_BASE_ADDR + 0x014u)
#define G_CH(n, off)        MMIO32(GDMA_BASE_ADDR + 0x100u + (0x40u * (n)) + (off))
#define CH_CTRL             0x00u
#define CH_SRC              0x04u
#define CH_DST              0x08u
#define CH_COUNT            0x0Cu
#define CH_RESIDUAL         0x10u
#define CH_STATUS           0x14u
#define CH_COMMAND          0x18u

#define ST_BUSY             (1u << 0)
#define ST_DONE             (1u << 1)
#define ST_ERROR            (1u << 3)
#define ST_ABORT            (1u << 4)
#define ST_CLEAR_ALL        0x3Eu
#define ST_CAUSE(s)         (((s) >> 8) & 0xFFu)
#define CMD_START           1u
#define CMD_ABORT           2u

#define DIR_MEM             0u
#define DIR_TX              1u
#define DIR_RX              2u
#define WIDTH_BYTE          0u
#define WIDTH_HALF          1u
#define WIDTH_WORD          2u
#define CTRL(dir, width, id)    ((dir) | ((width) << 2) | ((id) << 4))

#define CAUSE_LENGTH        1u
#define CAUSE_SOURCE        2u
#define CAUSE_WIDTH         3u
#define CAUSE_ALIGN         4u
#define CAUSE_BIND          5u
#define CAUSE_RANGE         6u

#define WIN_BASE            0x82000000u
#define BUF_SRC             0x82100000u
#define BUF_DST             0x82110000u
#define BUF_STRIDE          0x00004000u
#define SENTINEL            0xDEADBEEFu

#define CAUSE_MEI           0x8000000Bu
#define FLAG_GROUPS         0xFFFF00FFu
#define LOG_MAX             8u
#define POLL_MAX            400000u

#define W32(a)              (*(volatile uint32_t *)(uintptr_t)(a))
#define W8(a)               (*(volatile uint8_t *)(uintptr_t)(a))

volatile uint32_t g_n;
volatile uint32_t g_cause[LOG_MAX];
volatile uint32_t g_id[LOG_MAX];
volatile uint32_t g_flags[LOG_MAX];

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));

void trap_handler(void) {
    uint32_t cause = CSR_READ(mcause);
    uint32_t i = g_n;
    uint32_t id = 0u;
    uint32_t flags = 0u;

    if (cause == CAUSE_MEI) {
        id = PLIC_CLAIM_CTX0;
        if (id == GDMA_IRQ_ID) {
            flags = G_IRQ_STATUS;
            G_IRQ_STATUS = flags;
        }
        PLIC_CLAIM_CTX0 = id;
    }
    if (i < LOG_MAX) {
        g_cause[i] = cause;
        g_id[i] = id;
        g_flags[i] = flags;
    }
    g_n = i + 1u;
}

static uint32_t g_first = 1u;

static uint32_t expected(uint32_t value) {
#ifdef NEG_CONTROL
    if (g_first != 0u) {
        g_first = 0u;
        return value ^ 1u;
    }
#endif
    g_first = 0u;
    return value;
}

static uint32_t pattern(uint32_t seed, uint32_t index) {
    uint32_t x = seed + (index * 0x9E3779B1u);
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    return x;
}

static void fill_words(uint32_t addr, uint32_t words, uint32_t seed) {
    uint32_t i;
    for (i = 0u; i < words; i++) {
        W32(addr + (4u * i)) = pattern(seed, i);
    }
}

static void fill_sentinel(uint32_t addr, uint32_t words) {
    uint32_t i;
    for (i = 0u; i < words; i++) {
        W32(addr + (4u * i)) = SENTINEL;
    }
}

static uint32_t count_bad_words(uint32_t addr, uint32_t words, uint32_t seed) {
    uint32_t i;
    uint32_t bad = 0u;
    for (i = 0u; i < words; i++) {
        if (W32(addr + (4u * i)) != pattern(seed, i)) {
            bad++;
        }
    }
    return bad;
}

static uint32_t count_not_sentinel(uint32_t addr, uint32_t words) {
    uint32_t i;
    uint32_t bad = 0u;
    for (i = 0u; i < words; i++) {
        if (W32(addr + (4u * i)) != SENTINEL) {
            bad++;
        }
    }
    return bad;
}

static void spin(uint32_t loops) {
    uint32_t k;
    for (k = 0u; k < loops; k++) {
        __asm__ volatile ("nop");
    }
}

static void setup(uint32_t ch, uint32_t ctrl, uint32_t src, uint32_t dst, uint32_t count) {
    G_CH(ch, CH_CTRL) = ctrl;
    G_CH(ch, CH_SRC) = src;
    G_CH(ch, CH_DST) = dst;
    G_CH(ch, CH_COUNT) = count;
}

static uint32_t wait_idle(uint32_t ch) {
    uint32_t k;
    uint32_t status = G_CH(ch, CH_STATUS);
    for (k = 0u; ((k < POLL_MAX) && ((status & ST_BUSY) != 0u)); k++) {
        status = G_CH(ch, CH_STATUS);
    }
    return status;
}

static void clear_flags(uint32_t ch) {
    G_CH(ch, CH_STATUS) = ST_CLEAR_ALL;
}

static uint32_t run_until(uint32_t want) {
    uint32_t spin_count = 0u;
    CSR_SET(mstatus, MSTATUS_MIE);
    while ((g_n < want) && (spin_count < 20000u)) {
        spin_count++;
    }
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    return g_n;
}

static void test_registers(void) {
    uint32_t ch;
    bkf_printf("  registers\n");
    bkf_check_u32("ID register", G_ID, expected(0x47444D01u));
    bkf_check_u32("CONFIG: 4 channels, 13 sources, 16 bit count", G_CONFIG, 0x00100D04u);
    bkf_check_u32("GLOBAL_CTRL reset", G_GLOBAL, 0u);
    bkf_check_u32("IRQ_STATUS reset", G_IRQ_STATUS, 0u);
    bkf_check_u32("IRQ_ENABLE reset", G_IRQ_ENABLE, 0u);
    bkf_check_u32("OWNERSHIP reset", G_OWNERSHIP, 0u);
    for (ch = 0u; ch < 4u; ch++) {
        bkf_check_u32("channel CTRL reset", G_CH(ch, CH_CTRL), 0u);
        bkf_check_u32("channel STATUS reset", G_CH(ch, CH_STATUS), 0u);
        bkf_check_u32("channel RESIDUAL reset", G_CH(ch, CH_RESIDUAL), 0u);
    }
    G_IRQ_ENABLE = 0x0A05030Cu;
    bkf_check_u32("IRQ_ENABLE reads back", G_IRQ_ENABLE, 0x0A05030Cu);
    G_IRQ_ENABLE = 0u;
    setup(3u, CTRL(DIR_MEM, WIDTH_HALF, 0u), 0x82100004u, 0x82110006u, 0x1234u);
    bkf_check_u32("CH3 CTRL reads back", G_CH(3u, CH_CTRL), CTRL(DIR_MEM, WIDTH_HALF, 0u));
    bkf_check_u32("CH3 SRC reads back", G_CH(3u, CH_SRC), 0x82100004u);
    bkf_check_u32("CH3 DST reads back", G_CH(3u, CH_DST), 0x82110006u);
    bkf_check_u32("CH3 COUNT reads back", G_CH(3u, CH_COUNT), 0x1234u);
    bkf_check_u32("start has not been given: CH3 idle", G_CH(3u, CH_STATUS), 0u);
}

static void test_global_enable(void) {
    uint32_t status;
    bkf_printf("  global enable\n");
    fill_words(BUF_SRC, 16u, 0x11u);
    fill_sentinel(BUF_DST, 16u);
    setup(0u, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, 16u);
    G_CH(0u, CH_COMMAND) = CMD_START;
    spin(2000u);
    status = G_CH(0u, CH_STATUS);
    bkf_check_u32("EN = 0: channel is busy", status & ST_BUSY, ST_BUSY);
    bkf_check_u32("EN = 0: nothing copied", count_not_sentinel(BUF_DST, 16u), 0u);
    bkf_check_u32("EN = 0: RESIDUAL equals COUNT", G_CH(0u, CH_RESIDUAL), 16u);
    G_GLOBAL = 1u;
    status = wait_idle(0u);
    bkf_check_u32("EN = 1: DONE set, no ERROR", status & (ST_DONE | ST_ERROR | ST_ABORT), ST_DONE);
    bkf_check_u32("EN = 1: all words copied", count_bad_words(BUF_DST, 16u, 0x11u), 0u);
    bkf_check_u32("EN = 1: RESIDUAL is 0", G_CH(0u, CH_RESIDUAL), 0u);
    clear_flags(0u);
    bkf_check_u32("flags cleared by write one", G_CH(0u, CH_STATUS), 0u);
}

static void copy_case(const char *name, uint32_t width, uint32_t count, uint32_t src_off, uint32_t dst_off) {
    uint32_t bytes = count << width;
    uint32_t src = BUF_SRC + src_off;
    uint32_t dst = BUF_DST + 64u + dst_off;
    uint32_t i;
    uint32_t bad = 0u;
    uint32_t status;

    fill_words(BUF_SRC, 80u, 0x2000u + width);
    fill_sentinel(BUF_DST, 96u);
    setup(1u, CTRL(DIR_MEM, width, 0u), src, dst, count);
    G_CH(1u, CH_COMMAND) = CMD_START;
    status = wait_idle(1u);
    for (i = 0u; i < bytes; i++) {
        if (W8(dst + i) != W8(src + i)) {
            bad++;
        }
    }
    bkf_check_u32(name, status & (ST_DONE | ST_ERROR | ST_ABORT | ST_BUSY), ST_DONE);
    bkf_check_u32("  every byte copied", bad, 0u);
    bkf_check_u32("  words before the destination untouched", count_not_sentinel(BUF_DST, 16u), 0u);
    bkf_check_u32("  words after the destination untouched", count_not_sentinel(BUF_DST + 64u + ((dst_off + bytes + 3u) & ~3u) + 4u, 4u), 0u);
    clear_flags(1u);
}

static void test_copies(void) {
    bkf_printf("  memory to memory\n");
    copy_case("byte copy, 33 elements, offsets 1 and 2", WIDTH_BYTE, 33u, 1u, 2u);
    copy_case("half-word copy, 25 elements, offsets 2 and 6", WIDTH_HALF, 25u, 2u, 6u);
    copy_case("word copy, 64 elements", WIDTH_WORD, 64u, 0u, 0u);
    copy_case("word copy, 1 element", WIDTH_WORD, 1u, 8u, 8u);
}

static void test_four_channels(void) {
    uint32_t ch;
    uint32_t bad = 0u;
    bkf_printf("  four channels\n");
    for (ch = 0u; ch < 4u; ch++) {
        fill_words(BUF_SRC + (ch * BUF_STRIDE), 200u, 0x300u + ch);
        fill_sentinel(BUF_DST + (ch * BUF_STRIDE), 200u);
        setup(ch, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC + (ch * BUF_STRIDE), BUF_DST + (ch * BUF_STRIDE), 200u);
    }
    for (ch = 0u; ch < 4u; ch++) {
        G_CH(ch, CH_COMMAND) = CMD_START;
    }
    bkf_check_u32("channel 0 busy right after the starts", G_CH(0u, CH_STATUS) & ST_BUSY, ST_BUSY);
    for (ch = 0u; ch < 4u; ch++) {
        (void)wait_idle(ch);
    }
    for (ch = 0u; ch < 4u; ch++) {
        bad += count_bad_words(BUF_DST + (ch * BUF_STRIDE), 200u, 0x300u + ch);
    }
    bkf_check_u32("all four destinations equal their sources", bad, 0u);
    bkf_check_u32("IRQ_STATUS shows four DONE bits", G_IRQ_STATUS & 0xFFu, 0x0Fu);
    G_IRQ_STATUS = 0x0F0F0F0Fu;
    bkf_check_u32("IRQ_STATUS cleared by write one", G_IRQ_STATUS, 0u);
    for (ch = 0u; ch < 4u; ch++) {
        clear_flags(ch);
    }
}

static void test_interrupts(void) {
    bkf_printf("  interrupts\n");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    PLIC_PRIORITY(GDMA_IRQ_ID) = 1u;
    PLIC_ENABLE_CTX0_W1 = (1u << (GDMA_IRQ_ID - 32u));
    PLIC_THRESHOLD_CTX0 = 0u;
    CSR_SET(mie, MIE_MEIE);
    g_n = 0u;

    fill_words(BUF_SRC, 16u, 0x41u);
    fill_sentinel(BUF_DST, 16u);
    setup(1u, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, 16u);
    G_IRQ_ENABLE = (1u << 1);
    G_CH(1u, CH_COMMAND) = CMD_START;
    run_until(1u);
    bkf_check_u32("done: one trap", g_n, 1u);
    bkf_check_u32("done: machine external interrupt", g_cause[0], CAUSE_MEI);
    bkf_check_u32("done: claim returned the DMA source", g_id[0], GDMA_IRQ_ID);
    bkf_check_u32("done: handler saw DONE of channel 1 only", g_flags[0] & FLAG_GROUPS, (1u << 1));
    bkf_check_u32("done: data in memory", count_bad_words(BUF_DST, 16u, 0x41u), 0u);
    bkf_check_u32("done: flag cleared, line low", G_IRQ_STATUS, 0u);
    bkf_check_u32("done: nothing pending in the PLIC", PLIC_PENDING_W1 & (1u << (GDMA_IRQ_ID - 32u)), 0u);
    bkf_check_u32("done: a second claim returns 0", PLIC_CLAIM_CTX0, 0u);
    clear_flags(1u);

    setup(2u, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, 0u);
    G_IRQ_ENABLE = (1u << 18);
    G_CH(2u, CH_COMMAND) = CMD_START;
    run_until(2u);
    bkf_check_u32("error: second trap", g_n, 2u);
    bkf_check_u32("error: claim returned the DMA source", g_id[1], GDMA_IRQ_ID);
    bkf_check_u32("error: handler saw ERROR of channel 2 only", g_flags[1] & FLAG_GROUPS, (1u << 18));
    bkf_check_u32("error: cause is LENGTH", ST_CAUSE(G_CH(2u, CH_STATUS)), CAUSE_LENGTH);
    clear_flags(2u);
    G_IRQ_ENABLE = 0u;
    bkf_check_u32("interrupts masked: no new trap", run_until(3u), 2u);
    CSR_CLEAR(mie, MIE_MEIE);
}

static void test_abort(void) {
    uint32_t count = 3000u;
    uint32_t status;
    uint32_t residual;
    uint32_t done;
    bkf_printf("  abort\n");
    fill_words(BUF_SRC, count, 0x51u);
    fill_sentinel(BUF_DST, count);
    setup(0u, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, count);
    G_CH(0u, CH_COMMAND) = CMD_START;
    spin(150u);
    G_CH(0u, CH_COMMAND) = CMD_ABORT;
    status = wait_idle(0u);
    residual = G_CH(0u, CH_RESIDUAL);
    done = count - residual;
    bkf_check_u32("ABORT set, DONE and ERROR clear", status & (ST_DONE | ST_ERROR | ST_ABORT), ST_ABORT);
    bkf_check_u32("stopped part way (some done, some left)", ((done > 0u) && (done < count)) ? 1u : 0u, 1u);
    bkf_check_u32("every element counted by RESIDUAL is in memory", count_bad_words(BUF_DST, done, 0x51u), 0u);
    bkf_check_u32("nothing written after the counted elements", count_not_sentinel(BUF_DST + (4u * done), count - done), 0u);
    bkf_check_u32("channel idle and owns nothing", G_OWNERSHIP, 0u);
    clear_flags(0u);
}

static void test_peripheral_binding(void) {
    uint32_t status;
    bkf_printf("  peripheral binding\n");
    fill_words(BUF_SRC, 8u, 0x61u);
    setup(0u, CTRL(DIR_TX, WIDTH_BYTE, 4u), BUF_SRC, UART2_BASE_ADDR, 8u);
    G_CH(0u, CH_COMMAND) = CMD_START;
    spin(500u);
    status = G_CH(0u, CH_STATUS);
    bkf_check_u32("bound channel waits for its request line", status & (ST_BUSY | ST_DONE | ST_ERROR), ST_BUSY);
    bkf_check_u32("no element moved", G_CH(0u, CH_RESIDUAL), 8u);
    bkf_check_u32("OWNERSHIP shows source 4", G_OWNERSHIP, (1u << 4));

    setup(1u, CTRL(DIR_TX, WIDTH_BYTE, 4u), BUF_SRC, UART2_BASE_ADDR, 8u);
    G_CH(1u, CH_COMMAND) = CMD_START;
    status = G_CH(1u, CH_STATUS);
    bkf_check_u32("second binding of source 4 refused: ERROR", status & (ST_BUSY | ST_ERROR), ST_ERROR);
    bkf_check_u32("second binding: cause BIND", ST_CAUSE(status), CAUSE_BIND);
    clear_flags(1u);

    setup(2u, CTRL(DIR_RX, WIDTH_BYTE, 4u), UART2_BASE_ADDR, BUF_DST, 8u);
    G_CH(2u, CH_COMMAND) = CMD_START;
    status = G_CH(2u, CH_STATUS);
    bkf_check_u32("RX direction on a TX source refused: ERROR", status & (ST_BUSY | ST_ERROR), ST_ERROR);
    bkf_check_u32("wrong direction: cause SOURCE", ST_CAUSE(status), CAUSE_SOURCE);
    clear_flags(2u);

    G_CH(0u, CH_COMMAND) = CMD_ABORT;
    status = wait_idle(0u);
    bkf_check_u32("abort ends the waiting channel: ABORT only", status & (ST_DONE | ST_ERROR | ST_ABORT), ST_ABORT);
    bkf_check_u32("after abort RESIDUAL equals COUNT", G_CH(0u, CH_RESIDUAL), 8u);
    bkf_check_u32("ownership released", G_OWNERSHIP, 0u);
    clear_flags(0u);
}

static void refusal(const char *name, uint32_t ctrl, uint32_t src, uint32_t dst, uint32_t count, uint32_t cause) {
    uint32_t status;
    fill_sentinel(BUF_DST, 32u);
    setup(3u, ctrl, src, dst, count);
    G_CH(3u, CH_COMMAND) = CMD_START;
    status = G_CH(3u, CH_STATUS);
    bkf_check_u32(name, status & (ST_BUSY | ST_DONE | ST_ERROR | ST_ABORT), ST_ERROR);
    bkf_check_u32("  cause", ST_CAUSE(status), cause);
    bkf_check_u32("  IRQ_STATUS ERROR bit of channel 3", G_IRQ_STATUS & (1u << 19), (1u << 19));
    bkf_check_u32("  nothing written", count_not_sentinel(BUF_DST, 32u), 0u);
    clear_flags(3u);
    G_IRQ_STATUS = 0x0F0F0F0Fu;
}

static void test_refusals(void) {
    uint32_t status;
    bkf_printf("  refused starts\n");
    refusal("COUNT 0", CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, 0u, CAUSE_LENGTH);
    refusal("DIR 3", 3u, BUF_SRC, BUF_DST, 4u, CAUSE_SOURCE);
    refusal("WIDTH 3", CTRL(DIR_MEM, 3u, 0u), BUF_SRC, BUF_DST, 4u, CAUSE_WIDTH);
    refusal("word copy, source not word aligned", CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC + 1u, BUF_DST, 4u, CAUSE_ALIGN);
    refusal("half-word copy, destination odd", CTRL(DIR_MEM, WIDTH_HALF, 0u), BUF_SRC, BUF_DST + 1u, 4u, CAUSE_ALIGN);
    refusal("source in cacheable RAM, outside the window", CTRL(DIR_MEM, WIDTH_WORD, 0u), 0x80100000u, BUF_DST, 4u, CAUSE_RANGE);
    refusal("destination in the peripheral space", CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, UART2_BASE_ADDR, 4u, CAUSE_RANGE);
    refusal("destination in the boot ROM", CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, 0x00000100u, 4u, CAUSE_RANGE);
    refusal("source runs past the end of the window", CTRL(DIR_MEM, WIDTH_WORD, 0u), 0x83FFFFF0u, BUF_DST, 64u, CAUSE_RANGE);
    refusal("source below the window", CTRL(DIR_MEM, WIDTH_BYTE, 0u), WIN_BASE - 4u, BUF_DST, 8u, CAUSE_RANGE);

    fill_words(BUF_SRC, 8u, 0x71u);
    fill_sentinel(BUF_DST, 8u);
    setup(3u, CTRL(DIR_MEM, WIDTH_WORD, 0u), BUF_SRC, BUF_DST, 8u);
    G_CH(3u, CH_COMMAND) = CMD_START;
    status = wait_idle(3u);
    bkf_check_u32("recovery: a good copy on the same channel", status & (ST_DONE | ST_ERROR), ST_DONE);
    bkf_check_u32("recovery: data in memory", count_bad_words(BUF_DST, 8u, 0x71u), 0u);
    bkf_check_u32("recovery: cause cleared by the accepted start", ST_CAUSE(status), 0u);
    clear_flags(3u);
}

int main(void) {
    bkf_printf("\n  dma_soc : general DMA on the SoC bus\n");
    CSR_CLEAR(mstatus, MSTATUS_MIE);

    test_registers();
    test_global_enable();
    test_copies();
    test_four_channels();
    test_interrupts();
    test_abort();
    test_peripheral_binding();
    test_refusals();

    return bkf_summary("dma_soc");
}
