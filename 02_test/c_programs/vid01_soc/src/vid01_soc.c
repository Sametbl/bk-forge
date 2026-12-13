/* vid01_soc.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define P32(a)              (*(volatile uint32_t *)(uintptr_t)(a))

#define Q_CTRL              0x00u
#define Q_STATUS            0x04u
#define Q_DIV               0x08u
#define Q_TXDATA            0x10u
#define Q_INT_STATUS        0x1Cu
#define Q_FIFO_CMD          0x28u
#define Q_ID                0x2Cu
#define Q_CS_IDLE           0x20u

#define CTRL_EN             (1u << 0)
#define CTRL_CS_MANUAL      (1u << 5)
#define CTRL_CS_ON          (1u << 6)
#define CTRL_RX_IGNORE      (1u << 7)
#define CTRL_CS_SEL1        (1u << 8)
#define CTRL_WP_HOLD_HIGH   (1u << 10)
#define STATUS_BUSY         (1u << 0)
#define STATUS_TX_EMPTY     (1u << 1)
#define STATUS_CS_ACTIVE    (1u << 5)
#define TAG_W1              0x0u

#define V_CTRL              0x000u
#define V_FRAME_ID          0x004u
#define V_GEOMETRY          0x008u
#define V_CRC_STATUS        0x010u
#define V_BBOX_XY           0x014u
#define V_BBOX_WH           0x018u
#define V_OVERLAY_CFG       0x01Cu
#define V_LCD_CTRL          0x020u
#define V_STATUS            0x024u
#define V_IRQ_ENABLE        0x028u
#define V_IRQ_STATUS        0x02Cu
#define V_IRQ_CLEAR         0x030u
#define V_DROP_COUNT        0x034u
#define V_REQ_FRAME_ID      0x038u
#define V_REQ_CTRL          0x03Cu
#define V_REQ_XY            0x040u
#define V_BBOX_ID           0x048u
#define V_TX_FRAME_ID       0x04Cu
#define V_TX_SIZE           0x050u
#define V_TX_ORG            0x054u
#define V_RX_XY             0x058u
#define V_RX_SIZE           0x05Cu
#define V_ID                0x0A8u
#define V_OVERLAY_PIXELS    0x0ACu

#define V_ID_VALUE          0x56494401u
#define VC_EN               (1u << 0)
#define VC_START            (1u << 2)
#define VC_TX_START         (1u << 3)
#define VC_TX_ID_FROM_RX    (1u << 5)
#define VC_RETRY_3          (3u << 8)
#define VI_RX_DONE          (1u << 0)
#define VI_STALE            (1u << 4)
#define VI_TX_DONE          (1u << 8)
#define VI_TX_ERR           (1u << 9)
#define VI_BBOX_STALE       (1u << 10)
#define VI_TE_LATE          (1u << 11)
#define VI_ACCESS_ERR       (1u << 13)
#define VI_FRAME_END        0x10FFu
#define VL_TE_WAIT          (1u << 0)
#define VL_BYTE_SWAP        (1u << 1)
#define MODE_EXACT          0u
#define MODE_LATEST         1u
#define FORMAT_RGB565       (1u << 8)

#define FRAME_W             64u
#define FRAME_H             48u
#define ID_FIRST            100u
#define ID_SECOND           101u
#define ID_MISSING          0x7777u
#define ROI_X               8u
#define ROI_Y               4u
#define ROI_W               16u
#define ROI_H               8u
#define PANEL_X             4u
#define PANEL_Y             2u
#define BOX_X               2u
#define BOX_Y               1u
#define BOX_W               8u
#define BOX_H               5u
#define BOX_THICK           1u
#define BOX_COLOUR          0xF800u
#define BOX_PIXELS          (2u * BOX_W + 2u * (BOX_H - 2u))

#define QSPI_DIV            4u
#define QSPI_CS_IDLE        40u
#define LIMIT_FRAME         4000000u
#define LIMIT_PICTURE       6000000u

#ifndef TEST_NAME
#define TEST_NAME           "vid01_soc"
#endif

static const uint32_t q0 = QSPI0_BASE_ADDR;
static const uint32_t q1 = QSPI1_BASE_ADDR;
static const uint32_t vid = VID_BASE_ADDR;

static void vid_idle_cycles(uint32_t count)
{
    for (volatile uint32_t i = 0u; i < count; i++) { }
}

static uint32_t vid_wait_irq(uint32_t mask, uint32_t limit)
{
    uint32_t bits;
    for (uint32_t i = 0u; i < limit; i++) {
        bits = P32(vid + V_IRQ_STATUS);
        if ((bits & mask) != 0u) { return bits; }
    }
    return 0u;
}

static uint32_t lcd_command(uint32_t command, const uint8_t *params, uint32_t count)
{
    uint32_t ok = 1u;
    P32(q1 + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL | CTRL_RX_IGNORE | CTRL_CS_SEL1 | CTRL_EN | CTRL_CS_ON;
    P32(q1 + Q_TXDATA) = (TAG_W1 << 8) | 0x02u;
    P32(q1 + Q_TXDATA) = (TAG_W1 << 8) | 0x00u;
    P32(q1 + Q_TXDATA) = (TAG_W1 << 8) | (command & 0xFFu);
    P32(q1 + Q_TXDATA) = (TAG_W1 << 8) | 0x00u;
    for (uint32_t i = 0u; i < count; i++) { P32(q1 + Q_TXDATA) = (TAG_W1 << 8) | params[i]; }
    for (uint32_t i = 0u; i < 400000u; i++) {
        if (((P32(q1 + Q_STATUS) & STATUS_BUSY) == 0u) && ((P32(q1 + Q_STATUS) & STATUS_TX_EMPTY) != 0u)) { break; }
        if (i == 399999u) { ok = 0u; }
    }
    vid_idle_cycles(8u);
    P32(q1 + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL | CTRL_RX_IGNORE | CTRL_CS_SEL1 | CTRL_EN;
    for (uint32_t i = 0u; i < 400000u; i++) {
        if ((P32(q1 + Q_STATUS) & (STATUS_BUSY | STATUS_CS_ACTIVE)) == 0u) { break; }
        if (i == 399999u) { ok = 0u; }
    }
    return ok;
}

static uint32_t vid_request(uint32_t x, uint32_t y, uint32_t w, uint32_t h, uint32_t mode, uint32_t id)
{
    uint32_t bits;
    P32(vid + V_GEOMETRY)     = (h << 16) | w;
    P32(vid + V_REQ_XY)       = (y << 16) | x;
    P32(vid + V_REQ_FRAME_ID) = id;
    P32(vid + V_REQ_CTRL)     = FORMAT_RGB565 | mode;
    P32(vid + V_IRQ_CLEAR)    = 0x3FFFu;
    P32(vid + V_CTRL)         = VC_EN | VC_RETRY_3 | VC_START;
    bits = vid_wait_irq(VI_FRAME_END, LIMIT_FRAME);
    P32(vid + V_IRQ_CLEAR)    = 0x3FFFu;
    return bits;
}

static uint32_t vid_send_picture(void)
{
    uint32_t bits;
    P32(vid + V_IRQ_CLEAR) = 0x3FFFu;
    P32(vid + V_CTRL)      = VC_EN | VC_RETRY_3 | VC_TX_ID_FROM_RX | VC_TX_START;
    bits = vid_wait_irq(VI_TX_DONE | VI_TX_ERR, LIMIT_PICTURE);
    P32(vid + V_IRQ_CLEAR) = 0x3FFFu;
    return bits;
}

int main(void)
{
    uint32_t bits;
    uint32_t value;
    uint8_t  params[4];

    bkf_printf("\n  %s : video on the SoC\n", TEST_NAME);
    CSR_WRITE(mie, 0u);
    CSR_CLEAR(mstatus, 1u << 3);

    bkf_check_u32("video ID register", P32(vid + V_ID), V_ID_VALUE);
    bkf_check_u32("video CTRL resets to RETRY_MAX 3, disabled", P32(vid + V_CTRL), VC_RETRY_3);
    bkf_check_u32("video LCD_CTRL resets to BYTE_SWAP", P32(vid + V_LCD_CTRL), VL_BYTE_SWAP);
    bkf_check_u32("video STATUS: pixel FIFO empty, nothing busy", P32(vid + V_STATUS) & 0xFFFFu, 0x0008u);
    bkf_check_u32("video IRQ_STATUS is clear", P32(vid + V_IRQ_STATUS), 0u);
    P32(vid + 0x0FCu) = 1u;
    bkf_check_u32("a write to an unmapped offset sets ACCESS_ERR", P32(vid + V_IRQ_STATUS) & VI_ACCESS_ERR, VI_ACCESS_ERR);
    P32(vid + V_IRQ_CLEAR) = 0x3FFFu;
    bkf_check_u32("QSPI0 and QSPI1 keep their ID registers", P32(q0 + Q_ID) ^ P32(q1 + Q_ID), 0u);

    P32(q1 + Q_DIV)     = QSPI_DIV;
    P32(q1 + Q_CS_IDLE) = QSPI_CS_IDLE;
    P32(q1 + Q_FIFO_CMD) = 3u;
    bkf_check_u32("LCD SWRESET", lcd_command(0x01u, params, 0u), 1u);
    vid_idle_cycles(2000u);
    bkf_check_u32("LCD SLPOUT", lcd_command(0x11u, params, 0u), 1u);
    params[0] = 0x55u;
    bkf_check_u32("LCD COLMOD 16 bit", lcd_command(0x3Au, params, 1u), 1u);
    params[0] = 0x00u;
    bkf_check_u32("LCD MADCTL", lcd_command(0x36u, params, 1u), 1u);
    bkf_check_u32("LCD DISPON", lcd_command(0x29u, params, 0u), 1u);
    params[0] = 0x00u;
    bkf_check_u32("LCD TEON", lcd_command(0x35u, params, 1u), 1u);
    P32(q1 + Q_CTRL) = CTRL_WP_HOLD_HIGH | CTRL_CS_SEL1 | CTRL_EN;
    P32(q0 + Q_DIV)     = QSPI_DIV;
    P32(q0 + Q_CS_IDLE) = QSPI_CS_IDLE;
    P32(q0 + Q_CTRL)    = CTRL_WP_HOLD_HIGH | CTRL_CS_SEL1 | CTRL_EN;
    vid_idle_cycles(40u);

    PLIC_PRIORITY(VID_IRQ_ID) = 1u;
    PLIC_ENABLE_CTX0_W1       = 1u << (VID_IRQ_ID - 32u);
    PLIC_THRESHOLD_CTX0       = 0u;
    P32(vid + V_IRQ_ENABLE)   = 0u;
    P32(vid + V_CTRL)         = VC_EN | VC_RETRY_3;
    vid_idle_cycles(40u);

    bits = vid_request(0u, 0u, 0u, 0u, MODE_EXACT, ID_FIRST);
    bkf_check_u32("whole frame 100 ends with RX_DONE only", bits & VI_FRAME_END, VI_RX_DONE);
    bkf_check_u32("FRAME_ID is 100", P32(vid + V_FRAME_ID), ID_FIRST);
    bkf_check_u32("CRC_STATUS: payload, header, length and ID all good", P32(vid + V_CRC_STATUS) & 0xFu, 0xFu);
    bkf_check_u32("RX_SIZE is 64 x 48", P32(vid + V_RX_SIZE), (FRAME_H << 16) | FRAME_W);
    bkf_check_u32("DROP_COUNT is 0", P32(vid + V_DROP_COUNT), 0u);
    bkf_check_u32("no PLIC source pending with IRQ_ENABLE = 0", PLIC_PENDING_W1 & (1u << (VID_IRQ_ID - 32u)), 0u);

    P32(vid + V_IRQ_ENABLE) = VI_RX_DONE;
    P32(vid + V_REQ_FRAME_ID) = ID_FIRST;
    P32(vid + V_CTRL) = VC_EN | VC_RETRY_3 | VC_START;
    bits = vid_wait_irq(VI_FRAME_END, LIMIT_FRAME);
    bkf_check_u32("second whole frame ends with RX_DONE", bits & VI_FRAME_END, VI_RX_DONE);
    bkf_check_u32("PLIC source 34 is pending", (PLIC_PENDING_W1 >> (VID_IRQ_ID - 32u)) & 1u, 1u);
    bkf_check_u32("the claim returns video (34)", PLIC_CLAIM_CTX0, VID_IRQ_ID);
    P32(vid + V_IRQ_CLEAR) = 0x3FFFu;
    PLIC_CLAIM_CTX0        = VID_IRQ_ID;
    bkf_check_u32("no PLIC source pending after the clear", PLIC_PENDING_W1 & (1u << (VID_IRQ_ID - 32u)), 0u);
    P32(vid + V_IRQ_ENABLE) = 0u;

    bits = vid_request(ROI_X, ROI_Y, ROI_W, ROI_H, MODE_EXACT, ID_FIRST);
    bkf_check_u32("ROI of frame 100 ends with RX_DONE only", bits & VI_FRAME_END, VI_RX_DONE);
    bkf_check_u32("RX_SIZE is 16 x 8", P32(vid + V_RX_SIZE), (ROI_H << 16) | ROI_W);
    bkf_check_u32("RX_XY is (8, 4)", P32(vid + V_RX_XY), (ROI_Y << 16) | ROI_X);

    bits = vid_request(0u, 0u, 0u, 0u, MODE_LATEST, 0u);
    bkf_check_u32("LATEST ends with RX_DONE only", bits & VI_FRAME_END, VI_RX_DONE);
#ifdef NEG_CONTROL
    bkf_check_u32("newest frame ID (negative control: expected value is wrong)", P32(vid + V_FRAME_ID), ID_SECOND + 1u);
#else
    bkf_check_u32("newest frame ID is 101", P32(vid + V_FRAME_ID), ID_SECOND);
#endif

    bits = vid_request(0u, 0u, 0u, 0u, MODE_EXACT, ID_MISSING);
    bkf_check_u32("missing frame ends with STALE only", bits & VI_FRAME_END, VI_STALE);
    bkf_check_u32("DROP_COUNT counts the failed frame", P32(vid + V_DROP_COUNT), 1u);
    bkf_check_u32("FRAME_ID still 101", P32(vid + V_FRAME_ID), ID_SECOND);

    bits = vid_request(ROI_X, ROI_Y, ROI_W, ROI_H, MODE_EXACT, ID_SECOND);
    bkf_check_u32("ROI of frame 101 ends with RX_DONE only", bits & VI_FRAME_END, VI_RX_DONE);
    P32(vid + V_BBOX_XY)     = (BOX_Y << 16) | BOX_X;
    P32(vid + V_BBOX_WH)     = (BOX_H << 16) | BOX_W;
    P32(vid + V_BBOX_ID)     = ID_FIRST;
    P32(vid + V_OVERLAY_CFG) = (1u << 31) | (BOX_THICK << 16) | BOX_COLOUR;
    P32(vid + V_TX_SIZE)     = (ROI_H << 16) | ROI_W;
    P32(vid + V_TX_ORG)      = (PANEL_Y << 16) | PANEL_X;
    P32(vid + V_LCD_CTRL)    = VL_TE_WAIT | VL_BYTE_SWAP;
    bits = vid_send_picture();
    bkf_check_u32("picture sent: TX_DONE, no TX_ERR", bits & (VI_TX_DONE | VI_TX_ERR), VI_TX_DONE);
    bkf_check_u32("a box of another frame raises BBOX_STALE", bits & VI_BBOX_STALE, VI_BBOX_STALE);
    bkf_check_u32("TE arrived in time: no TE_LATE", bits & VI_TE_LATE, 0u);
    bkf_check_u32("the refused box drew nothing", P32(vid + V_OVERLAY_PIXELS), 0u);
    bkf_check_u32("STATUS: nothing busy after the picture", P32(vid + V_STATUS) & 0x3u, 0u);

    bits = vid_request(ROI_X, ROI_Y, ROI_W, ROI_H, MODE_EXACT, ID_SECOND);
    bkf_check_u32("ROI of frame 101 received again", bits & VI_FRAME_END, VI_RX_DONE);
    P32(vid + V_BBOX_ID) = ID_SECOND;
    bits = vid_send_picture();
    bkf_check_u32("second picture sent: TX_DONE, no TX_ERR", bits & (VI_TX_DONE | VI_TX_ERR), VI_TX_DONE);
    bkf_check_u32("the box carries the picture ID: no BBOX_STALE", bits & VI_BBOX_STALE, 0u);
    bkf_check_u32("OVERLAY_PIXELS is the rim of the box", P32(vid + V_OVERLAY_PIXELS), BOX_PIXELS);

    P32(vid + V_CTRL) = VC_RETRY_3;
    vid_idle_cycles(40u);
    P32(q1 + Q_CTRL)  = CTRL_WP_HOLD_HIGH | CTRL_CS_MANUAL | CTRL_RX_IGNORE | CTRL_CS_SEL1;
    P32(q1 + Q_FIFO_CMD) = 3u;
    value = P32(q1 + Q_STATUS);
    bkf_check_u32("QSPI1 FIFOs answer the registers again: TX empty", value & STATUS_TX_EMPTY, STATUS_TX_EMPTY);
    return bkf_summary(TEST_NAME);
}
