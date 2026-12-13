/* i2c_eeprom.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#ifndef TEST_NAME
#define TEST_NAME           "i2c_eeprom"
#endif

#ifndef I2C_INST
#define I2C_INST            0
#endif
#if   I2C_INST == 0
#define I2C_BASE            0x19300000u
#define I2C_IRQ_ID          12u
#elif I2C_INST == 1
#define I2C_BASE            0x19310000u
#define I2C_IRQ_ID          15u
#else
#error "I2C_INST must be 0 or 1"
#endif

#define I2C_CTRL            (I2C_BASE + 0x000u)
#define I2C_STATUS          (I2C_BASE + 0x004u)
#define I2C_CMD             (I2C_BASE + 0x008u)
#define I2C_TXDATA          (I2C_BASE + 0x00Cu)
#define I2C_RXDATA          (I2C_BASE + 0x010u)
#define I2C_SCL_LOW         (I2C_BASE + 0x014u)
#define I2C_SCL_HIGH        (I2C_BASE + 0x018u)
#define I2C_INT_STAT        (I2C_BASE + 0x01Cu)
#define I2C_INT_EN          (I2C_BASE + 0x020u)
#define I2C_VERSION         (I2C_BASE + 0x030u)

#define CTRL_ENABLE         (1u << 0)
#define CTRL_CLEAR          (1u << 1)
#define ST_ACTIVE           (1u << 1)
#define ST_TX_FULL          (1u << 2)
#define ST_RX_EMPTY         (1u << 5)
#define ST_CMD_FULL         (1u << 6)
#define ST_CMD_EMPTY        (1u << 7)
#define INT_DONE            (1u << 0)
#define INT_RX              (1u << 1)
#define INT_NACK            (1u << 2)
#define INT_ARB             (1u << 3)

#define CMD_START           (1u << 0)
#define CMD_STOP            (1u << 1)
#define CMD_READ            (1u << 2)
#define CMD_WRITE           (1u << 3)
#define CMD_NACK            (1u << 4)

#define FAST_LOW            72u
#define FAST_HIGH           48u

#define EEPROM_ADDR         0x50u

#define PLIC_BASE           0x18000000u
#define PLIC_PRIO(n)        (PLIC_BASE + 4u * (n))
#define PLIC_PENDING        (PLIC_BASE + 0x1000u)
#define PLIC_ENABLE_M       (PLIC_BASE + 0x2000u)
#define PLIC_THRESHOLD_M    (PLIC_BASE + 0x200000u)
#define PLIC_CLAIM_M        (PLIC_BASE + 0x200004u)

#define WAIT_LIMIT          2000000u

static void i2c_push_tx(uint32_t byte)
{
    while (P32(I2C_STATUS) & ST_TX_FULL) { }
    P32(I2C_TXDATA) = byte;
}

static void i2c_push_cmd(uint32_t cmd)
{
    while (P32(I2C_STATUS) & ST_CMD_FULL) { }
    P32(I2C_CMD) = cmd;
}

static int i2c_wait_idle(void)
{
    for (uint32_t i = 0; i < WAIT_LIMIT; i++) {
        uint32_t st = P32(I2C_STATUS);
        if (!(st & ST_ACTIVE) && (st & ST_CMD_EMPTY)) return 1;
    }
    return 0;
}

static uint32_t i2c_pop_rx(void)
{
    for (uint32_t i = 0; i < WAIT_LIMIT; i++) {
        if (!(P32(I2C_STATUS) & ST_RX_EMPTY)) return P32(I2C_RXDATA) & 0xFFu;
    }
    return 0xFFFFFFFFu;
}

static void eeprom_write(uint32_t dev, uint32_t word, const uint8_t *data, uint32_t n)
{
    i2c_push_tx(dev << 1);
    i2c_push_cmd(CMD_START | CMD_WRITE);
    i2c_push_tx(word);
    i2c_push_cmd(CMD_WRITE);
    for (uint32_t i = 0; i < n; i++) {
        i2c_push_tx(data[i]);
        i2c_push_cmd(CMD_WRITE | ((i == n - 1u) ? CMD_STOP : 0u));
    }
}

static void eeprom_read(uint32_t dev, uint32_t word, uint8_t *data, uint32_t n)
{
    uint32_t got = 0;
    i2c_push_tx(dev << 1);
    i2c_push_cmd(CMD_START | CMD_WRITE);
    i2c_push_tx(word);
    i2c_push_cmd(CMD_WRITE);
    i2c_push_tx((dev << 1) | 1u);
    i2c_push_cmd(CMD_START | CMD_WRITE);
    for (uint32_t i = 0; i < n; i++) {
        i2c_push_cmd(CMD_READ | ((i == n - 1u) ? (CMD_NACK | CMD_STOP) : 0u));
        if (!(P32(I2C_STATUS) & ST_RX_EMPTY)) data[got++] = (uint8_t)i2c_pop_rx();
    }
    while (got < n) data[got++] = (uint8_t)i2c_pop_rx();
}

static void eeprom_ack_poll(uint32_t dev)
{
    for (uint32_t tries = 0; tries < 100u; tries++) {
        P32(I2C_INT_STAT) = INT_NACK | INT_DONE;
        i2c_push_tx(dev << 1);
        i2c_push_cmd(CMD_START | CMD_WRITE | CMD_STOP);
        i2c_wait_idle();
        if (!(P32(I2C_INT_STAT) & INT_NACK)) return;
    }
}

int main(void)
{
    uint8_t  wbuf[8];
    uint8_t  rbuf[8];
    uint32_t bad;

    bkf_printf("\n  %s : I2C master and a 24C02 style EEPROM (I2C%d)\n", TEST_NAME, I2C_INST);
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, 1u << 3);

    bkf_check_u32("VERSION", P32(I2C_VERSION), 0x00010200u);
    bkf_check_u32("queues empty after reset", P32(I2C_STATUS) & (ST_CMD_EMPTY | ST_RX_EMPTY), ST_CMD_EMPTY | ST_RX_EMPTY);
    P32(I2C_SCL_LOW)  = FAST_LOW;
    P32(I2C_SCL_HIGH) = FAST_HIGH;
    P32(I2C_CTRL)     = CTRL_ENABLE;

    wbuf[0] = 0xA5u;
    eeprom_write(EEPROM_ADDR, 0x10u, wbuf, 1u);
    bkf_check_u32("byte write finished", i2c_wait_idle(), 1u);
    bkf_check_u32("no NACK on the write", P32(I2C_INT_STAT) & INT_NACK, 0u);
    eeprom_ack_poll(EEPROM_ADDR);
    eeprom_read(EEPROM_ADDR, 0x10u, rbuf, 1u);
    bkf_check_u32("random read finished", i2c_wait_idle(), 1u);
    bkf_check_u32("random read returns the byte", rbuf[0], 0xA5u);

    i2c_push_tx((EEPROM_ADDR << 1) | 1u);
    i2c_push_cmd(CMD_START | CMD_WRITE);
    i2c_push_cmd(CMD_READ | CMD_NACK | CMD_STOP);
    bkf_check_u32("current-address read returns the next byte (0xFF, erased)", i2c_pop_rx(), 0xFFu);
    bkf_check_u32("current-address read finished", i2c_wait_idle(), 1u);

    for (uint32_t i = 0; i < 8u; i++) wbuf[i] = (uint8_t)(0x30u + i);
    eeprom_write(EEPROM_ADDR, 0x20u, wbuf, 8u);
    bkf_check_u32("page write finished", i2c_wait_idle(), 1u);
    eeprom_ack_poll(EEPROM_ADDR);
    eeprom_read(EEPROM_ADDR, 0x20u, rbuf, 8u);
    bkf_check_u32("sequential read finished", i2c_wait_idle(), 1u);
    bad = 0u;
    for (uint32_t i = 0; i < 8u; i++) if (rbuf[i] != wbuf[i]) bad++;
    bkf_check_u32("8 bytes read back in order", bad, 0u);

    P32(I2C_INT_STAT) = 0xFu;
    i2c_push_tx(0x52u << 1);
    i2c_push_cmd(CMD_START | CMD_WRITE | CMD_STOP);
    bkf_check_u32("NACK transfer finished", i2c_wait_idle(), 1u);
    bkf_check_u32("NACK flag and DONE set", P32(I2C_INT_STAT) & (INT_NACK | INT_DONE), INT_NACK | INT_DONE);
    P32(I2C_INT_STAT) = 0xFu;
    eeprom_read(EEPROM_ADDR, 0x20u, rbuf, 1u);
    bkf_check_u32("transfer after a NACK works", i2c_wait_idle(), 1u);
    bkf_check_u32("data after a NACK is right", rbuf[0], 0x30u);

    P32(I2C_INT_STAT)          = 0xFu;
    P32(I2C_INT_EN)            = INT_DONE;
    P32(PLIC_PRIO(I2C_IRQ_ID)) = 1u;
    P32(PLIC_ENABLE_M)         = 1u << I2C_IRQ_ID;
    P32(PLIC_THRESHOLD_M)      = 0u;
    i2c_push_tx(EEPROM_ADDR << 1);
    i2c_push_cmd(CMD_START | CMD_WRITE | CMD_STOP);
    bkf_check_u32("probe finished", i2c_wait_idle(), 1u);
    bkf_check_u32("PLIC source is pending", (P32(PLIC_PENDING) >> I2C_IRQ_ID) & 1u, 1u);
    bkf_check_u32("the claim returns the I2C source", P32(PLIC_CLAIM_M), I2C_IRQ_ID);
    P32(I2C_INT_STAT)  = 0xFu;
    P32(PLIC_CLAIM_M)  = I2C_IRQ_ID;
    P32(I2C_INT_EN)    = 0u;
    P32(PLIC_ENABLE_M) = 0u;

    P32(I2C_CTRL)   = 0u;

    return bkf_summary(TEST_NAME);
}
