/*
 * Filename    : soc.sv
 * Module Name : soc
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Top level of the BK-Forge micro controller: core, caches, TileLink bus, memories and peripherals.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;
import debug_pkg::*;

module soc
#(
    parameter string       RAM_INIT_FILE         = ""                             ,
    parameter string       BOOT_ROM_INIT_FILE    = `SOC_BOOT_ROM_INIT_FILE        ,
    parameter int          BOOT_ROM_SIZE_BYTE    = (1 << `SOC_BOOT_ROM_SIZE_BITS) ,
    parameter logic [31:0] RESET_VECTOR          = `SOC_BOOT_ROM_BASE_ADDR        ,
    parameter int          RAM_SIZE_BYTE         = (1 << `SOC_RAM_SIM_SIZE_BITS)  ,
    parameter logic [31:0] RAM_BASE_ADDR         = `SOC_RAM_BASE_ADDR             ,
    parameter int          RAM_CLOCK_HZ          = 12500000                       ,
    parameter int          RAM_APERTURE_BYTE     = (1 << `SOC_RAM_SIZE_BITS)      ,
    parameter int          MEM_LATENCY_MAX       = 10                             ,
    parameter int          MEM_LATENCY_RAND      = 1                              ,
    parameter int          NUM_IRQ               = `SOC_NUM_IRQ_PIN               ,
    parameter int          NUM_TIMER_CH          = `TIMER_NUM_CH                  ,
    parameter bit          ENABLE_ICACHE         = 1'b1                           ,
    parameter bit          ENABLE_DCACHE         = 1'b1                           ,
    parameter int          ICACHE_SIZE_BYTE      = 8192                           ,
    parameter int          DCACHE_SIZE_BYTE      = 8192                           ,
    parameter int          CACHE_LINE_BYTE       = 16                             ,
    parameter int          ICACHE_NUM_WAY        = 2                              ,
    parameter int          DCACHE_NUM_WAY        = 2                              ,
    parameter int          LSQ_DEPTH             = 4                              ,
    parameter int          STORE_BUFFER_DEPTH    = 4                              ,
    parameter bit          ENABLE_LOAD_BYPASS    = 1'b1                           ,
    parameter bit          ENABLE_STORE_FORWARD  = 1'b1                           ,
    parameter bit          ENABLE_OOO_LOAD_ISSUE = 1'b1                           ,
    parameter int          LOAD_BYPASS_LIMIT     = 4                              ,
    parameter bit          ENABLE_LSU_REQ_BYPASS = 1'b1                           ,
    parameter int          WB_MAX_SHORT_BYPASS   = 8                              ,
    parameter bit          ENABLE_GSHARE         = 1'b0                           ,
    parameter int          GSHARE_HISTORY_BITS   = 4
)(

    input  logic                             i_clk                    ,
    input  logic                             i_rstn                   ,
    input  logic                             i_scan_mode              ,

    input  logic [NUM_IRQ -1:0]              i_irq                    ,
    input  logic [NUM_IRQ -1:0]              i_irq_cfg_edge           ,
    input  logic [NUM_IRQ -1:0]              i_irq_cfg_active_low     ,

    input  logic                             i_mtime_tick             ,
    output logic [63:0]                      o_mtime                  ,

    output logic [31:0]                      o_periph_addr            ,
    output logic [31:0]                      o_periph_wdata           ,
    output logic [3:0]                       o_periph_bmsk            ,
    output logic                             o_periph_wren            ,
    output logic                             o_periph_valid           ,
    input  logic                             i_periph_ready           ,

    input  logic [31:0]                      i_periph_rdata           ,
    input  logic                             i_periph_valid           ,
    output logic                             o_periph_ready           ,
    input  logic                             i_periph_err             ,

    output logic                             o_uart0_tx               ,
    input  logic                             i_uart0_rx               ,
    output logic                             o_uart0_rts_n            ,
    input  logic                             i_uart0_cts_n            ,

    output logic                             o_uart1_tx               ,
    input  logic                             i_uart1_rx               ,
    output logic                             o_uart1_rts_n            ,
    input  logic                             i_uart1_cts_n            ,

    output logic                             o_uart2_tx               ,
    input  logic                             i_uart2_rx               ,

    output logic                             o_uart3_tx               ,
    input  logic                             i_uart3_rx               ,

    output logic                             o_qspi0_sck              ,
    output logic [3:0]                       o_qspi0_io               ,
    output logic [3:0]                       o_qspi0_io_oe            ,
    input  logic [3:0]                       i_qspi0_io               ,
    output logic [3:0]                       o_qspi0_cs_n             ,
    input  logic                             i_qspi0_data_ready       ,

    output logic                             o_i2c0_scl_oe            ,
    output logic                             o_i2c0_sda_oe            ,
    input  logic                             i_i2c0_scl               ,
    input  logic                             i_i2c0_sda               ,

    output logic                             o_spi1_sck               ,
    output logic                             o_spi1_mosi              ,
    input  logic                             i_spi1_miso              ,
    output logic [3:0]                       o_spi1_cs_n              ,

    output logic                             o_spi2_sck               ,
    output logic                             o_spi2_mosi              ,
    input  logic                             i_spi2_miso              ,
    output logic [3:0]                       o_spi2_cs_n              ,

    output logic                             o_i2c1_scl_oe            ,
    output logic                             o_i2c1_sda_oe            ,
    input  logic                             i_i2c1_scl               ,
    input  logic                             i_i2c1_sda               ,

    output logic                             o_qspi1_sck              ,
    output logic [3:0]                       o_qspi1_io               ,
    output logic [3:0]                       o_qspi1_io_oe            ,
    input  logic [3:0]                       i_qspi1_io               ,
    output logic [3:0]                       o_qspi1_cs_n             ,
    input  logic                             i_qspi1_data_ready       ,

    input  logic [1:0]                       i_boot_mode              ,

    input  logic [`GPIO_NUM_PIN -1:0]        i_gpio_in                ,
    output logic [`GPIO_NUM_PIN -1:0]        o_gpio_out               ,
    output logic [`GPIO_NUM_PIN -1:0]        o_gpio_oe                ,

    input  logic [NUM_TIMER_CH -1:0]         i_timer0_ti              ,
    input  logic                             i_timer0_etr             ,
    input  logic                             i_timer0_brk             ,
    input  logic                             i_timer0_trgi            ,
    output logic [NUM_TIMER_CH -1:0]         o_timer0_ch              ,
    output logic [NUM_TIMER_CH -1:0]         o_timer0_chn             ,
    output logic                             o_timer0_trgo            ,

    output logic [NUM_TIMER_CH -1:0]         o_timer1_ch              ,

    output logic [NUM_TIMER_CH -1:0]         o_timer2_ch              ,

    output logic [NUM_TIMER_CH -1:0]         o_timer3_ch              ,

    input  logic                             i_dbg_halt               ,

    input  logic [DEBUG_DMI_ADDR_WIDTH -1:0] i_dmi_req_addr           ,
    input  logic [31:0]                      i_dmi_req_data           ,
    input  logic [1:0]                       i_dmi_req_op             ,
    input  logic                             i_dmi_req_valid          ,
    output logic                             o_dmi_req_ready          ,
    output logic [31:0]                      o_dmi_rsp_data           ,
    output logic [1:0]                       o_dmi_rsp_resp           ,
    output logic                             o_dmi_rsp_valid          ,
    input  logic                             i_dmi_rsp_ready          ,

    input  logic                             i_jtag_tck               ,
    input  logic                             i_jtag_trstn             ,
    input  logic                             i_jtag_tms               ,
    input  logic                             i_jtag_tdi               ,
    output logic                             o_jtag_tdo               ,

    output logic                             o_debug_halted           ,
    output logic                             o_debug_running          ,
    output logic                             o_debug_resumeack        ,
    output logic [31:0]                      o_debug_dpc              ,
    output logic [2:0]                       o_debug_cause            ,
    output logic [1:0]                       o_debug_prv              ,
    output logic                             o_debug_ndmreset         ,
    output logic                             o_debug_hartreset        ,
    output logic                             o_debug_dmactive         ,

    output logic                             o_imem_access_fault      ,
    output logic                             o_load_access_fault      ,
    output logic                             o_store_access_fault     ,
    output logic                             o_bus_unmapped
);

localparam int                               NUM_MASTER     = `SOC_NUM_MASTER        ;
localparam int                               NUM_SLAVE      = `SOC_NUM_SLAVE         ;

localparam int                               MST_IFETCH     = `SOC_MST_IFETCH        ;
localparam int                               MST_LSU        = `SOC_MST_LSU           ;
localparam int                               MST_DEBUG      = `SOC_MST_DEBUG         ;
localparam int                               MST_GDMA       = `SOC_MST_GDMA          ;

localparam int                               SLV_BOOT_ROM   = `SOC_SLV_BOOT_ROM      ;
localparam int                               SLV_RAM        = `SOC_SLV_RAM           ;
localparam int                               SLV_PERIPH     = `SOC_SLV_PERIPH        ;
localparam int                               SLV_PLIC       = `SOC_SLV_PLIC          ;
localparam int                               SLV_CLINT      = `SOC_SLV_CLINT         ;
localparam int                               SLV_UART0      = `SOC_SLV_UART0         ;
localparam int                               SLV_TIMER0     = `SOC_SLV_TIMER0        ;
localparam int                               SLV_GPIO       = `SOC_SLV_GPIO          ;
localparam int                               SLV_UART1      = `SOC_SLV_UART1         ;
localparam int                               SLV_UART2     = `SOC_SLV_UART2    ;
localparam int                               SLV_UART3     = `SOC_SLV_UART3    ;
localparam int                               SLV_TIMER1    = `SOC_SLV_TIMER1   ;
localparam int                               SLV_TIMER2    = `SOC_SLV_TIMER2   ;
localparam int                               SLV_TIMER3    = `SOC_SLV_TIMER3   ;
localparam int                               SLV_QSPI0     = `SOC_SLV_QSPI0    ;
localparam int                               SLV_I2C0      = `SOC_SLV_I2C0     ;
localparam int                               SLV_SPI1      = `SOC_SLV_SPI1     ;
localparam int                               SLV_SPI2      = `SOC_SLV_SPI2     ;
localparam int                               SLV_I2C1      = `SOC_SLV_I2C1     ;
localparam int                               SLV_SYSCTL    = `SOC_SLV_SYSCTL   ;
localparam int                               SLV_CRC       = `SOC_SLV_CRC      ;
localparam int                               SLV_QSPI1     = `SOC_SLV_QSPI1    ;
localparam int                               SLV_VID       = `SOC_SLV_VID      ;
localparam int                               SLV_GDMA      = `SOC_SLV_GDMA     ;
localparam logic [3:0]                       GPIO_FUNC_GPIO = 4'h0                   ;
localparam logic [3:0]                       GPIO_FUNC_ALT1 = 4'h1                   ;

localparam int                               UART0_IRQ_BIT  = `SOC_UART0_IRQ_ID  - 1 ;
localparam int                               UART1_IRQ_BIT  = `SOC_UART1_IRQ_ID  - 1 ;
localparam int                               TIMER0_IRQ_BIT = `SOC_TIMER0_IRQ_ID - 1 ;
localparam int                               GPIO_IRQ_BIT   = `SOC_GPIO_IRQ_ID   - 1 ;
localparam int                               UART2_IRQ_BIT = `SOC_UART2_IRQ_ID - 1 ;
localparam int                               UART3_IRQ_BIT = `SOC_UART3_IRQ_ID - 1 ;
localparam int                               TIMER1_IRQ_BIT = `SOC_TIMER1_IRQ_ID - 1 ;
localparam int                               TIMER2_IRQ_BIT = `SOC_TIMER2_IRQ_ID - 1 ;
localparam int                               TIMER3_IRQ_BIT = `SOC_TIMER3_IRQ_ID - 1 ;
localparam int                               QSPI0_IRQ_BIT  = `SOC_QSPI0_IRQ_ID  - 1 ;
localparam int                               I2C0_IRQ_BIT   = `SOC_I2C0_IRQ_ID   - 1 ;
localparam int                               SPI1_IRQ_BIT   = `SOC_SPI1_IRQ_ID   - 1 ;
localparam int                               SPI2_IRQ_BIT   = `SOC_SPI2_IRQ_ID   - 1 ;
localparam int                               I2C1_IRQ_BIT   = `SOC_I2C1_IRQ_ID   - 1 ;
localparam int                               SYSCTL_IRQ_BIT = `SOC_SYSCTL_IRQ_ID - 1 ;
localparam int                               QSPI1_IRQ_BIT  = `SOC_QSPI1_IRQ_ID  - 1 ;
localparam int                               VID_IRQ_BIT    = `SOC_VID_IRQ_ID    - 1 ;
localparam int                               GDMA_IRQ_BIT   = `SOC_GDMA_IRQ_ID   - 1 ;

localparam logic [NUM_SLAVE *TL_ADDR_W -1:0] SOC_SLAVE_BASE = {
    `SOC_GDMA_BASE_ITEM
    `SOC_VID_BASE_ADDR    ,
    `SOC_QSPI1_BASE_ADDR  ,
    `SOC_CRC_BASE_ADDR    ,
    `SOC_SYSCTL_BASE_ADDR ,
    `SOC_I2C1_BASE_ADDR   ,
    `SOC_SPI2_BASE_ADDR   ,
    `SOC_SPI1_BASE_ADDR   ,
    `SOC_I2C0_BASE_ADDR   ,
    `SOC_QSPI0_BASE_ADDR  ,
    `SOC_TIMER3_BASE_ADDR ,
    `SOC_TIMER2_BASE_ADDR ,
    `SOC_TIMER1_BASE_ADDR ,
    `SOC_UART3_BASE_ADDR ,
    `SOC_UART2_BASE_ADDR ,
    `SOC_UART1_BASE_ADDR ,
    `SOC_GPIO_BASE_ADDR  ,
    `SOC_TIMER0_BASE_ADDR ,
    `SOC_UART0_BASE_ADDR  ,
    `SOC_CLINT_BASE_ADDR  ,
    `SOC_PLIC_BASE_ADDR   ,
    `SOC_PERIPH_BASE_ADDR ,
    RAM_BASE_ADDR         ,
    `SOC_BOOT_ROM_BASE_ADDR
};

localparam logic [NUM_SLAVE *TL_ADDR_W -1:0] SOC_SLAVE_MASK = {
    `SOC_GDMA_MASK_ITEM
    `SOC_VID_ADDR_MASK    ,
    `SOC_QSPI1_ADDR_MASK  ,
    `SOC_CRC_ADDR_MASK    ,
    `SOC_SYSCTL_ADDR_MASK ,
    `SOC_I2C1_ADDR_MASK   ,
    `SOC_SPI2_ADDR_MASK   ,
    `SOC_SPI1_ADDR_MASK   ,
    `SOC_I2C0_ADDR_MASK   ,
    `SOC_QSPI0_ADDR_MASK  ,
    `SOC_TIMER3_ADDR_MASK ,
    `SOC_TIMER2_ADDR_MASK ,
    `SOC_TIMER1_ADDR_MASK ,
    `SOC_UART3_ADDR_MASK ,
    `SOC_UART2_ADDR_MASK ,
    `SOC_UART1_ADDR_MASK ,
    `SOC_GPIO_ADDR_MASK  ,
    `SOC_TIMER0_ADDR_MASK ,
    `SOC_UART0_ADDR_MASK  ,
    `SOC_CLINT_ADDR_MASK  ,
    `SOC_PLIC_ADDR_MASK   ,
    `SOC_PERIPH_ADDR_MASK ,
    `SOC_RAM_ADDR_MASK    ,
    `SOC_BOOT_ROM_ADDR_MASK
};

logic           scan_rstn                     ;
logic           sys_rstn_meta_q               ;
logic           sys_rstn_sync_q               ;
logic [4:0]     reset_stretch_count_q         ;
logic           reset_stretch_done            ;
logic           sys_rstn_q                    ;
logic           sys_rstn                      ;
logic           watchdog_bite                 ;
logic           soft_reset                    ;
logic           sysctl_reset_request          ;
logic [7:0]     sysctl_reset_hold_q           ;
logic           sysctl_reset_hold             ;
logic           core_rst_async_n              ;
logic           soc_rst_async_n               ;
logic           command_rst_async_n           ;
logic           core_rstn_q                   ;
logic           soc_rstn_q                    ;
logic           command_rstn_q                ;
logic           hart_freeze                   ;
logic           core_rst_req_n                ;
logic           soc_rst_req_n                 ;
logic           core_rstn_meta_q              ;
logic           soc_rstn_meta_q               ;
logic           core_rstn                     ;
logic           soc_rstn                      ;
logic           hart_reset_active             ;
logic           hart_reset_active_q           ;
logic           hart_reset_event              ;
logic           hart_unavailable              ;
logic           resethalt_pending_q           ;
logic           hart_haltreq                  ;
logic           command_rst_req_n             ;
logic           command_rstn_meta_q           ;
logic           command_rstn                  ;

logic [31:0] core_imem_addr  ;
logic [3:0]  core_imem_bmsk  ;
logic        core_imem_valid ;
logic        core_imem_ready ;
logic [31:0] imem_core_data  ;
logic        imem_core_valid ;
logic        imem_core_ready ;
logic [31:0] core_lsu_addr   ;
logic [31:0] core_lsu_wdata  ;
logic [3:0]  core_lsu_bmsk   ;
logic        core_lsu_wren   ;
logic        core_lsu_amo_en ;
logic [3:0]  core_lsu_amo_op ;
logic        core_lsu_valid  ;
logic        core_lsu_ready  ;
logic [31:0] lsu_core_rdata  ;
logic        lsu_core_valid  ;
logic        lsu_core_ready  ;
logic        imem_rsp_ready  ;
logic        lsu_rsp_ready   ;
logic        imem_owed_q     ;
logic        lsu_owed_q      ;
logic [31:0] imem_core_data_next  ;
logic        imem_core_next_valid ;
logic [3:0]  pmu_soc_events  ;
logic        core_sfence_vma_taken ;

tl_a_chan_t [NUM_MASTER -1:0] mst_a       ;
logic [NUM_MASTER -1:0]       mst_a_valid ;
logic [NUM_MASTER -1:0]       mst_a_ready ;
tl_d_chan_t [NUM_MASTER -1:0] mst_d       ;
logic [NUM_MASTER -1:0]       mst_d_valid ;
logic [NUM_MASTER -1:0]       mst_d_ready ;
tl_a_chan_t [NUM_SLAVE -1:0]  slv_a       ;
logic [NUM_SLAVE -1:0]        slv_a_valid ;
logic [NUM_SLAVE -1:0]        slv_a_ready ;
tl_d_chan_t [NUM_SLAVE -1:0]  slv_d       ;
logic [NUM_SLAVE -1:0]        slv_d_valid ;
logic [NUM_SLAVE -1:0]        slv_d_ready ;

logic [`CLINT_NUM_HART -1:0]   clint_msip     ;
logic [`CLINT_NUM_HART -1:0]   clint_mtip     ;
logic [`CLINT_NUM_HART -1:0]   clint_ssip     ;
logic [`CLINT_NUM_HART -1:0]   clint_ssip_set ;
logic [63:0]                   clint_mtime    ;
logic [`PLIC_NUM_CONTEXT -1:0] plic_eip       ;
logic                          core_msip      ;
logic                          core_mtip      ;
logic                          core_meip      ;
logic [63:0]                   core_mtime     ;
logic                          uart0_intr     ;
logic                          uart1_intr     ;
logic                          timer0_intr    ;
logic                          gpio_intr      ;
logic                          uart2_intr ;
logic                          uart3_intr ;
logic                          timer1_intr ;
logic                          timer2_intr ;
logic                          timer3_intr ;
logic                          qspi0_intr ;
logic                          i2c0_intr ;
logic                          spi1_intr ;
logic                          spi2_intr ;
logic                          i2c1_intr ;
logic                          sysctl_intr ;
logic                          qspi1_intr ;
logic                          vid_intr ;
logic                          gdma_intr ;
logic [12:0]                   gdma_req_ack ;
logic [12:0]                   gdma_req_owned ;

logic                          vid_own ;
logic                          q0_dr_sync ;
logic                          q0_cs_on ;
logic                          q0_flush ;
logic                          q0_tx_valid ;
logic [7:0]                    q0_tx_byte ;
logic [3:0]                    q0_tx_tag ;
logic                          q0_tx_ready ;
logic                          q0_rx_valid ;
logic [7:0]                    q0_rx_byte ;
logic                          q0_rx_ready ;
logic                          q0_idle ;
logic                          q1_cs_on ;
logic                          q1_flush ;
logic                          q1_tx_valid ;
logic [7:0]                    q1_tx_byte ;
logic [3:0]                    q1_tx_tag ;
logic                          q1_tx_ready ;
logic                          q1_rx_valid ;
logic [7:0]                    q1_rx_byte ;
logic                          q1_rx_ready ;
logic                          q1_idle ;

logic [31:0]                   vid_rx_data ;
logic [3:0]                    vid_rx_keep ;
logic                          vid_rx_sof ;
logic                          vid_rx_eol ;
logic                          vid_rx_last ;
logic                          vid_rx_ok ;
logic                          vid_rx_valid ;
logic                          vid_rx_ready ;
logic [31:0]                   vid_rx_id ;
logic [15:0]                   vid_rx_x ;
logic [15:0]                   vid_rx_y ;
logic [15:0]                   vid_rx_w ;
logic [15:0]                   vid_rx_h ;
logic [31:0]                   vid_tx_data ;
logic                          vid_tx_valid ;
logic                          vid_tx_ready ;
logic                          clint_mtime_tick ;

logic        ifetch_err              ;
logic        ifetch_err_write        ;
logic        lsu_err                 ;
logic        lsu_err_write           ;
logic        core_imem_access_fault  ;
logic        core_load_access_fault  ;
logic        core_store_access_fault ;
logic        core_fence_i_taken      ;
logic [31:0] core_lsu_probe_addr     ;
logic        core_lsu_probe_denied   ;
logic        core_imem_probe_denied  ;
logic [NUM_SLAVE -1:0] lsu_probe_select    ;
logic        lsu_probe_unmapped      ;
logic        lsu_probe_ram_hole      ;
logic        imem_in_rom             ;
logic        imem_in_ram             ;
logic        imem_probe_ram_hole     ;

logic        icache_maint_busy ;
logic        icache_maint_done ;
logic        dcache_maint_busy ;
logic        dcache_maint_done ;
logic        dcache_clean_req  ;
logic        icache_inval_req  ;
logic        cache_maint_busy  ;
logic        dcache_maint_idle ;
logic        icache_maint_idle ;
logic        sba_cache_maint_req ;

dmi_req_t       direct_dmi_req                ;
dmi_rsp_t       direct_dmi_rsp                ;
dmi_req_t       jtag_dmi_req                  ;
dmi_rsp_t       jtag_dmi_rsp                  ;
logic           jtag_dmi_req_valid            ;
logic           jtag_dmi_req_ready            ;
logic           jtag_dmi_rsp_valid            ;
logic           jtag_dmi_rsp_ready            ;
logic           jtag_dmi_hardreset            ;
dmi_req_t       dm_dmi_req                    ;
dmi_rsp_t       dm_dmi_rsp                    ;
logic           dm_dmi_req_valid              ;
logic           dm_dmi_req_ready              ;
logic           dm_dmi_rsp_valid              ;
logic           dm_dmi_rsp_ready              ;

logic           dm_haltreq                    ;
logic           dm_resumereq                  ;
logic           dm_clear_resumeack            ;
logic           dm_hartreset                  ;
logic           dm_ackhavereset               ;
logic           dm_resethaltreq               ;
logic           dm_ndmreset                   ;
logic           dm_dmactive                   ;
logic           dm_command_valid              ;
logic           dm_command_ready              ;
debug_command_t dm_command                    ;
logic           dm_command_done               ;
logic           dm_command_error_valid        ;
debug_cmderr_e  dm_command_error              ;
logic           dm_exec_req                   ;
logic           dm_exec_done                  ;
logic           dm_exec_error                 ;
debug_data_t    dm_abstract_data_out          ;
debug_data_t    dm_abstract_data_in           ;
logic           dm_abstract_data_valid        ;
debug_progbuf_t dm_program_buffer             ;
logic [4:0]     dm_gpr_addr                   ;
logic           dm_gpr_wren                   ;
logic [31:0]    dm_gpr_wdata                  ;
logic [31:0]    dm_gpr_rdata                  ;
logic [11:0]    dm_debug_csr_addr             ;
logic           dm_debug_csr_wren             ;
logic [31:0]    dm_debug_csr_wdata            ;
logic           dm_debug_csr_valid            ;
logic [31:0]    dm_debug_csr_rdata            ;
logic [4:0]     dm_fpr_addr                   ;
logic           dm_fpr_wren                   ;
logic [63:0]    dm_fpr_wdata                  ;
logic [63:0]    dm_fpr_rdata                  ;

logic           dm_sba_dmi_req_valid          ;
dmi_req_t       dm_sba_dmi_req                ;
logic [31:0]    dm_sba_dmi_rdata              ;
logic [31:0]    dm_sba_addr                   ;
logic [31:0]    dm_sba_wdata                  ;
logic [3:0]     dm_sba_bmsk                   ;
logic           dm_sba_wren                   ;
logic           dm_sba_valid                  ;
logic           dm_sba_ready                  ;
logic [31:0]    dm_sba_rdata                  ;
logic           dm_sba_rsp_valid              ;
logic           dm_sba_rsp_ready              ;
logic           dm_sba_rsp_error              ;
logic           dm_sba_rsp_error_write        ;
logic           dm_sba_cache_route            ;
logic           dm_sba_cache_busy             ;
logic           dm_sba_cache_ready            ;
logic [31:0]    dm_sba_cache_rdata            ;
logic           dm_sba_cache_rsp_valid        ;
logic           dm_sba_cache_rsp_ready        ;
logic           dm_sba_cache_rsp_error        ;
logic           dm_sba_direct_ready           ;
logic [31:0]    dm_sba_direct_rdata           ;
logic           dm_sba_direct_rsp_valid       ;
logic           dm_sba_direct_rsp_ready       ;
logic           dm_sba_direct_rsp_error       ;
logic           dm_sba_direct_rsp_error_write ;
logic           dm_sba_direct_owed_q          ;
logic           dm_sba_direct_drop_q          ;
logic           dm_sba_direct_drop            ;

logic [`GPIO_NUM_PIN -1:0]    gpio_out_raw   ;
logic [`GPIO_NUM_PIN -1:0]    pad_out_next   ;
logic [`GPIO_NUM_PIN -1:0]    pad_oe_next    ;
logic [`GPIO_NUM_PIN -1:0]    gpio_oe_raw    ;
logic [`GPIO_NUM_PIN *4 -1:0] gpio_pinmux    ;
logic [3:0]                   gpio0_function ;
logic [3:0]                   gpio1_function ;
logic [3:0]                   gpio2_function ;
logic [3:0]                   gpio3_function ;
logic                         uart0_rx_muxed ;
logic                         uart1_rx_muxed ;
logic [`PLIC_NUM_SOURCE -1:0] plic_irq            ;
logic [`PLIC_NUM_SOURCE -1:0] plic_irq_cfg_edge   ;
logic [`PLIC_NUM_SOURCE -1:0] plic_irq_active_low ;

genvar gpio_pin_index;

logic reset_halt_wanted ;

assign hart_reset_active = (dm_hartreset) | (dm_ndmreset)               ;
assign hart_reset_event  = (hart_reset_active) & (~hart_reset_active_q) ;
assign hart_unavailable  = (hart_reset_active) | (~core_rstn)           ;
assign hart_haltreq      = (dm_haltreq) | (resethalt_pending_q)         ;

assign reset_halt_wanted = ((hart_reset_event) | (hart_reset_active)) & ((dm_resethaltreq) | (dm_haltreq)) ;

assign scan_rstn          = (i_rstn)                       ;
assign reset_stretch_done = (reset_stretch_count_q == 5'd31) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : system_reset_synchronizer
    if (!i_rstn) {sys_rstn_sync_q, sys_rstn_meta_q} <= 2'b00                           ;
    else         {sys_rstn_sync_q, sys_rstn_meta_q} <= {sys_rstn_meta_q, 1'b1}         ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : reset_stretch_counter
    if      (!i_rstn                                       ) reset_stretch_count_q <= 5'd0                           ;
    else if ((sys_rstn_sync_q) & (~reset_stretch_done)     ) reset_stretch_count_q <= reset_stretch_count_q + 5'd1   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_reset_release
    if (!i_rstn) sys_rstn_q <= 1'b0                                       ;
    else         sys_rstn_q <= (sys_rstn_sync_q) & (reset_stretch_done)   ;
end

assign sys_rstn = (i_scan_mode) ? scan_rstn : sys_rstn_q ;

assign imem_rsp_ready = (core_imem_ready) | (~core_rstn) ;
assign lsu_rsp_ready  = (core_lsu_ready ) | (~core_rstn) ;

always_ff @(posedge i_clk, negedge soc_rstn) begin : imem_owed_register
    if      (!soc_rstn                                ) imem_owed_q <= 1'b0 ;
    else if ((core_imem_valid) & (imem_core_ready)    ) imem_owed_q <= 1'b1 ;
    else if ((imem_core_valid) & (imem_rsp_ready )    ) imem_owed_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge soc_rstn) begin : lsu_owed_register
    if      (!soc_rstn                                ) lsu_owed_q <= 1'b0 ;
    else if ((core_lsu_valid ) & (lsu_core_ready )    ) lsu_owed_q <= 1'b1 ;
    else if ((lsu_core_valid ) & (lsu_rsp_ready  )    ) lsu_owed_q <= 1'b0 ;
end

assign sysctl_reset_request = (watchdog_bite) | (soft_reset)  ;
assign sysctl_reset_hold    = (|sysctl_reset_hold_q)          ;

always_ff @(posedge i_clk, negedge sys_rstn) begin : sysctl_reset_hold_register
    if (!sys_rstn) sysctl_reset_hold_q <= 8'h00                                              ;
    else           sysctl_reset_hold_q <= {sysctl_reset_hold_q[6:0], sysctl_reset_request}   ;
end

always_ff @(posedge i_clk, negedge sys_rstn) begin : reset_request_register
    if (!sys_rstn) begin
        core_rst_req_n    <= 1'b0                                  ;
        soc_rst_req_n     <= 1'b0                                  ;
        command_rst_req_n <= 1'b0                                  ;
    end
    else begin
        core_rst_req_n    <= ~((hart_reset_active) | (sysctl_reset_request) | (sysctl_reset_hold) | ((~core_rstn) & ((imem_owed_q) | (lsu_owed_q)))) ;
        soc_rst_req_n     <= ~((dm_ndmreset) | (sysctl_reset_request) | (sysctl_reset_hold))                                                         ;
        command_rst_req_n <= (dm_dmactive) & (~hart_reset_active) & (~sysctl_reset_request) & (~sysctl_reset_hold)                                   ;
    end
end

assign core_rst_async_n    = (i_scan_mode) ? scan_rstn : core_rst_req_n    ;
assign soc_rst_async_n     = (i_scan_mode) ? scan_rstn : soc_rst_req_n     ;
assign command_rst_async_n = (i_scan_mode) ? scan_rstn : command_rst_req_n ;

always_ff @(posedge i_clk, negedge core_rst_async_n) begin : core_reset_synchronizer
    if (!core_rst_async_n) {core_rstn_q, core_rstn_meta_q} <= 2'b00                        ;
    else                   {core_rstn_q, core_rstn_meta_q} <= {core_rstn_meta_q, 1'b1}     ;
end

always_ff @(posedge i_clk, negedge soc_rst_async_n) begin : soc_reset_synchronizer
    if (!soc_rst_async_n) {soc_rstn_q, soc_rstn_meta_q} <= 2'b00                           ;
    else                  {soc_rstn_q, soc_rstn_meta_q} <= {soc_rstn_meta_q, 1'b1}         ;
end

always_ff @(posedge i_clk, negedge command_rst_async_n) begin : command_reset_synchronizer
    if (!command_rst_async_n) {command_rstn_q, command_rstn_meta_q} <= 2'b00                           ;
    else                      {command_rstn_q, command_rstn_meta_q} <= {command_rstn_meta_q, 1'b1}     ;
end

assign core_rstn    = (i_scan_mode) ? scan_rstn : core_rstn_q    ;
assign soc_rstn     = (i_scan_mode) ? scan_rstn : soc_rstn_q     ;
assign command_rstn = (i_scan_mode) ? scan_rstn : command_rstn_q ;

assign hart_freeze = (i_dbg_halt) | (o_debug_halted)   ;

always_ff @(posedge i_clk, negedge sys_rstn) begin : hart_reset_history_register
    if      (!sys_rstn) hart_reset_active_q <= 1'b0              ;
    else                hart_reset_active_q <= hart_reset_active ;
end

always_ff @(posedge i_clk, negedge sys_rstn) begin : reset_halt_pending_register
    if      (!sys_rstn        ) resethalt_pending_q <= 1'b0 ;
    else if (reset_halt_wanted) resethalt_pending_q <= 1'b1 ;
    else if (o_debug_halted   ) resethalt_pending_q <= 1'b0 ;
end

assign direct_dmi_req.addr = i_dmi_req_addr          ;
assign direct_dmi_req.data = i_dmi_req_data          ;
assign direct_dmi_req.op   = dmi_op_e'(i_dmi_req_op) ;
assign o_dmi_rsp_data      = direct_dmi_rsp.data     ;
assign o_dmi_rsp_resp      = direct_dmi_rsp.resp     ;
assign o_debug_ndmreset    = (dm_ndmreset)           ;
assign o_debug_hartreset   = (dm_hartreset)          ;
assign o_debug_dmactive    = (dm_dmactive)           ;

jtag_dtm u_jtag_dtm (

    .i_clk            (i_clk              ),
    .i_rstn           (i_rstn             ),

    .i_jtag_tck       (i_jtag_tck         ),
    .i_jtag_trstn     (i_jtag_trstn       ),
    .i_jtag_tms       (i_jtag_tms         ),
    .i_jtag_tdi       (i_jtag_tdi         ),
    .o_jtag_tdo       (o_jtag_tdo         ),

    .i_scan_mode      (i_scan_mode        ),
    .i_scan_rstn      (scan_rstn          ),

    .o_dmi_req        (jtag_dmi_req       ),
    .o_dmi_req_valid  (jtag_dmi_req_valid ),
    .i_dmi_req_ready  (jtag_dmi_req_ready ),
    .i_dmi_rsp        (jtag_dmi_rsp       ),
    .i_dmi_rsp_valid  (jtag_dmi_rsp_valid ),
    .o_dmi_rsp_ready  (jtag_dmi_rsp_ready ),
    .o_dmihardreset   (jtag_dmi_hardreset )
);

debug_dmi_arbiter u_debug_dmi_arbiter (

    .i_clk               (i_clk              ),
    .i_rstn              (sys_rstn           ),

    .i_direct_req        (direct_dmi_req     ),
    .i_direct_req_valid  (i_dmi_req_valid    ),
    .o_direct_req_ready  (o_dmi_req_ready    ),
    .o_direct_rsp        (direct_dmi_rsp     ),
    .o_direct_rsp_valid  (o_dmi_rsp_valid    ),
    .i_direct_rsp_ready  (i_dmi_rsp_ready    ),

    .i_jtag_req          (jtag_dmi_req       ),
    .i_jtag_req_valid    (jtag_dmi_req_valid ),
    .o_jtag_req_ready    (jtag_dmi_req_ready ),
    .o_jtag_rsp          (jtag_dmi_rsp       ),
    .o_jtag_rsp_valid    (jtag_dmi_rsp_valid ),
    .i_jtag_rsp_ready    (jtag_dmi_rsp_ready ),

    .o_dm_req            (dm_dmi_req         ),
    .o_dm_req_valid      (dm_dmi_req_valid   ),
    .i_dm_req_ready      (dm_dmi_req_ready   ),
    .i_dm_rsp            (dm_dmi_rsp         ),
    .i_dm_rsp_valid      (dm_dmi_rsp_valid   ),
    .o_dm_rsp_ready      (dm_dmi_rsp_ready   )
);

debug_module #(
    .HAS_RESET_HALT_REQ  (1'b1                    ),
    .HAS_FPR64           (riscv_pkg::FLEN == 64   )
) u_debug_module (

    .i_clk                  (i_clk                  ),
    .i_rstn                 (sys_rstn               ),
    .i_dmi_hardreset        (jtag_dmi_hardreset     ),

    .i_dmi_req              (dm_dmi_req             ),
    .i_dmi_req_valid        (dm_dmi_req_valid       ),
    .o_dmi_req_ready        (dm_dmi_req_ready       ),
    .o_dmi_rsp              (dm_dmi_rsp             ),
    .o_dmi_rsp_valid        (dm_dmi_rsp_valid       ),
    .i_dmi_rsp_ready        (dm_dmi_rsp_ready       ),

    .i_hart_halted          (o_debug_halted         ),
    .i_hart_running         (o_debug_running        ),
    .i_hart_unavailable     (hart_unavailable       ),
    .i_hart_resumeack       (o_debug_resumeack      ),
    .i_hart_havereset       (hart_reset_event       ),
    .i_ndmreset_pending     (dm_ndmreset            ),

    .o_haltreq              (dm_haltreq             ),
    .o_resumereq            (dm_resumereq           ),
    .o_clear_resumeack      (dm_clear_resumeack     ),
    .o_hartreset            (dm_hartreset           ),
    .o_ackhavereset         (dm_ackhavereset        ),
    .o_resethaltreq         (dm_resethaltreq        ),
    .o_ndmreset             (dm_ndmreset            ),
    .o_dmactive             (dm_dmactive            ),

    .o_command_valid        (dm_command_valid       ),
    .i_command_ready        (dm_command_ready       ),
    .i_command_engine_rstn  (command_rstn           ),
    .o_command              (dm_command             ),
    .i_command_done         (dm_command_done        ),
    .i_command_error_valid  (dm_command_error_valid ),
    .i_command_error        (dm_command_error       ),
    .o_abstract_data        (dm_abstract_data_out   ),
    .i_abstract_data        (dm_abstract_data_in    ),
    .i_abstract_data_valid  (dm_abstract_data_valid ),
    .o_program_buffer       (dm_program_buffer      ),

    .o_sba_dmi_req          (dm_sba_dmi_req         ),
    .o_sba_dmi_req_valid    (dm_sba_dmi_req_valid   ),
    .i_sba_dmi_rdata        (dm_sba_dmi_rdata       )
);

debug_sba u_debug_sba (

    .i_clk            (i_clk                ),
    .i_rstn           (sys_rstn             ),
    .i_dmactive       (dm_dmactive          ),
    .i_soc_rstn       (soc_rstn             ),

    .i_dmi_req        (dm_sba_dmi_req       ),
    .i_dmi_req_valid  (dm_sba_dmi_req_valid ),
    .o_dmi_rdata      (dm_sba_dmi_rdata     ),

    .o_bus_addr       (dm_sba_addr          ),
    .o_bus_wdata      (dm_sba_wdata         ),
    .o_bus_bmsk       (dm_sba_bmsk          ),
    .o_bus_wren       (dm_sba_wren          ),
    .o_bus_valid      (dm_sba_valid         ),
    .i_bus_ready      (dm_sba_ready         ),

    .i_bus_rdata      (dm_sba_rdata         ),
    .i_bus_rsp_valid  (dm_sba_rsp_valid     ),
    .o_bus_rsp_ready  (dm_sba_rsp_ready     ),
    .i_bus_rsp_error  (dm_sba_rsp_error     )
);

debug_abstract_command #(
    .HAS_FPR64 (riscv_pkg::FLEN == 64)
) u_debug_abstract_command (

    .i_clk                  (i_clk                  ),
    .i_rstn                 (command_rstn           ),

    .i_command_valid        (dm_command_valid       ),
    .o_command_ready        (dm_command_ready       ),
    .i_command              (dm_command             ),
    .o_command_done         (dm_command_done        ),
    .o_command_error_valid  (dm_command_error_valid ),
    .o_command_error        (dm_command_error       ),

    .i_exec_done            (dm_exec_done           ),
    .i_exec_error           (dm_exec_error          ),
    .o_exec_req             (dm_exec_req            ),

    .i_abstract_data        (dm_abstract_data_out   ),
    .o_abstract_data        (dm_abstract_data_in    ),
    .o_abstract_data_valid  (dm_abstract_data_valid ),

    .o_gpr_addr             (dm_gpr_addr            ),
    .o_gpr_wren             (dm_gpr_wren            ),
    .o_gpr_wdata            (dm_gpr_wdata           ),
    .i_gpr_rdata            (dm_gpr_rdata           ),
    .o_debug_csr_addr       (dm_debug_csr_addr      ),
    .o_debug_csr_wren       (dm_debug_csr_wren      ),
    .o_debug_csr_wdata      (dm_debug_csr_wdata     ),
    .i_debug_csr_valid      (dm_debug_csr_valid     ),
    .i_debug_csr_rdata      (dm_debug_csr_rdata     ),
    .o_fpr_addr             (dm_fpr_addr            ),
    .o_fpr_wren             (dm_fpr_wren            ),
    .o_fpr_wdata            (dm_fpr_wdata           ),
    .i_fpr_rdata            (dm_fpr_rdata           )
);

assign core_msip   = (clint_msip[0]) ;
assign core_mtip   = (clint_mtip[0]) ;
assign core_meip   = (plic_eip  [0]) ;
assign core_mtime  = (clint_mtime  ) ;
assign o_mtime     = (clint_mtime  ) ;

riscv_core_32bit #(
    .BOOT_ADDR              (RESET_VECTOR          ),
    .LSQ_DEPTH              (LSQ_DEPTH             ),
    .STORE_BUFFER_DEPTH     (STORE_BUFFER_DEPTH    ),
    .ENABLE_LOAD_BYPASS     (ENABLE_LOAD_BYPASS    ),
    .ENABLE_STORE_FORWARD   (ENABLE_STORE_FORWARD  ),
    .ENABLE_OOO_LOAD_ISSUE  (ENABLE_OOO_LOAD_ISSUE ),
    .LOAD_BYPASS_LIMIT      (LOAD_BYPASS_LIMIT     ),
    .ENABLE_LSU_REQ_BYPASS  (ENABLE_LSU_REQ_BYPASS ),
    .WB_MAX_SHORT_BYPASS    (WB_MAX_SHORT_BYPASS   ),
    .ENABLE_GSHARE          (ENABLE_GSHARE         ),
    .GSHARE_HISTORY_BITS    (GSHARE_HISTORY_BITS   ),
    .LSU_CACHE_BASE_ADDR    (RAM_BASE_ADDR         ),
    .LSU_CACHE_ADDR_MASK    (`SOC_DCACHE_ADDR_MASK )
) u_core (

    .i_clk                    (i_clk                   ),
    .i_rstn                   (core_rstn               ),

    .i_mtip                   (core_mtip               ),
    .i_msip                   (core_msip               ),
    .i_meip                   (core_meip               ),
    .i_mtime                  (core_mtime              ),

    .i_imem_access_fault      (core_imem_access_fault  ),
    .i_load_access_fault      (core_load_access_fault  ),
    .i_store_access_fault     (core_store_access_fault ),

    .i_debug_haltreq          (hart_haltreq            ),
    .i_debug_resethaltreq     (resethalt_pending_q     ),
    .i_debug_resumereq        (dm_resumereq            ),
    .i_debug_clear_resumeack  (dm_clear_resumeack      ),
    .i_debug_exec_req         (dm_exec_req             ),
    .i_debug_program_buffer   (dm_program_buffer       ),
    .o_debug_exec_done        (dm_exec_done            ),
    .o_debug_exec_error       (dm_exec_error           ),

    .o_debug_halted           (o_debug_halted          ),
    .o_debug_running          (o_debug_running         ),
    .o_debug_resumeack        (o_debug_resumeack       ),
    .o_debug_dpc              (o_debug_dpc             ),
    .o_debug_cause            (o_debug_cause           ),
    .o_debug_prv              (o_debug_prv             ),

    .i_debug_gpr_addr         (dm_gpr_addr             ),
    .i_debug_gpr_wren         (dm_gpr_wren             ),
    .i_debug_gpr_wdata        (dm_gpr_wdata            ),
    .o_debug_gpr_rdata        (dm_gpr_rdata            ),
    .i_debug_csr_addr         (dm_debug_csr_addr       ),
    .i_debug_csr_wren         (dm_debug_csr_wren       ),
    .i_debug_csr_wdata        (dm_debug_csr_wdata      ),
    .o_debug_csr_valid        (dm_debug_csr_valid      ),
    .o_debug_csr_rdata        (dm_debug_csr_rdata      ),
    .i_debug_fpr_addr         (dm_fpr_addr             ),
    .i_debug_fpr_wren         (dm_fpr_wren             ),
    .i_debug_fpr_wdata        (dm_fpr_wdata            ),
    .o_debug_fpr_rdata        (dm_fpr_rdata            ),

    .i_pmu_soc_events         (pmu_soc_events          ),
    .o_sfence_vma_taken       (core_sfence_vma_taken   ),

    .o_fence_i_taken          (core_fence_i_taken      ),
    .o_lsu_probe_addr         (core_lsu_probe_addr     ),
    .i_lsu_probe_denied       (core_lsu_probe_denied   ),
    .i_imem_probe_denied      (core_imem_probe_denied  ),
    .i_cache_maint_busy       (cache_maint_busy        ),

    .o_imem_addr              (core_imem_addr          ),
    .o_imem_bmsk              (core_imem_bmsk          ),
    .o_imem_valid             (core_imem_valid         ),
    .o_imem_ready             (core_imem_ready         ),
    .i_imem_data              (imem_core_data          ),
    .i_imem_valid             (imem_core_valid         ),
    .i_imem_ready             (imem_core_ready         ),

    .o_lsu_addr               (core_lsu_addr           ),
    .o_lsu_wdata              (core_lsu_wdata          ),
    .o_lsu_bmsk               (core_lsu_bmsk           ),
    .o_lsu_wren               (core_lsu_wren           ),
    .o_lsu_amo_en             (core_lsu_amo_en         ),
    .o_lsu_amo_op             (core_lsu_amo_op         ),
    .o_lsu_valid              (core_lsu_valid          ),
    .o_lsu_ready              (core_lsu_ready          ),
    .i_dmem_rdata             (lsu_core_rdata          ),
    .i_dmem_valid             (lsu_core_valid          ),
    .i_dmem_ready             (lsu_core_ready          )
);

typedef enum logic [1:0] {
    MAINT_IDLE  ,
    MAINT_CLEAN ,
    MAINT_INVAL
} maint_state_t ;

maint_state_t maint_curr_state ;
maint_state_t maint_next_state ;
logic         maint_idle_st    ;
logic         maint_clean_st   ;
logic         maint_inval_st   ;

logic maint_trigger          ;
logic maint_req_q            ;
logic maint_fence_i_q        ;
logic maint_start            ;
logic maint_inval_needed_q   ;
logic maint_clean_done       ;
logic maint_to_inval         ;
logic maint_inval_done       ;
logic maint_req_pending_q    ;
logic maint_request_given     ;
logic maint_cache_busy_any   ;

assign maint_trigger        = (core_fence_i_taken) | (core_sfence_vma_taken) | (sba_cache_maint_req) ;
assign maint_start          = (maint_idle_st) & (maint_req_q)                                       ;
assign maint_clean_done     = (maint_clean_st) & (dcache_maint_idle)                                ;
assign maint_to_inval       = (maint_clean_done) & (maint_inval_needed_q)                           ;
assign maint_inval_done     = (maint_inval_st) & (icache_maint_idle)                                ;
assign maint_request_given   = (dcache_clean_req) | (icache_inval_req)                               ;
assign maint_cache_busy_any = (dcache_maint_busy) | (icache_maint_busy)                             ;

assign maint_idle_st  = (maint_curr_state == MAINT_IDLE ) ;
assign maint_clean_st = (maint_curr_state == MAINT_CLEAN) ;
assign maint_inval_st = (maint_curr_state == MAINT_INVAL) ;

always_ff @(posedge i_clk, negedge soc_rstn) begin : maint_request_latch
    if      (!soc_rstn    ) maint_req_q <= 1'b0 ;
    else if (maint_trigger) maint_req_q <= 1'b1 ;
    else if (maint_start  ) maint_req_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge soc_rstn) begin : maint_fence_i_latch
    if      (!soc_rstn    ) maint_fence_i_q <= 1'b0 ;
    else if (maint_trigger) maint_fence_i_q <= 1'b1 ;
    else if (maint_start  ) maint_fence_i_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge soc_rstn) begin : maint_kind_register
    if      (!soc_rstn  ) maint_inval_needed_q <= 1'b0            ;
    else if (maint_start) maint_inval_needed_q <= maint_fence_i_q ;
end

always_ff @(posedge i_clk, negedge soc_rstn) begin : maint_state_register
    if      (!soc_rstn) maint_curr_state <= MAINT_IDLE       ;
    else                maint_curr_state <= maint_next_state ;
end

always_comb begin : maint_next_state_logic
    case (maint_curr_state)
        MAINT_IDLE  : maint_next_state = (maint_start    ) ? MAINT_CLEAN : MAINT_IDLE  ;
        MAINT_CLEAN : maint_next_state = (maint_to_inval ) ? MAINT_INVAL :
                                         (maint_clean_done) ? MAINT_IDLE  : MAINT_CLEAN ;
        MAINT_INVAL : maint_next_state = (maint_inval_done) ? MAINT_IDLE  : MAINT_INVAL ;
        default     : maint_next_state = MAINT_IDLE ;
    endcase
end

assign dcache_clean_req = (maint_start  ) ;
assign icache_inval_req = (maint_to_inval) ;

always_ff @(posedge i_clk, negedge soc_rstn) begin : maint_request_pending_register
    if      (!soc_rstn            ) maint_req_pending_q <= 1'b0 ;
    else if (maint_request_given   ) maint_req_pending_q <= 1'b1 ;
    else if (maint_cache_busy_any ) maint_req_pending_q <= 1'b0 ;
end

assign dcache_maint_idle = (~ENABLE_DCACHE) | ((~dcache_maint_busy) & (~maint_req_pending_q)) ;
assign icache_maint_idle = (~ENABLE_ICACHE) | ((~icache_maint_busy) & (~maint_req_pending_q)) ;

assign cache_maint_busy = (~maint_idle_st) | (maint_req_q) | (maint_trigger) ;

logic dm_sba_addr_ram_live ;
logic dm_sba_route_hold    ;
logic dm_sba_addr_ram_q    ;
logic dm_sba_addr_ram      ;

assign dm_sba_addr_ram_live    = ((dm_sba_addr & (~`SOC_DCACHE_ADDR_MASK)) == RAM_BASE_ADDR) & (dm_sba_valid)                                       ;
assign dm_sba_route_hold       = (dm_sba_cache_busy)                                                                                              ;

always_ff @(posedge i_clk, negedge soc_rstn) begin : sba_route_register
    if      (!soc_rstn         ) dm_sba_addr_ram_q <= 1'b0                 ;
    else if (~dm_sba_route_hold) dm_sba_addr_ram_q <= dm_sba_addr_ram_live ;
end

assign dm_sba_addr_ram         = (dm_sba_route_hold) ? dm_sba_addr_ram_q : dm_sba_addr_ram_live                                                   ;
assign dm_sba_cache_route      = (ENABLE_DCACHE) & (o_debug_halted) & (dm_sba_addr_ram)                                                           ;
assign dm_sba_ready            = (dm_sba_cache_route) ? dm_sba_cache_ready : dm_sba_direct_ready                                          ;
assign dm_sba_rdata            = (dm_sba_cache_rsp_valid) ? dm_sba_cache_rdata : dm_sba_direct_rdata                                      ;
assign dm_sba_rsp_valid        = (dm_sba_cache_rsp_valid) | ((dm_sba_direct_rsp_valid) & (~dm_sba_direct_drop))                           ;
assign dm_sba_rsp_error        = (dm_sba_cache_rsp_valid) ? dm_sba_cache_rsp_error : dm_sba_direct_rsp_error                              ;
assign dm_sba_rsp_error_write  = (dm_sba_direct_rsp_error_write)                                                                          ;
assign dm_sba_cache_rsp_ready  = (dm_sba_rsp_ready)                                                                                       ;
assign dm_sba_direct_rsp_ready = ((dm_sba_rsp_ready) & (~dm_sba_cache_rsp_valid)) | (dm_sba_direct_drop)                                 ;

assign dm_sba_direct_drop      = (dm_sba_direct_drop_q) | ((dm_sba_direct_owed_q) & (~dm_sba_rsp_ready))                                  ;

always_ff @(posedge i_clk, negedge soc_rstn) begin : direct_answer_owed_register
    if      (!soc_rstn                                                              ) dm_sba_direct_owed_q <= 1'b0 ;
    else if ((dm_sba_valid) & (~dm_sba_cache_route) & (dm_sba_direct_ready)         ) dm_sba_direct_owed_q <= 1'b1 ;
    else if ((dm_sba_direct_rsp_valid) & (dm_sba_direct_rsp_ready)                  ) dm_sba_direct_owed_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge soc_rstn) begin : direct_answer_drop_register
    if      (!soc_rstn                                                      ) dm_sba_direct_drop_q <= 1'b0 ;
    else if ((dm_sba_direct_rsp_valid) & (dm_sba_direct_rsp_ready)          ) dm_sba_direct_drop_q <= 1'b0 ;
    else if (dm_sba_direct_drop                                             ) dm_sba_direct_drop_q <= 1'b1 ;
end

generate
    if (ENABLE_ICACHE) begin : g_icache
        l1_cache #(
            .CACHE_SIZE_BYTE  (ICACHE_SIZE_BYTE      ),
            .LINE_SIZE_BYTE   (CACHE_LINE_BYTE       ),
            .NUM_WAY          (ICACHE_NUM_WAY        ),
            .READ_ONLY        (1'b1                  ),
            .CACHE_BASE_ADDR  (RAM_BASE_ADDR         ),
            .CACHE_ADDR_MASK  (`SOC_ICACHE_ADDR_MASK ),
            .SOURCE_ID        ({TL_SOURCE_W{1'b0}}   )
        ) u_icache (

            .i_clk            (i_clk                   ),
            .i_rstn           (soc_rstn                ),

            .i_req_addr       (core_imem_addr          ),
            .i_req_wdata      (32'h0000_0000           ),
            .i_req_bmsk       (core_imem_bmsk          ),
            .i_req_wren       (1'b0                    ),
            .i_req_amo_en     (1'b0                    ),
            .i_req_amo_op     (4'h0                    ),
            .i_req_valid      (core_imem_valid         ),
            .o_req_ready      (imem_core_ready         ),

            .o_rsp_rdata      (imem_core_data          ),
            .o_rsp_rdata_next (imem_core_data_next     ),
            .o_rsp_next_valid (imem_core_next_valid    ),
            .o_rsp_valid      (imem_core_valid         ),
            .i_rsp_ready      (imem_rsp_ready          ),
            .o_rsp_err        (ifetch_err              ),
            .o_rsp_err_write  (ifetch_err_write        ),

            .i_clean          (1'b0                    ),
            .i_invalidate     (icache_inval_req        ),
            .o_maint_busy     (icache_maint_busy       ),
            .o_maint_done     (icache_maint_done       ),

            .o_a              (mst_a      [MST_IFETCH] ),
            .o_a_valid        (mst_a_valid[MST_IFETCH] ),
            .i_a_ready        (mst_a_ready[MST_IFETCH] ),
            .i_d              (mst_d      [MST_IFETCH] ),
            .i_d_valid        (mst_d_valid[MST_IFETCH] ),
            .o_d_ready        (mst_d_ready[MST_IFETCH] )
        );
    end
    else begin : g_ifetch_uncached
        assign icache_maint_busy    = 1'b0  ;
        assign icache_maint_done    = 1'b0  ;
        assign imem_core_data_next  = 32'h0 ;
        assign imem_core_next_valid = 1'b0  ;

        tl_uh_host_adapter #(
            .SOURCE_ID       ({TL_SOURCE_W{1'b0}} ),
            .READ_ONLY       (1'b1                ),
            .SUPPORT_ATOMIC  (1'b0                )
        ) u_ifetch_host (

            .i_clk        (i_clk                   ),
            .i_rstn       (soc_rstn                ),

            .i_addr       (core_imem_addr          ),
            .i_wdata      (32'h0                   ),
            .i_bmsk       (core_imem_bmsk          ),
            .i_wren       (1'b0                    ),
            .i_amo_en     (1'b0                    ),
            .i_amo_op     (4'h0                    ),
            .i_valid      (core_imem_valid         ),
            .o_ready      (imem_core_ready         ),

            .o_rdata      (imem_core_data          ),
            .o_valid      (imem_core_valid         ),
            .i_ready      (imem_rsp_ready          ),
            .o_err        (ifetch_err              ),
            .o_err_write  (ifetch_err_write        ),

            .o_a          (mst_a      [MST_IFETCH] ),
            .o_a_valid    (mst_a_valid[MST_IFETCH] ),
            .i_a_ready    (mst_a_ready[MST_IFETCH] ),
            .i_d          (mst_d      [MST_IFETCH] ),
            .i_d_valid    (mst_d_valid[MST_IFETCH] ),
            .o_d_ready    (mst_d_ready[MST_IFETCH] )
        );
    end

    if (ENABLE_DCACHE) begin : g_dcache
        logic [31:0] cache_req_addr        ;
        logic [31:0] cache_req_wdata       ;
        logic [3:0]  cache_req_bmsk        ;
        logic        cache_req_wren        ;
        logic        cache_req_amo_en      ;
        logic [3:0]  cache_req_amo_op      ;
        logic        cache_req_valid       ;
        logic        cache_req_ready       ;
        logic [31:0] cache_rsp_rdata       ;
        logic        cache_rsp_valid       ;
        logic        cache_rsp_ready       ;
        logic        cache_rsp_error       ;
        logic        cache_rsp_error_write ;
        logic [31:0] sba_cache_addr        ;
        logic [31:0] sba_cache_wdata       ;
        logic [3:0]  sba_cache_bmsk        ;
        logic        sba_cache_wren        ;
        logic        sba_cache_valid       ;
        logic        sba_cache_rsp_ready   ;

        debug_sba_cache_bridge u_debug_sba_cache_bridge (

            .i_clk              (i_clk                             ),
            .i_rstn             (soc_rstn                          ),

            .i_debug_addr       (dm_sba_addr                       ),
            .i_debug_wdata      (dm_sba_wdata                      ),
            .i_debug_bmsk       (dm_sba_bmsk                       ),
            .i_debug_wren       (dm_sba_wren                       ),
            .i_debug_valid      (dm_sba_valid & dm_sba_cache_route ),
            .o_debug_ready      (dm_sba_cache_ready                ),

            .o_debug_rdata      (dm_sba_cache_rdata                ),
            .o_debug_rsp_valid  (dm_sba_cache_rsp_valid            ),
            .i_debug_rsp_ready  (dm_sba_cache_rsp_ready            ),
            .o_debug_rsp_error  (dm_sba_cache_rsp_error            ),
            .o_busy             (dm_sba_cache_busy                 ),

            .o_cache_addr       (sba_cache_addr                    ),
            .o_cache_wdata      (sba_cache_wdata                   ),
            .o_cache_bmsk       (sba_cache_bmsk                    ),
            .o_cache_wren       (sba_cache_wren                    ),
            .o_cache_valid      (sba_cache_valid                   ),
            .i_cache_ready      (cache_req_ready                   ),

            .i_cache_rdata      (cache_rsp_rdata                   ),
            .i_cache_rsp_valid  (cache_rsp_valid                   ),
            .o_cache_rsp_ready  (sba_cache_rsp_ready               ),
            .i_cache_rsp_error  (cache_rsp_error                   ),

            .o_maint_req        (sba_cache_maint_req               ),
            .i_maint_busy       (cache_maint_busy                  )
        );

        assign cache_req_addr   = (dm_sba_cache_route) ? sba_cache_addr  : core_lsu_addr   ;
        assign cache_req_wdata  = (dm_sba_cache_route) ? sba_cache_wdata : core_lsu_wdata  ;
        assign cache_req_bmsk   = (dm_sba_cache_route) ? sba_cache_bmsk  : core_lsu_bmsk   ;
        assign cache_req_wren   = (dm_sba_cache_route) ? sba_cache_wren  : core_lsu_wren   ;
        assign cache_req_amo_en = (dm_sba_cache_route) ? 1'b0            : core_lsu_amo_en ;
        assign cache_req_amo_op = (dm_sba_cache_route) ? 4'h0            : core_lsu_amo_op ;
        assign cache_req_valid  = (dm_sba_cache_route) ? sba_cache_valid : core_lsu_valid  ;
        assign cache_rsp_ready  = (sba_cache_rsp_ready) ? 1'b1           : lsu_rsp_ready   ;
        assign lsu_core_ready   = (dm_sba_cache_route) ? 1'b0 : cache_req_ready            ;
        assign lsu_core_rdata   = (cache_rsp_rdata)                                        ;
        assign lsu_core_valid   = (cache_rsp_valid) & (~sba_cache_rsp_ready)               ;
        assign lsu_err          = (cache_rsp_error) & (~sba_cache_rsp_ready)               ;
        assign lsu_err_write    = (cache_rsp_error_write) & (~sba_cache_rsp_ready)         ;

        l1_cache #(
            .CACHE_SIZE_BYTE  (DCACHE_SIZE_BYTE      ),
            .LINE_SIZE_BYTE   (CACHE_LINE_BYTE       ),
            .NUM_WAY          (DCACHE_NUM_WAY        ),
            .READ_ONLY        (1'b0                  ),
            .CACHE_BASE_ADDR  (RAM_BASE_ADDR         ),
            .CACHE_ADDR_MASK  (`SOC_DCACHE_ADDR_MASK ),
            .SOURCE_ID        ({TL_SOURCE_W{1'b0}}   )
        ) u_dcache (

            .i_clk            (i_clk                 ),
            .i_rstn           (soc_rstn              ),

            .i_req_addr       (cache_req_addr        ),
            .i_req_wdata      (cache_req_wdata       ),
            .i_req_bmsk       (cache_req_bmsk        ),
            .i_req_wren       (cache_req_wren        ),
            .i_req_amo_en     (cache_req_amo_en      ),
            .i_req_amo_op     (cache_req_amo_op      ),
            .i_req_valid      (cache_req_valid       ),
            .o_req_ready      (cache_req_ready       ),

            .o_rsp_rdata      (cache_rsp_rdata       ),
            .o_rsp_rdata_next (                      ),
            .o_rsp_next_valid (                      ),
            .o_rsp_valid      (cache_rsp_valid       ),
            .i_rsp_ready      (cache_rsp_ready       ),
            .o_rsp_err        (cache_rsp_error       ),
            .o_rsp_err_write  (cache_rsp_error_write ),

            .i_clean          (dcache_clean_req      ),
            .i_invalidate     (1'b0                  ),
            .o_maint_busy     (dcache_maint_busy     ),
            .o_maint_done     (dcache_maint_done     ),

            .o_a              (mst_a      [MST_LSU]  ),
            .o_a_valid        (mst_a_valid[MST_LSU]  ),
            .i_a_ready        (mst_a_ready[MST_LSU]  ),
            .i_d              (mst_d      [MST_LSU]  ),
            .i_d_valid        (mst_d_valid[MST_LSU]  ),
            .o_d_ready        (mst_d_ready[MST_LSU]  )
        );
    end
    else begin : g_lsu_uncached
        assign dm_sba_cache_busy      = 1'b0          ;
        assign dcache_maint_busy      = 1'b0          ;
        assign dcache_maint_done      = 1'b0          ;
        assign dm_sba_cache_ready     = 1'b0          ;
        assign dm_sba_cache_rdata     = 32'h0000_0000 ;
        assign dm_sba_cache_rsp_valid = 1'b0          ;
        assign dm_sba_cache_rsp_error = 1'b0          ;
        assign sba_cache_maint_req    = 1'b0          ;

        tl_uh_host_adapter #(
            .SOURCE_ID       ({TL_SOURCE_W{1'b0}} ),
            .READ_ONLY       (1'b0                ),
            .SUPPORT_ATOMIC  (1'b1                )
        ) u_lsu_host (

            .i_clk        (i_clk                ),
            .i_rstn       (soc_rstn             ),

            .i_addr       (core_lsu_addr        ),
            .i_wdata      (core_lsu_wdata       ),
            .i_bmsk       (core_lsu_bmsk        ),
            .i_wren       (core_lsu_wren        ),
            .i_amo_en     (core_lsu_amo_en      ),
            .i_amo_op     (core_lsu_amo_op      ),
            .i_valid      (core_lsu_valid       ),
            .o_ready      (lsu_core_ready       ),

            .o_rdata      (lsu_core_rdata       ),
            .o_valid      (lsu_core_valid       ),
            .i_ready      (lsu_rsp_ready        ),
            .o_err        (lsu_err              ),
            .o_err_write  (lsu_err_write        ),

            .o_a          (mst_a      [MST_LSU] ),
            .o_a_valid    (mst_a_valid[MST_LSU] ),
            .i_a_ready    (mst_a_ready[MST_LSU] ),
            .i_d          (mst_d      [MST_LSU] ),
            .i_d_valid    (mst_d_valid[MST_LSU] ),
            .o_d_ready    (mst_d_ready[MST_LSU] )
        );
    end
endgenerate

pmu_soc_events #(
    .LINE_SIZE_BYTE  (CACHE_LINE_BYTE )
) u_pmu_soc_events (
    .i_icache_a        (mst_a      [MST_IFETCH] ),
    .i_icache_a_valid  (mst_a_valid[MST_IFETCH] ),
    .i_icache_a_ready  (mst_a_ready[MST_IFETCH] ),
    .i_dcache_a        (mst_a      [MST_LSU]    ),
    .i_dcache_a_valid  (mst_a_valid[MST_LSU]    ),
    .i_dcache_a_ready  (mst_a_ready[MST_LSU]    ),
    .i_dcache_d        (mst_d      [MST_LSU]    ),
    .i_dcache_d_valid  (mst_d_valid[MST_LSU]    ),
    .i_dcache_d_ready  (mst_d_ready[MST_LSU]    ),
    .o_events          (pmu_soc_events          )
);

tl_uh_host_adapter #(
    .SOURCE_ID       ({TL_SOURCE_W{1'b0}} ),
    .READ_ONLY       (1'b0                ),
    .SUPPORT_ATOMIC  (1'b0                )
) u_debug_sba_host (

    .i_clk        (i_clk                                ),
    .i_rstn       (soc_rstn                             ),

    .i_addr       (dm_sba_addr                          ),
    .i_wdata      (dm_sba_wdata                         ),
    .i_bmsk       (dm_sba_bmsk                          ),
    .i_wren       (dm_sba_wren                          ),
    .i_amo_en     (1'b0                                 ),
    .i_amo_op     (4'h0                                 ),
    .i_valid      (dm_sba_valid & (~dm_sba_cache_route) ),
    .o_ready      (dm_sba_direct_ready                  ),

    .o_rdata      (dm_sba_direct_rdata                  ),
    .o_valid      (dm_sba_direct_rsp_valid              ),
    .i_ready      (dm_sba_direct_rsp_ready              ),
    .o_err        (dm_sba_direct_rsp_error              ),
    .o_err_write  (dm_sba_direct_rsp_error_write        ),

    .o_a          (mst_a      [MST_DEBUG]               ),
    .o_a_valid    (mst_a_valid[MST_DEBUG]               ),
    .i_a_ready    (mst_a_ready[MST_DEBUG]               ),
    .i_d          (mst_d      [MST_DEBUG]               ),
    .i_d_valid    (mst_d_valid[MST_DEBUG]               ),
    .o_d_ready    (mst_d_ready[MST_DEBUG]               )
);

tl_uh_xbar #(
    .NUM_MASTER  (NUM_MASTER     ),
    .NUM_SLAVE   (NUM_SLAVE      ),
    .SLAVE_BASE  (SOC_SLAVE_BASE ),
    .SLAVE_MASK  (SOC_SLAVE_MASK )
) u_bus (

    .i_clk          (i_clk          ),
    .i_rstn         (soc_rstn       ),

    .i_mst_a        (mst_a          ),
    .i_mst_a_valid  (mst_a_valid    ),
    .o_mst_a_ready  (mst_a_ready    ),
    .o_mst_d        (mst_d          ),
    .o_mst_d_valid  (mst_d_valid    ),
    .i_mst_d_ready  (mst_d_ready    ),

    .o_slv_a        (slv_a          ),
    .o_slv_a_valid  (slv_a_valid    ),
    .i_slv_a_ready  (slv_a_ready    ),
    .i_slv_d        (slv_d          ),
    .i_slv_d_valid  (slv_d_valid    ),
    .o_slv_d_ready  (slv_d_ready    ),

    .o_a_first      (               ),
    .o_a_last       (               ),
    .o_d_first      (               ),
    .o_d_last       (               ),
    .o_unmapped     (o_bus_unmapped )
);

`ifdef SOC_BOOT_ROM_READMEM

soc_ram_tl #(
    .INIT_FILE               (BOOT_ROM_INIT_FILE      ),
    .REQUIRE_IMAGE           (1'b1                    ),
    .READ_ONLY               (1'b1                    ),
    .ALLOW_PROGRAM_OVERRIDE  (1'b0                    ),
    .ALLOW_EXTRA_IMAGES      (1'b0                    ),
    .SIZE                    (BOOT_ROM_SIZE_BYTE      ),
    .APERTURE_SIZE           (BOOT_ROM_SIZE_BYTE      ),
    .LATENCY_MAX             (0                       ),
    .LATENCY_RAND            (1'b0                    ),
    .ADDR_MASK               (`SOC_BOOT_ROM_ADDR_MASK )
) u_boot_rom (
    .i_clk      (i_clk                     ),
    .i_rstn     (soc_rstn                  ),
    .i_a        (slv_a      [SLV_BOOT_ROM] ),
    .i_a_valid  (slv_a_valid[SLV_BOOT_ROM] ),
    .o_a_ready  (slv_a_ready[SLV_BOOT_ROM] ),
    .o_d        (slv_d      [SLV_BOOT_ROM] ),
    .o_d_valid  (slv_d_valid[SLV_BOOT_ROM] ),
    .i_d_ready  (slv_d_ready[SLV_BOOT_ROM] )
);
`else
soc_boot_rom_tl #(
    .ADDR_MASK  (`SOC_BOOT_ROM_ADDR_MASK )
) u_boot_rom (
    .i_clk      (i_clk                     ),
    .i_rstn     (soc_rstn                  ),
    .i_a        (slv_a      [SLV_BOOT_ROM] ),
    .i_a_valid  (slv_a_valid[SLV_BOOT_ROM] ),
    .o_a_ready  (slv_a_ready[SLV_BOOT_ROM] ),
    .o_d        (slv_d      [SLV_BOOT_ROM] ),
    .o_d_valid  (slv_d_valid[SLV_BOOT_ROM] ),
    .i_d_ready  (slv_d_ready[SLV_BOOT_ROM] )
);
`endif

soc_ram_tl #(
    .INIT_FILE      (RAM_INIT_FILE      ),
    .REQUIRE_IMAGE  (1'b0               ),
    .READ_ONLY      (1'b0               ),
    .SIZE           (RAM_SIZE_BYTE      ),
    .APERTURE_SIZE  (RAM_APERTURE_BYTE  ),
    .LATENCY_MAX    (MEM_LATENCY_MAX    ),
    .LATENCY_RAND   (MEM_LATENCY_RAND   ),
    .ADDR_MASK      (`SOC_RAM_PORT_ADDR_MASK )
) u_ram (
    .i_clk      (i_clk                ),
    .i_rstn     (soc_rstn             ),
    .i_a        (slv_a      [SLV_RAM] ),
    .i_a_valid  (slv_a_valid[SLV_RAM] ),
    .o_a_ready  (slv_a_ready[SLV_RAM] ),
    .o_d        (slv_d      [SLV_RAM] ),
    .o_d_valid  (slv_d_valid[SLV_RAM] ),
    .i_d_ready  (slv_d_ready[SLV_RAM] )
);

`ifndef SOC_PERIPH_HOOKS
logic periph_deny_valid ;

assign o_periph_addr  = 32'h0000_0000 ;
assign o_periph_wdata = 32'h0000_0000 ;
assign o_periph_bmsk  = 4'h0          ;
assign o_periph_wren  = 1'b0          ;
assign o_periph_valid = 1'b0          ;
assign o_periph_ready = 1'b0          ;
`endif

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB           ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB           ),
    .SUPPORT_BURST  (1'b0                  ),
    .AMO_MODE       (1                     ),
    .WRITE_ACK      (1'b1                  ),
    .ADDR_MASK      (`SOC_PERIPH_ADDR_MASK ),
    .TIMEOUT        (2048                  )
) u_periph_dev (

    .i_clk         (i_clk                   ),
    .i_rstn        (soc_rstn                ),

    .i_a           (slv_a      [SLV_PERIPH] ),
    .i_a_valid     (slv_a_valid[SLV_PERIPH] ),
    .o_a_ready     (slv_a_ready[SLV_PERIPH] ),
    .o_d           (slv_d      [SLV_PERIPH] ),
    .o_d_valid     (slv_d_valid[SLV_PERIPH] ),
    .i_d_ready     (slv_d_ready[SLV_PERIPH] ),

`ifdef SOC_PERIPH_HOOKS

    .o_mem_addr    (o_periph_addr           ),
    .o_mem_wdata   (o_periph_wdata          ),
    .o_mem_bmsk    (o_periph_bmsk           ),
    .o_mem_wren    (o_periph_wren           ),
    .o_mem_amo_en  (                        ),
    .o_mem_amo_op  (                        ),
    .o_mem_valid   (o_periph_valid          ),
    .i_mem_ready   (i_periph_ready          ),

    .i_mem_rdata   (i_periph_rdata          ),
    .i_mem_valid   (i_periph_valid          ),
    .i_mem_err     (i_periph_err            ),
    .o_mem_ready   (o_periph_ready          )
`else

    .o_mem_addr    (                        ),
    .o_mem_wdata   (                        ),
    .o_mem_bmsk    (                        ),
    .o_mem_wren    (                        ),
    .o_mem_amo_en  (                        ),
    .o_mem_amo_op  (                        ),
    .o_mem_valid   (periph_deny_valid       ),
    .i_mem_ready   (1'b1                    ),
    .i_mem_rdata   (32'h0000_0000           ),
    .i_mem_valid   (periph_deny_valid       ),
    .i_mem_err     (1'b1                    ),
    .o_mem_ready   (                        )
`endif
);

always_comb begin : plic_source_select
    plic_irq                            = '0                   ;
    plic_irq_cfg_edge                   = '0                   ;
    plic_irq_active_low                 = '0                   ;
    plic_irq           [NUM_IRQ -1:0]   = i_irq                ;
    plic_irq_cfg_edge  [NUM_IRQ -1:0]   = i_irq_cfg_edge       ;
    plic_irq_active_low[NUM_IRQ -1:0]   = i_irq_cfg_active_low ;
    plic_irq[UART0_IRQ_BIT]             = uart0_intr           ;
    plic_irq[UART1_IRQ_BIT]             = uart1_intr           ;
    plic_irq[TIMER0_IRQ_BIT]            = timer0_intr          ;
    plic_irq[GPIO_IRQ_BIT]              = gpio_intr            ;
    plic_irq[UART2_IRQ_BIT] = uart2_intr ;
    plic_irq_cfg_edge[UART2_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[UART2_IRQ_BIT] = 1'b0 ;
    plic_irq[UART3_IRQ_BIT] = uart3_intr ;
    plic_irq_cfg_edge[UART3_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[UART3_IRQ_BIT] = 1'b0 ;
    plic_irq[QSPI0_IRQ_BIT] = qspi0_intr ;
    plic_irq_cfg_edge[QSPI0_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[QSPI0_IRQ_BIT] = 1'b0 ;
    plic_irq[I2C0_IRQ_BIT] = i2c0_intr ;
    plic_irq_cfg_edge[I2C0_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[I2C0_IRQ_BIT] = 1'b0 ;
    plic_irq[SPI1_IRQ_BIT] = spi1_intr ;
    plic_irq_cfg_edge[SPI1_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[SPI1_IRQ_BIT] = 1'b0 ;
    plic_irq[SPI2_IRQ_BIT] = spi2_intr ;
    plic_irq_cfg_edge[SPI2_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[SPI2_IRQ_BIT] = 1'b0 ;
    plic_irq[I2C1_IRQ_BIT] = i2c1_intr ;
    plic_irq_cfg_edge[I2C1_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[I2C1_IRQ_BIT] = 1'b0 ;
    plic_irq[TIMER1_IRQ_BIT] = timer1_intr ;
    plic_irq_cfg_edge[TIMER1_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[TIMER1_IRQ_BIT] = 1'b0 ;
    plic_irq[TIMER2_IRQ_BIT] = timer2_intr ;
    plic_irq_cfg_edge[TIMER2_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[TIMER2_IRQ_BIT] = 1'b0 ;
    plic_irq[TIMER3_IRQ_BIT] = timer3_intr ;
    plic_irq_cfg_edge[TIMER3_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[TIMER3_IRQ_BIT] = 1'b0 ;
    plic_irq[SYSCTL_IRQ_BIT] = sysctl_intr ;
    plic_irq_cfg_edge[SYSCTL_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[SYSCTL_IRQ_BIT] = 1'b0 ;
    plic_irq[QSPI1_IRQ_BIT] = qspi1_intr ;
    plic_irq_cfg_edge[QSPI1_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[QSPI1_IRQ_BIT] = 1'b0 ;
    plic_irq[VID_IRQ_BIT] = vid_intr ;
    plic_irq_cfg_edge[VID_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[VID_IRQ_BIT] = 1'b0 ;
    plic_irq[GDMA_IRQ_BIT] = gdma_intr ;
    plic_irq_cfg_edge[GDMA_IRQ_BIT] = 1'b0 ;
    plic_irq_active_low[GDMA_IRQ_BIT] = 1'b0 ;
    plic_irq_cfg_edge[UART0_IRQ_BIT]    = 1'b0                 ;
    plic_irq_cfg_edge[UART1_IRQ_BIT]    = 1'b0                 ;
    plic_irq_cfg_edge[TIMER0_IRQ_BIT]   = 1'b0                 ;
    plic_irq_cfg_edge[GPIO_IRQ_BIT]     = 1'b0                 ;
    plic_irq_active_low[UART0_IRQ_BIT]  = 1'b0                 ;
    plic_irq_active_low[UART1_IRQ_BIT]  = 1'b0                 ;
    plic_irq_active_low[TIMER0_IRQ_BIT] = 1'b0                 ;
    plic_irq_active_low[GPIO_IRQ_BIT]   = 1'b0                 ;
end

plic_tl_wrapper #(
    .NUM_SOURCE   (`PLIC_NUM_SOURCE    ),
    .NUM_CONTEXT  (`PLIC_NUM_CONTEXT   ),
    .PRIO_WIDTH   (`PLIC_PRIO_WIDTH    ),
    .BASE_ADDR    (`SOC_PLIC_BASE_ADDR )
) u_plic (

    .i_clk             (i_clk                 ),
    .i_rstn            (soc_rstn              ),

    .i_irq             (plic_irq              ),
    .i_cfg_edge        (plic_irq_cfg_edge     ),
    .i_cfg_active_low  (plic_irq_active_low   ),

    .i_a               (slv_a      [SLV_PLIC] ),
    .i_a_valid         (slv_a_valid[SLV_PLIC] ),
    .o_a_ready         (slv_a_ready[SLV_PLIC] ),
    .o_d               (slv_d      [SLV_PLIC] ),
    .o_d_valid         (slv_d_valid[SLV_PLIC] ),
    .i_d_ready         (slv_d_ready[SLV_PLIC] ),

    .o_eip             (plic_eip              )
);

assign clint_mtime_tick = (i_mtime_tick) & (~hart_freeze) ;

clint_tl_wrapper #(
    .NUM_HART   (`CLINT_NUM_HART      ),
    .BASE_ADDR  (`SOC_CLINT_BASE_ADDR )
) u_clint (

    .i_clk         (i_clk                  ),
    .i_rstn        (soc_rstn               ),
    .i_mtime_tick  (clint_mtime_tick       ),

    .i_a           (slv_a      [SLV_CLINT] ),
    .i_a_valid     (slv_a_valid[SLV_CLINT] ),
    .o_a_ready     (slv_a_ready[SLV_CLINT] ),
    .o_d           (slv_d      [SLV_CLINT] ),
    .o_d_valid     (slv_d_valid[SLV_CLINT] ),
    .i_d_ready     (slv_d_ready[SLV_CLINT] ),

    .o_msip        (clint_msip             ),
    .o_mtip        (clint_mtip             ),
    .o_ssip        (clint_ssip             ),
    .o_ssip_set    (clint_ssip_set         ),
    .o_mtime       (clint_mtime            )
);

sysctl_tl_wrapper #(
    .BASE_ADDR  (`SOC_SYSCTL_BASE_ADDR ),
    .CLOCK_HZ   (RAM_CLOCK_HZ          )
) u_sysctl (

    .i_clk             (i_clk                    ),
    .i_rstn            (soc_rstn                 ),
    .i_sys_rstn        (sys_rstn                 ),

    .i_a               (slv_a      [SLV_SYSCTL]  ),
    .i_a_valid         (slv_a_valid[SLV_SYSCTL]  ),
    .o_a_ready         (slv_a_ready[SLV_SYSCTL]  ),
    .o_d               (slv_d      [SLV_SYSCTL]  ),
    .o_d_valid         (slv_d_valid[SLV_SYSCTL]  ),
    .i_d_ready         (slv_d_ready[SLV_SYSCTL]  ),

    .i_hart_halted     (hart_freeze              ),
    .i_ndmreset        (dm_ndmreset              ),

    .o_watchdog_bark_interrupt (sysctl_intr          ),
    .o_watchdog_bite           (watchdog_bite            ),
    .o_soft_reset              (soft_reset               )
);

crc_tl_wrapper #(
    .BASE_ADDR  (`SOC_CRC_BASE_ADDR )
) u_crc (

    .i_clk             (i_clk                    ),
    .i_rstn            (soc_rstn                 ),

    .i_a               (slv_a      [SLV_CRC]     ),
    .i_a_valid         (slv_a_valid[SLV_CRC]     ),
    .o_a_ready         (slv_a_ready[SLV_CRC]     ),
    .o_d               (slv_d      [SLV_CRC]     ),
    .o_d_valid         (slv_d_valid[SLV_CRC]     ),
    .i_d_ready         (slv_d_ready[SLV_CRC]     )
);

qspi_stream_tl_wrapper #(
    .BASE_ADDR  (`SOC_QSPI1_BASE_ADDR ),
    .ADDR_MASK  (`SOC_QSPI1_ADDR_MASK )
) u_qspi1 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_QSPI1] ),
    .i_a_valid    (slv_a_valid[SLV_QSPI1] ),
    .o_a_ready    (slv_a_ready[SLV_QSPI1] ),
    .o_d          (slv_d      [SLV_QSPI1] ),
    .o_d_valid    (slv_d_valid[SLV_QSPI1] ),
    .i_d_ready    (slv_d_ready[SLV_QSPI1] ),

    .o_sck        (o_qspi1_sck            ),
    .o_io         (o_qspi1_io             ),
    .o_io_oe      (o_qspi1_io_oe          ),
    .i_io         (i_qspi1_io             ),
    .o_cs_n       (o_qspi1_cs_n           ),
    .i_data_ready (i_qspi1_data_ready     ),
    .o_data_ready_sync (                    ),

    .i_stream_en       (vid_own             ),
    .i_stream_tx_valid (q1_tx_valid        ),
    .i_stream_tx_byte  (q1_tx_byte         ),
    .i_stream_tx_tag   (q1_tx_tag          ),
    .o_stream_tx_ready (q1_tx_ready        ),
    .o_stream_rx_valid (q1_rx_valid        ),
    .o_stream_rx_byte  (q1_rx_byte         ),
    .i_stream_rx_ready (q1_rx_ready        ),
    .i_stream_cs_on    (q1_cs_on           ),
    .i_stream_flush    (q1_flush           ),
    .o_stream_idle     (q1_idle            ),

    .o_intr       (qspi1_intr             )
);

vid_tl_wrapper #(
    .BASE_ADDR    (`SOC_VID_BASE_ADDR ),
    .ADDR_MASK    (`SOC_VID_ADDR_MASK ),
    .FIFO_WORDS   (1024               ),
    .BURST_BYTES  (2048               ),
    .N_BOX        (4                  )
) u_vid (

    .i_clk            (i_clk                  ),
    .i_rstn           (soc_rstn               ),

    .i_a              (slv_a      [SLV_VID]   ),
    .i_a_valid        (slv_a_valid[SLV_VID]   ),
    .o_a_ready        (slv_a_ready[SLV_VID]   ),
    .o_d              (slv_d      [SLV_VID]   ),
    .o_d_valid        (slv_d_valid[SLV_VID]   ),
    .i_d_ready        (slv_d_ready[SLV_VID]   ),

    .o_q0_cs_on       (q0_cs_on               ),
    .o_q0_flush       (q0_flush               ),
    .o_q0_tx_valid    (q0_tx_valid            ),
    .o_q0_tx_byte     (q0_tx_byte             ),
    .o_q0_tx_tag      (q0_tx_tag              ),
    .i_q0_tx_ready    (q0_tx_ready            ),
    .i_q0_rx_valid    (q0_rx_valid            ),
    .i_q0_rx_byte     (q0_rx_byte             ),
    .o_q0_rx_ready    (q0_rx_ready            ),
    .i_q0_idle        (q0_idle                ),
    .i_data_ready     (q0_dr_sync             ),

    .o_q1_cs_on       (q1_cs_on               ),
    .o_q1_flush       (q1_flush               ),
    .o_q1_tx_valid    (q1_tx_valid            ),
    .o_q1_tx_byte     (q1_tx_byte             ),
    .o_q1_tx_tag      (q1_tx_tag              ),
    .i_q1_tx_ready    (q1_tx_ready            ),
    .i_q1_rx_valid    (q1_rx_valid            ),
    .i_q1_rx_byte     (q1_rx_byte             ),
    .o_q1_rx_ready    (q1_rx_ready            ),
    .i_q1_idle        (q1_idle                ),
    .i_te             (i_gpio_in[`SOC_VID_TE_GPIO_PIN]),

    .o_rx_pix_data    (vid_rx_data            ),
    .o_rx_pix_keep    (vid_rx_keep            ),
    .o_rx_pix_sof     (vid_rx_sof             ),
    .o_rx_pix_eol     (vid_rx_eol             ),
    .o_rx_pix_last    (vid_rx_last            ),
    .o_rx_pix_ok      (vid_rx_ok              ),
    .o_rx_pix_valid   (vid_rx_valid           ),
    .i_rx_pix_ready   (vid_rx_ready           ),
    .o_rx_meta_id     (vid_rx_id              ),
    .o_rx_meta_x      (vid_rx_x               ),
    .o_rx_meta_y      (vid_rx_y               ),
    .o_rx_meta_w      (vid_rx_w               ),
    .o_rx_meta_h      (vid_rx_h               ),

    .i_tx_pix_data    (vid_tx_data            ),
    .i_tx_pix_valid   (vid_tx_valid           ),
    .o_tx_pix_ready   (vid_tx_ready           ),

    .i_bbox_valid     (1'b0                   ),
    .i_bbox_slot      (2'b00                  ),
    .i_bbox_x         (16'h0000               ),
    .i_bbox_y         (16'h0000               ),
    .i_bbox_w         (16'h0000               ),
    .i_bbox_h         (16'h0000               ),
    .i_bbox_id        (32'h0000_0000          ),

    .o_intr           (vid_intr               ),
    .o_stream_en      (vid_own                )
);

assign vid_rx_ready = 1'b1       ;
assign vid_tx_valid = 1'b0       ;
assign vid_tx_data  = 32'h0000_0000 ;

gdma_tl_wrapper #(
    .NUM_CH         (4                            ),
    .NUM_REQ        (13                           ),
    .NUM_WIN        (1                            ),
    .MEM_BASE       (`SOC_GDMA_MEM_BASE           ),
    .MEM_LAST       (`SOC_GDMA_MEM_LAST           ),
    .SOURCE_ID      ({TL_SOURCE_W{1'b0}}          ),
    .BASE_ADDR      (`SOC_GDMA_BASE_ADDR          ),
    .ADDR_MASK      (`GDMA_PAGE_MASK              )
) u_gdma (

    .i_clk          (i_clk                        ),
    .i_rstn         (soc_rstn                     ),

    .i_slv_a        (slv_a      [SLV_GDMA]        ),
    .i_slv_a_valid  (slv_a_valid[SLV_GDMA]        ),
    .o_slv_a_ready  (slv_a_ready[SLV_GDMA]        ),
    .o_slv_d        (slv_d      [SLV_GDMA]        ),
    .o_slv_d_valid  (slv_d_valid[SLV_GDMA]        ),
    .i_slv_d_ready  (slv_d_ready[SLV_GDMA]        ),

    .o_mst_a        (mst_a      [MST_GDMA]        ),
    .o_mst_a_valid  (mst_a_valid[MST_GDMA]        ),
    .i_mst_a_ready  (mst_a_ready[MST_GDMA]        ),
    .i_mst_d        (mst_d      [MST_GDMA]        ),
    .i_mst_d_valid  (mst_d_valid[MST_GDMA]        ),
    .o_mst_d_ready  (mst_d_ready[MST_GDMA]        ),

    .i_req          (13'b0                        ),
    .o_req_ack      (gdma_req_ack                 ),
    .o_req_owned    (gdma_req_owned               ),

    .o_irq_ch       (                             ),
    .o_irq          (gdma_intr                    )
);

assign gpio0_function = gpio_pinmux[3:0]                                               ;
assign gpio1_function = gpio_pinmux[7:4]                                               ;
assign gpio2_function = gpio_pinmux[11:8]                                              ;
assign gpio3_function = gpio_pinmux[15:12]                                             ;
assign uart0_rx_muxed = (gpio0_function == GPIO_FUNC_ALT1) ? i_gpio_in[0] : i_uart0_rx ;
assign uart1_rx_muxed = (gpio2_function == GPIO_FUNC_ALT1) ? i_gpio_in[2] : i_uart1_rx ;

uart_tl_wrapper #(
    .BASE_ADDR   (`SOC_UART0_BASE_ADDR ),
    .ADDR_MASK   (`SOC_UART0_ADDR_MASK ),
    .FIFO_DEPTH  (`UART_FIFO_DEPTH     ),
    .LOG_NAME    ("uart.txt"           )
) u_uart0 (

    .i_clk      (i_clk                  ),
    .i_rstn     (soc_rstn               ),

    .i_a        (slv_a      [SLV_UART0] ),
    .i_a_valid  (slv_a_valid[SLV_UART0] ),
    .o_a_ready  (slv_a_ready[SLV_UART0] ),
    .o_d        (slv_d      [SLV_UART0] ),
    .o_d_valid  (slv_d_valid[SLV_UART0] ),
    .i_d_ready  (slv_d_ready[SLV_UART0] ),

    .o_tx       (o_uart0_tx             ),
    .i_rx       (uart0_rx_muxed         ),
    .o_rts_n    (o_uart0_rts_n          ),
    .i_cts_n    (i_uart0_cts_n          ),
    .o_intr       (uart0_intr             )
);

uart_tl_wrapper #(
    .BASE_ADDR   (`SOC_UART1_BASE_ADDR ),
    .ADDR_MASK   (`SOC_UART1_ADDR_MASK ),
    .FIFO_DEPTH  (`UART_FIFO_DEPTH     )
) u_uart1 (

    .i_clk      (i_clk                  ),
    .i_rstn     (soc_rstn               ),

    .i_a        (slv_a      [SLV_UART1] ),
    .i_a_valid  (slv_a_valid[SLV_UART1] ),
    .o_a_ready  (slv_a_ready[SLV_UART1] ),
    .o_d        (slv_d      [SLV_UART1] ),
    .o_d_valid  (slv_d_valid[SLV_UART1] ),
    .i_d_ready  (slv_d_ready[SLV_UART1] ),

    .o_tx       (o_uart1_tx             ),
    .i_rx       (uart1_rx_muxed         ),
    .o_rts_n    (o_uart1_rts_n          ),
    .i_cts_n    (i_uart1_cts_n          ),
    .o_intr       (uart1_intr             )
);

timer_tl_wrapper #(
    .NUM_CH     (NUM_TIMER_CH          ),
    .BASE_ADDR  (`SOC_TIMER0_BASE_ADDR ),
    .ADDR_MASK  (`SOC_TIMER0_ADDR_MASK )
) u_timer0 (

    .i_clk       (i_clk                       ),
    .i_rstn      (soc_rstn                    ),

    .i_a         (slv_a      [SLV_TIMER0]     ),
    .i_a_valid   (slv_a_valid[SLV_TIMER0]     ),
    .o_a_ready   (slv_a_ready[SLV_TIMER0]     ),
    .o_d         (slv_d      [SLV_TIMER0]     ),
    .o_d_valid   (slv_d_valid[SLV_TIMER0]     ),
    .i_d_ready   (slv_d_ready[SLV_TIMER0]     ),

    .i_ti        (i_timer0_ti                 ),
    .i_etr       (i_timer0_etr                ),
    .i_brk       (i_timer0_brk                ),
    .i_trgi      (i_timer0_trgi               ),
    .o_ch        (o_timer0_ch                 ),
    .o_chn       (o_timer0_chn                ),
    .o_trgo      (o_timer0_trgo               ),

    .i_dbg_halt  (i_dbg_halt | o_debug_halted ),
    .o_intr      (timer0_intr                 ),
    .o_intr_vec  (                            )
);

uart_tl_wrapper #(
    .BASE_ADDR   (`SOC_UART2_BASE_ADDR ),
    .ADDR_MASK   (`SOC_UART2_ADDR_MASK ),
    .FIFO_DEPTH  (`UART_FIFO_DEPTH     )
) u_uart2 (

    .i_clk      (i_clk                  ),
    .i_rstn     (soc_rstn               ),

    .i_a        (slv_a      [SLV_UART2] ),
    .i_a_valid  (slv_a_valid[SLV_UART2] ),
    .o_a_ready  (slv_a_ready[SLV_UART2] ),
    .o_d        (slv_d      [SLV_UART2] ),
    .o_d_valid  (slv_d_valid[SLV_UART2] ),
    .i_d_ready  (slv_d_ready[SLV_UART2] ),

    .o_tx       (o_uart2_tx             ),
    .i_rx       (i_uart2_rx             ),
    .o_rts_n    (                       ),
    .i_cts_n    (1'b0                   ),
    .o_intr       (uart2_intr             )
);

uart_tl_wrapper #(
    .BASE_ADDR   (`SOC_UART3_BASE_ADDR ),
    .ADDR_MASK   (`SOC_UART3_ADDR_MASK ),
    .FIFO_DEPTH  (`UART_FIFO_DEPTH     )
) u_uart3 (

    .i_clk      (i_clk                  ),
    .i_rstn     (soc_rstn               ),

    .i_a        (slv_a      [SLV_UART3] ),
    .i_a_valid  (slv_a_valid[SLV_UART3] ),
    .o_a_ready  (slv_a_ready[SLV_UART3] ),
    .o_d        (slv_d      [SLV_UART3] ),
    .o_d_valid  (slv_d_valid[SLV_UART3] ),
    .i_d_ready  (slv_d_ready[SLV_UART3] ),

    .o_tx       (o_uart3_tx             ),
    .i_rx       (i_uart3_rx             ),
    .o_rts_n    (                       ),
    .i_cts_n    (1'b0                   ),
    .o_intr       (uart3_intr             )
);

qspi_stream_tl_wrapper #(
    .BASE_ADDR  (`SOC_QSPI0_BASE_ADDR ),
    .ADDR_MASK  (`SOC_QSPI0_ADDR_MASK )
) u_qspi0 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_QSPI0] ),
    .i_a_valid    (slv_a_valid[SLV_QSPI0] ),
    .o_a_ready    (slv_a_ready[SLV_QSPI0] ),
    .o_d          (slv_d      [SLV_QSPI0] ),
    .o_d_valid    (slv_d_valid[SLV_QSPI0] ),
    .i_d_ready    (slv_d_ready[SLV_QSPI0] ),

    .o_sck        (o_qspi0_sck            ),
    .o_io         (o_qspi0_io             ),
    .o_io_oe      (o_qspi0_io_oe          ),
    .i_io         (i_qspi0_io             ),
    .o_cs_n       (o_qspi0_cs_n           ),
    .i_data_ready (i_qspi0_data_ready     ),
    .o_data_ready_sync (q0_dr_sync        ),

    .i_stream_en       (vid_own             ),
    .i_stream_tx_valid (q0_tx_valid        ),
    .i_stream_tx_byte  (q0_tx_byte         ),
    .i_stream_tx_tag   (q0_tx_tag          ),
    .o_stream_tx_ready (q0_tx_ready        ),
    .o_stream_rx_valid (q0_rx_valid        ),
    .o_stream_rx_byte  (q0_rx_byte         ),
    .i_stream_rx_ready (q0_rx_ready        ),
    .i_stream_cs_on    (q0_cs_on           ),
    .i_stream_flush    (q0_flush           ),
    .o_stream_idle     (q0_idle            ),

    .o_intr       (qspi0_intr             )
);

i2c_tl_wrapper #(
    .BASE_ADDR  (`SOC_I2C0_BASE_ADDR ),
    .ADDR_MASK  (`SOC_I2C0_ADDR_MASK )
) u_i2c0 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_I2C0]  ),
    .i_a_valid    (slv_a_valid[SLV_I2C0]  ),
    .o_a_ready    (slv_a_ready[SLV_I2C0]  ),
    .o_d          (slv_d      [SLV_I2C0]  ),
    .o_d_valid    (slv_d_valid[SLV_I2C0]  ),
    .i_d_ready    (slv_d_ready[SLV_I2C0]  ),

    .o_scl_oe     (o_i2c0_scl_oe          ),
    .o_sda_oe     (o_i2c0_sda_oe          ),
    .i_scl        (i_i2c0_scl             ),
    .i_sda        (i_i2c0_sda             ),

    .o_intr       (i2c0_intr              )
);

spi_tl_wrapper #(
    .BASE_ADDR  (`SOC_SPI1_BASE_ADDR ),
    .ADDR_MASK  (`SOC_SPI1_ADDR_MASK )
) u_spi1 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_SPI1]  ),
    .i_a_valid    (slv_a_valid[SLV_SPI1]  ),
    .o_a_ready    (slv_a_ready[SLV_SPI1]  ),
    .o_d          (slv_d      [SLV_SPI1]  ),
    .o_d_valid    (slv_d_valid[SLV_SPI1]  ),
    .i_d_ready    (slv_d_ready[SLV_SPI1]  ),

    .o_sck        (o_spi1_sck             ),
    .o_mosi       (o_spi1_mosi            ),
    .i_miso       (i_spi1_miso            ),
    .o_cs_n       (o_spi1_cs_n            ),

    .o_intr       (spi1_intr              )
);

spi_tl_wrapper #(
    .BASE_ADDR  (`SOC_SPI2_BASE_ADDR ),
    .ADDR_MASK  (`SOC_SPI2_ADDR_MASK )
) u_spi2 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_SPI2]  ),
    .i_a_valid    (slv_a_valid[SLV_SPI2]  ),
    .o_a_ready    (slv_a_ready[SLV_SPI2]  ),
    .o_d          (slv_d      [SLV_SPI2]  ),
    .o_d_valid    (slv_d_valid[SLV_SPI2]  ),
    .i_d_ready    (slv_d_ready[SLV_SPI2]  ),

    .o_sck        (o_spi2_sck             ),
    .o_mosi       (o_spi2_mosi            ),
    .i_miso       (i_spi2_miso            ),
    .o_cs_n       (o_spi2_cs_n            ),

    .o_intr       (spi2_intr              )
);

i2c_tl_wrapper #(
    .BASE_ADDR  (`SOC_I2C1_BASE_ADDR ),
    .ADDR_MASK  (`SOC_I2C1_ADDR_MASK )
) u_i2c1 (

    .i_clk        (i_clk                  ),
    .i_rstn       (soc_rstn               ),

    .i_a          (slv_a      [SLV_I2C1]  ),
    .i_a_valid    (slv_a_valid[SLV_I2C1]  ),
    .o_a_ready    (slv_a_ready[SLV_I2C1]  ),
    .o_d          (slv_d      [SLV_I2C1]  ),
    .o_d_valid    (slv_d_valid[SLV_I2C1]  ),
    .i_d_ready    (slv_d_ready[SLV_I2C1]  ),

    .o_scl_oe     (o_i2c1_scl_oe          ),
    .o_sda_oe     (o_i2c1_sda_oe          ),
    .i_scl        (i_i2c1_scl             ),
    .i_sda        (i_i2c1_sda             ),

    .o_intr       (i2c1_intr              )
);

timer_tl_wrapper #(
    .NUM_CH     (NUM_TIMER_CH          ),
    .BASE_ADDR  (`SOC_TIMER1_BASE_ADDR ),
    .ADDR_MASK  (`SOC_TIMER1_ADDR_MASK )
) u_timer1 (

    .i_clk       (i_clk                       ),
    .i_rstn      (soc_rstn                    ),

    .i_a         (slv_a      [SLV_TIMER1]     ),
    .i_a_valid   (slv_a_valid[SLV_TIMER1]     ),
    .o_a_ready   (slv_a_ready[SLV_TIMER1]     ),
    .o_d         (slv_d      [SLV_TIMER1]     ),
    .o_d_valid   (slv_d_valid[SLV_TIMER1]     ),
    .i_d_ready   (slv_d_ready[SLV_TIMER1]     ),

    .i_ti        ({NUM_TIMER_CH{1'b0}}        ),
    .i_etr       (1'b0                        ),
    .i_brk       (1'b1                        ),
    .i_trgi      (1'b0                        ),
    .o_ch        (o_timer1_ch               ),
    .o_chn       (                            ),
    .o_trgo      (                            ),

    .i_dbg_halt  (i_dbg_halt | o_debug_halted ),
    .o_intr      (timer1_intr               ),
    .o_intr_vec  (                            )
);

timer_tl_wrapper #(
    .NUM_CH     (NUM_TIMER_CH          ),
    .BASE_ADDR  (`SOC_TIMER2_BASE_ADDR ),
    .ADDR_MASK  (`SOC_TIMER2_ADDR_MASK )
) u_timer2 (

    .i_clk       (i_clk                       ),
    .i_rstn      (soc_rstn                    ),

    .i_a         (slv_a      [SLV_TIMER2]     ),
    .i_a_valid   (slv_a_valid[SLV_TIMER2]     ),
    .o_a_ready   (slv_a_ready[SLV_TIMER2]     ),
    .o_d         (slv_d      [SLV_TIMER2]     ),
    .o_d_valid   (slv_d_valid[SLV_TIMER2]     ),
    .i_d_ready   (slv_d_ready[SLV_TIMER2]     ),

    .i_ti        ({NUM_TIMER_CH{1'b0}}        ),
    .i_etr       (1'b0                        ),
    .i_brk       (1'b1                        ),
    .i_trgi      (1'b0                        ),
    .o_ch        (o_timer2_ch               ),
    .o_chn       (                            ),
    .o_trgo      (                            ),

    .i_dbg_halt  (i_dbg_halt | o_debug_halted ),
    .o_intr      (timer2_intr               ),
    .o_intr_vec  (                            )
);

timer_tl_wrapper #(
    .NUM_CH     (NUM_TIMER_CH          ),
    .BASE_ADDR  (`SOC_TIMER3_BASE_ADDR ),
    .ADDR_MASK  (`SOC_TIMER3_ADDR_MASK )
) u_timer3 (

    .i_clk       (i_clk                       ),
    .i_rstn      (soc_rstn                    ),

    .i_a         (slv_a      [SLV_TIMER3]     ),
    .i_a_valid   (slv_a_valid[SLV_TIMER3]     ),
    .o_a_ready   (slv_a_ready[SLV_TIMER3]     ),
    .o_d         (slv_d      [SLV_TIMER3]     ),
    .o_d_valid   (slv_d_valid[SLV_TIMER3]     ),
    .i_d_ready   (slv_d_ready[SLV_TIMER3]     ),

    .i_ti        ({NUM_TIMER_CH{1'b0}}        ),
    .i_etr       (1'b0                        ),
    .i_brk       (1'b1                        ),
    .i_trgi      (1'b0                        ),
    .o_ch        (o_timer3_ch               ),
    .o_chn       (                            ),
    .o_trgo      (                            ),

    .i_dbg_halt  (i_dbg_halt | o_debug_halted ),
    .o_intr      (timer3_intr               ),
    .o_intr_vec  (                            )
);

gpio_tl_wrapper #(
    .NUM_GPIO   (`GPIO_NUM_PIN       ),
    .BASE_ADDR  (`SOC_GPIO_BASE_ADDR ),
    .ADDR_MASK  (`SOC_GPIO_ADDR_MASK )
) u_gpio (

    .i_clk              (i_clk                 ),
    .i_rstn             (soc_rstn              ),

    .i_a                (slv_a      [SLV_GPIO] ),
    .i_a_valid          (slv_a_valid[SLV_GPIO] ),
    .o_a_ready          (slv_a_ready[SLV_GPIO] ),
    .o_d                (slv_d      [SLV_GPIO] ),
    .o_d_valid          (slv_d_valid[SLV_GPIO] ),
    .i_d_ready          (slv_d_ready[SLV_GPIO] ),

    .i_gpio_in          (i_gpio_in             ),
    .i_boot_mode        (i_boot_mode           ),
    .o_gpio_out         (gpio_out_raw          ),
    .o_gpio_oe          (gpio_oe_raw           ),
    .o_pinmux_function  (gpio_pinmux           ),
    .o_intr             (gpio_intr             )
);

generate
    for (gpio_pin_index = 0; gpio_pin_index < `GPIO_NUM_PIN; gpio_pin_index = gpio_pin_index + 1) begin : g_gpio_pinmux
        logic [3:0] pin_function ;

        assign pin_function = gpio_pinmux[gpio_pin_index *4 +: 4] ;

        if ((gpio_pin_index == 0) || (gpio_pin_index == 2)) begin : g_uart_rx
            assign pad_out_next[gpio_pin_index] = (pin_function == GPIO_FUNC_GPIO) ? gpio_out_raw[gpio_pin_index] : 1'b0 ;
            assign pad_oe_next[gpio_pin_index]  = (pin_function == GPIO_FUNC_GPIO) ? gpio_oe_raw [gpio_pin_index] : 1'b0 ;
        end
        else if (gpio_pin_index == 1) begin : g_uart0_tx
            assign pad_out_next[gpio_pin_index] = (pin_function == GPIO_FUNC_GPIO) ? gpio_out_raw[gpio_pin_index] : (pin_function == GPIO_FUNC_ALT1) ? o_uart0_tx : 1'b0 ;
            assign pad_oe_next[gpio_pin_index]  = (pin_function == GPIO_FUNC_GPIO) ? gpio_oe_raw[gpio_pin_index] : (pin_function == GPIO_FUNC_ALT1) ? 1'b1 : 1'b0        ;
        end
        else if (gpio_pin_index == 3) begin : g_uart1_tx
            assign pad_out_next[gpio_pin_index] = (pin_function == GPIO_FUNC_GPIO) ? gpio_out_raw[gpio_pin_index] : (pin_function == GPIO_FUNC_ALT1) ? o_uart1_tx : 1'b0 ;
            assign pad_oe_next[gpio_pin_index]  = (pin_function == GPIO_FUNC_GPIO) ? gpio_oe_raw[gpio_pin_index] : (pin_function == GPIO_FUNC_ALT1) ? 1'b1 : 1'b0        ;
        end
        else begin : g_unimplemented_alternate
            assign pad_out_next[gpio_pin_index] = (pin_function == GPIO_FUNC_GPIO) ? gpio_out_raw[gpio_pin_index] : 1'b0 ;
            assign pad_oe_next[gpio_pin_index]  = (pin_function == GPIO_FUNC_GPIO) ? gpio_oe_raw [gpio_pin_index] : 1'b0 ;
        end
    end
endgenerate

always_ff @(posedge i_clk, negedge soc_rstn) begin : pad_output_register
    if (!soc_rstn) begin
        o_gpio_out <= '0           ;
        o_gpio_oe  <= '0           ;
    end
    else begin
        o_gpio_out <= pad_out_next ;
        o_gpio_oe  <= pad_oe_next  ;
    end
end

tl_uh_addr_decoder #(
    .NUM_SLAVE   (NUM_SLAVE      ),
    .SLAVE_BASE  (SOC_SLAVE_BASE ),
    .SLAVE_MASK  (SOC_SLAVE_MASK )
) u_lsu_probe_decoder (
    .i_address     (core_lsu_probe_addr   ),
    .o_select      (lsu_probe_select      ),
    .o_region_hit  (                      ),
    .o_error       (lsu_probe_unmapped    )
);

assign lsu_probe_ram_hole   = (lsu_probe_select[SLV_RAM]) & ((core_lsu_probe_addr & `SOC_RAM_PORT_ADDR_MASK) >= RAM_SIZE_BYTE) ;
assign core_lsu_probe_denied = (lsu_probe_unmapped) | (lsu_probe_ram_hole)                                                       ;

assign imem_in_rom            = ((core_imem_addr & ~`SOC_BOOT_ROM_ADDR_MASK) == `SOC_BOOT_ROM_BASE_ADDR)                          ;
assign imem_in_ram            = ((core_imem_addr & ~`SOC_RAM_ADDR_MASK) == RAM_BASE_ADDR)                                          ;
assign imem_probe_ram_hole    = (imem_in_ram) & ((core_imem_addr & `SOC_RAM_PORT_ADDR_MASK) >= RAM_SIZE_BYTE)                      ;
assign core_imem_probe_denied = ~((imem_in_rom) | ((imem_in_ram) & ~(imem_probe_ram_hole)))                                       ;

assign core_imem_access_fault  = (ifetch_err                 ) ;
assign core_load_access_fault  = (lsu_err & (~lsu_err_write) ) ;
assign core_store_access_fault = (lsu_err & ( lsu_err_write) ) ;
assign o_imem_access_fault     = (core_imem_access_fault )     ;
assign o_load_access_fault     = (core_load_access_fault )     ;
assign o_store_access_fault    = (core_store_access_fault)     ;

`ifdef SIM

    logic       core_reset_asked           ;
    logic       soc_reset_asked            ;
    logic       command_reset_asked        ;
    logic [2:0] core_reset_asked_hist_q    ;
    logic [2:0] soc_reset_asked_hist_q     ;
    logic [2:0] command_reset_asked_hist_q ;

    assign core_reset_asked    = (~sys_rstn) | (dm_ndmreset) | (dm_hartreset) | (sysctl_reset_request) | (sysctl_reset_hold)    ;
    assign soc_reset_asked     = (~sys_rstn) | (dm_ndmreset) | (sysctl_reset_request) | (sysctl_reset_hold)    ;
    assign command_reset_asked = (~sys_rstn) | (dm_ndmreset) | (dm_hartreset) | (sysctl_reset_request) | (sysctl_reset_hold) | (~dm_dmactive) ;

    logic [4:0] soc_reset_low_count_q ;
    logic       sysctl_episode_q      ;

    always_ff @(posedge i_clk) begin : soc_reset_width_register
        if ((!sys_rstn) || (i_scan_mode)) begin
            soc_reset_low_count_q <= 5'd0 ;
            sysctl_episode_q      <= 1'b0 ;
        end
        else begin
            if (soc_rstn) begin
                if ((sysctl_episode_q) && (soc_reset_low_count_q != 5'd0) && (soc_reset_low_count_q < 5'd8))
                    $error("soc: a watchdog or software reset lasted %0d clocks, less than 8", soc_reset_low_count_q);
                if (soc_reset_low_count_q != 5'd0) sysctl_episode_q <= 1'b0 ;
                soc_reset_low_count_q <= 5'd0 ;
            end
            else if (soc_reset_low_count_q != 5'd31) soc_reset_low_count_q <= soc_reset_low_count_q + 5'd1 ;
            if (sysctl_reset_request) sysctl_episode_q <= 1'b1 ;
        end
    end

    a_sysctl_request_resets: assert property (@(posedge i_clk) disable iff ((i_scan_mode) || (!sys_rstn))
        (sysctl_reset_request) |-> ##[1:4] (!soc_rstn))
      else $error("soc: a watchdog bite or a software reset did not reset the SoC within 4 clocks");

    always_ff @(posedge i_clk) begin : reset_asked_history_register
        core_reset_asked_hist_q    <= {core_reset_asked_hist_q[1:0]   , core_reset_asked   } ;
        soc_reset_asked_hist_q     <= {soc_reset_asked_hist_q[1:0]    , soc_reset_asked    } ;
        command_reset_asked_hist_q <= {command_reset_asked_hist_q[1:0], command_reset_asked} ;
    end

    a_core_reset_was_asked: assert property (@(posedge i_clk) disable iff (i_scan_mode)
        $fell(core_rstn) |-> ((core_reset_asked) | (|core_reset_asked_hist_q)))
      else $error("soc: the hart reset went low and nothing asked for it (pad reset, ndmreset, hartreset, watchdog bite, software reset)");

    a_soc_reset_was_asked: assert property (@(posedge i_clk) disable iff (i_scan_mode)
        $fell(soc_rstn) |-> ((soc_reset_asked) | (|soc_reset_asked_hist_q)))
      else $error("soc: the SoC reset went low and nothing asked for it (pad reset, ndmreset, watchdog bite, software reset)");

    a_command_reset_was_asked: assert property (@(posedge i_clk) disable iff (i_scan_mode)
        $fell(command_rstn) |-> ((command_reset_asked) | (|command_reset_asked_hist_q)))
      else $error("soc: the command engine reset went low and nothing asked for it (pad reset, ndmreset, hartreset, watchdog bite, software reset, dmactive 0)");

    a_maint_clean_before_invalidate: assert property (@(posedge i_clk) disable iff (!soc_rstn)
        icache_inval_req |-> (~dcache_maint_busy))
      else $error("soc: the I-cache was invalidated while the D-cache was still cleaning");

    a_maint_busy_covers_sweeps: assert property (@(posedge i_clk) disable iff (!soc_rstn)
        (dcache_maint_busy | icache_maint_busy) |-> cache_maint_busy)
      else $error("soc: a cache sweep ran while cache_maint_busy was low");

    localparam int unsigned MAINT_WATCHDOG_CYCLES = (MEM_LATENCY_MAX > 0) ? 200000 : 20000 ;
    int unsigned maint_busy_cnt ;

    always_ff @(posedge i_clk, negedge soc_rstn) begin : maintenance_watchdog_counter
        if      (!soc_rstn        ) maint_busy_cnt <= 32'd0                  ;
        else if (!cache_maint_busy) maint_busy_cnt <= 32'd0                  ;
        else                        maint_busy_cnt <= maint_busy_cnt + 32'd1 ;
    end

    always_ff @(posedge i_clk) begin : maintenance_watchdog_check
        if (soc_rstn && (maint_busy_cnt == MAINT_WATCHDOG_CYCLES)) begin
            $error("soc: cache maintenance did not complete - FENCE.I would hang the core");
        end
    end
`endif

`ifdef SIM

    logic [31:0] db_soc_imem_addr ;
    logic [31:0] db_soc_lsu_addr  ;
    logic [31:0] db_soc_lsu_wdata ;
    logic [31:0] db_soc_lsu_rdata ;
    logic        db_soc_lsu_wren  ;
    logic        db_soc_ifetch_hs ;
    logic        db_soc_lsu_hs    ;
    logic        db_soc_any_fault ;

    assign db_soc_imem_addr = (core_imem_addr                    )                               ;
    assign db_soc_lsu_addr  = (core_lsu_addr                     )                               ;
    assign db_soc_lsu_wdata = (core_lsu_wdata                    )                               ;
    assign db_soc_lsu_rdata = (lsu_core_rdata                    )                               ;
    assign db_soc_lsu_wren  = (core_lsu_wren                     )                               ;
    assign db_soc_ifetch_hs = (core_imem_valid & imem_core_ready )                               ;
    assign db_soc_lsu_hs    = (core_lsu_valid  & lsu_core_ready  )                               ;
    assign db_soc_any_fault = (o_imem_access_fault | o_load_access_fault | o_store_access_fault) ;

    logic db_soc_msip ;
    logic db_soc_mtip ;
    logic db_soc_meip ;
    logic db_soc_ssip ;

    assign db_soc_msip = (core_msip    ) ;
    assign db_soc_mtip = (core_mtip    ) ;
    assign db_soc_meip = (core_meip    ) ;
    assign db_soc_ssip = (clint_ssip[0]) ;

    logic db_soc_uart0_tx    ;
    logic db_soc_uart0_rx    ;
    logic db_soc_uart0_intr  ;
    logic db_soc_timer0_intr ;
    logic db_soc_uart0_sel   ;

    assign db_soc_uart0_tx    = (o_uart0_tx              ) ;
    assign db_soc_uart0_rx    = (i_uart0_rx              ) ;
    assign db_soc_uart0_intr  = (uart0_intr              ) ;
    assign db_soc_timer0_intr = (timer0_intr             ) ;
    assign db_soc_uart0_sel   = (slv_a_valid[SLV_UART0]  ) ;

`endif

endmodule
