/* spi_regs.h : BK-Forge SoC test program */
#ifndef SPI_REGS_H
#define SPI_REGS_H

#ifndef SPI_INST
#define SPI_INST            0
#endif
#if   SPI_INST == 0
#define SPI0_BASE           0x19200000u
#define SPI_IRQ_ID          11u
#define SPI_ID_VALUE        0x51535001u
#define SPI_CTRL_RESET      0x00000400u
#define SPI_FIFO_DEPTH      32u
#elif SPI_INST == 1
#define SPI0_BASE           0x19210000u
#define SPI_IRQ_ID          13u
#define SPI_ID_VALUE        0x53504901u
#define SPI_CTRL_RESET      0x00000000u
#define SPI_FIFO_DEPTH      64u
#elif SPI_INST == 2
#define SPI0_BASE           0x19220000u
#define SPI_IRQ_ID          14u
#define SPI_ID_VALUE        0x53504901u
#define SPI_CTRL_RESET      0x00000000u
#define SPI_FIFO_DEPTH      64u
#else
#error "SPI_INST must be 0, 1 or 2"
#endif
#define SPI_CTRL            (SPI0_BASE + 0x00u)
#define SPI_STATUS          (SPI0_BASE + 0x04u)
#define SPI_DIV             (SPI0_BASE + 0x08u)
#define SPI_CS_TIMING       (SPI0_BASE + 0x0Cu)
#define SPI_TXDATA          (SPI0_BASE + 0x10u)
#define SPI_RXDATA          (SPI0_BASE + 0x14u)
#define SPI_INT_EN          (SPI0_BASE + 0x18u)
#define SPI_INT_STATUS      (SPI0_BASE + 0x1Cu)
#define SPI_FIFO_THR        (SPI0_BASE + 0x24u)
#define SPI_FIFO_CMD        (SPI0_BASE + 0x28u)
#define SPI_ID              (SPI0_BASE + 0x2Cu)

#define CTRL_EN             (1u << 0)
#define CTRL_CPOL           (1u << 1)
#define CTRL_CPHA           (1u << 2)
#define CTRL_LSB_FIRST      (1u << 3)
#define CTRL_LOOPBACK       (1u << 4)
#define CTRL_CS_MANUAL      (1u << 5)
#define CTRL_CS_ON          (1u << 6)
#define CTRL_CS_SEL(n)      ((n) << 8)

#define STATUS_BUSY         (1u << 0)
#define STATUS_TX_EMPTY     (1u << 1)
#define STATUS_TX_FULL      (1u << 2)
#define STATUS_RX_EMPTY     (1u << 3)
#define STATUS_RX_FULL      (1u << 4)
#define STATUS_CS_ACTIVE    (1u << 5)
#define STATUS_TX_LEVEL(s)  (((s) >> 8)  & 0x7Fu)
#define STATUS_RX_LEVEL(s)  (((s) >> 16) & 0x7Fu)

#define INT_TX_THRESH       (1u << 0)
#define INT_RX_THRESH       (1u << 1)
#define INT_TX_EMPTY        (1u << 2)
#define INT_RX_NOT_EMPTY    (1u << 3)
#define INT_DONE            (1u << 4)
#define INT_RX_OVERRUN      (1u << 5)
#define INT_TX_OVERFLOW     (1u << 6)
#define INT_STICKY          (INT_DONE | INT_RX_OVERRUN | INT_TX_OVERFLOW)

#define FIFO_CMD_TX_FLUSH   (1u << 0)
#define FIFO_CMD_RX_FLUSH   (1u << 1)

#endif
