/* boot_common.h : BK-Forge SoC test program */
#ifndef BOOT_COMMON_H
#define BOOT_COMMON_H

#include <stdint.h>

#define GPIO_BASE_ADDR        0x19500000u
#define GPIO_BOOT_MODE_OFFSET 0x088u

#define BOOT_MODE_UART        0u
#define BOOT_MODE_SPI_FLASH   1u
#define BOOT_MODE_I2C_EEPROM  2u
#define BOOT_MODE_JTAG        3u

#define BOOT_MAGIC            0x5352414Du
#define PROGRAM_MIN_ADDR      0x80002000u
#define PROGRAM_MAX_ADDR      0x8003F000u
#define HEADER_WORDS          5u

#ifndef BOOT_CLK_HZ
#define BOOT_CLK_HZ           150000000u
#endif

#define BOOT_UART_BAUD        115200u
#define BOOT_UART_DIV64       ((BOOT_CLK_HZ * 4u + BOOT_UART_BAUD / 2u) / BOOT_UART_BAUD)
#define BOOT_SPI_SCK_HZ       781250u
#define BOOT_I2C_SCL_HZ       100000u
#define BOOT_MTIME_HZ         BOOT_CLK_HZ

#define BOOT_MS(ms)           ((BOOT_MTIME_HZ / 1000u) * (ms))
#define BOOT_US(us)           (((BOOT_MTIME_HZ / 1000u) * (us)) / 1000u)
#define BOOT_FLASH_POWERUP_MS 10u
#define BOOT_FLASH_WAKE_US    50u
#define BOOT_EEPROM_READY_MS  10u
#define BOOT_TRIES            3u
#define BOOT_RETRY_GAP_MS     5u

#define BOOT_SD_IMAGE_BLOCK   1u
#define BOOT_SD_SLOW_HZ       400000u
#define BOOT_SD_FAST_HZ       3125000u
#define BOOT_SD_INIT_MS       1000u
#define BOOT_SD_TOKEN_MS      200u

#define BOOT_OK               0u
#define BOOT_ERR_NO_RESPONSE  1u
#define BOOT_ERR_HEADER       2u
#define BOOT_ERR_CRC          3u

uint32_t boot_mtime_low(void);
void     uart_put_text(const char *text);
void     uart_drain(void);
void     gpio_set(uint32_t pins);
void     gpio_clear(uint32_t pins);
void     boot_jump(uint32_t entry_address);

int      header_is_valid(const uint32_t header[HEADER_WORDS]);
uint32_t crc32_update(uint32_t crc, uint8_t value);

uint32_t    boot_from_spi_flash(void);
uint32_t    boot_from_sd_card(void);
uint32_t    boot_from_i2c_eeprom(void);
const char *boot_error_text(uint32_t error);

#endif
