/* crc_hw.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CRC_BYTES 64u

static uint8_t g_buf[CRC_BYTES] __attribute__((aligned(4)));

static uint32_t sw_crc(const uint8_t *data, uint32_t len, uint32_t width, uint32_t poly, uint32_t init, uint32_t refin, uint32_t refout, uint32_t xorout) {
    uint32_t mask = (width == 32u) ? 0xFFFFFFFFu : ((1u << width) - 1u);
    uint32_t top = 1u << (width - 1u);
    uint32_t crc = init & mask;
    uint32_t result = 0u;
    uint32_t i;
    uint32_t bit;
    uint32_t value;
    uint32_t feedback;
    for (i = 0u; i < len; i++) {
        value = data[i];
        for (bit = 0u; bit < 8u; bit++) {
            if (refin != 0u) {
                feedback = ((crc & top) != 0u) ^ ((value >> bit) & 1u);
            } else {
                feedback = ((crc & top) != 0u) ^ ((value >> (7u - bit)) & 1u);
            }
            crc = (crc << 1) & mask;
            if (feedback != 0u) {
                crc ^= (poly & mask);
            }
        }
    }
    if (refout != 0u) {
        for (bit = 0u; bit < width; bit++) {
            result |= ((crc >> bit) & 1u) << (width - 1u - bit);
        }
    } else {
        result = crc;
    }
    return (result ^ xorout) & mask;
}

static void crc_setup(uint32_t size_bits, uint32_t poly, uint32_t init, uint32_t refin, uint32_t refout, uint32_t xorout) {
    CRC_POLY = poly;
    CRC_INIT = init;
    CRC_XOROUT = xorout;
    CRC_CTRL = CRC_CTRL_RESET | size_bits | ((refin != 0u) ? CRC_CTRL_REV_IN : 0u) | ((refout != 0u) ? CRC_CTRL_REV_OUT : 0u);
}

static void crc_feed_bytes(const uint8_t *data, uint32_t len) {
    uint32_t i;
    for (i = 0u; i < len; i++) {
        CRC_DATA8 = data[i];
    }
}

static void crc_feed_words(const uint8_t *data, uint32_t words) {
    uint32_t i;
    for (i = 0u; i < words; i++) {
        CRC_DATA = ((const uint32_t *)(const void *)data)[i];
    }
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

static void catalogue(const char *name, uint32_t size_bits, uint32_t width, uint32_t poly, uint32_t init, uint32_t refin, uint32_t refout, uint32_t xorout, uint32_t check) {
    static const uint8_t text[9] = {'1', '2', '3', '4', '5', '6', '7', '8', '9'};
    crc_setup(size_bits, poly, init, refin, refout, xorout);
    crc_feed_bytes(text, 9u);
    bkf_check_u32(name, CRC_DATA, expected(check));
    bkf_check_u32("  software model agrees", sw_crc(text, 9u, width, poly, init, refin, refout, xorout), check);
}

int main(void) {
    uint32_t i;
    uint32_t seed = 0x1D872B41u;
    uint32_t hw;
    uint32_t saved;
    uint32_t other;

    bkf_printf("\n  crc_hw : CRC unit against a software CRC\n");

    bkf_check_u32("CTRL reset value", CRC_CTRL, 0x00000018u);
    bkf_check_u32("INIT reset value", CRC_INIT, 0xFFFFFFFFu);
    bkf_check_u32("POLY reset value", CRC_POLY, 0x04C11DB7u);
    bkf_check_u32("XOROUT reset value", CRC_XOROUT, 0xFFFFFFFFu);
    bkf_check_u32("VALUE reset value", CRC_VALUE, 0xFFFFFFFFu);
    bkf_check_u32("undecoded offset 0x18 reads 0", MMIO32(CRC_BASE_ADDR + 0x18u), 0u);
    bkf_check_u32("last word of the window reads 0", MMIO32(CRC_BASE_ADDR + 0xFFFCu), 0u);

    catalogue("CRC-32 of 123456789", CRC_CTRL_SIZE_32, 32u, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu, 0xCBF43926u);
    catalogue("CRC-32C of 123456789", CRC_CTRL_SIZE_32, 32u, 0x1EDC6F41u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu, 0xE3069283u);
    catalogue("CRC-16/CCITT-FALSE of 123456789", CRC_CTRL_SIZE_16, 16u, 0x1021u, 0xFFFFu, 0u, 0u, 0u, 0x29B1u);
    catalogue("CRC-16/ARC of 123456789", CRC_CTRL_SIZE_16, 16u, 0x8005u, 0u, 1u, 1u, 0u, 0xBB3Du);
    catalogue("CRC-8/SMBUS of 123456789", CRC_CTRL_SIZE_8, 8u, 0x07u, 0u, 0u, 0u, 0u, 0xF4u);
    catalogue("CRC-7/MMC of 123456789", CRC_CTRL_SIZE_7, 7u, 0x09u, 0u, 0u, 0u, 0u, 0x75u);

    for (i = 0u; i < CRC_BYTES; i++) {
        seed = (seed * 1664525u) + 1013904223u;
        g_buf[i] = (uint8_t)(seed >> 24);
    }
    crc_setup(CRC_CTRL_SIZE_32, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu);
    crc_feed_words(g_buf, CRC_BYTES / 4u);
    hw = CRC_DATA;
    bkf_check_u32("CRC-32 of 64 bytes, word stores", hw, sw_crc(g_buf, CRC_BYTES, 32u, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu));
    crc_setup(CRC_CTRL_SIZE_16, 0x1021u, 0xFFFFu, 0u, 0u, 0u);
    crc_feed_bytes(g_buf, CRC_BYTES);
    hw = CRC_DATA;
    bkf_check_u32("CRC-16 of 64 bytes, byte stores", hw, sw_crc(g_buf, CRC_BYTES, 16u, 0x1021u, 0xFFFFu, 0u, 0u, 0u));

    crc_setup(CRC_CTRL_SIZE_32, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu);
    crc_feed_words(g_buf, 8u);
    CRC_DATA16 = (uint16_t)(g_buf[32] | ((uint32_t)g_buf[33] << 8));
    CRC_DATA8 = g_buf[34];
    CRC_DATA8 = g_buf[35];
    CRC_DATA8 = g_buf[36];
    hw = CRC_DATA;
    bkf_check_u32("CRC-32 of 37 bytes, words + half word + bytes", hw, sw_crc(g_buf, 37u, 32u, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu));

    crc_setup(CRC_CTRL_SIZE_32, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu);
    crc_feed_words(g_buf, 4u);
    saved = CRC_VALUE;
    CRC_CTRL = CRC_CTRL_RESET | CRC_CTRL_SIZE_32 | CRC_CTRL_REV_IN | CRC_CTRL_REV_OUT;
    crc_feed_words(&g_buf[32], 2u);
    other = CRC_DATA;
    bkf_check_u32("second stream in between", other, sw_crc(&g_buf[32], 8u, 32u, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu));
    CRC_VALUE = saved;
    crc_feed_words(&g_buf[16], 12u);
    hw = CRC_DATA;
    bkf_check_u32("first stream continued after VALUE restore", hw, sw_crc(g_buf, 64u, 32u, 0x04C11DB7u, 0xFFFFFFFFu, 1u, 1u, 0xFFFFFFFFu));
    bkf_check_u32("BUSY is 0 when software reads CTRL", CRC_CTRL & CRC_CTRL_BUSY, 0u);

    return bkf_summary("crc_hw");
}
