/* bootloader.c : BK-Forge SoC test program */
#include <stdint.h>
#include "boot_common.h"

#define UART_BASE_ADDR        0x19000000u
#define UART_DR_OFFSET        0x000u
#define UART_FR_OFFSET        0x018u
#define UART_IBRD_OFFSET      0x024u
#define UART_FBRD_OFFSET      0x028u
#define UART_LCRH_OFFSET      0x02Cu
#define UART_CR_OFFSET        0x030u
#define UART_RQR_OFFSET       0x088u

#define GPIO_OUT_SET_OFFSET   0x008u
#define GPIO_OUT_CLEAR_OFFSET 0x00Cu
#define GPIO_OE_SET_OFFSET    0x018u
#define GPIO_PINMUX0_OFFSET   0x02Cu
#define GPIO_UART0_FUNCTIONS  0x00000011u
#define GPIO_LED_RECEIVING    (1u << 30)
#define GPIO_LED_COMPLETE     (1u << 31)
#define GPIO_LED_MASK         (GPIO_LED_RECEIVING | GPIO_LED_COMPLETE)

#define CLINT_MTIME_LOW_ADDR  0x1840BFF8u

#define UART_FR_BUSY          (1u << 3)
#define UART_FR_RXFE          (1u << 4)
#define UART_FR_TXFF          (1u << 5)
#define UART_FR_TXFE          (1u << 7)
#define UART_LCRH_FEN         (1u << 4)
#define UART_LCRH_WLEN_8      (3u << 5)
#define UART_CR_UARTEN        (1u << 0)
#define UART_CR_TXE           (1u << 8)
#define UART_CR_RXE           (1u << 9)
#define UART_RQR_TX_FLUSH     (1u << 0)
#define UART_RQR_RX_FLUSH     (1u << 1)
#define UART_RQR_SOFT_RESET   (1u << 2)

#define COMMAND_EXECUTE       1u
#define COMMAND_VERIFY        2u

#ifndef UART_IBRD_VALUE
#define UART_IBRD_VALUE       (BOOT_UART_DIV64 >> 6)
#endif

#ifndef UART_FBRD_VALUE
#define UART_FBRD_VALUE       (BOOT_UART_DIV64 & 63u)
#endif

#ifndef INDICATOR_ON_TICKS
#define INDICATOR_ON_TICKS    (BOOT_MTIME_HZ / 10u)
#endif

#ifndef INDICATOR_OFF_TICKS
#define INDICATOR_OFF_TICKS   (BOOT_MTIME_HZ / 20u)
#endif

#ifndef COMMAND_IDLE_TICKS
#define COMMAND_IDLE_TICKS    (BOOT_MTIME_HZ / 500u)
#endif

typedef struct {
    uint32_t pin_mask;
    uint32_t deadline;
    uint32_t interval;
    uint32_t active;
} indicator_t;

static const char ready_message[]           = "MARS bootloader ready: send 20-byte header and payload\r\n";
static const char header_error_message[]    = "MARS bootloader error: invalid header or address range\r\n";
static const char crc_error_message[]       = "MARS bootloader error: payload CRC-32 mismatch\r\n";
static const char success_message[]         = "MARS bootloader success: payload received and CRC-32 passed\r\n";
static const char command_message[]         = "MARS bootloader command: type execute or verify\r\n";
static const char verify_begin_message[]    = "MARS bootloader verify: begin raw payload\r\n";
static const char verify_complete_message[] = "\r\nMARS bootloader verify: complete\r\n";
static const char execute_message[]         = "MARS bootloader execute: jumping to entry address\r\n";
static const char returned_message[]        = "MARS bootloader program returned\r\n";
static const char spi_banner_message[]      = "MARS boot mode: SPI flash\r\n";
static const char i2c_banner_message[]      = "MARS boot mode: I2C EEPROM\r\n";
static const char sd_banner_message[]       = "MARS boot mode: microSD card\r\n";
static const char media_error_message[]    = "MARS bootloader error: ";
static const char fallback_message[]        = "MARS bootloader fallback: UART loader\r\n";
static const char boot_jump_message[]       = "MARS bootloader boot: jumping to entry address\r\n";
static const char execute_command[]         = "execute";
static const char verify_command[]          = "verify";

static volatile uint32_t *uart_register(uint32_t offset) {
    return (volatile uint32_t *)(uintptr_t)(UART_BASE_ADDR + offset);
}

static volatile uint32_t *gpio_register(uint32_t offset) {
    return (volatile uint32_t *)(uintptr_t)(GPIO_BASE_ADDR + offset);
}

uint32_t boot_mtime_low(void) {
    return *(volatile uint32_t *)(uintptr_t)CLINT_MTIME_LOW_ADDR;
}

void gpio_set(uint32_t pins) {
    *gpio_register(GPIO_OUT_SET_OFFSET) = pins;
}

void gpio_clear(uint32_t pins) {
    *gpio_register(GPIO_OUT_CLEAR_OFFSET) = pins;
}

static void indicator_start(indicator_t *indicator, uint32_t pin_mask) {
    indicator->pin_mask = pin_mask;
    indicator->interval = INDICATOR_ON_TICKS;
    indicator->deadline = boot_mtime_low() + INDICATOR_ON_TICKS;
    indicator->active = 1u;
    gpio_set(pin_mask);
}

static void indicator_update(indicator_t *indicator) {
    uint32_t now;

    if (indicator->active == 0u) return;

    now = boot_mtime_low();
    if ((int32_t)(now - indicator->deadline) < 0) return;

    if (indicator->interval == INDICATOR_ON_TICKS) {
        gpio_clear(indicator->pin_mask);
        indicator->interval = INDICATOR_OFF_TICKS;
    } else {
        gpio_set(indicator->pin_mask);
        indicator->interval = INDICATOR_ON_TICKS;
    }
    indicator->deadline = now + indicator->interval;
}

static void indicator_stop(indicator_t *indicator, uint32_t leave_on) {
    indicator->active = 0u;
    if (leave_on != 0u) gpio_set(indicator->pin_mask);
    else                gpio_clear(indicator->pin_mask);
}

static void uart_init(void) {
#ifndef BOOT_TEST_NO_PINMUX
    *gpio_register(GPIO_PINMUX0_OFFSET) = GPIO_UART0_FUNCTIONS;
#endif
    *gpio_register(GPIO_OE_SET_OFFSET) = GPIO_LED_MASK;
    gpio_clear(GPIO_LED_MASK);

    *uart_register(UART_CR_OFFSET) = 0u;
    *uart_register(UART_RQR_OFFSET) = UART_RQR_TX_FLUSH | UART_RQR_RX_FLUSH | UART_RQR_SOFT_RESET;
    *uart_register(UART_IBRD_OFFSET) = UART_IBRD_VALUE;
    *uart_register(UART_FBRD_OFFSET) = UART_FBRD_VALUE;
    *uart_register(UART_LCRH_OFFSET) = UART_LCRH_WLEN_8 | UART_LCRH_FEN;
    *uart_register(UART_CR_OFFSET) = UART_CR_UARTEN | UART_CR_TXE | UART_CR_RXE;
}

static uint32_t uart_rx_available(void) {
    return ((*uart_register(UART_FR_OFFSET) & UART_FR_RXFE) == 0u);
}

static void uart_put_byte_with_indicator(uint8_t value, indicator_t *indicator) {
    while ((*uart_register(UART_FR_OFFSET) & UART_FR_TXFF) != 0u) {
        if (indicator != (indicator_t *)0) indicator_update(indicator);
    }
    *uart_register(UART_DR_OFFSET) = value;
}

static uint8_t uart_get_byte_with_indicator(indicator_t *indicator) {
    while (uart_rx_available() == 0u) {
        if (indicator != (indicator_t *)0) indicator_update(indicator);
    }
    return (uint8_t)*uart_register(UART_DR_OFFSET);
}

static uint8_t uart_get_byte(void) {
    return uart_get_byte_with_indicator((indicator_t *)0);
}

static void uart_put_text_with_indicator(const char *text, indicator_t *indicator) {
    while (*text != '\0') {
        uart_put_byte_with_indicator((uint8_t)*text, indicator);
        ++text;
    }
}

void uart_put_text(const char *text) {
    uart_put_text_with_indicator(text, (indicator_t *)0);
}

void uart_drain(void) {
    uint32_t flags;

    do {
        flags = *uart_register(UART_FR_OFFSET);
    } while ((flags & (UART_FR_TXFE | UART_FR_BUSY)) != UART_FR_TXFE);
}

static void uart_discard_until_idle(void) {
    uint32_t last_byte_time = boot_mtime_low();

    while ((uint32_t)(boot_mtime_low() - last_byte_time) < COMMAND_IDLE_TICKS) {
        if (uart_rx_available() != 0u) {
            (void)*uart_register(UART_DR_OFFSET);
            last_byte_time = boot_mtime_low();
        }
    }
    *uart_register(UART_RQR_OFFSET) = UART_RQR_RX_FLUSH;
}

static uint32_t receive_word(void) {
    uint32_t value = 0u;

    value |= (uint32_t)uart_get_byte();
    value |= (uint32_t)uart_get_byte() << 8;
    value |= (uint32_t)uart_get_byte() << 16;
    value |= (uint32_t)uart_get_byte() << 24;
    return value;
}

static void receive_magic(void) {
    uint32_t window = 0u;

    while (window != BOOT_MAGIC) {
        window = (window >> 8) | ((uint32_t)uart_get_byte() << 24);
    }
}

uint32_t crc32_update(uint32_t crc, uint8_t value) {
    uint32_t bit_index;

    crc ^= value;
    for (bit_index = 0u; bit_index < 8u; ++bit_index) {
        uint32_t mask = 0u - (crc & 1u);
        crc = (crc >> 1) ^ (0xEDB88320u & mask);
    }
    return crc;
}

int header_is_valid(const uint32_t header[HEADER_WORDS]) {
    uint32_t load_address  = header[1];
    uint32_t entry_address = header[2];
    uint32_t payload_size  = header[3];
    uint32_t end_address   = load_address + payload_size;

    if (header[0] != BOOT_MAGIC) return 0;
    if ((load_address & 3u) != 0u || payload_size == 0u) return 0;
    if (load_address < PROGRAM_MIN_ADDR || end_address < load_address || end_address > PROGRAM_MAX_ADDR) return 0;
    if ((entry_address & 1u) != 0u || entry_address < load_address || entry_address >= end_address) return 0;
    return 1;
}

static uint8_t ascii_lower(uint8_t value) {
    if (value >= (uint8_t)'A' && value <= (uint8_t)'Z') return value + ((uint8_t)'a' - (uint8_t)'A');
    return value;
}

static uint32_t command_advance(uint32_t matched, uint8_t value, const char *command, uint32_t command_length) {
    if      (value == (uint8_t)command[matched]) ++matched;
    else if (value == (uint8_t)command[0])       matched = 1u;
    else                                         matched = 0u;

    if (matched > command_length) matched = 0u;
    return matched;
}

static uint32_t receive_command(void) {
    uint32_t execute_matched = 0u;
    uint32_t verify_matched = 0u;

    for (;;) {
        uint8_t value = ascii_lower(uart_get_byte());

        execute_matched = command_advance(execute_matched, value, execute_command, 7u);
        verify_matched  = command_advance(verify_matched,  value, verify_command,  6u);
        if (execute_matched == 7u) {
            uart_discard_until_idle();
            return COMMAND_EXECUTE;
        }
        if (verify_matched == 6u) {
            uart_discard_until_idle();
            return COMMAND_VERIFY;
        }
    }
}

static void verify_program(const uint8_t *program, uint32_t payload_size) {
    indicator_t indicator;
    uint32_t byte_index;

    indicator_start(&indicator, GPIO_LED_COMPLETE);
    uart_put_text_with_indicator(verify_begin_message, &indicator);
    for (byte_index = 0u; byte_index < payload_size; ++byte_index) {
        uart_put_byte_with_indicator(program[byte_index], &indicator);
        indicator_update(&indicator);
    }
    uart_put_text_with_indicator(verify_complete_message, &indicator);
    uart_drain();
    indicator_stop(&indicator, 1u);
}

static void command_loop(uint8_t *program, uint32_t payload_size, uint32_t entry_address) {
    for (;;) {
        uint32_t command;

        uart_put_text(command_message);
        command = receive_command();
        if (command == COMMAND_VERIFY) {
            verify_program(program, payload_size);
        } else {
            uart_put_text(execute_message);
            uart_drain();
            __asm__ volatile ("fence rw, rw\n\tfence.i" ::: "memory");
            ((void (*)(void))(uintptr_t)entry_address)();
            uart_init();
            gpio_set(GPIO_LED_COMPLETE);
            uart_put_text(returned_message);
        }
    }
}

void boot_jump(uint32_t entry_address) {
    uart_put_text(boot_jump_message);
    uart_drain();
    __asm__ volatile ("fence rw, rw\n\tfence.i" ::: "memory");
    ((void (*)(void))(uintptr_t)entry_address)();
    uart_init();
    gpio_set(GPIO_LED_COMPLETE);
    uart_put_text(returned_message);
}

static void boot_park(void) {
    for (;;) __asm__ volatile ("wfi");
}

static void uart_loader(void) {
    uint32_t header[HEADER_WORDS];
    uint32_t word_index;

    for (;;) {
        indicator_t indicator;
        uint8_t *program;
        uint32_t byte_index;
        uint32_t crc;

        gpio_set(GPIO_LED_RECEIVING);
        gpio_clear(GPIO_LED_COMPLETE);
        uart_put_text(ready_message);
        receive_magic();
        header[0] = BOOT_MAGIC;
        for (word_index = 1u; word_index < HEADER_WORDS; ++word_index) {
            header[word_index] = receive_word();
        }

        if (!header_is_valid(header)) {
            uart_put_text(header_error_message);
            continue;
        }

        program = (uint8_t *)(uintptr_t)header[1];
        crc = 0xFFFFFFFFu;
        for (byte_index = 0u; byte_index < header[3]; ++byte_index) {
            uint8_t value;

            if (byte_index == 0u) {
                value = uart_get_byte();
                indicator_start(&indicator, GPIO_LED_RECEIVING);
            } else {
                value = uart_get_byte_with_indicator(&indicator);
            }
            program[byte_index] = value;
            crc = crc32_update(crc, value);
            indicator_update(&indicator);
        }
        indicator_stop(&indicator, 0u);
        crc ^= 0xFFFFFFFFu;

        if (crc != header[4]) {
            uart_put_text(crc_error_message);
            continue;
        }

        gpio_set(GPIO_LED_COMPLETE);
        uart_put_text(success_message);
        command_loop(program, header[3], header[2]);
    }
}

static void print_media_error(const char *medium, uint32_t error) {
    uart_put_text(media_error_message);
    uart_put_text(medium);
    uart_put_text(" ");
    uart_put_text(boot_error_text(error));
    uart_put_text("\r\n");
}

void boot_main(void) {
    uint32_t    boot_mode = *gpio_register(GPIO_BOOT_MODE_OFFSET) & 3u;
    const char *medium    = (const char *)0;
    uint32_t    error     = BOOT_OK;

    if (boot_mode == BOOT_MODE_JTAG) boot_park();

    uart_init();
    if (boot_mode == BOOT_MODE_SPI_FLASH) {
        medium = "SPI flash";
        uart_put_text(spi_banner_message);
        error = boot_from_spi_flash();
        if (error != BOOT_OK) {
            print_media_error(medium, error);
            medium = "microSD card";
            uart_put_text(sd_banner_message);
            error = boot_from_sd_card();
        }
    } else if (boot_mode == BOOT_MODE_I2C_EEPROM) {
        medium = "I2C EEPROM";
        uart_put_text(i2c_banner_message);
        error = boot_from_i2c_eeprom();
    }
    if (error != BOOT_OK) {
        print_media_error(medium, error);
        uart_put_text(fallback_message);
    }
    uart_loader();
}
