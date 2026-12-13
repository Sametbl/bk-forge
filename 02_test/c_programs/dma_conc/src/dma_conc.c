/* dma_conc.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#ifndef GDMA_BASE_ADDR
#define GDMA_BASE_ADDR      0x19250000u
#endif

#define G_GLOBAL            MMIO32(GDMA_BASE_ADDR + 0x000u)
#define G_IRQ_STATUS        MMIO32(GDMA_BASE_ADDR + 0x004u)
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
#define CTRL_MEM_WORD       ((0u) | (2u << 2))

#define SRC0                0x82100000u
#define DST0                0x82140000u
#define SRC1                0x82180000u
#define DST1                0x821C0000u
#define CPU_ALIAS           0x82200000u
#define WORK_BASE           0x80300000u
#define WORK_WORDS          8192u
#define COPY_WORDS          8192u
#define POLL_MAX            4000000u

#define W32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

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

static void zero_words(uint32_t addr, uint32_t words) {
    uint32_t i;
    for (i = 0u; i < words; i++) {
        W32(addr + (4u * i)) = 0u;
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

static uint32_t workload(void) {
    uint32_t mask = WORK_WORDS - 1u;
    uint32_t sum = 0u;
    uint32_t pass;
    uint32_t i;
    uint32_t j;
    for (i = 0u; i < WORK_WORDS; i++) {
        W32(WORK_BASE + (4u * i)) = pattern(0x77u, i);
    }
    for (pass = 0u; pass < 2u; pass++) {
        for (i = 0u; i < WORK_WORDS; i++) {
            sum += W32(WORK_BASE + (4u * i));
            j = ((i * 5u) + 1u) & mask;
            W32(WORK_BASE + (4u * j)) ^= sum;
        }
    }
    return sum ^ W32(WORK_BASE + 28u);
}

static void channel_start(uint32_t ch, uint32_t src, uint32_t dst, uint32_t words) {
    G_CH(ch, CH_CTRL) = CTRL_MEM_WORD;
    G_CH(ch, CH_SRC) = src;
    G_CH(ch, CH_DST) = dst;
    G_CH(ch, CH_COUNT) = words;
    G_CH(ch, CH_COMMAND) = 1u;
}

static uint32_t wait_idle(uint32_t ch) {
    uint32_t k;
    uint32_t status = G_CH(ch, CH_STATUS);
    for (k = 0u; ((k < POLL_MAX) && ((status & ST_BUSY) != 0u)); k++) {
        status = G_CH(ch, CH_STATUS);
    }
    return status;
}

int main(void) {
    bkf_stamp_t stamp;
    uint32_t base_cycles;
    uint32_t conc_cycles;
    uint32_t base_sum;
    uint32_t conc_sum;
    uint32_t residual0;
    uint32_t residual1;
    uint32_t status0;
    uint32_t status1;
    uint32_t bad;
    uint32_t i;
    uint32_t polls;
    uint32_t value;
    uint32_t last;
    uint32_t rose;

    bkf_printf("\n  dma_conc : DMA and CPU together on the crossbar\n");
    G_GLOBAL = 1u;
    fill_words(SRC0, COPY_WORDS, 0xA1u);
    fill_words(SRC1, COPY_WORDS, 0xB2u);
    zero_words(DST0, COPY_WORDS);
    zero_words(DST1, COPY_WORDS);

    bkf_printf("  baseline loop\n");
    bkf_tic(&stamp);
    base_sum = workload();
    bkf_toc(&stamp);
    base_cycles = (uint32_t)stamp.cycles;
    bkf_check_u32("loop alone: checksum is stable (second run equals the first)", workload(), base_sum);
    bkf_check_u32("loop alone: cycle counter ran", (base_cycles > 1000u) ? 1u : 0u, 1u);

    bkf_printf("  loop with two DMA copies\n");
    channel_start(0u, SRC0, DST0, COPY_WORDS);
    channel_start(1u, SRC1, DST1, COPY_WORDS);
    bkf_tic(&stamp);
    conc_sum = workload();
    bkf_toc(&stamp);
    conc_cycles = (uint32_t)stamp.cycles;
    residual0 = G_CH(0u, CH_RESIDUAL);
    residual1 = G_CH(1u, CH_RESIDUAL);
    status0 = wait_idle(0u);
    status1 = wait_idle(1u);
    bkf_check_u32("checksum with the DMA running equals the baseline", conc_sum, expected(base_sum));
    bkf_check_u32("channel 0 finished clean", status0 & (ST_DONE | ST_ERROR | ST_ABORT | ST_BUSY), ST_DONE);
    bkf_check_u32("channel 1 finished clean", status1 & (ST_DONE | ST_ERROR | ST_ABORT | ST_BUSY), ST_DONE);
    bkf_check_u32("copy 0 exact", count_bad_words(DST0, COPY_WORDS, 0xA1u), 0u);
    bkf_check_u32("copy 1 exact", count_bad_words(DST1, COPY_WORDS, 0xB2u), 0u);
    bkf_check_u32("DMA 0 was still running when the loop ended or half done (ran in parallel)", ((residual0 > 0u) || (conc_cycles > (base_cycles / 2u))) ? 1u : 0u, 1u);
    bkf_printf("  info: loop alone %u cycles, loop with DMA %u cycles, residual at loop end %u / %u\n", base_cycles, conc_cycles, residual0, residual1);
    bkf_check_u32("CPU made progress: loop with DMA took less than 4 times the baseline", (conc_cycles < (4u * base_cycles)) ? 1u : 0u, 1u);
    G_CH(0u, CH_STATUS) = ST_CLEAR_ALL;
    G_CH(1u, CH_STATUS) = ST_CLEAR_ALL;
    G_IRQ_STATUS = 0x0F0F0F0Fu;

    bkf_printf("  CPU on the alias while the DMA copies\n");
    zero_words(DST0, COPY_WORDS);
    fill_words(CPU_ALIAS, 4096u, 0xC3u);
    channel_start(0u, SRC0, DST0, COPY_WORDS);
    bad = 0u;
    for (i = 0u; i < 4096u; i++) {
        value = W32(CPU_ALIAS + (4u * i));
        if (value != pattern(0xC3u, i)) {
            bad++;
        }
        W32(CPU_ALIAS + 0x10000u + (4u * i)) = value ^ 0x5A5A5A5Au;
        if (W32(SRC0 + (4u * i)) != pattern(0xA1u, i)) {
            bad++;
        }
    }
    status0 = wait_idle(0u);
    bkf_check_u32("CPU reads of its own alias region and of the DMA source are exact", bad, 0u);
    bkf_check_u32("copy while the CPU used the alias: DONE", status0 & (ST_DONE | ST_ERROR | ST_ABORT | ST_BUSY), ST_DONE);
    bkf_check_u32("copy exact", count_bad_words(DST0, COPY_WORDS, 0xA1u), 0u);
    bad = 0u;
    for (i = 0u; i < 4096u; i++) {
        if (W32(CPU_ALIAS + 0x10000u + (4u * i)) != (pattern(0xC3u, i) ^ 0x5A5A5A5Au)) {
            bad++;
        }
    }
    bkf_check_u32("CPU writes next to the DMA are exact", bad, 0u);
    G_CH(0u, CH_STATUS) = ST_CLEAR_ALL;

    bkf_printf("  CPU polls the DMA registers during a copy\n");
    zero_words(DST1, COPY_WORDS);
    channel_start(1u, SRC1, DST1, COPY_WORDS);
    polls = 0u;
    last = 0xFFFFFFFFu;
    rose = 0u;
    status1 = G_CH(1u, CH_STATUS);
    while (((status1 & ST_BUSY) != 0u) && (polls < POLL_MAX)) {
        value = G_CH(1u, CH_RESIDUAL);
        if (value > last) {
            rose = 1u;
        }
        last = value;
        status1 = G_CH(1u, CH_STATUS);
        polls++;
    }
    bkf_check_u32("RESIDUAL never rose while polling", rose, 0u);
    bkf_check_u32("polling saw the copy busy at least once", (polls > 0u) ? 1u : 0u, 1u);
    bkf_check_u32("copy exact after polling", count_bad_words(DST1, COPY_WORDS, 0xB2u), 0u);
    G_CH(1u, CH_STATUS) = ST_CLEAR_ALL;

    return bkf_summary("dma_conc");
}
