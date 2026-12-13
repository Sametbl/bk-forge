/* app.c : BK-Forge SoC test program */
#include <stdint.h>
#include "test_table.h"

#define UART_BASE_ADDR        0x19000000u
#define UART_DR_OFFSET        0x000u
#define UART_FR_OFFSET        0x018u
#define UART_FR_BUSY          (1u << 3)
#define UART_FR_TXFF          (1u << 5)
#define UART_FR_TXFE          (1u << 7)
#define GPIO_BOOT_MODE_ADDR   0x19500088u
#define SIM_HALT_ADDR         0x1000FFF0u
#define SIM_HALT_MAGIC        0xAAu

static volatile uint32_t *uart_register(uint32_t offset) {
    return (volatile uint32_t *)(uintptr_t)(UART_BASE_ADDR + offset);
}

static void uart_put_byte(uint8_t value) {
    while ((*uart_register(UART_FR_OFFSET) & UART_FR_TXFF) != 0u) { }
    *uart_register(UART_DR_OFFSET) = value;
}

static void uart_put_text(const char *text) {
    while (*text != '\0') uart_put_byte((uint8_t)*text++);
}

static void uart_put_hex(uint32_t value) {
    int shift;

    for (shift = 28; shift >= 0; shift -= 4) uart_put_byte((uint8_t)"0123456789abcdef"[(value >> shift) & 15u]);
}

static uint32_t crc32_of_table(void) {
    uint32_t crc = 0xFFFFFFFFu;
    uint32_t index;
    uint32_t bit;

    for (index = 0u; index < sizeof(test_table); ++index) {
        crc ^= test_table[index];
        for (bit = 0u; bit < 8u; ++bit) crc = (crc >> 1) ^ (0xEDB88320u & (0u - (crc & 1u)));
    }
    return crc ^ 0xFFFFFFFFu;
}

void app_main(void) {
    static const char *const mode_name[4] = { "UART-BOOT", "SPI-BOOT", "I2C-BOOT", "JTAG-BOOT" };
    uint32_t boot_mode = *(volatile uint32_t *)(uintptr_t)GPIO_BOOT_MODE_ADDR & 3u;
    uint32_t crc       = crc32_of_table();

    uart_put_text(mode_name[boot_mode]);
    uart_put_text((crc == TABLE_CRC32) ? ": PASS" : ": FAIL");
    uart_put_text(" boot_mode=");
    uart_put_byte((uint8_t)('0' + boot_mode));
    uart_put_text(" crc32=0x");
    uart_put_hex(crc);
    uart_put_text("\r\n");
    while ((*uart_register(UART_FR_OFFSET) & (UART_FR_TXFE | UART_FR_BUSY)) != UART_FR_TXFE) { }

#ifdef SIM_HALT
    *(volatile uint32_t *)(uintptr_t)SIM_HALT_ADDR = SIM_HALT_MAGIC;
#endif
    for (;;) { }
}
