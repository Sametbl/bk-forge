/* boot_media.c : BK-Forge SoC test program */
#include <stdint.h>
#include "boot_common.h"

#define SPI0_BASE_ADDR        0x19200000u
#define SPI_CTRL_OFFSET       0x00u
#define SPI_STATUS_OFFSET     0x04u
#define SPI_DIV_OFFSET        0x08u
#define SPI_TXDATA_OFFSET     0x10u
#define SPI_RXDATA_OFFSET     0x14u
#define SPI_FIFO_CMD_OFFSET   0x28u
#define SPI_CTRL_EN           (1u << 0)
#define SPI_CTRL_CS_MANUAL    (1u << 5)
#define SPI_CTRL_CS_ON        (1u << 6)
#define SPI_CTRL_WP_HOLD      (1u << 10)
#define SPI_STATUS_BUSY       (1u << 0)
#define SPI_STATUS_TX_FULL    (1u << 2)
#define SPI_STATUS_RX_EMPTY   (1u << 3)
#define SPI_FIFO_FLUSH_BOTH   3u
#define SPI_DIV_VALUE         (BOOT_CLK_HZ / (2u * BOOT_SPI_SCK_HZ))
#define SPI_FLASH_READ        0x03u
#define SPI_FLASH_WAKE        0xABu

#define I2C0_BASE_ADDR        0x19300000u
#define I2C_CTRL_OFFSET       0x000u
#define I2C_STATUS_OFFSET     0x004u
#define I2C_CMD_OFFSET        0x008u
#define I2C_TXDATA_OFFSET     0x00Cu
#define I2C_RXDATA_OFFSET     0x010u
#define I2C_SCL_LOW_OFFSET    0x014u
#define I2C_SCL_HIGH_OFFSET   0x018u
#define I2C_INT_STAT_OFFSET   0x01Cu
#define I2C_CTRL_ENABLE       (1u << 0)
#define I2C_CTRL_CLEAR        (1u << 1)
#define I2C_STATUS_ACTIVE     (1u << 1)
#define I2C_STATUS_TX_FULL    (1u << 2)
#define I2C_STATUS_RX_EMPTY   (1u << 5)
#define I2C_STATUS_CMD_FULL   (1u << 6)
#define I2C_STATUS_CMD_EMPTY  (1u << 7)
#define I2C_INT_NACK          (1u << 2)
#define I2C_INT_ALL           0xFu
#define I2C_CMD_START         (1u << 0)
#define I2C_CMD_STOP          (1u << 1)
#define I2C_CMD_READ          (1u << 2)
#define I2C_CMD_WRITE         (1u << 3)
#define I2C_CMD_NACK          (1u << 4)
#define I2C_DEVICE_ADDR       0x50u
#define I2C_PERIOD_CLOCKS     (BOOT_CLK_HZ / BOOT_I2C_SCL_HZ)
#define I2C_SCL_LOW_CLOCKS    (((I2C_PERIOD_CLOCKS - 10u) * 52u) / 100u)
#define I2C_SCL_HIGH_CLOCKS   (I2C_PERIOD_CLOCKS - 10u - I2C_SCL_LOW_CLOCKS)

#define WAIT_LIMIT            200000u
#define LED_LOADING           (1u << 30)
#define LED_COMPLETE          (1u << 31)

typedef int (*read_byte_t)(void *context, uint32_t is_last);

static const char spi_name[]            = "SPI flash";
static const char i2c_name[]            = "I2C EEPROM";
static const char no_response_reason[]  = "no response";
static const char bad_header_reason[]   = "header invalid or blank";
static const char crc_reason[]          = "payload CRC-32 mismatch";
static const char success_text_start[]  = "MARS bootloader success: payload loaded from ";
static const char success_text_end[]    = ", CRC-32 passed\r\n";

static volatile uint32_t *spi_register(uint32_t offset) {
    return (volatile uint32_t *)(uintptr_t)(SPI0_BASE_ADDR + offset);
}

static volatile uint32_t *i2c_register(uint32_t offset) {
    return (volatile uint32_t *)(uintptr_t)(I2C0_BASE_ADDR + offset);
}

const char *boot_error_text(uint32_t error) {
    if (error == BOOT_ERR_HEADER) return bad_header_reason;
    if (error == BOOT_ERR_CRC)    return crc_reason;
    return no_response_reason;
}

static void boot_wait_ticks(uint32_t ticks) {
    uint32_t start = boot_mtime_low();
    while ((uint32_t)(boot_mtime_low() - start) < ticks) { }
}

static void boot_wait_since_reset(uint32_t ticks) {
    while ((int32_t)(boot_mtime_low() - ticks) < 0) { }
}

static uint32_t load_image(read_byte_t read_byte, void *context, uint32_t *entry_address) {
    uint32_t header[HEADER_WORDS];
    uint8_t *program;
    uint32_t word_index;
    uint32_t byte_index;
    uint32_t crc;

    for (word_index = 0u; word_index < HEADER_WORDS; ++word_index) {
        uint32_t value = 0u;
        for (byte_index = 0u; byte_index < 4u; ++byte_index) {
            int byte = read_byte(context, 0u);
            if (byte < 0) return BOOT_ERR_NO_RESPONSE;
            value |= (uint32_t)byte << (8u * byte_index);
        }
        header[word_index] = value;
    }
    if (!header_is_valid(header)) return BOOT_ERR_HEADER;

    program = (uint8_t *)(uintptr_t)header[1];
    crc     = 0xFFFFFFFFu;
    gpio_set(LED_LOADING);
    for (byte_index = 0u; byte_index < header[3]; ++byte_index) {
        int byte = read_byte(context, (byte_index + 1u == header[3]) ? 1u : 0u);
        if (byte < 0) return BOOT_ERR_NO_RESPONSE;
        program[byte_index] = (uint8_t)byte;
        crc = crc32_update(crc, (uint8_t)byte);
    }
    gpio_clear(LED_LOADING);
    if ((crc ^ 0xFFFFFFFFu) != header[4]) return BOOT_ERR_CRC;

    *entry_address = header[2];
    return BOOT_OK;
}

static uint32_t boot_image(const char *name, read_byte_t read_byte, void *context) {
    uint32_t entry_address = 0u;
    uint32_t error = load_image(read_byte, context, &entry_address);

    if (error != BOOT_OK) {
        gpio_clear(LED_LOADING);
        return error;
    }
    gpio_set(LED_COMPLETE);
    uart_put_text(success_text_start);
    uart_put_text(name);
    uart_put_text(success_text_end);
    boot_jump(entry_address);
    return BOOT_OK;
}

static int spi_exchange(uint32_t value) {
    uint32_t wait;

    for (wait = 0u; (*spi_register(SPI_STATUS_OFFSET) & SPI_STATUS_TX_FULL) != 0u; ++wait) if (wait > WAIT_LIMIT) return -1;
    *spi_register(SPI_TXDATA_OFFSET) = value;
    for (wait = 0u; (*spi_register(SPI_STATUS_OFFSET) & SPI_STATUS_RX_EMPTY) != 0u; ++wait) if (wait > WAIT_LIMIT) return -1;
    return (int)(*spi_register(SPI_RXDATA_OFFSET) & 0xFFu);
}

static void spi_release_chip_select(void) {
    uint32_t wait;

    for (wait = 0u; (*spi_register(SPI_STATUS_OFFSET) & SPI_STATUS_BUSY) != 0u; ++wait) if (wait > WAIT_LIMIT) break;
    *spi_register(SPI_CTRL_OFFSET) = SPI_CTRL_EN | SPI_CTRL_WP_HOLD;
}

static int spi_read_byte(void *context, uint32_t is_last) {
    (void)context;
    (void)is_last;
    return spi_exchange(0u);
}

static void spi_configure(void) {
    *spi_register(SPI_CTRL_OFFSET)     = SPI_CTRL_WP_HOLD;
    *spi_register(SPI_FIFO_CMD_OFFSET) = SPI_FIFO_FLUSH_BOTH;
    *spi_register(SPI_DIV_OFFSET)      = SPI_DIV_VALUE;
}

static void spi_wake_flash(void) {
    spi_configure();
    *spi_register(SPI_CTRL_OFFSET) = SPI_CTRL_EN | SPI_CTRL_CS_MANUAL | SPI_CTRL_CS_ON | SPI_CTRL_WP_HOLD;
    (void)spi_exchange(SPI_FLASH_WAKE);
    spi_release_chip_select();
    boot_wait_ticks(BOOT_US(BOOT_FLASH_WAKE_US));
}

static uint32_t spi_read_image(void) {
    uint32_t address_byte;
    uint32_t error = BOOT_ERR_NO_RESPONSE;

    spi_configure();
    *spi_register(SPI_CTRL_OFFSET) = SPI_CTRL_EN | SPI_CTRL_CS_MANUAL | SPI_CTRL_CS_ON | SPI_CTRL_WP_HOLD;
    if (spi_exchange(SPI_FLASH_READ) >= 0) {
        for (address_byte = 0u; address_byte < 3u; ++address_byte) (void)spi_exchange(0u);
        error = boot_image(spi_name, spi_read_byte, (void *)0);
    }
    spi_release_chip_select();
    return error;
}

uint32_t boot_from_spi_flash(void) {
    uint32_t error;
    uint32_t attempt;

    boot_wait_since_reset(BOOT_MS(BOOT_FLASH_POWERUP_MS));
    spi_wake_flash();
    for (attempt = 1u; ; ++attempt) {
        error = spi_read_image();
        if (error == BOOT_OK || attempt >= BOOT_TRIES) return error;
        boot_wait_ticks(BOOT_MS(BOOT_RETRY_GAP_MS));
    }
}

#define SPI_CTRL_CS2          (2u << 8)
#define SD_CTRL_IDLE          (SPI_CTRL_EN | SPI_CTRL_CS_MANUAL | SPI_CTRL_CS2 | SPI_CTRL_WP_HOLD)
#define SD_BLOCK_BYTES        512u
#define SD_TOKEN_START        0xFE
#define SD_READY_BYTES        2000u

static const char sd_name[] = "microSD card";

typedef struct {
    uint32_t next_block;
    uint32_t block_open;
    uint32_t block_offset;
    uint32_t address_scale;
} sd_state_t;

static void spi_wait_idle(void) {
    uint32_t wait;

    for (wait = 0u; ((*spi_register(SPI_STATUS_OFFSET) & SPI_STATUS_BUSY) != 0u) && (wait < WAIT_LIMIT); ++wait) { }
}

static void sd_set_clock(uint32_t hz) {
    spi_wait_idle();
    *spi_register(SPI_DIV_OFFSET) = (BOOT_CLK_HZ + 2u * hz - 1u) / (2u * hz);
}

static void sd_select(void) {
    spi_wait_idle();
    *spi_register(SPI_CTRL_OFFSET) = SD_CTRL_IDLE | SPI_CTRL_CS_ON;
}

static void sd_deselect(void) {
    spi_wait_idle();
    *spi_register(SPI_CTRL_OFFSET) = SD_CTRL_IDLE;
    (void)spi_exchange(0xFFu);
}

static uint32_t sd_crc7(const uint8_t *data, uint32_t length) {
    uint32_t crc = 0u;
    uint32_t index;
    uint32_t bit;

    for (index = 0u; index < length; ++index) {
        uint32_t value = data[index];
        for (bit = 0u; bit < 8u; ++bit) {
            uint32_t feedback = ((crc >> 6) ^ (value >> 7)) & 1u;
            crc = (crc << 1) & 0x7Fu;
            if (feedback != 0u) crc ^= 0x09u;
            value = (value << 1) & 0xFFu;
        }
    }
    return (crc << 1) | 1u;
}

static uint32_t sd_command(uint32_t command, uint32_t argument) {
    uint8_t  frame[6];
    uint32_t index;
    int      r1 = -1;

    frame[0] = (uint8_t)(0x40u | command);
    frame[1] = (uint8_t)(argument >> 24);
    frame[2] = (uint8_t)(argument >> 16);
    frame[3] = (uint8_t)(argument >> 8);
    frame[4] = (uint8_t)argument;
    frame[5] = (uint8_t)sd_crc7(frame, 5u);
    sd_select();
    for (index = 0u; (command != 0u) && (index < SD_READY_BYTES); ++index) {
        if (spi_exchange(0xFFu) == 0xFF) break;
    }
    for (index = 0u; index < 6u; ++index) {
        (void)spi_exchange(frame[index]);
    }
    for (index = 0u; index < 10u; ++index) {
        r1 = spi_exchange(0xFFu);
        if ((r1 >= 0) && ((r1 & 0x80) == 0)) break;
    }
    return ((r1 < 0) || ((r1 & 0x80) != 0)) ? 0xFFu : (uint32_t)r1;
}

static uint32_t sd_app_command(uint32_t command, uint32_t argument) {
    uint32_t r1 = sd_command(55u, 0u);

    sd_deselect();
    if (r1 > 1u) return r1;
    return sd_command(command, argument);
}

static uint32_t sd_read_trailer(void) {
    uint32_t value = 0u;
    uint32_t index;

    for (index = 0u; index < 4u; ++index) {
        value = (value << 8) | ((uint32_t)spi_exchange(0xFFu) & 0xFFu);
    }
    sd_deselect();
    return value;
}

static int sd_start(sd_state_t *sd) {
    uint32_t index;
    uint32_t r1 = 0xFFu;
    uint32_t trailer;
    uint32_t version2;
    uint32_t start;

    spi_configure();
    sd_set_clock(BOOT_SD_SLOW_HZ);
    *spi_register(SPI_CTRL_OFFSET) = SD_CTRL_IDLE;
    for (index = 0u; index < 10u; ++index) {
        (void)spi_exchange(0xFFu);
    }
    for (index = 0u; (index < 10u) && (r1 != 1u); ++index) {
        r1 = sd_command(0u, 0u);
        sd_deselect();
    }
    if (r1 != 1u) return 0;

    r1 = sd_command(8u, 0x1AAu);
    trailer = sd_read_trailer();
    version2 = (r1 == 1u) ? 1u : 0u;
    if ((version2 != 0u) && ((trailer & 0xFFFu) != 0x1AAu)) return 0;

    start = boot_mtime_low();
    do {
        r1 = sd_app_command(41u, (version2 != 0u) ? 0x40000000u : 0u);
        sd_deselect();
    } while ((r1 == 1u) && ((uint32_t)(boot_mtime_low() - start) < BOOT_MS(BOOT_SD_INIT_MS)));
    if (r1 != 0u) return 0;

    sd->address_scale = SD_BLOCK_BYTES;
    if (version2 != 0u) {
        r1 = sd_command(58u, 0u);
        trailer = sd_read_trailer();
        if ((r1 == 0u) && ((trailer & 0x40000000u) != 0u)) sd->address_scale = 1u;
    }
    if (sd->address_scale != 1u) {
        (void)sd_command(16u, SD_BLOCK_BYTES);
        sd_deselect();
    }
    sd_set_clock(BOOT_SD_FAST_HZ);
    return 1;
}

static void sd_close_block(sd_state_t *sd) {
    if (sd->block_open == 0u) return;
    while (sd->block_offset < SD_BLOCK_BYTES + 2u) {
        (void)spi_exchange(0xFFu);
        ++sd->block_offset;
    }
    sd->block_open = 0u;
    sd_deselect();
}

static int sd_read_byte(void *context, uint32_t is_last) {
    sd_state_t *sd = (sd_state_t *)context;
    uint32_t    start;
    int         value;

    if (sd->block_open == 0u) {
        if (sd_command(17u, sd->next_block * sd->address_scale) != 0u) { sd_deselect(); return -1; }
        start = boot_mtime_low();
        do {
            value = spi_exchange(0xFFu);
        } while ((value == 0xFF) && ((uint32_t)(boot_mtime_low() - start) < BOOT_MS(BOOT_SD_TOKEN_MS)));
        if (value != SD_TOKEN_START) { sd_deselect(); return -1; }
        sd->block_open = 1u;
        sd->block_offset = 0u;
        ++sd->next_block;
    }
    value = spi_exchange(0xFFu);
    ++sd->block_offset;
    if ((sd->block_offset == SD_BLOCK_BYTES) || (is_last != 0u)) sd_close_block(sd);
    return value;
}

static uint32_t sd_read_image(sd_state_t *sd) {
    uint32_t error;

    sd->next_block = BOOT_SD_IMAGE_BLOCK;
    sd->block_open = 0u;
    sd->block_offset = 0u;
    error = boot_image(sd_name, sd_read_byte, sd);
    sd_close_block(sd);
    return error;
}

uint32_t boot_from_sd_card(void) {
    sd_state_t sd;
    uint32_t   error;
    uint32_t   attempt;

    if (!sd_start(&sd)) {
        spi_release_chip_select();
        return BOOT_ERR_NO_RESPONSE;
    }
    for (attempt = 1u; ; ++attempt) {
        error = sd_read_image(&sd);
        if ((error == BOOT_OK) || (attempt >= BOOT_TRIES)) break;
        boot_wait_ticks(BOOT_MS(BOOT_RETRY_GAP_MS));
    }
    spi_release_chip_select();
    return error;
}

static void i2c_push_tx(uint32_t value) {
    while ((*i2c_register(I2C_STATUS_OFFSET) & I2C_STATUS_TX_FULL) != 0u) { }
    *i2c_register(I2C_TXDATA_OFFSET) = value;
}

static void i2c_push_cmd(uint32_t command) {
    while ((*i2c_register(I2C_STATUS_OFFSET) & I2C_STATUS_CMD_FULL) != 0u) { }
    *i2c_register(I2C_CMD_OFFSET) = command;
}

static int i2c_wait_idle(void) {
    uint32_t wait;

    for (wait = 0u; wait < WAIT_LIMIT; ++wait) {
        uint32_t status = *i2c_register(I2C_STATUS_OFFSET);
        if ((status & I2C_STATUS_ACTIVE) == 0u && (status & I2C_STATUS_CMD_EMPTY) != 0u) return 1;
    }
    return 0;
}

static int i2c_read_byte_raw(uint32_t is_last) {
    uint32_t wait;

    i2c_push_cmd(I2C_CMD_READ | ((is_last != 0u) ? (I2C_CMD_NACK | I2C_CMD_STOP) : 0u));
    for (wait = 0u; wait < WAIT_LIMIT; ++wait) {
        if ((*i2c_register(I2C_STATUS_OFFSET) & I2C_STATUS_RX_EMPTY) == 0u) return (int)(*i2c_register(I2C_RXDATA_OFFSET) & 0xFFu);
    }
    return -1;
}

static int i2c_read_byte(void *context, uint32_t is_last) {
    (void)context;
    return i2c_read_byte_raw(is_last);
}

static int i2c_phase_acknowledged(void) {
    if (!i2c_wait_idle()) return 0;
    return ((*i2c_register(I2C_INT_STAT_OFFSET) & I2C_INT_NACK) == 0u);
}

static void i2c_end_transfer(void) {
    if (i2c_read_byte_raw(1u) >= 0) (void)i2c_wait_idle();
}

static int i2c_wait_device_ready(void) {
    uint32_t start = boot_mtime_low();

    for (;;) {
        *i2c_register(I2C_INT_STAT_OFFSET) = I2C_INT_ALL;
        i2c_push_tx(I2C_DEVICE_ADDR << 1);
        i2c_push_cmd(I2C_CMD_START | I2C_CMD_WRITE);
        if (!i2c_wait_idle()) return 0;
        if ((*i2c_register(I2C_INT_STAT_OFFSET) & I2C_INT_NACK) == 0u) return 1;
        if ((uint32_t)(boot_mtime_low() - start) >= BOOT_MS(BOOT_EEPROM_READY_MS)) return 0;
    }
}

static uint32_t i2c_read_image(void) {
    uint32_t error = BOOT_ERR_NO_RESPONSE;

    *i2c_register(I2C_CTRL_OFFSET)     = I2C_CTRL_CLEAR;
    *i2c_register(I2C_SCL_LOW_OFFSET)  = I2C_SCL_LOW_CLOCKS;
    *i2c_register(I2C_SCL_HIGH_OFFSET) = I2C_SCL_HIGH_CLOCKS;
    *i2c_register(I2C_CTRL_OFFSET)     = I2C_CTRL_ENABLE;

    if (i2c_wait_device_ready()) {

        i2c_push_tx(0u);
        i2c_push_cmd(I2C_CMD_WRITE);
        i2c_push_tx(0u);
        i2c_push_cmd(I2C_CMD_WRITE);
        if (i2c_phase_acknowledged()) {
            i2c_push_tx((I2C_DEVICE_ADDR << 1) | 1u);
            i2c_push_cmd(I2C_CMD_START | I2C_CMD_WRITE);
            if (i2c_phase_acknowledged()) {
                error = boot_image(i2c_name, i2c_read_byte, (void *)0);
                if (error == BOOT_ERR_HEADER) i2c_end_transfer();
            }
        }
    }
    if (error == BOOT_ERR_NO_RESPONSE) *i2c_register(I2C_CTRL_OFFSET) = I2C_CTRL_CLEAR;
    return error;
}

uint32_t boot_from_i2c_eeprom(void) {
    uint32_t error;
    uint32_t attempt;

    for (attempt = 1u; ; ++attempt) {
        error = i2c_read_image();
        if (error == BOOT_OK || error == BOOT_ERR_NO_RESPONSE || attempt >= BOOT_TRIES) return error;
        boot_wait_ticks(BOOT_MS(BOOT_RETRY_GAP_MS));
    }
}
