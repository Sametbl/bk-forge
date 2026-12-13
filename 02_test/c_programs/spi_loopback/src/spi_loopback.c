/* spi_loopback.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"
#include "spi_regs.h"

#ifndef TEST_NAME
#define TEST_NAME           "spi_loopback"
#endif

#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#define PLIC_BASE           0x18000000u
#define PLIC_PRIO(n)        (PLIC_BASE + 4u * (n))
#define PLIC_PENDING        (PLIC_BASE + 0x1000u)
#define PLIC_ENABLE_M       (PLIC_BASE + 0x2000u)
#define PLIC_THRESHOLD_M    (PLIC_BASE + 0x200000u)
#define PLIC_CLAIM_M        (PLIC_BASE + 0x200004u)

static int spi_wait_done(uint32_t limit)
{
    for (uint32_t i = 0; i < limit; i++) {
        if (P32(SPI_INT_STATUS) & INT_DONE) return 1;
    }
    return 0;
}

static uint32_t spi_xfer_bytes(uint32_t ctrl, uint32_t count, uint32_t seed)
{
    uint32_t bad = 0u;
    P32(SPI_INT_STATUS) = INT_STICKY;
    P32(SPI_CTRL) = ctrl;
    for (uint32_t i = 0; i < count; i++) P32(SPI_TXDATA) = 0x40u + seed + i;
    P32(SPI_CTRL) = ctrl | CTRL_EN;
    if (!spi_wait_done(200000u)) return 0xFFFFu;
    for (uint32_t i = 0; i < count; i++) {
        if ((P32(SPI_RXDATA) & 0xFFu) != ((0x40u + seed + i) & 0xFFu)) bad++;
    }
    P32(SPI_CTRL) = 0u;
    return bad;
}

static uint32_t spi_loop_bytes(uint32_t ctrl, uint32_t count, uint32_t seed)
{
    return spi_xfer_bytes(ctrl | CTRL_LOOPBACK, count, seed);
}

int main(void)
{
    uint32_t bad;
    uint32_t status;

    bkf_printf("\n  %s : the SPI master on the SoC (%s%d)\n", TEST_NAME, (SPI_INST == 0) ? "QSPI" : "SPI", SPI_INST);
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, 1u << 3);

    bkf_check_u32("SPI ID register", P32(SPI_ID), SPI_ID_VALUE);
    bkf_check_u32("CTRL reset value", P32(SPI_CTRL), SPI_CTRL_RESET);
    bkf_check_u32("STATUS: both FIFOs empty", P32(SPI_STATUS), STATUS_TX_EMPTY | STATUS_RX_EMPTY);
    P32(SPI_DIV) = 2u;

    for (uint32_t mode = 0; mode < 8u; mode++) {
        uint32_t ctrl = ((mode & 1u) ? CTRL_CPOL : 0u) | ((mode & 2u) ? CTRL_CPHA : 0u)
                      | ((mode & 4u) ? CTRL_LSB_FIRST : 0u);
        bad = spi_loop_bytes(ctrl, 8u, mode * 7u);
        bkf_check_u32("8 bytes round trip (mode and bit order in the index)", bad, 0u);
    }
    P32(SPI_DIV) = 5u;
    bad = spi_loop_bytes(CTRL_CPHA, 4u, 0x20u);
    bkf_check_u32("divider 5: 4 bytes round trip", bad, 0u);
    P32(SPI_DIV) = 2u;

    P32(SPI_INT_STATUS) = INT_STICKY;
    P32(SPI_CTRL) = CTRL_LOOPBACK;
    for (uint32_t i = 0; i < SPI_FIFO_DEPTH; i++) { P32(SPI_TXDATA) = 0x80u + i; }
    status = P32(SPI_STATUS);
    bkf_check_u32("TX FIFO full", (status & STATUS_TX_FULL) != 0u, 1u);
    bkf_check_u32("TX level is the FIFO depth", STATUS_TX_LEVEL(status), SPI_FIFO_DEPTH);
    P32(SPI_TXDATA) = 0xEE;
    bkf_check_u32("one byte too many sets TX_OVERFLOW", (P32(SPI_INT_STATUS) & INT_TX_OVERFLOW) != 0u, 1u);
    P32(SPI_INT_STATUS) = INT_STICKY;
    P32(SPI_FIFO_CMD)   = FIFO_CMD_TX_FLUSH;
    bkf_check_u32("flush empties the TX FIFO", (P32(SPI_STATUS) & STATUS_TX_EMPTY) != 0u, 1u);
    bkf_check_u32("empty RXDATA reads 0", P32(SPI_RXDATA), 0u);

    P32(PLIC_PRIO(SPI_IRQ_ID)) = 1u;
    P32(PLIC_ENABLE_M)          = 1u << SPI_IRQ_ID;
    P32(PLIC_THRESHOLD_M)       = 0u;
    P32(SPI_INT_EN)             = INT_DONE;
    P32(SPI_TXDATA)             = 0x5Au;
    P32(SPI_CTRL)               = CTRL_LOOPBACK | CTRL_EN;
    bkf_check_u32("transfer done", spi_wait_done(200000u), 1u);
    bkf_check_u32("PLIC source is pending", (P32(PLIC_PENDING) >> SPI_IRQ_ID) & 1u, 1u);
    bkf_check_u32("the claim returns the SPI source", P32(PLIC_CLAIM_M), SPI_IRQ_ID);
    P32(SPI_INT_STATUS) = INT_DONE;
    P32(PLIC_CLAIM_M)   = SPI_IRQ_ID;
    bkf_check_u32("DONE cleared by writing 1", P32(SPI_INT_STATUS) & INT_DONE, 0u);
    bkf_check_u32("received byte", P32(SPI_RXDATA), 0x5Au);
    P32(SPI_INT_EN)    = 0u;
    P32(PLIC_ENABLE_M) = 0u;
    P32(SPI_CTRL)      = 0u;

    P32(SPI_DIV)       = 20u;
    P32(SPI_CS_TIMING) = (4u << 16) | 4u;
    P32(SPI_INT_STATUS) = INT_STICKY;
    P32(SPI_TXDATA)    = 0x11u;
    P32(SPI_CTRL)      = CTRL_LOOPBACK | CTRL_CS_SEL(2) | CTRL_EN;
    for (volatile int i = 0; i < 6; i++) { }
    bkf_check_u32("CS_ACTIVE while a transfer runs", (P32(SPI_STATUS) & STATUS_CS_ACTIVE) != 0u, 1u);
    bkf_check_u32("transfer done", spi_wait_done(200000u), 1u);
    bkf_check_u32("CS released after the transfer", P32(SPI_STATUS) & STATUS_CS_ACTIVE, 0u);
    P32(SPI_CTRL)      = CTRL_LOOPBACK | CTRL_CS_MANUAL | CTRL_CS_ON | CTRL_EN;
    bkf_check_u32("manual CS is held", (P32(SPI_STATUS) & STATUS_CS_ACTIVE) != 0u, 1u);
    P32(SPI_INT_STATUS) = INT_STICKY;
    P32(SPI_TXDATA)    = 0x22u;
    bkf_check_u32("manual transfer done", spi_wait_done(200000u), 1u);
    bkf_check_u32("manual CS stays after the transfer", (P32(SPI_STATUS) & STATUS_CS_ACTIVE) != 0u, 1u);
    P32(SPI_CTRL)      = 0u;
    P32(SPI_CS_TIMING) = 0u;
    P32(SPI_FIFO_CMD)  = FIFO_CMD_RX_FLUSH | FIFO_CMD_TX_FLUSH;
    P32(SPI_DIV)       = 2u;

#if SPI_INST != 0

    P32(SPI_DIV) = 4u;
    bad = spi_xfer_bytes(0u, 8u, 0x11u);
    bkf_check_u32("pins, mode 0: 8 bytes round trip", bad, 0u);
    bad = spi_xfer_bytes(CTRL_CPOL | CTRL_CPHA, 8u, 0x51u);
    bkf_check_u32("pins, mode 3: 8 bytes round trip", bad, 0u);
    bad = spi_xfer_bytes(CTRL_CS_SEL(3), 4u, 0x71u);
    bkf_check_u32("pins, chip select 3: 4 bytes round trip", bad, 0u);
    P32(SPI_DIV) = 2u;
#endif

    return bkf_summary(TEST_NAME);
}
