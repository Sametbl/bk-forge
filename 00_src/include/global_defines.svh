/*
 * Filename    : global_defines.svh
 * Module Name : global_defines
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Global configuration macros.
 */

`ifndef GLOBAL_DEFINES_SVH
`define GLOBAL_DEFINES_SVH

`define MISA_RV32     32'h4000_0000
`define MISA_RVI      32'h0000_0100
`define MISA_RVM      32'h0000_1000
`define MISA_RVA      32'h0000_0001
`define MISA_RVF      32'h0000_0020
`define MISA_RVC      32'h0000_0004

`define SUPPORT_ATOMIC_EXTENSION      1'b1
`define SUPPORT_COMPRESSED_EXTENSION  1'b1
`define SUPPORT_SINGLE_FP             1'b1

`define PMU_NUM_COUNTERS          8

`define MEPC_ALIGN_MASK     (`SUPPORT_COMPRESSED_EXTENSION ? 32'hFFFF_FFFE : 32'hFFFF_FFFC)
`define CSR_RESERVED        1'b0

`define TL_NUM_MASTER           4
`define TL_NUM_SLAVE            4

`define TL_DATA_WIDTH           32
`define TL_ADDR_WIDTH           32
`define TL_SOURCE_WIDTH         6
`define TL_SINK_WIDTH           1
`define TL_SIZE_WIDTH           3
`define TL_MAX_SIZE             6

`define TL_MASK_WIDTH           (`TL_DATA_WIDTH / 8)
`define TL_BEAT_BYTES           (`TL_DATA_WIDTH / 8)
`define TL_BEAT_LSB             ($clog2(`TL_BEAT_BYTES))
`define TL_MAX_BEATS            (1 << (`TL_MAX_SIZE - `TL_BEAT_LSB))

`define TL_SLV0_BASE            32'h0000_0000
`define TL_SLV0_MASK            32'h0000_0FFF
`define TL_SLV1_BASE            32'h0001_0000
`define TL_SLV1_MASK            32'h0000_0FFF
`define TL_SLV2_BASE            32'h0002_0000
`define TL_SLV2_MASK            32'h0000_03FF
`define TL_SLV3_BASE            32'h0003_0000
`define TL_SLV3_MASK            32'h0000_00FF

`define TL_SLAVE_BASE_LIST      { `TL_SLV3_BASE, `TL_SLV2_BASE, `TL_SLV1_BASE, `TL_SLV0_BASE }
`define TL_SLAVE_MASK_LIST      { `TL_SLV3_MASK, `TL_SLV2_MASK, `TL_SLV1_MASK, `TL_SLV0_MASK }

`define PROG_START_ADDR  32'h8000_2000

`define SOC_RESET_VECTOR  `PROG_START_ADDR

`define PRD_BTB_ENTRIES  256
`define PRD_BHT_ENTRIES  1024
`define PRD_RAS_ENTRIES  8

`define PLIC_BASE_ADDR      32'h1800_0000
`define CLINT_BASE_ADDR     32'h1840_0000
`define UART0_BASE_ADDR     32'h1900_0000
`define UART1_BASE_ADDR     32'h1901_0000
`define UART2_BASE_ADDR     32'h1902_0000
`define UART3_BASE_ADDR     32'h1903_0000
`define TIMER0_BASE_ADDR    32'h1910_0000
`define TIMER1_BASE_ADDR    32'h1911_0000
`define TIMER2_BASE_ADDR    32'h1912_0000
`define TIMER3_BASE_ADDR    32'h1913_0000
`define QSPI0_BASE_ADDR     32'h1920_0000
`define SPI1_BASE_ADDR      32'h1921_0000
`define SPI2_BASE_ADDR      32'h1922_0000
`define QSPI1_BASE_ADDR     32'h1923_0000
`define VID_BASE_ADDR       32'h1924_0000
`define GDMA_BASE_ADDR      32'h1925_0000
`define I2C0_BASE_ADDR      32'h1930_0000
`define I2C1_BASE_ADDR      32'h1931_0000
`define GPIO_BASE_ADDR      32'h1950_0000
`define SYSCTL_BASE_ADDR    32'h1960_0000
`define CRC_BASE_ADDR       32'h1970_0000

`define SYSCTL_ADDR_SPAN                    32'h0001_0000
`define SYSCTL_RESET_CAUSE_OFFSET           32'h0000_0000
`define SYSCTL_SOFT_RESET_OFFSET            32'h0000_0004
`define SYSCTL_WDOG_CTRL_OFFSET             32'h0000_0010
`define SYSCTL_WDOG_LOCK_OFFSET             32'h0000_0014
`define SYSCTL_WDOG_BARK_OFFSET             32'h0000_0018
`define SYSCTL_WDOG_BITE_OFFSET             32'h0000_001C
`define SYSCTL_WDOG_PET_OFFSET              32'h0000_0020
`define SYSCTL_WDOG_COUNT_OFFSET            32'h0000_0024
`define SYSCTL_WDOG_STATUS_OFFSET           32'h0000_0028
`define SYSCTL_WDOG_PRESCALE_OFFSET         32'h0000_002C
`define SYSCTL_CLK_FREQ_OFFSET              32'h0000_0030
`define SYSCTL_WDOG_PET_KEY                 32'hFEED_C0DE

`define CRC_ADDR_SPAN                       32'h0001_0000
`define CRC_CTRL_OFFSET                     32'h0000_0000
`define CRC_INIT_OFFSET                     32'h0000_0004
`define CRC_POLY_OFFSET                     32'h0000_0008
`define CRC_XOROUT_OFFSET                   32'h0000_000C
`define CRC_DATA_OFFSET                     32'h0000_0010
`define CRC_VALUE_OFFSET                    32'h0000_0014

`define PLIC_NUM_SOURCE                     63
`define SOC_NUM_IRQ_PIN                     31

`define PLIC_NUM_CONTEXT                    2
`define PLIC_PRIO_WIDTH                     4

`define PLIC_PRIORITY_BASE_OFFSET           32'h0000_0000
`define PLIC_PENDING_BASE_OFFSET            32'h0000_1000
`define PLIC_TEST_BASE_OFFSET               32'h0000_1800
`define PLIC_ENABLE_BASE_OFFSET             32'h0000_2000
`define PLIC_ENABLE_CTX_STRIDE              32'h0000_0080
`define PLIC_CONTEXT_BASE_OFFSET            32'h0020_0000
`define PLIC_CONTEXT_STRIDE                 32'h0000_1000
`define PLIC_THRESHOLD_OFFSET               32'h0000_0000
`define PLIC_CLAIM_COMPLETE_OFFSET          32'h0000_0004

`define CLINT_NUM_HART                      1

`define CLINT_MSWI_BASE_OFFSET              32'h0000_0000
`define CLINT_MTIMECMP_BASE_OFFSET          32'h0000_4000
`define CLINT_MTIME_OFFSET                  32'h0000_BFF8
`define CLINT_SSWI_BASE_OFFSET              32'h0000_C000
`define CLINT_ADDR_SPAN                     32'h0001_0000

`define UART_ADDR_SPAN                      32'h0001_0000
`define UART_ADDR_MASK                      (`UART_ADDR_SPAN - 32'h1)

`define UART_REG_PAGE_SPAN                  32'h0000_1000
`define UART_REG_PAGE_MASK                  (`UART_REG_PAGE_SPAN - 32'h1)

`define UART_FIFO_DEPTH                     32

`define UART_DR_OFFSET                      32'h0000_0000
`define UART_RSR_OFFSET                     32'h0000_0004
`define UART_FR_OFFSET                      32'h0000_0018
`define UART_IBRD_OFFSET                    32'h0000_0024
`define UART_FBRD_OFFSET                    32'h0000_0028
`define UART_LCRH_OFFSET                    32'h0000_002C
`define UART_CR_OFFSET                      32'h0000_0030
`define UART_IFLS_OFFSET                    32'h0000_0034
`define UART_IMSC_OFFSET                    32'h0000_0038
`define UART_RIS_OFFSET                     32'h0000_003C
`define UART_MIS_OFFSET                     32'h0000_0040
`define UART_ICR_OFFSET                     32'h0000_0044
`define UART_RTOR_OFFSET                    32'h0000_0080
`define UART_CFG_OFFSET                     32'h0000_0084
`define UART_RQR_OFFSET                     32'h0000_0088
`define UART_VERSION_OFFSET                 32'h0000_0090
`define UART_PERIPHID0_OFFSET               32'h0000_0FE0
`define UART_PERIPHID1_OFFSET               32'h0000_0FE4
`define UART_PERIPHID2_OFFSET               32'h0000_0FE8
`define UART_PERIPHID3_OFFSET               32'h0000_0FEC
`define UART_PCELLID0_OFFSET                32'h0000_0FF0
`define UART_PCELLID1_OFFSET                32'h0000_0FF4
`define UART_PCELLID2_OFFSET                32'h0000_0FF8
`define UART_PCELLID3_OFFSET                32'h0000_0FFC

`define UART_INT_CTSM                       1
`define UART_INT_RX                         4
`define UART_INT_TX                         5
`define UART_INT_RT                         6
`define UART_INT_FE                         7
`define UART_INT_PE                         8
`define UART_INT_BE                         9
`define UART_INT_OE                         10
`define UART_INT_TXC                        11
`define UART_INT_IDLE                       12
`define UART_INT_NE                         13
`define UART_INT_WIDTH                      14

`define UART_IBRD_RESET                     16'd54
`define UART_FBRD_RESET                     6'd16

`define UART_LCRH_RESET                     32'h0000_0070
`define UART_CR_RESET                       32'h0000_0300
`define UART_IFLS_RESET                     32'h0000_0012
`define UART_RTOR_RESET                     32'h0000_0020

`define UART_PERIPH_ID                      32'h0004_1011
`define UART_PCELL_ID                       32'hB105_F00D
`define UART_VERSION_MAJOR                  8'd1
`define UART_VERSION_MINOR                  8'd0
`define UART_VERSION_PATCH                  8'd0

`define GPIO_ADDR_SPAN                      32'h0001_0000
`define GPIO_ADDR_MASK                      (`GPIO_ADDR_SPAN - 32'h1)
`define GPIO_REG_PAGE_SPAN                  32'h0000_1000
`define GPIO_REG_PAGE_MASK                  (`GPIO_REG_PAGE_SPAN - 32'h1)
`define GPIO_NUM_PIN                        32

`define GPIO_DATA_IN_OFFSET                 32'h0000_0000
`define GPIO_DATA_OUT_OFFSET                32'h0000_0004
`define GPIO_OUT_SET_OFFSET                 32'h0000_0008
`define GPIO_OUT_CLEAR_OFFSET               32'h0000_000C
`define GPIO_OUT_TOGGLE_OFFSET              32'h0000_0010
`define GPIO_OUTPUT_ENABLE_OFFSET           32'h0000_0014
`define GPIO_OE_SET_OFFSET                  32'h0000_0018
`define GPIO_OE_CLEAR_OFFSET                32'h0000_001C
`define GPIO_OE_TOGGLE_OFFSET               32'h0000_0020
`define GPIO_OPEN_DRAIN_OFFSET              32'h0000_0024
`define GPIO_INPUT_FILTER_OFFSET            32'h0000_0028
`define GPIO_PINMUX0_OFFSET                 32'h0000_002C
`define GPIO_PINMUX1_OFFSET                 32'h0000_0030
`define GPIO_PINMUX2_OFFSET                 32'h0000_0034
`define GPIO_PINMUX3_OFFSET                 32'h0000_0038
`define GPIO_INPUT_FILTER_DIV_OFFSET        32'h0000_003C
`define GPIO_INTR_STATE_OFFSET              32'h0000_0040
`define GPIO_INTR_ENABLE_OFFSET             32'h0000_0044
`define GPIO_INTR_ENABLE_SET_OFFSET         32'h0000_0048
`define GPIO_INTR_ENABLE_CLEAR_OFFSET       32'h0000_004C
`define GPIO_INTR_RISING_OFFSET             32'h0000_0050
`define GPIO_INTR_FALLING_OFFSET            32'h0000_0054
`define GPIO_INTR_HIGH_OFFSET               32'h0000_0058
`define GPIO_INTR_LOW_OFFSET                32'h0000_005C
`define GPIO_INTR_FORCE_OFFSET              32'h0000_0060
`define GPIO_PULL_UP_OFFSET                 32'h0000_0064
`define GPIO_PULL_DOWN_OFFSET               32'h0000_0068
`define GPIO_VERSION_OFFSET                 32'h0000_0080
`define GPIO_CONFIG_OFFSET                  32'h0000_0084
`define GPIO_BOOT_MODE_OFFSET               32'h0000_0088

`define GPIO_VERSION_MAJOR                  8'd1
`define GPIO_VERSION_MINOR                  8'd3
`define GPIO_VERSION_PATCH                  8'd0

`define TIMER_ADDR_SPAN                     32'h0001_0000
`define TIMER_ADDR_MASK                     (`TIMER_ADDR_SPAN - 32'h1)

`define TIMER_REG_PAGE_SPAN                 32'h0000_1000
`define TIMER_REG_PAGE_MASK                 (`TIMER_REG_PAGE_SPAN - 32'h1)

`define TIMER_NUM_CH                        4
`define TIMER_COUNT_W                       32
`define TIMER_PSC_W                         16
`define TIMER_PSCF_W                        8
`define TIMER_RCR_W                         8
`define TIMER_DTG_W                         8

`define TIMER_CR1_OFFSET                    32'h0000_0000
`define TIMER_CR2_OFFSET                    32'h0000_0004
`define TIMER_SMCR_OFFSET                   32'h0000_0008
`define TIMER_IMSC_OFFSET                   32'h0000_000C
`define TIMER_RIS_OFFSET                    32'h0000_0010
`define TIMER_MIS_OFFSET                    32'h0000_0014
`define TIMER_ICR_OFFSET                    32'h0000_0018
`define TIMER_ISR_OFFSET                    32'h0000_001C
`define TIMER_EGR_OFFSET                    32'h0000_0020
`define TIMER_CCMR0_OFFSET                  32'h0000_0024
`define TIMER_CCMR1_OFFSET                  32'h0000_0028
`define TIMER_CCER_OFFSET                   32'h0000_002C
`define TIMER_CNT_OFFSET                    32'h0000_0030
`define TIMER_PSC_OFFSET                    32'h0000_0034
`define TIMER_PSCF_OFFSET                   32'h0000_0038
`define TIMER_ARR_OFFSET                    32'h0000_003C
`define TIMER_RCR_OFFSET                    32'h0000_0040
`define TIMER_CCR0_OFFSET                   32'h0000_0044
`define TIMER_CCR1_OFFSET                   32'h0000_0048
`define TIMER_CCR2_OFFSET                   32'h0000_004C
`define TIMER_CCR3_OFFSET                   32'h0000_0050
`define TIMER_BDTR_OFFSET                   32'h0000_0054
`define TIMER_STAT_OFFSET                   32'h0000_005C
`define TIMER_RCNT_OFFSET                   32'h0000_0060
`define TIMER_VERSION_OFFSET                32'h0000_0080
`define TIMER_CFG_OFFSET                    32'h0000_0084
`define TIMER_PERIPHID0_OFFSET              32'h0000_0FE0
`define TIMER_PERIPHID1_OFFSET              32'h0000_0FE4
`define TIMER_PERIPHID2_OFFSET              32'h0000_0FE8
`define TIMER_PERIPHID3_OFFSET              32'h0000_0FEC
`define TIMER_PCELLID0_OFFSET               32'h0000_0FF0
`define TIMER_PCELLID1_OFFSET               32'h0000_0FF4
`define TIMER_PCELLID2_OFFSET               32'h0000_0FF8
`define TIMER_PCELLID3_OFFSET               32'h0000_0FFC

`define TIMER_CR1_CEN                       0
`define TIMER_CR1_UDIS                      1
`define TIMER_CR1_URS                       2
`define TIMER_CR1_OPM                       3
`define TIMER_CR1_DIR                       4
`define TIMER_CR1_CMS_LSB                   5
`define TIMER_CR1_ARPE                      7
`define TIMER_CR1_DBGFRZ                    8
`define TIMER_CR1_CCPE                      9

`define TIMER_CR2_MMS_LSB                   0
`define TIMER_CR2_TI0S                      3
`define TIMER_CR2_OIS_LSB                   8
`define TIMER_CR2_OISN_LSB                  16

`define TIMER_MMS_RESET                     3'd0
`define TIMER_MMS_ENABLE                    3'd1
`define TIMER_MMS_UPDATE                    3'd2
`define TIMER_MMS_CMP_PULSE                 3'd3
`define TIMER_MMS_OC0REF                    3'd4
`define TIMER_MMS_OC1REF                    3'd5
`define TIMER_MMS_OC2REF                    3'd6
`define TIMER_MMS_OC3REF                    3'd7

`define TIMER_SMCR_SMS_LSB                  0
`define TIMER_SMCR_TS_LSB                   4
`define TIMER_SMCR_MSM                      7
`define TIMER_SMCR_ETF_LSB                  8
`define TIMER_SMCR_ETPS_LSB                 12
`define TIMER_SMCR_ETP                      14
`define TIMER_SMCR_ECE                      15

`define TIMER_SMS_ENC_X2_TI0                3'd1
`define TIMER_SMS_ENC_X2_TI1                3'd2
`define TIMER_SMS_ENC_X4                    3'd3
`define TIMER_SMS_RESET                     3'd4
`define TIMER_SMS_GATED                     3'd5
`define TIMER_SMS_TRIGGER                   3'd6
`define TIMER_SMS_EXT_CLK1                  3'd7

`define TIMER_TS_TI0F                       3'd0
`define TIMER_TS_TI1F                       3'd1
`define TIMER_TS_TI2F                       3'd2
`define TIMER_TS_TI3F                       3'd3
`define TIMER_TS_ETRF                       3'd4
`define TIMER_TS_TRGI_PIN                   3'd5

`define TIMER_CCMR_CH_STRIDE                16
`define TIMER_CCMR_CCS_LSB                  0
`define TIMER_CCMR_OCPE                     2
`define TIMER_CCMR_OCFE                     3
`define TIMER_CCMR_OCM_LSB                  4
`define TIMER_CCMR_OCCE                     7
`define TIMER_CCMR_ICPSC_LSB                8
`define TIMER_CCMR_ICF_LSB                  10

`define TIMER_CCS_OUTPUT                    2'd0
`define TIMER_CCS_INPUT_PAIR                2'd2
`define TIMER_CCS_INPUT_TRC                 2'd3

`define TIMER_OCM_ACTIVE                    3'd1
`define TIMER_OCM_INACTIVE                  3'd2
`define TIMER_OCM_TOGGLE                    3'd3
`define TIMER_OCM_FORCE_LOW                 3'd4
`define TIMER_OCM_FORCE_HIGH                3'd5
`define TIMER_OCM_PWM1                      3'd6
`define TIMER_OCM_PWM2                      3'd7

`define TIMER_CCER_CH_STRIDE                4
`define TIMER_CCER_CCE                      0
`define TIMER_CCER_CCP                      1
`define TIMER_CCER_CCNE                     2
`define TIMER_CCER_CCNP                     3

`define TIMER_EGR_UG                        0
`define TIMER_EGR_CCG_LSB                   4
`define TIMER_EGR_TG                        12
`define TIMER_EGR_BG                        13

`define TIMER_BDTR_DTG_LSB                  0
`define TIMER_BDTR_OSSI                     10
`define TIMER_BDTR_OSSR                     11
`define TIMER_BDTR_BKE                      12
`define TIMER_BDTR_BKP                      13
`define TIMER_BDTR_AOE                      14
`define TIMER_BDTR_MOE                      15
`define TIMER_BDTR_BKF_LSB                  16

`define TIMER_STAT_RUN                      0
`define TIMER_STAT_DIR                      1
`define TIMER_STAT_MOE                      2
`define TIMER_STAT_BRK                      3
`define TIMER_STAT_TICK                     4
`define TIMER_STAT_OCREF_LSB                8

`define TIMER_INT_UPDATE                    0
`define TIMER_INT_TRIGGER                   1
`define TIMER_INT_BREAK                     2
`define TIMER_INT_OVF                       3
`define TIMER_INT_UNF                       4
`define TIMER_INT_CC_LSB                    8
`define TIMER_INT_CCO_LSB                   16
`define TIMER_INT_WIDTH                     20

`define TIMER_CR1_RESET                     32'h0000_0000
`define TIMER_CR2_RESET                     32'h0000_0000
`define TIMER_ARR_RESET                     32'hFFFF_FFFF
`define TIMER_BDTR_RESET                    32'h0000_0000

`define TIMER_PERIPH_ID                     32'h0004_0BB2
`define TIMER_PCELL_ID                      32'hB105_F00D
`define TIMER_VERSION_MAJOR                 8'd1
`define TIMER_VERSION_MINOR                 8'd0
`define TIMER_VERSION_PATCH                 8'd0

`define SOC_BOOT_ROM_BASE_ADDR       32'h7FFF_0000
`define SOC_BOOT_ROM_ADDR_SPAN       32'h0001_0000
`define SOC_BOOT_ROM_ADDR_MASK       (`SOC_BOOT_ROM_ADDR_SPAN - 32'h1)
`define SOC_BOOT_ROM_SIZE_BITS       16

`ifdef SOC_BOOT_ROM_INIT_FILE
`ifndef SYNTHESIS
`define SOC_BOOT_ROM_READMEM
`endif
`else
`ifdef SIM_BOOT_ROM_LOADER
`ifndef SOC_BOOT_ROM_GENERATED
`define SOC_BOOT_ROM_READMEM
`define SOC_BOOT_ROM_INIT_FILE   "boot_rom_sim.hex"
`endif
`endif
`endif
`ifndef SOC_BOOT_ROM_INIT_FILE
`define SOC_BOOT_ROM_INIT_FILE   "boot_rom.hex"
`endif

`define SOC_RAM_BASE_ADDR       32'h8000_0000
`define SOC_RAM_ADDR_SPAN       32'h0400_0000
`define SOC_RAM_ADDR_MASK       (`SOC_RAM_ADDR_SPAN - 32'h1)
`define SOC_RAM_SIZE_BITS       26

`ifndef SOC_RAM_SIM_SIZE_BITS
`define SOC_RAM_SIM_SIZE_BITS   23
`endif

`define SOC_DMEM_BASE_ADDR      `SOC_RAM_BASE_ADDR
`define SOC_DMEM_ADDR_MASK      `SOC_RAM_ADDR_MASK

`define SOC_ICACHE_ADDR_MASK        `SOC_RAM_ADDR_MASK
`define SOC_DCACHE_ADDR_MASK        (`SOC_UNCACHED_RAM_OFFSET - 32'h1)

`define SOC_UNCACHED_RAM_OFFSET     32'h0200_0000
`define SOC_RAM_PORT_ADDR_MASK      (`SOC_RAM_ADDR_MASK & ~`SOC_UNCACHED_RAM_OFFSET)

`define SOC_PERIPH_BASE_ADDR    32'h1000_FF00
`define SOC_PERIPH_ADDR_SPAN    32'h0000_0100
`define SOC_PERIPH_ADDR_MASK    (`SOC_PERIPH_ADDR_SPAN - 32'h1)

`ifdef SIM
`define SOC_PERIPH_HOOKS
`endif

`define SOC_NUM_MASTER          4
`define SOC_NUM_SLAVE           24

`define SOC_MST_IFETCH          0
`define SOC_MST_LSU             1
`define SOC_MST_DEBUG           2
`define SOC_MST_GDMA            3

`define SOC_SLV_BOOT_ROM        0
`define SOC_SLV_RAM             1
`define SOC_SLV_PERIPH          2
`define SOC_SLV_PLIC            3
`define SOC_SLV_CLINT           4
`define SOC_SLV_UART0           5
`define SOC_SLV_TIMER0          6
`define SOC_SLV_GPIO            7
`define SOC_SLV_UART1           8
`define SOC_SLV_UART2           9
`define SOC_SLV_UART3           10
`define SOC_SLV_TIMER1          11
`define SOC_SLV_TIMER2          12
`define SOC_SLV_TIMER3          13
`define SOC_SLV_QSPI0           14
`define SOC_SLV_I2C0            15
`define SOC_SLV_SPI1            16
`define SOC_SLV_SPI2            17
`define SOC_SLV_I2C1            18
`define SOC_SLV_SYSCTL          19
`define SOC_SLV_CRC             20
`define SOC_SLV_QSPI1           21
`define SOC_SLV_VID             22
`define SOC_SLV_GDMA            23

`define SOC_PLIC_BASE_ADDR      `PLIC_BASE_ADDR
`define SOC_PLIC_ADDR_SPAN      32'h0040_0000
`define SOC_PLIC_ADDR_MASK      (`SOC_PLIC_ADDR_SPAN - 32'h1)

`define SOC_CLINT_BASE_ADDR     `CLINT_BASE_ADDR
`define SOC_CLINT_ADDR_SPAN     `CLINT_ADDR_SPAN
`define SOC_CLINT_ADDR_MASK     (`SOC_CLINT_ADDR_SPAN - 32'h1)

`define SOC_UART0_BASE_ADDR     `UART0_BASE_ADDR
`define SOC_UART0_ADDR_SPAN     `UART_ADDR_SPAN
`define SOC_UART0_ADDR_MASK     (`SOC_UART0_ADDR_SPAN - 32'h1)

`define SOC_UART1_BASE_ADDR     `UART1_BASE_ADDR
`define SOC_UART1_ADDR_SPAN     `UART_ADDR_SPAN
`define SOC_UART1_ADDR_MASK     (`SOC_UART1_ADDR_SPAN - 32'h1)

`define SOC_UART2_BASE_ADDR     `UART2_BASE_ADDR
`define SOC_UART2_ADDR_SPAN     `UART_ADDR_SPAN
`define SOC_UART2_ADDR_MASK     (`SOC_UART2_ADDR_SPAN - 32'h1)

`define SOC_UART3_BASE_ADDR     `UART3_BASE_ADDR
`define SOC_UART3_ADDR_SPAN     `UART_ADDR_SPAN
`define SOC_UART3_ADDR_MASK     (`SOC_UART3_ADDR_SPAN - 32'h1)

`define SOC_TIMER0_BASE_ADDR    `TIMER0_BASE_ADDR
`define SOC_TIMER0_ADDR_SPAN    `TIMER_ADDR_SPAN
`define SOC_TIMER0_ADDR_MASK    (`SOC_TIMER0_ADDR_SPAN - 32'h1)

`define SOC_TIMER1_BASE_ADDR    `TIMER1_BASE_ADDR
`define SOC_TIMER1_ADDR_SPAN    `TIMER_ADDR_SPAN
`define SOC_TIMER1_ADDR_MASK    (`SOC_TIMER1_ADDR_SPAN - 32'h1)

`define SOC_TIMER2_BASE_ADDR    `TIMER2_BASE_ADDR
`define SOC_TIMER2_ADDR_SPAN    `TIMER_ADDR_SPAN
`define SOC_TIMER2_ADDR_MASK    (`SOC_TIMER2_ADDR_SPAN - 32'h1)

`define SOC_TIMER3_BASE_ADDR    `TIMER3_BASE_ADDR
`define SOC_TIMER3_ADDR_SPAN    `TIMER_ADDR_SPAN
`define SOC_TIMER3_ADDR_MASK    (`SOC_TIMER3_ADDR_SPAN - 32'h1)

`define SPI_ADDR_SPAN           32'h0001_0000
`define QSPI_ADDR_SPAN          32'h0001_0000
`define SOC_QSPI0_BASE_ADDR     `QSPI0_BASE_ADDR
`define SOC_QSPI0_ADDR_SPAN     `QSPI_ADDR_SPAN
`define SOC_QSPI0_ADDR_MASK     (`SOC_QSPI0_ADDR_SPAN - 32'h1)

`define I2C_ADDR_SPAN           32'h0001_0000
`define SOC_I2C0_BASE_ADDR      `I2C0_BASE_ADDR
`define SOC_I2C0_ADDR_SPAN      `I2C_ADDR_SPAN
`define SOC_I2C0_ADDR_MASK      (`SOC_I2C0_ADDR_SPAN - 32'h1)

`define SOC_SPI1_BASE_ADDR      `SPI1_BASE_ADDR
`define SOC_SPI1_ADDR_SPAN      `SPI_ADDR_SPAN
`define SOC_SPI1_ADDR_MASK      (`SOC_SPI1_ADDR_SPAN - 32'h1)

`define SOC_SPI2_BASE_ADDR      `SPI2_BASE_ADDR
`define SOC_SPI2_ADDR_SPAN      `SPI_ADDR_SPAN
`define SOC_SPI2_ADDR_MASK      (`SOC_SPI2_ADDR_SPAN - 32'h1)

`define SOC_I2C1_BASE_ADDR      `I2C1_BASE_ADDR
`define SOC_I2C1_ADDR_SPAN      `I2C_ADDR_SPAN
`define SOC_I2C1_ADDR_MASK      (`SOC_I2C1_ADDR_SPAN - 32'h1)

`define SOC_SYSCTL_BASE_ADDR    `SYSCTL_BASE_ADDR
`define SOC_SYSCTL_ADDR_SPAN    `SYSCTL_ADDR_SPAN
`define SOC_SYSCTL_ADDR_MASK    (`SOC_SYSCTL_ADDR_SPAN - 32'h1)

`define SOC_CRC_BASE_ADDR       `CRC_BASE_ADDR
`define SOC_CRC_ADDR_SPAN       `CRC_ADDR_SPAN
`define SOC_CRC_ADDR_MASK       (`SOC_CRC_ADDR_SPAN - 32'h1)

`define SOC_QSPI1_BASE_ADDR     `QSPI1_BASE_ADDR
`define SOC_QSPI1_ADDR_SPAN     `QSPI_ADDR_SPAN
`define SOC_QSPI1_ADDR_MASK     (`SOC_QSPI1_ADDR_SPAN - 32'h1)

`define VID_ADDR_SPAN           32'h0001_0000
`define SOC_VID_BASE_ADDR       `VID_BASE_ADDR
`define SOC_VID_ADDR_SPAN       `VID_ADDR_SPAN
`define SOC_VID_ADDR_MASK       (`SOC_VID_ADDR_SPAN - 32'h1)
`define SOC_VID_TE_GPIO_PIN     8

`define GDMA_ADDR_SPAN          32'h0001_0000
`define GDMA_PAGE_MASK          32'h0000_0FFF
`define SOC_GDMA_BASE_ADDR      `GDMA_BASE_ADDR
`define SOC_GDMA_ADDR_SPAN      `GDMA_ADDR_SPAN
`define SOC_GDMA_ADDR_MASK      (`SOC_GDMA_ADDR_SPAN - 32'h1)
`define SOC_GDMA_MEM_BASE       (`SOC_RAM_BASE_ADDR + `SOC_UNCACHED_RAM_OFFSET)
`define SOC_GDMA_MEM_LAST       (`SOC_RAM_BASE_ADDR + `SOC_RAM_ADDR_SPAN - 32'h1)

`define SOC_GDMA_BASE_ITEM      `SOC_GDMA_BASE_ADDR ,
`define SOC_GDMA_MASK_ITEM      `SOC_GDMA_ADDR_MASK ,

`define SOC_GPIO_BASE_ADDR      `GPIO_BASE_ADDR
`define SOC_GPIO_ADDR_SPAN      `GPIO_ADDR_SPAN
`define SOC_GPIO_ADDR_MASK      (`SOC_GPIO_ADDR_SPAN - 32'h1)

`define SOC_UART0_IRQ_ID        2
`define SOC_TIMER0_IRQ_ID       3
`define SOC_GPIO_IRQ_ID         4
`define SOC_UART1_IRQ_ID        5
`define SOC_UART2_IRQ_ID        6
`define SOC_UART3_IRQ_ID        7
`define SOC_TIMER1_IRQ_ID       8
`define SOC_TIMER2_IRQ_ID       9
`define SOC_TIMER3_IRQ_ID       10
`define SOC_QSPI0_IRQ_ID        11
`define SOC_I2C0_IRQ_ID         12
`define SOC_SPI1_IRQ_ID         13
`define SOC_SPI2_IRQ_ID         14
`define SOC_I2C1_IRQ_ID         15
`define SOC_SYSCTL_IRQ_ID       32
`define SOC_VID_IRQ_ID          34
`define SOC_GDMA_IRQ_ID         35
`define SOC_QSPI1_IRQ_ID        33

`endif
