/* qspi_quad.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#define Q_CTRL              0x00u
#define Q_STATUS            0x04u
#define Q_DIV               0x08u
#define Q_CS_TIMING         0x0Cu
#define Q_TXDATA            0x10u
#define Q_RXDATA            0x14u
#define Q_INT_EN            0x18u
#define Q_INT_STATUS        0x1Cu
#define Q_FIFO_THR          0x24u
#define Q_FIFO_CMD          0x28u
#define Q_ID                0x2Cu
#define Q_FMT               0x30u
#define Q_TXDATA4           0x34u
#define Q_RXDATA4           0x38u

#define Q_ID_VALUE          0x51535001u

#define CTRL_EN             (1u << 0)
#define CTRL_LOOPBACK       (1u << 4)
#define CTRL_CS_MANUAL      (1u << 5)
#define CTRL_CS_ON          (1u << 6)
#define CTRL_CS_SEL3        (3u << 8)
#define CTRL_WP_HOLD_HIGH   (1u << 10)

#define STATUS_BUSY         (1u << 0)
#define STATUS_TX_EMPTY     (1u << 1)
#define STATUS_RX_EMPTY     (1u << 3)
#define STATUS_CS_ACTIVE    (1u << 5)
#define STATUS_DATA_READY   (1u << 6)
#define STATUS_RX_LEVEL(s)  (((s) >> 16) & 0x3Fu)

#define INT_DONE            (1u << 4)
#define INT_DATA_READY_RISE (1u << 10)

#define TAG_W1              0x0u
#define TAG_W4              0x2u
#define TAG_RXO             0x4u
#define TAG_NST             0x8u

#define CMD_WRSR2           0x31u
#define CMD_RDSR1           0x05u
#define CMD_RDSR2           0x35u
#define CMD_WREN            0x06u
#define CMD_JEDEC           0x9Fu
#define CMD_ERASE           0x20u
#define CMD_QPP             0x32u
#define CMD_QREAD           0x6Bu
#define CMD_QIO             0xEBu

#define FLASH_DIV           6u
#define FLASH_CS_TIMING     0x00040004u
#define PATTERN_SIZE        16u
#define ERASE_ADDR          0x3000u
#define PROGRAM_ADDR        0x3010u

#ifndef TEST_NAME
#define TEST_NAME           "qspi_quad"
#endif

#define PLIC_ENABLE_W1      PLIC_ENABLE_CTX0_W1

static const uint32_t q0 = QSPI0_BASE_ADDR;
static const uint32_t q1 = QSPI1_BASE_ADDR;

static uint32_t flash_byte(uint32_t address)
{
    return ((address * 40503u) >> 3 ^ (address >> 8) ^ 0x5Au) & 0xFFu;
}

static void qspi_idle_cycles(uint32_t count)
{
    for (volatile uint32_t i = 0u; i < count; i++) { }
}

static uint32_t qspi_wait_done(uint32_t base)
{
    for (uint32_t i = 0u; i < 400000u; i++) {
        if ((P32(base + Q_INT_STATUS) & INT_DONE) != 0u) { return 1u; }
    }
    return 0u;
}

static uint32_t qspi_wait_idle(uint32_t base)
{
    for (uint32_t i = 0u; i < 400000u; i++) {
        if ((P32(base + Q_STATUS) & (STATUS_BUSY | STATUS_CS_ACTIVE)) == 0u) { return 1u; }
    }
    return 0u;
}

static uint32_t qspi_wait_rx(uint32_t base, uint32_t count)
{
    for (uint32_t i = 0u; i < 400000u; i++) {
        if (STATUS_RX_LEVEL(P32(base + Q_STATUS)) >= count) { return 1u; }
    }
    return 0u;
}

static void qspi_frame_begin(uint32_t base)
{
    P32(base + Q_CTRL)     = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL;
    P32(base + Q_FIFO_CMD) = 3u;
    P32(base + Q_FMT)      = 0u;
    P32(base + Q_INT_STATUS) = 0x7F0u;
}

static void qspi_push(uint32_t base, uint32_t value, uint32_t tag)
{
    P32(base + Q_TXDATA) = (tag << 8) | (value & 0xFFu);
}

static void qspi_push4(uint32_t base, uint32_t word, uint32_t tag)
{
    P32(base + Q_FMT)     = tag;
    P32(base + Q_TXDATA4) = word;
}

static uint32_t qspi_frame_run(uint32_t base, uint32_t stored)
{
    uint32_t ok = 1u;
    P32(base + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL | CTRL_CS_ON | CTRL_EN;
    if (qspi_wait_done(base) == 0u) { ok = 0u; }
    if (stored != 0u) {
        if (qspi_wait_rx(base, stored) == 0u) { ok = 0u; }
    }
    P32(base + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL;
    if (qspi_wait_idle(base) == 0u) { ok = 0u; }
    return ok;
}

static uint32_t qspi_simple(uint32_t base, uint32_t cmd)
{
    qspi_frame_begin(base);
    qspi_push(base, cmd, TAG_W1 | TAG_NST);
    return qspi_frame_run(base, 0u);
}

static uint32_t qspi_read_reg(uint32_t base, uint32_t cmd)
{
    uint32_t value;
    qspi_frame_begin(base);
    qspi_push(base, cmd, TAG_W1 | TAG_NST);
    qspi_push(base, 0u, TAG_W1);
    if (qspi_frame_run(base, 1u) == 0u) { return 0xFFFFu; }
    value = P32(base + Q_RXDATA) & 0xFFu;
    return value;
}

static uint32_t qspi_address_word(uint32_t address)
{
    return ((address >> 16) & 0xFFu) | (((address >> 8) & 0xFFu) << 8) | ((address & 0xFFu) << 16);
}

static uint32_t qspi_read_6b(uint32_t base, uint32_t address, uint32_t count, uint8_t *out)
{
    uint32_t ok;
    qspi_frame_begin(base);
    qspi_push(base, CMD_QREAD, TAG_W1 | TAG_NST);
    qspi_push4(base, qspi_address_word(address), TAG_W1 | TAG_NST);
    for (uint32_t i = 0u; i < count; i += 4u) { qspi_push4(base, 0u, TAG_W4 | TAG_RXO); }
    ok = qspi_frame_run(base, count);
    for (uint32_t i = 0u; i < count; i += 4u) {
        uint32_t word = P32(base + Q_RXDATA4);
        out[i]      = (uint8_t)(word >> 0);
        out[i + 1u] = (uint8_t)(word >> 8);
        out[i + 2u] = (uint8_t)(word >> 16);
        out[i + 3u] = (uint8_t)(word >> 24);
    }
    return ok;
}

static uint32_t qspi_read_eb(uint32_t base, uint32_t address, uint32_t count, uint8_t *out)
{
    uint32_t ok;
    uint32_t half = count / 2u;
    qspi_frame_begin(base);
    qspi_push(base, CMD_QIO, TAG_W1 | TAG_NST);
    qspi_push4(base, qspi_address_word(address) | 0xFF000000u, TAG_W4 | TAG_NST);
    qspi_push(base, 0u, TAG_W4 | TAG_RXO | TAG_NST);
    qspi_push(base, 0u, TAG_W4 | TAG_RXO | TAG_NST);
    for (uint32_t i = 0u; i < count; i += 4u) { qspi_push4(base, 0u, TAG_W4 | TAG_RXO); }
    ok = qspi_frame_run(base, count);
    for (uint32_t i = 0u; i < half; i++) { out[i] = (uint8_t)(P32(base + Q_RXDATA) & 0xFFu); }
    for (uint32_t i = half; i < count; i += 4u) {
        uint32_t word = P32(base + Q_RXDATA4);
        out[i]      = (uint8_t)(word >> 0);
        out[i + 1u] = (uint8_t)(word >> 8);
        out[i + 2u] = (uint8_t)(word >> 16);
        out[i + 3u] = (uint8_t)(word >> 24);
    }
    return ok;
}

static uint32_t count_pattern_errors(const uint8_t *data, uint32_t address, uint32_t count)
{
    uint32_t bad = 0u;
    for (uint32_t i = 0u; i < count; i++) {
        if (data[i] != flash_byte(address + i)) { bad++; }
    }
    return bad;
}

static uint32_t count_value_errors(const uint8_t *data, uint32_t count, uint32_t value)
{
    uint32_t bad = 0u;
    for (uint32_t i = 0u; i < count; i++) {
        if (data[i] != (uint8_t)value) { bad++; }
    }
    return bad;
}

static uint8_t program_byte(uint32_t index)
{
    return (uint8_t)((index * 29u) + 0x31u);
}

int main(void)
{
    uint8_t  buf[32];
    uint32_t value;
    uint32_t bad;
    uint32_t ok;

    bkf_printf("\n  %s : QSPI0 and QSPI1 on the SoC\n", TEST_NAME);
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, 1u << 3);

    bkf_check_u32("QSPI0 ID register", P32(q0 + Q_ID), Q_ID_VALUE);
    bkf_check_u32("QSPI1 ID register", P32(q1 + Q_ID), Q_ID_VALUE);
    bkf_check_u32("QSPI0 CTRL resets to WP_HOLD_HIGH", P32(q0 + Q_CTRL), CTRL_WP_HOLD_HIGH);
    bkf_check_u32("QSPI1 CTRL resets to WP_HOLD_HIGH", P32(q1 + Q_CTRL), CTRL_WP_HOLD_HIGH);
    bkf_check_u32("QSPI1 STATUS: both FIFOs empty, no DATA_READY", P32(q1 + Q_STATUS), STATUS_TX_EMPTY | STATUS_RX_EMPTY);
    P32(q1 + Q_DIV)       = FLASH_DIV;
    P32(q1 + Q_CS_TIMING) = FLASH_CS_TIMING;

    qspi_frame_begin(q1);
    qspi_push(q1, CMD_JEDEC, TAG_W1 | TAG_NST);
    for (uint32_t i = 0u; i < 3u; i++) { qspi_push(q1, 0u, TAG_W1); }
    ok = qspi_frame_run(q1, 3u);
    bkf_check_u32("JEDEC ID frame finished", ok, 1u);
    bkf_check_u32("JEDEC manufacturer", P32(q1 + Q_RXDATA) & 0xFFu, 0xEFu);
    bkf_check_u32("JEDEC memory type", P32(q1 + Q_RXDATA) & 0xFFu, 0x40u);
#ifdef NEG_CONTROL
    bkf_check_u32("JEDEC capacity (negative control: expected value is wrong)", P32(q1 + Q_RXDATA) & 0xFFu, 0x18u);
#else
    bkf_check_u32("JEDEC capacity", P32(q1 + Q_RXDATA) & 0xFFu, 0x17u);
#endif
    bkf_check_u32("status 1: not busy, no write enable", qspi_read_reg(q1, CMD_RDSR1), 0x00u);
    bkf_check_u32("status 2: QE is off", qspi_read_reg(q1, CMD_RDSR2), 0x00u);

    bkf_check_u32("write enable frame", qspi_simple(q1, CMD_WREN), 1u);
    bkf_check_u32("status 1: write enable latch set", qspi_read_reg(q1, CMD_RDSR1), 0x02u);
    qspi_frame_begin(q1);
    qspi_push(q1, CMD_WRSR2, TAG_W1 | TAG_NST);
    qspi_push(q1, 0x02u, TAG_W1 | TAG_NST);
    bkf_check_u32("write status 2 frame", qspi_frame_run(q1, 0u), 1u);
    bkf_check_u32("status 2: QE is on", qspi_read_reg(q1, CMD_RDSR2), 0x02u);
    bkf_check_u32("status 1: write enable latch cleared", qspi_read_reg(q1, CMD_RDSR1), 0x00u);

    ok = qspi_read_6b(q1, 0x0100u, PATTERN_SIZE, buf);
    bkf_check_u32("6B quad output read finished", ok, 1u);
    bkf_check_u32("6B: 16 bytes equal the pattern", count_pattern_errors(buf, 0x0100u, PATTERN_SIZE), 0u);
    ok = qspi_read_6b(q1, 0x4A3Cu, 24u, buf);
    bkf_check_u32("6B at another address: 24 bytes equal the pattern", (ok != 0u) ? count_pattern_errors(buf, 0x4A3Cu, 24u) : 0xFFu, 0u);
    bkf_check_u32("RX FIFO empty after the reads", P32(q1 + Q_STATUS) & STATUS_RX_EMPTY, STATUS_RX_EMPTY);
    ok = qspi_read_eb(q1, 0x0343u, PATTERN_SIZE, buf);
    bkf_check_u32("EB quad I/O read finished", ok, 1u);
    bkf_check_u32("EB: 16 bytes equal the pattern", count_pattern_errors(buf, 0x0343u, PATTERN_SIZE), 0u);
    ok = qspi_read_eb(q1, 0xF0F0u, PATTERN_SIZE, buf);
    bkf_check_u32("EB at another address: 16 bytes equal the pattern", (ok != 0u) ? count_pattern_errors(buf, 0xF0F0u, PATTERN_SIZE) : 0xFFu, 0u);

    bkf_check_u32("write enable before the erase", qspi_simple(q1, CMD_WREN), 1u);
    qspi_frame_begin(q1);
    qspi_push(q1, CMD_ERASE, TAG_W1 | TAG_NST);
    qspi_push(q1, (ERASE_ADDR >> 16) & 0xFFu, TAG_W1 | TAG_NST);
    qspi_push(q1, (ERASE_ADDR >> 8) & 0xFFu, TAG_W1 | TAG_NST);
    qspi_push(q1, ERASE_ADDR & 0xFFu, TAG_W1 | TAG_NST);
    bkf_check_u32("sector erase frame", qspi_frame_run(q1, 0u), 1u);
    ok = qspi_read_6b(q1, PROGRAM_ADDR, PATTERN_SIZE, buf);
    bkf_check_u32("after the erase: 16 bytes are 0xFF", (ok != 0u) ? count_value_errors(buf, PATTERN_SIZE, 0xFFu) : 0xFFu, 0u);

    bkf_check_u32("write enable before the program", qspi_simple(q1, CMD_WREN), 1u);
    qspi_frame_begin(q1);
    qspi_push(q1, CMD_QPP, TAG_W1 | TAG_NST);
    qspi_push(q1, (PROGRAM_ADDR >> 16) & 0xFFu, TAG_W1 | TAG_NST);
    qspi_push(q1, (PROGRAM_ADDR >> 8) & 0xFFu, TAG_W1 | TAG_NST);
    qspi_push(q1, PROGRAM_ADDR & 0xFFu, TAG_W1 | TAG_NST);
    for (uint32_t i = 0u; i < PATTERN_SIZE; i += 4u) {
        uint32_t word = (uint32_t)program_byte(i) | ((uint32_t)program_byte(i + 1u) << 8) | ((uint32_t)program_byte(i + 2u) << 16) | ((uint32_t)program_byte(i + 3u) << 24);
        qspi_push4(q1, word, TAG_W4 | TAG_NST);
    }
    bkf_check_u32("quad page program frame", qspi_frame_run(q1, 0u), 1u);
    bkf_check_u32("status 1: program done, latch cleared", qspi_read_reg(q1, CMD_RDSR1), 0x00u);

    ok = qspi_read_6b(q1, PROGRAM_ADDR, PATTERN_SIZE, buf);
    bad = 0u;
    for (uint32_t i = 0u; i < PATTERN_SIZE; i++) {
        if (buf[i] != program_byte(i)) { bad++; }
    }
    bkf_check_u32("6B reads back the programmed bytes", (ok != 0u) ? bad : 0xFFu, 0u);
    ok = qspi_read_eb(q1, PROGRAM_ADDR, PATTERN_SIZE, buf);
    bad = 0u;
    for (uint32_t i = 0u; i < PATTERN_SIZE; i++) {
        if (buf[i] != program_byte(i)) { bad++; }
    }
    bkf_check_u32("EB reads back the programmed bytes", (ok != 0u) ? bad : 0xFFu, 0u);
    ok = qspi_read_6b(q1, PROGRAM_ADDR - 4u, 4u, buf);
    bkf_check_u32("the 4 bytes before the page data are still erased", (ok != 0u) ? count_value_errors(buf, 4u, 0xFFu) : 0xFFu, 0u);
    ok = qspi_read_6b(q1, PROGRAM_ADDR + PATTERN_SIZE, 4u, buf);
    bkf_check_u32("the 4 bytes after the page data are still erased", (ok != 0u) ? count_value_errors(buf, 4u, 0xFFu) : 0xFFu, 0u);

    P32(q0 + Q_DIV) = 2u;
    P32(q0 + Q_CTRL)     = CTRL_WP_HOLD_HIGH | CTRL_LOOPBACK | CTRL_CS_SEL3;
    P32(q0 + Q_FIFO_CMD) = 3u;
    qspi_push4(q0, 0x7E3C5A96u, TAG_W4 | TAG_RXO);
    qspi_push4(q0, 0x01FE8C42u, TAG_W4 | TAG_RXO);
    P32(q0 + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_LOOPBACK | CTRL_CS_SEL3 | CTRL_EN;
    bkf_check_u32("QSPI0 loopback: 8 bytes arrive", qspi_wait_rx(q0, 8u), 1u);
    bkf_check_u32("QSPI0 loopback: RXDATA4 first word", P32(q0 + Q_RXDATA4), 0x7E3C5A96u);
    bkf_check_u32("QSPI0 loopback: RXDATA4 second word", P32(q0 + Q_RXDATA4), 0x01FE8C42u);
    P32(q0 + Q_CTRL) = CTRL_WP_HOLD_HIGH;
    P32(q0 + Q_FMT)  = 0u;

    PLIC_PRIORITY(QSPI0_IRQ_ID) = 1u;
    PLIC_PRIORITY(QSPI1_IRQ_ID) = 1u;
    PLIC_ENABLE_CTX0_W0         = 1u << QSPI0_IRQ_ID;
    PLIC_ENABLE_W1              = 1u << (QSPI1_IRQ_ID - 32u);
    PLIC_THRESHOLD_CTX0         = 0u;
    P32(q0 + Q_INT_STATUS)      = 0x7F0u;
    P32(q1 + Q_INT_STATUS)      = 0x7F0u;
    P32(q0 + Q_INT_EN)          = INT_DATA_READY_RISE;
    P32(q1 + Q_INT_EN)          = INT_DATA_READY_RISE;
    bkf_check_u32("no DATA_READY before the bench raises it (QSPI0)", P32(q0 + Q_STATUS) & STATUS_DATA_READY, 0u);
    bkf_check_u32("no PLIC source pending yet", (PLIC_PENDING_W0 & (1u << QSPI0_IRQ_ID)) | PLIC_PENDING_W1, 0u);

    *SIM_QSPI_ADDR = 2u;
    bkf_check_u32("bench register reads back", *SIM_QSPI_ADDR, 2u);
    qspi_idle_cycles(20u);
    bkf_check_u32("QSPI1 STATUS shows DATA_READY", (P32(q1 + Q_STATUS) & STATUS_DATA_READY) != 0u, 1u);
    bkf_check_u32("QSPI0 STATUS does not (its own pin is low)", P32(q0 + Q_STATUS) & STATUS_DATA_READY, 0u);
    bkf_check_u32("QSPI1 INT_STATUS has the sticky rising edge bit", (P32(q1 + Q_INT_STATUS) & INT_DATA_READY_RISE) != 0u, 1u);
    bkf_check_u32("QSPI0 INT_STATUS has not", P32(q0 + Q_INT_STATUS) & INT_DATA_READY_RISE, 0u);
    bkf_check_u32("PLIC source 33 is pending", (PLIC_PENDING_W1 >> (QSPI1_IRQ_ID - 32u)) & 1u, 1u);
    bkf_check_u32("PLIC source 11 is not", (PLIC_PENDING_W0 >> QSPI0_IRQ_ID) & 1u, 0u);
    bkf_check_u32("the claim returns QSPI1 (33)", PLIC_CLAIM_CTX0, QSPI1_IRQ_ID);
    P32(q1 + Q_INT_STATUS) = INT_DATA_READY_RISE;
    PLIC_CLAIM_CTX0        = QSPI1_IRQ_ID;
    bkf_check_u32("INT_STATUS bit cleared by writing 1", P32(q1 + Q_INT_STATUS) & INT_DATA_READY_RISE, 0u);
    bkf_check_u32("a level that stays high makes no new event", PLIC_PENDING_W1, 0u);
    *SIM_QSPI_ADDR = 0u;
    qspi_idle_cycles(20u);
    bkf_check_u32("QSPI1 STATUS DATA_READY falls with the pin", P32(q1 + Q_STATUS) & STATUS_DATA_READY, 0u);

    *SIM_QSPI_ADDR = 1u;
    qspi_idle_cycles(20u);
    bkf_check_u32("QSPI0 STATUS shows DATA_READY", (P32(q0 + Q_STATUS) & STATUS_DATA_READY) != 0u, 1u);
    bkf_check_u32("PLIC source 11 is pending", (PLIC_PENDING_W0 >> QSPI0_IRQ_ID) & 1u, 1u);
    bkf_check_u32("the claim returns QSPI0 (11)", PLIC_CLAIM_CTX0, QSPI0_IRQ_ID);
    P32(q0 + Q_INT_STATUS) = INT_DATA_READY_RISE;
    PLIC_CLAIM_CTX0        = QSPI0_IRQ_ID;
    bkf_check_u32("QSPI1 INT_STATUS stayed clear", P32(q1 + Q_INT_STATUS) & INT_DATA_READY_RISE, 0u);
    *SIM_QSPI_ADDR = 0u;
    P32(q0 + Q_INT_EN)   = 0u;
    P32(q1 + Q_INT_EN)   = 0u;
    PLIC_ENABLE_CTX0_W0  = 0u;
    PLIC_ENABLE_W1       = 0u;

    value = P32(q0 + Q_ID) ^ P32(q1 + Q_ID);
    bkf_check_u32("both IDs are equal at the end", value, 0u);
    return bkf_summary(TEST_NAME);
}
