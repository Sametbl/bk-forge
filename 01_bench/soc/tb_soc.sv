/*
 * Filename    : tb_soc.sv
 * Module Name : tb_soc
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : SoC testbench.
 */

`include "bench_defines.svh"

module tb_soc;
import runtime_trace_pkg::*;
import debug_pkg::*;

logic                             clk             ;
logic                             rstn            ;
logic [DEBUG_DMI_ADDR_WIDTH -1:0] dmi_req_addr    ;
logic [31:0]                      dmi_req_data    ;
logic [1:0]                       dmi_req_op      ;
logic                             dmi_req_valid   ;
logic                             dmi_req_ready   ;
logic [31:0]                      dmi_rsp_data    ;
logic [1:0]                       dmi_rsp_resp    ;
logic                             dmi_rsp_valid   ;
logic                             dmi_rsp_ready   ;
logic                             debug_halted    ;
logic                             debug_running   ;
logic                             debug_resumeack ;
logic [31:0]                      debug_dpc       ;
logic [2:0]                       debug_cause     ;
logic [1:0]                       debug_prv       ;
logic                             debug_ndmreset  ;
logic                             debug_hartreset ;
logic                             debug_dmactive  ;
logic                             jtag_tck        ;
logic                             jtag_trstn      ;
logic                             jtag_tms        ;
logic                             jtag_tdi        ;
logic                             jtag_tdo        ;
logic                             jtag_bfm_tck    ;
logic                             jtag_bfm_trstn  ;
logic                             jtag_bfm_tms    ;
logic                             jtag_bfm_tdi    ;

`ifdef OPENOCD_REMOTE_BITBANG
logic jtag_rbb_tck   ;
logic jtag_rbb_trstn ;
logic jtag_rbb_tms   ;
logic jtag_rbb_tdi   ;

jtag_remote_bitbang u_jtag_remote_bitbang (
    .i_tdo    (jtag_tdo       ),
    .o_tck    (jtag_rbb_tck   ),
    .o_trstn  (jtag_rbb_trstn ),
    .o_tms    (jtag_rbb_tms   ),
    .o_tdi    (jtag_rbb_tdi   )
);

assign jtag_tck   = jtag_rbb_tck   ;
assign jtag_trstn = jtag_rbb_trstn ;
assign jtag_tms   = jtag_rbb_tms   ;
assign jtag_tdi   = jtag_rbb_tdi   ;
`else
assign jtag_tck   = jtag_bfm_tck   ;
assign jtag_trstn = jtag_bfm_trstn ;
assign jtag_tms   = jtag_bfm_tms   ;
assign jtag_tdi   = jtag_bfm_tdi   ;
`endif

    initial tsk_clk_gen (clk , `CLK_DUR);
    initial tsk_rstn_gen(rstn, `RST_DUR);

logic [31:0] soc_periph_addr  ;
logic [31:0] soc_periph_wdata ;
logic [3:0]  soc_periph_bmsk  ;
logic        soc_periph_wren  ;
logic        soc_periph_valid ;
logic        periph_soc_ready ;
logic [31:0] periph_soc_rdata ;
logic        periph_soc_valid ;
logic        periph_soc_err   ;
logic        soc_periph_ready ;

logic [`SOC_NUM_IRQ_PIN -1:0] soc_irq                ;
logic [`SOC_NUM_IRQ_PIN -1:0] soc_irq_cfg_edge       ;
logic [`SOC_NUM_IRQ_PIN -1:0] soc_irq_cfg_active_low ;
logic [63:0]                  soc_mtime              ;

logic [`SOC_NUM_IRQ_PIN -1:0] sim_irq_q ;

logic [1:0] qspi_ready_q ;

wire  [31:0] periph_offset = (soc_periph_addr & `SOC_PERIPH_ADDR_MASK);

always_ff @(posedge clk, negedge rstn) begin : sim_irq_injection
    if      (!rstn) sim_irq_q <= '0 ;
    else if (soc_periph_valid && periph_soc_ready && soc_periph_wren
             && (periph_offset == (`SIM_IRQ_ADDR & `SOC_PERIPH_ADDR_MASK)))
                                                                     sim_irq_q <= soc_periph_wdata[`SOC_NUM_IRQ_PIN -1:0] ;
end

always_ff @(posedge clk, negedge rstn) begin : qspi_ready_register
    if      (!rstn) qspi_ready_q <= 2'b00 ;
    else if (soc_periph_valid && periph_soc_ready && soc_periph_wren
             && (periph_offset == (`SIM_QSPI_ADDR & `SOC_PERIPH_ADDR_MASK)))
                                                                     qspi_ready_q <= soc_periph_wdata[1:0] ;
end

assign soc_irq                = sim_irq_q                ;
assign soc_irq_cfg_edge       = {`SOC_NUM_IRQ_PIN{1'b0}} ;
assign soc_irq_cfg_active_low = {`SOC_NUM_IRQ_PIN{1'b0}} ;

logic soc_imem_access_fault  ;
logic soc_load_access_fault  ;
logic soc_store_access_fault ;
logic soc_bus_unmapped       ;

logic soc_uart0_tx    ;
`ifdef PAD_HOOK
logic [31:0] pad_in_q      ;
logic [31:0] pad_out_w     ;
logic [31:0] pad_oe_w      ;
logic [31:0] pad_out_snap  ;
logic [31:0] pad_oe_snap   ;
logic [3:0]  pad_uart_snap ;
logic [3:0]  pad_uart_d    ;
`endif
logic soc_uart0_rts_n ;

logic [`TIMER_NUM_CH -1:0] soc_timer0_ch   ;
logic [`TIMER_NUM_CH -1:0] soc_timer0_chn  ;
logic                      soc_timer0_trgo ;
logic soc_uart1_tx ;
logic soc_uart2_tx ;
logic soc_uart3_tx ;
logic [`TIMER_NUM_CH -1:0] soc_timer1_ch ;
logic [`TIMER_NUM_CH -1:0] soc_timer2_ch ;
logic [`TIMER_NUM_CH -1:0] soc_timer3_ch ;

logic       soc_qspi0_sck    ;
logic [3:0] soc_qspi0_io     ;
logic [3:0] soc_qspi0_io_oe  ;
logic [3:0] soc_qspi0_cs_n   ;
wire  [3:0] qspi0_io_line    ;
logic       soc_i2c0_scl_oe  ;
logic       soc_i2c0_sda_oe  ;
logic       eeprom_scl_oe    ;
logic       eeprom_sda_oe    ;
wire        i2c_scl_line     = ~(soc_i2c0_scl_oe | eeprom_scl_oe) ;
wire        i2c_sda_line     = ~(soc_i2c0_sda_oe | eeprom_sda_oe) ;

logic       soc_spi1_sck     ;
logic       soc_spi1_mosi    ;
logic [3:0] soc_spi1_cs_n    ;
logic       soc_spi2_sck     ;
logic       soc_spi2_mosi    ;
logic [3:0] soc_spi2_cs_n    ;
logic       soc_i2c1_scl_oe  ;
logic       soc_i2c1_sda_oe  ;
logic       eeprom1_scl_oe   ;
logic       eeprom1_sda_oe   ;
wire        i2c1_scl_line    = ~(soc_i2c1_scl_oe | eeprom1_scl_oe) ;
wire        i2c1_sda_line    = ~(soc_i2c1_sda_oe | eeprom1_sda_oe) ;
wire        spi1_miso_line   = soc_spi1_mosi ;
wire        spi2_miso_line   = soc_spi2_mosi ;

logic       soc_qspi1_sck    ;
logic [3:0] soc_qspi1_io     ;
logic [3:0] soc_qspi1_io_oe  ;
logic [3:0] soc_qspi1_cs_n   ;
wire  [3:0] qspi1_io_line    ;
wire  [3:0] qspi1_io_dev     ;
wire  [3:0] qspi1_master_o   ;
wire  [3:0] qspi1_master_oe  ;
logic [3:0] qspi1_flash_io   ;
logic [3:0] qspi1_flash_oe   ;

`ifdef SIM_BOOT_ROM_LOADER
i2c_eeprom_model #(.I2C_ADDR(7'h50), .MEM_BYTES(32768), .PAGE_SIZE(64), .ADDR_BYTES(2)) u_i2c_eeprom (
`else
i2c_eeprom_model #(.I2C_ADDR(7'h50)) u_i2c_eeprom (
`endif
    .i_scl    (i2c_scl_line  ),
    .i_sda    (i2c_sda_line  ),
    .o_scl_oe (eeprom_scl_oe ),
    .o_sda_oe (eeprom_sda_oe )
);

i2c_eeprom_model #(.I2C_ADDR(7'h50)) u_i2c1_eeprom (
    .i_scl    (i2c1_scl_line  ),
    .i_sda    (i2c1_sda_line  ),
    .o_scl_oe (eeprom1_scl_oe ),
    .o_sda_oe (eeprom1_sda_oe )
);

logic flash_miso    ;
logic flash_miso_oe ;

genvar qspi0_line ;
generate
    for (qspi0_line = 0; qspi0_line < 4; qspi0_line++) begin : g_qspi0_io
        assign qspi0_io_line[qspi0_line] = (soc_qspi0_io_oe[qspi0_line]) ? soc_qspi0_io[qspi0_line] : 1'bz ;
    end
endgenerate
assign qspi0_io_line[1]              = (flash_miso_oe) ? flash_miso : 1'bz ;
assign (weak1, weak0) qspi0_io_line  = 4'b1100 ;

spi_flash_model u_spi_flash (
    .i_sck     (soc_qspi0_sck     ),
    .i_mosi    (soc_qspi0_io[0]   ),
    .i_cs_n    (soc_qspi0_cs_n[0] ),
    .o_miso    (flash_miso        ),
    .o_miso_oe (flash_miso_oe     )
);

logic sd_miso    ;
logic sd_miso_oe ;

assign qspi0_io_line[1] = (sd_miso_oe) ? sd_miso : 1'bz ;

sd_card_model u_sd_card (
    .i_sck     (soc_qspi0_sck     ),
    .i_mosi    (soc_qspi0_io[0]   ),
    .i_cs_n    (soc_qspi0_cs_n[2] ),
    .o_miso    (sd_miso           ),
    .o_miso_oe (sd_miso_oe        )
);

genvar qspi1_line ;
generate
    for (qspi1_line = 0; qspi1_line < 4; qspi1_line++) begin : g_qspi1_io
        assign qspi1_io_line[qspi1_line] = (soc_qspi1_io_oe[qspi1_line]) ? soc_qspi1_io[qspi1_line] : 1'bz ;
        assign qspi1_io_line[qspi1_line] = (qspi1_flash_oe[qspi1_line]) ? qspi1_flash_io[qspi1_line] : 1'bz ;
    end
endgenerate
assign (weak1, weak0) qspi1_io_line = 4'b1111 ;
assign #1 qspi1_io_dev    = qspi1_io_line   ;
assign #1 qspi1_master_o  = soc_qspi1_io    ;
assign #1 qspi1_master_oe = soc_qspi1_io_oe ;

qspi_flash_model #(
    .MEM_BYTES  (65536     ),
    .JEDEC_ID   (24'hEF4017)
) u_qspi_flash (
    .i_sck        (soc_qspi1_sck     ),
    .i_cs_n       (soc_qspi1_cs_n[0] ),
    .i_io         (qspi1_io_dev      ),
    .o_io         (qspi1_flash_io    ),
    .o_io_oe      (qspi1_flash_oe    ),
    .i_master_o   (qspi1_master_o    ),
    .i_master_oe  (qspi1_master_oe   )
);

logic [3:0] vid_fpga_io ;
logic [3:0] vid_fpga_oe ;
logic       vid_fpga_dr ;

genvar vid_line ;
generate
    for (vid_line = 0; vid_line < 4; vid_line++) begin : g_vid_fpga_io
        assign qspi0_io_line[vid_line] = (vid_fpga_oe[vid_line]) ? vid_fpga_io[vid_line] : 1'bz ;
    end
endgenerate

fpga_frame_source_model #(
    .FRAME_W   (64  ),
    .FRAME_H   (48  ),
    .RETAIN    (3   ),
    .FIRST_ID  (100 )
) u_vid_fpga (
    .i_sck         (soc_qspi0_sck     ),
    .i_cs_n        (soc_qspi0_cs_n[1] ),
    .i_io          (qspi0_io_line     ),
    .o_io          (vid_fpga_io       ),
    .o_io_oe       (vid_fpga_oe       ),
    .o_data_ready  (vid_fpga_dr       ),
    .i_master_o    (soc_qspi0_io      ),
    .i_master_oe   (soc_qspi0_io_oe   )
);

logic vid_te ;

lcd_model #(
    .LCD_W  (64 ),
    .LCD_H  (48 )
) u_vid_lcd (
    .i_sck        (soc_qspi1_sck     ),
    .i_cs_n       (soc_qspi1_cs_n[1] ),
    .i_io         (qspi1_io_dev      ),
    .o_te         (vid_te            ),
    .i_master_o   (qspi1_master_o    ),
    .i_master_oe  (qspi1_master_oe   )
);

`ifdef C_TEST_VID01
soc_vid_check u_vid_check ();
`endif

`ifndef BOOT_MODE
    `define BOOT_MODE 0
`endif
logic [1:0] tb_boot_mode = 2'(`BOOT_MODE) ;
logic       tb_scan_mode = 1'b0           ;
logic uart0_rx_line ;

soc #(
`ifndef SIM_SOC_DEFAULT_RESET
    .RESET_VECTOR      (`TB_RESET_VECTOR       ),
`endif
    .RAM_INIT_FILE     (`PROGRAMFILE          ),
    .RAM_SIZE_BYTE      (2**`RAM_ADDR_WIDTH    ),
    .RAM_APERTURE_BYTE  (2**`SOC_RAM_SIZE_BITS ),
    .MEM_LATENCY_MAX    (`TB_MEM_LATENCY_MAX   ),
    .MEM_LATENCY_RAND   (`TB_MEM_LATENCY_RAND  )
) u_soc (
    .i_clk   (clk  ),
    .i_rstn  (rstn ),
    .i_scan_mode           (tb_scan_mode           ),

    .i_irq                 (soc_irq                ),
    .i_irq_cfg_edge        (soc_irq_cfg_edge       ),
    .i_irq_cfg_active_low  (soc_irq_cfg_active_low ),
    .i_mtime_tick          (1'b1                   ),
    .o_mtime               (soc_mtime              ),
    .o_periph_addr         (soc_periph_addr        ),
    .o_periph_wdata        (soc_periph_wdata       ),
    .o_periph_bmsk         (soc_periph_bmsk        ),
    .o_periph_wren         (soc_periph_wren        ),
    .o_periph_valid        (soc_periph_valid       ),
    .i_periph_ready        (periph_soc_ready       ),
    .i_periph_rdata        (periph_soc_rdata       ),
    .i_periph_valid        (periph_soc_valid       ),
    .i_periph_err          (periph_soc_err         ),
    .o_periph_ready        (soc_periph_ready       ),
    .o_uart0_tx            (soc_uart0_tx           ),
    .i_uart0_rx            (1'b1                   ),
    .o_uart0_rts_n         (soc_uart0_rts_n        ),
    .i_uart0_cts_n         (1'b0                   ),
    .o_uart1_tx            (soc_uart1_tx           ),
    .i_uart1_rx            (1'b1                   ),
    .o_uart1_rts_n         (                       ),
    .i_uart1_cts_n         (1'b0                   ),
    .o_uart2_tx            (soc_uart2_tx           ),
    .i_uart2_rx            (1'b1                   ),
    .o_uart3_tx            (soc_uart3_tx           ),
    .i_uart3_rx            (1'b1                   ),
    .o_qspi0_sck           (soc_qspi0_sck          ),
    .o_qspi0_io            (soc_qspi0_io           ),
    .o_qspi0_io_oe         (soc_qspi0_io_oe        ),
    .i_qspi0_io            (qspi0_io_line          ),
    .o_qspi0_cs_n          (soc_qspi0_cs_n         ),
    .i_qspi0_data_ready    (qspi_ready_q[0] | vid_fpga_dr),
    .o_i2c0_scl_oe         (soc_i2c0_scl_oe        ),
    .o_i2c0_sda_oe         (soc_i2c0_sda_oe        ),
    .i_i2c0_scl            (i2c_scl_line           ),
    .i_i2c0_sda            (i2c_sda_line           ),
    .o_spi1_sck            (soc_spi1_sck           ),
    .o_spi1_mosi           (soc_spi1_mosi          ),
    .i_spi1_miso           (spi1_miso_line         ),
    .o_spi1_cs_n           (soc_spi1_cs_n          ),
    .o_spi2_sck            (soc_spi2_sck           ),
    .o_spi2_mosi           (soc_spi2_mosi          ),
    .i_spi2_miso           (spi2_miso_line         ),
    .o_spi2_cs_n           (soc_spi2_cs_n          ),
    .o_i2c1_scl_oe         (soc_i2c1_scl_oe        ),
    .o_i2c1_sda_oe         (soc_i2c1_sda_oe        ),
    .i_i2c1_scl            (i2c1_scl_line          ),
    .i_i2c1_sda            (i2c1_sda_line          ),
    .o_qspi1_sck           (soc_qspi1_sck          ),
    .o_qspi1_io            (soc_qspi1_io           ),
    .o_qspi1_io_oe         (soc_qspi1_io_oe        ),
    .i_qspi1_io            (qspi1_io_line          ),
    .o_qspi1_cs_n          (soc_qspi1_cs_n         ),
    .i_qspi1_data_ready    (qspi_ready_q[1]        ),
`ifdef PAD_HOOK
    .i_gpio_in             (pad_in_q               ),
`else
`ifdef C_TEST_VID01
    .i_gpio_in             ({23'h0, vid_te, 8'h0}  ),
`else
`ifdef SIM_BOOT_ROM_LOADER
    .i_gpio_in             ({31'h0, uart0_rx_line} ),
`else
    .i_gpio_in             ('0                     ),
`endif
`endif
`endif
    .i_boot_mode           (tb_boot_mode           ),
`ifdef PAD_HOOK
    .o_gpio_out            (pad_out_w              ),
    .o_gpio_oe             (pad_oe_w               ),
`else
    .o_gpio_out            (                       ),
    .o_gpio_oe             (                       ),
`endif
    .i_timer0_ti           ({`TIMER_NUM_CH{1'b0}}  ),
    .i_timer0_etr          (1'b0                   ),
    .i_timer0_brk          (1'b0                   ),
    .i_timer0_trgi         (1'b0                   ),
    .o_timer0_ch           (soc_timer0_ch          ),
    .o_timer0_chn          (soc_timer0_chn         ),
    .o_timer0_trgo         (soc_timer0_trgo        ),
    .o_timer1_ch           (soc_timer1_ch          ),
    .o_timer2_ch           (soc_timer2_ch          ),
    .o_timer3_ch           (soc_timer3_ch          ),
    .i_dbg_halt            (1'b0                   ),
    .i_dmi_req_addr        (dmi_req_addr           ),
    .i_dmi_req_data        (dmi_req_data           ),
    .i_dmi_req_op          (dmi_req_op             ),
    .i_dmi_req_valid       (dmi_req_valid          ),
    .o_dmi_req_ready       (dmi_req_ready          ),
    .o_dmi_rsp_data        (dmi_rsp_data           ),
    .o_dmi_rsp_resp        (dmi_rsp_resp           ),
    .o_dmi_rsp_valid       (dmi_rsp_valid          ),
    .i_dmi_rsp_ready       (dmi_rsp_ready          ),
    .i_jtag_tck            (jtag_tck               ),
    .i_jtag_trstn          (jtag_trstn             ),
    .i_jtag_tms            (jtag_tms               ),
    .i_jtag_tdi            (jtag_tdi               ),
    .o_jtag_tdo            (jtag_tdo               ),
    .o_debug_halted        (debug_halted           ),
    .o_debug_running       (debug_running          ),
    .o_debug_resumeack     (debug_resumeack        ),
    .o_debug_dpc           (debug_dpc              ),
    .o_debug_cause         (debug_cause            ),
    .o_debug_prv           (debug_prv              ),
    .o_debug_ndmreset      (debug_ndmreset         ),
    .o_debug_hartreset     (debug_hartreset        ),
    .o_debug_dmactive      (debug_dmactive         ),
    .o_imem_access_fault   (soc_imem_access_fault  ),
    .o_load_access_fault   (soc_load_access_fault  ),
    .o_store_access_fault  (soc_store_access_fault ),
    .o_bus_unmapped        (soc_bus_unmapped       )
);

task automatic dmi_access(
    input  logic [DEBUG_DMI_ADDR_WIDTH -1:0] addr     ,
    input  logic [31:0]                     data     ,
    input  logic [1:0]                     op       ,
    output logic [31:0]                     rsp_data
);
    @(negedge clk);
    dmi_req_addr  = addr ;
    dmi_req_data  = data ;
    dmi_req_op    = op   ;
    dmi_req_valid = 1'b1 ;

    while (dmi_req_ready != 1'b1) @(posedge clk);
    @(negedge clk);
    dmi_req_valid = 1'b0       ;
    dmi_req_op    = DMI_OP_NOP ;

    while (dmi_rsp_valid != 1'b1) @(posedge clk);
    rsp_data = dmi_rsp_data ;
    if (dmi_rsp_resp != DMI_RSP_SUCCESS)
        $fatal(1, "[DMI TEST] access addr=0x%02h returned response %0d",
               addr, dmi_rsp_resp);
    @(posedge clk);
endtask

task automatic dmi_write(
    input logic [DEBUG_DMI_ADDR_WIDTH -1:0] addr ,
    input logic [31:0]                     data
);
    logic [31:0] unused_rsp ;
    dmi_access(addr, data, DMI_OP_WRITE, unused_rsp);
endtask

task automatic dmi_read(
    input  logic [DEBUG_DMI_ADDR_WIDTH -1:0] addr ,
    output logic [31:0]                     data
);
    dmi_access(addr, 32'h0000_0000, DMI_OP_READ, data);
endtask

task automatic sba_read32(
    input  logic [31:0] addr ,
    output logic [31:0] data
);
    logic [31:0] sbcs_value ;
    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, addr);
    sba_wait_idle(sbcs_value);
    dmi_read(DMI_ADDR_SBDATA0, data);
endtask

task automatic sba_write32(
    input  logic [31:0] addr ,
    input  logic [31:0] data
);
    logic [31:0] sbcs_value ;
    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, addr);
    dmi_write(DMI_ADDR_SBDATA0, data);
    sba_wait_idle(sbcs_value);
endtask

task automatic sba_wait_idle(output logic [31:0] sbcs);
    int unsigned poll_count ;
    int unsigned poll_limit ;

    poll_count = 0             ;
    sbcs       = 32'h0020_0000 ;

    poll_limit = 2000 * ((u_soc.ICACHE_SIZE_BYTE + u_soc.DCACHE_SIZE_BYTE + 16383) / 16384);
    while ((sbcs[21] == 1'b1) && (poll_count < poll_limit)) begin
        dmi_read(DMI_ADDR_SBCS, sbcs);
        poll_count++;
    end
    if (sbcs[21] != 1'b0)
        $fatal(1, "[DMI TEST] SBA remained busy: sbcs=%08h", sbcs);
endtask

task automatic jtag_clock(
    input  logic tms ,
    input  logic tdi ,
    output logic tdo
);
    jtag_bfm_tms = tms ;
    jtag_bfm_tdi = tdi ;
    #2;
    tdo          = jtag_tdo ;
    jtag_bfm_tck = 1'b1     ;
    #2;
    jtag_bfm_tck = 1'b0 ;
    #2;
endtask

task automatic jtag_reset_tap;
    logic ignored_tdo ;
    repeat (6) jtag_clock(1'b1, 1'b0, ignored_tdo);
    jtag_clock(1'b0, 1'b0, ignored_tdo);
endtask

task automatic jtag_set_ir(input logic [4:0] instruction);
    logic        ignored_tdo ;
    int unsigned bit_index   ;

    jtag_clock(1'b1, 1'b0, ignored_tdo);
    jtag_clock(1'b1, 1'b0, ignored_tdo);
    jtag_clock(1'b0, 1'b0, ignored_tdo);
    jtag_clock(1'b0, 1'b0, ignored_tdo);
    for (bit_index = 0; bit_index < 5; bit_index++) begin
        jtag_clock((bit_index == 4), instruction[bit_index], ignored_tdo);
    end
    jtag_clock(1'b1, 1'b0, ignored_tdo);
    jtag_clock(1'b0, 1'b0, ignored_tdo);
endtask

task automatic jtag_scan_dr(
    input  int unsigned length   ,
    input  logic [40:0] scan_in  ,
    output logic [40:0] scan_out
);
    logic        sampled_tdo ;
    int unsigned bit_index   ;

    scan_out = '0 ;
    jtag_clock(1'b1, 1'b0, sampled_tdo);
    jtag_clock(1'b0, 1'b0, sampled_tdo);
    jtag_clock(1'b0, 1'b0, sampled_tdo);
    for (bit_index = 0; bit_index < length; bit_index++) begin
        jtag_clock((bit_index == (length - 1)), scan_in[bit_index], sampled_tdo);
        scan_out[bit_index] = sampled_tdo ;
    end
    jtag_clock(1'b1, 1'b0, sampled_tdo);
    jtag_clock(1'b0, 1'b0, sampled_tdo);
endtask

task automatic jtag_dmi_access(
    input  logic [6:0]  addr       ,
    input  logic [31:0] data       ,
    input  logic [1:0] op         ,
    output logic [31:0] rsp_data   ,
    output logic [1:0] rsp_status
);
    logic [40:0] scan_in     ;
    logic [40:0] scan_out    ;
    logic        ignored_tdo ;
    int unsigned retry_count ;

    scan_in = {addr, data, op} ;
    jtag_scan_dr(41, scan_in, scan_out);

    retry_count = 0            ;
    rsp_status  = DMI_RSP_BUSY ;
    while ((rsp_status == DMI_RSP_BUSY) && (retry_count < 20)) begin
        repeat (6) jtag_clock(1'b0, 1'b0, ignored_tdo);
        jtag_scan_dr(41, 41'h0, scan_out);
        rsp_data   = scan_out[33:2] ;
        rsp_status = scan_out[1:0]  ;
        retry_count++;
    end
    if (rsp_status != DMI_RSP_SUCCESS)
        $fatal(1, "[JTAG TEST] DMI addr=0x%02h failed with status=%0d",
               addr, rsp_status);
endtask

task automatic abstract_register_access(
    input  logic [15:0] regno        ,
    input  logic        write_access ,
    input  logic [31:0] write_data   ,
    output logic [31:0] read_data
);
    logic [31:0] abstractcs ;
    int unsigned poll_count ;

    read_data = 32'h0000_0000 ;
    if (write_access) dmi_write(DMI_ADDR_DATA0, write_data);

    dmi_write(DMI_ADDR_COMMAND,
              {(write_access) ? 16'h0023 : 16'h0022, regno});

    poll_count = 0             ;
    abstractcs = 32'h0000_1000 ;
    while ((abstractcs[12] == 1'b1) && (poll_count < 100)) begin
        dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
        poll_count++;
    end
    dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
    if ((abstractcs[12] != 1'b0) || (abstractcs[10:8] != CMDERR_NONE))
        $fatal(1, "[DMI TEST] Access Register 0x%04h failed, abstractcs=%08h state=%0d halted=%0b running=%0b unavailable=%0b haltreq=%0b",
               regno, abstractcs, u_soc.u_core.u_hart_debug_ctrl.debug_state_q,
               debug_halted, debug_running, u_soc.hart_reset_active, u_soc.dm_haltreq);

    if (!write_access) dmi_read(DMI_ADDR_DATA0, read_data);
endtask

task automatic abstract_register_expect_error(
    input logic [15:0]   regno          ,
    input logic          write_access   ,
    input debug_cmderr_e expected_error
);
    logic [31:0] abstractcs ;
    int unsigned poll_count ;

    if (write_access) dmi_write(DMI_ADDR_DATA0, 32'hA55A_C33C);

    dmi_write(DMI_ADDR_COMMAND,
              {(write_access) ? 16'h0023 : 16'h0022, regno});

    poll_count = 0             ;
    abstractcs = 32'h0000_1000 ;
    while ((abstractcs[12] == 1'b1) && (poll_count < 100)) begin
        dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
        poll_count++;
    end
    dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
    if ((abstractcs[12] != 1'b0) || (abstractcs[10:8] != expected_error))
        $fatal(1, {"[DMI TEST] Access Register 0x%04h error mismatch, ",
                   "abstractcs=%08h expected cmderr=%0d"},
               regno, abstractcs, expected_error);

    dmi_write(DMI_ADDR_ABSTRACTCS, 32'h0000_0700);
endtask

task automatic abstract_fpr_access(
    input  logic [15:0] regno        ,
    input  logic        write_access ,
    input  logic [63:0] write_data   ,
    output logic [63:0] read_data
);
    logic [31:0] abstractcs ;
    int unsigned poll_count ;

    read_data = 64'h0000_0000_0000_0000 ;
    if (write_access) begin
        dmi_write(DMI_ADDR_DATA0, write_data[31:0]);
    end

    dmi_write(DMI_ADDR_COMMAND,
              {(write_access) ? 16'h0023 : 16'h0022, regno});

    poll_count = 0             ;
    abstractcs = 32'h0000_1000 ;
    while ((abstractcs[12] == 1'b1) && (poll_count < 100)) begin
        dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
        poll_count++;
    end
    dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
    if ((abstractcs[12] != 1'b0) || (abstractcs[10:8] != CMDERR_NONE))
        $fatal(1, "[DMI TEST] Access FPR 0x%04h failed, abstractcs=%08h",
               regno, abstractcs);

    if (!write_access) begin
        dmi_read(DMI_ADDR_DATA0, read_data[31:0]);
    end
endtask

task automatic abstract_postexec(
    input debug_cmderr_e expected_error
);
    logic [31:0] abstractcs ;
    int unsigned poll_count ;

    dmi_write(DMI_ADDR_COMMAND, 32'h0024_0000);

    poll_count = 0             ;
    abstractcs = 32'h0000_1000 ;
    while ((abstractcs[12] == 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
        poll_count++;
    end
    dmi_read(DMI_ADDR_ABSTRACTCS, abstractcs);
    if ((abstractcs[12] != 1'b0) || (abstractcs[10:8] != expected_error))
        $fatal(1, "[DMI TEST] Program Buffer failed: abstractcs=%08h expected cmderr=%0d",
               abstractcs, expected_error);

    if (expected_error != CMDERR_NONE)
        dmi_write(DMI_ADDR_ABSTRACTCS, 32'h0000_0700);
endtask

int unsigned debug_retire_total ;

always_ff @(posedge clk, negedge rstn) begin : debug_retirement_counter
    if      (!rstn                     ) debug_retire_total <= 0                      ;
    else                                 debug_retire_total <= debug_retire_total + `CORE_RETIRE_COUNT(u_soc.u_core) ;
end

`ifndef FP_HALT_ROUNDS
    `define FP_HALT_ROUNDS 600
`endif

`ifdef DEBUG_FP_HALT_TEST

bit fh_fpu_busy_seen ;
always @(posedge clk)
    if ((u_soc.u_core.u_hart_debug_ctrl.i_haltreq) & ~(u_soc.u_core.u_hart_debug_ctrl.o_halted) & (u_soc.u_core.fpu_inflight))
        fh_fpu_busy_seen <= 1'b1 ;
`endif

initial begin : direct_dmi_driver
    logic [31:0] dmi_read_data        ;
    logic [31:0] saved_dpc            ;
    logic [31:0] ebreak_return_dpc    ;
    logic [31:0] dcsr_value           ;
    logic [31:0] dscratch_value       ;
    logic [31:0] saved_mscratch       ;
    logic [31:0] saved_gpr            ;
    logic [31:0] gpr_value            ;
    logic [31:0] saved_x5             ;
    logic [31:0] saved_x6             ;
    logic [31:0] progbuf_dpc          ;
    logic [31:0] trigger_dpc          ;
    logic [63:0] saved_fpr            ;
    logic [63:0] fpr_value            ;
    logic [31:0] sbcs_value           ;
    logic [31:0] sba_value            ;
    logic        saw_resumeack_clear  ;
    int unsigned poll_count           ;
    int unsigned retire_count         ;
    int unsigned startup_cycles       ;
    int unsigned reg_index            ;
    int unsigned step_retire_before   ;
    int unsigned ebreak_retire_before ;
    logic [40:0] jtag_scan_in         ;
    logic [40:0] jtag_scan_out        ;
    logic [31:0] jtag_rsp_data        ;
    logic [1:0]  jtag_rsp_status      ;

    dmi_req_addr   = '0            ;
    dmi_req_data   = 32'h0000_0000 ;
    dmi_req_op     = DMI_OP_NOP    ;
    dmi_req_valid  = 1'b0          ;
    dmi_rsp_ready  = 1'b1          ;
    jtag_bfm_tck   = 1'b0          ;
    jtag_bfm_trstn = 1'b0          ;
    jtag_bfm_tms   = 1'b1          ;
    jtag_bfm_tdi   = 1'b0          ;

    wait (rstn == 1'b1);
    repeat (2) @(posedge clk);
    jtag_bfm_trstn = 1'b1 ;

`ifdef DEBUG_DMI_INTEGRATION_TEST
    retire_count   = 0 ;
    startup_cycles = 0 ;
    while ((retire_count < 100) && (startup_cycles < 20000)) begin
        @(posedge clk);
        retire_count += `CORE_RETIRE_COUNT(u_soc.u_core) ;
        startup_cycles++;
    end
    if (retire_count < 100)
        $fatal(1, "[DMI TEST] program made no progress before halt injection");

    jtag_reset_tap();
    jtag_set_ir(5'h01);
    jtag_scan_dr(32, 41'h0, jtag_scan_out);
    if (jtag_scan_out[31:0] != 32'h1000_0001)
        $fatal(1, "[JTAG TEST] IDCODE mismatch: value=%08h", jtag_scan_out[31:0]);

    jtag_set_ir(5'h10);
    jtag_scan_dr(32, 41'h0, jtag_scan_out);
    if ((jtag_scan_out[3:0] != 4'd1) || (jtag_scan_out[9:4] != DEBUG_DMI_ADDR_WIDTH))
        $fatal(1, "[JTAG TEST] DTMCS mismatch: value=%08h", jtag_scan_out[31:0]);

    jtag_set_ir(5'h11);
    jtag_dmi_access(DMI_ADDR_DMCONTROL, 32'h0000_0001, DMI_OP_WRITE ,
                    jtag_rsp_data, jtag_rsp_status);
    jtag_dmi_access(DMI_ADDR_DMSTATUS, 32'h0000_0000, DMI_OP_READ ,
                    jtag_rsp_data, jtag_rsp_status);
    if ((jtag_rsp_data[3:0] != DEBUG_DM_VERSION_1_0) || (jtag_rsp_data[7] != 1'b1))
        $fatal(1, "[JTAG TEST] DMSTATUS mismatch through JTAG: value=%08h", jtag_rsp_data);

    @(negedge clk);
    dmi_req_addr  = DMI_ADDR_DMSTATUS                               ;
    dmi_req_data  = 32'h0000_0000                                   ;
    dmi_req_op    = DMI_OP_NOP                                      ;
    dmi_req_valid = 1'b1                                            ;
    jtag_scan_in  = {DMI_ADDR_DMSTATUS, 32'h0000_0000, DMI_OP_READ} ;
    jtag_scan_dr(41, jtag_scan_in, jtag_scan_out);
    repeat (8) @(posedge clk);
    jtag_scan_dr(41, jtag_scan_in, jtag_scan_out);

    jtag_set_ir(5'h10);
    jtag_scan_dr(32, 41'h0, jtag_scan_out);
    if (jtag_scan_out[11:10] != DMI_RSP_BUSY)
        $fatal(1, "[JTAG TEST] DTMCS did not report sticky BUSY: value=%08h",
               jtag_scan_out[31:0]);

    jtag_scan_in     = 41'h0 ;
    jtag_scan_in[16] = 1'b1  ;
    jtag_scan_dr(32, jtag_scan_in, jtag_scan_out);
    jtag_scan_dr(32, 41'h0, jtag_scan_out);
    if (jtag_scan_out[11:10] != DMI_RSP_SUCCESS)
        $fatal(1, "[JTAG TEST] dmireset did not clear sticky BUSY: value=%08h",
               jtag_scan_out[31:0]);

    @(negedge clk);
    dmi_req_valid = 1'b0 ;
    jtag_set_ir(5'h11);
    jtag_dmi_access(DMI_ADDR_DMSTATUS, 32'h0000_0000, DMI_OP_NOP ,
                    jtag_rsp_data, jtag_rsp_status);
    if ((jtag_rsp_data[3:0] != DEBUG_DM_VERSION_1_0) || (jtag_rsp_data[7] != 1'b1))
        $fatal(1, "[JTAG TEST] pending response was lost across dmireset: value=%08h",
               jtag_rsp_data);

    jtag_set_ir(5'h10);
    jtag_scan_in     = 41'h0 ;
    jtag_scan_in[17] = 1'b1  ;
    jtag_scan_dr(32, jtag_scan_in, jtag_scan_out);
    repeat (10) @(posedge clk);
    dmi_read(DMI_ADDR_DMCONTROL, dmi_read_data);
    if (dmi_read_data[0] != 1'b1)
        $fatal(1, "[JTAG TEST] dmihardreset cleared dmactive");

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] DMSTATUS never reported allhalted");

    dmi_read(DMI_ADDR_SBCS, sbcs_value);
    if ((sbcs_value[31:29] != 3'd1) || (sbcs_value[11:5] != 7'd32) ||
        (sbcs_value[4:0] != 5'b0_0111))
        $fatal(1, "[DMI TEST] unexpected SBA capabilities: sbcs=%08h", sbcs_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F000);
    dmi_write(DMI_ADDR_SBDATA0, 32'h1122_3344);
    sba_wait_idle(sbcs_value);
    if (sbcs_value[14:12] != SBERROR_NONE)
        $fatal(1, "[DMI TEST] SBA word write failed: sbcs=%08h", sbcs_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F000);
    sba_wait_idle(sbcs_value);
    dmi_read(DMI_ADDR_SBDATA0, sba_value);
    if (sba_value != 32'h1122_3344)
        $fatal(1, "[DMI TEST] SBA word read mismatch: value=%08h", sba_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0000_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F001);
    dmi_write(DMI_ADDR_SBDATA0, 32'h0000_00AA);
    sba_wait_idle(sbcs_value);
    dmi_write(DMI_ADDR_SBCS, 32'h0002_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F002);
    dmi_write(DMI_ADDR_SBDATA0, 32'h0000_BEEF);
    sba_wait_idle(sbcs_value);
    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F000);
    sba_wait_idle(sbcs_value);
    dmi_read(DMI_ADDR_SBDATA0, sba_value);
    if (sba_value != 32'hBEEF_AA44)
        $fatal(1, "[DMI TEST] SBA partial write mismatch: value=%08h", sba_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0005_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F008);
    dmi_write(DMI_ADDR_SBDATA0, 32'hCAFE_BABE);
    sba_wait_idle(sbcs_value);
    dmi_write(DMI_ADDR_SBDATA0, 32'h0BAD_F00D);
    sba_wait_idle(sbcs_value);
    dmi_read(DMI_ADDR_SBADDRESS0, sba_value);
    if (sba_value != 32'h807F_F010)
        $fatal(1, "[DMI TEST] SBA write auto-increment mismatch: address=%08h", sba_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0015_8000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F008);
    sba_wait_idle(sbcs_value);
    dmi_read(DMI_ADDR_SBDATA0, sba_value);
    if (sba_value != 32'hCAFE_BABE)
        $fatal(1, "[DMI TEST] SBA first pipelined read mismatch: value=%08h", sba_value);
    sba_wait_idle(sbcs_value);
    dmi_write(DMI_ADDR_SBCS, 32'h0005_0000);
    dmi_read(DMI_ADDR_SBDATA0, sba_value);
    if (sba_value != 32'h0BAD_F00D)
        $fatal(1, "[DMI TEST] SBA second pipelined read mismatch: value=%08h", sba_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0002_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_F001);
    dmi_write(DMI_ADDR_SBDATA0, 32'h0000_1234);
    dmi_read(DMI_ADDR_SBCS, sbcs_value);
    if (sbcs_value[14:12] != SBERROR_ALIGNMENT)
        $fatal(1, "[DMI TEST] SBA alignment error missing: sbcs=%08h", sbcs_value);
    dmi_write(DMI_ADDR_SBCS, 32'h0002_7000);
    dmi_read(DMI_ADDR_SBCS, sbcs_value);
    if (sbcs_value[14:12] != SBERROR_NONE)
        $fatal(1, "[DMI TEST] SBA alignment error did not clear: sbcs=%08h", sbcs_value);

    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h7000_0000);
    sba_wait_idle(sbcs_value);
    if (sbcs_value[14:12] != SBERROR_BAD_ADDR)
        $fatal(1, "[DMI TEST] SBA denied response was not reported: sbcs=%08h", sbcs_value);
    dmi_write(DMI_ADDR_SBCS, 32'h0004_7000);

    for (reg_index = 0; reg_index < 32; reg_index++) begin
        abstract_register_access(16'h1000 + reg_index, 1'b0,
                                 32'h0000_0000, saved_gpr);
        abstract_register_access(16'h1000 + reg_index, 1'b1,
                                 saved_gpr, dmi_read_data);
        abstract_register_access(16'h1000 + reg_index, 1'b0,
                                 32'h0000_0000, gpr_value);
        if (gpr_value != saved_gpr)
            $fatal(1, "[DMI TEST] x%0d readback mismatch: value=%08h expected=%08h",
                   reg_index, gpr_value, saved_gpr);
    end

    abstract_register_access(16'h1005, 1'b0, 32'h0000_0000, saved_x5);
    abstract_register_access(16'h1006, 1'b0, 32'h0000_0000, saved_x6);
    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0,
                             32'h0000_0000, progbuf_dpc);

    dmi_write(DMI_ADDR_PROGBUF0, 32'h02A0_0293);
    dmi_write(DMI_ADDR_PROGBUF1, 32'h0012_8313);
    dmi_write(DMI_ADDR_PROGBUF2, 32'h0000_0013);
    dmi_write(DMI_ADDR_PROGBUF3, 32'h0000_0013);
    dmi_write(DMI_ADDR_PROGBUF4, 32'h0000_0013);
    dmi_write(DMI_ADDR_PROGBUF5, 32'h0000_0013);
    dmi_write(DMI_ADDR_PROGBUF6, 32'h0000_0013);
    dmi_write(DMI_ADDR_PROGBUF7, 32'h0000_0013);
    abstract_postexec(CMDERR_NONE);

    abstract_register_access(16'h1005, 1'b0, 32'h0000_0000, gpr_value);
    if (gpr_value != 32'd42)
        $fatal(1, "[DMI TEST] Program Buffer x5 mismatch: value=%08h", gpr_value);
    abstract_register_access(16'h1006, 1'b0, 32'h0000_0000, gpr_value);
    if (gpr_value != 32'd43)
        $fatal(1, "[DMI TEST] Program Buffer x6 mismatch: value=%08h", gpr_value);
    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0,
                             32'h0000_0000, dmi_read_data);
    if (dmi_read_data != progbuf_dpc)
        $fatal(1, "[DMI TEST] Program Buffer changed DPC: value=%08h expected=%08h",
               dmi_read_data, progbuf_dpc);

    abstract_register_access(16'h1005, 1'b1, saved_x5, dmi_read_data);
    abstract_register_access(16'h1006, 1'b1, saved_x6, dmi_read_data);

    dmi_write(DMI_ADDR_PROGBUF0, 32'hFFFF_FFFF);
    abstract_postexec(CMDERR_EXCEPTION);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    dmi_write(DMI_ADDR_PROGBUF0, 32'h7B20_0073);
    abstract_postexec(CMDERR_NONE);
    repeat (20) @(posedge clk);
    dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
    if (dmi_read_data[11] != 1'b1)
        $fatal(1, "[DMI TEST] DRET did not return the hart to running state: dmstatus=%08h",
               dmi_read_data);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] post-DRET halt did not reach a precise boundary");

    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0, 32'h0000_0000, saved_dpc);
    if (saved_dpc != debug_dpc)
        $fatal(1, "[DMI TEST] abstract DPC mismatch: access=%08h core=%08h",
               saved_dpc, debug_dpc);

    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b0, 32'h0000_0000, dcsr_value);
    if ((dcsr_value[31:28] != DEBUG_DCSR_XDEBUGVER) ||
        (dcsr_value[8:6] != debug_cause) || (dcsr_value[1:0] != debug_prv))
        $fatal(1, "[DMI TEST] DCSR mismatch: value=%08h cause=%0d prv=%0d",
               dcsr_value, debug_cause, debug_prv);

    abstract_register_access({4'h0, DEBUG_CSR_DSCRATCH0}, 1'b1,
                             32'hD5C0_0001, dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_DSCRATCH0}, 1'b0,
                             32'h0000_0000, dscratch_value);
    if (dscratch_value != 32'hD5C0_0001)
        $fatal(1, "[DMI TEST] DSCRATCH0 readback mismatch: value=%08h",
               dscratch_value);

    abstract_register_access({4'h0, DEBUG_CSR_DSCRATCH1}, 1'b1,
                             32'hD5C1_0002, dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_DSCRATCH1}, 1'b0,
                             32'h0000_0000, dscratch_value);
    if (dscratch_value != 32'hD5C1_0002)
        $fatal(1, "[DMI TEST] DSCRATCH1 readback mismatch: value=%08h",
               dscratch_value);

    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b1,
                             saved_dpc, dmi_read_data);

    abstract_register_access(16'h0340, 1'b0, 32'h0000_0000, saved_mscratch);
    abstract_register_access(16'h0340, 1'b1, 32'hC5A0_0340, dmi_read_data);
    abstract_register_access(16'h0340, 1'b0, 32'h0000_0000, dmi_read_data);
    if (dmi_read_data != 32'hC5A0_0340)
        $fatal(1, "[DMI TEST] ordinary CSR MSCRATCH readback mismatch: value=%08h",
               dmi_read_data);
    abstract_register_access(16'h0340, 1'b1, saved_mscratch, dmi_read_data);

    abstract_register_expect_error(16'h07A5, 1'b0, CMDERR_NOT_SUPPORTED);
    abstract_register_expect_error(16'h0C00, 1'b1, CMDERR_NOT_SUPPORTED);

    for (reg_index = 0; reg_index < 32; reg_index++) begin
        abstract_fpr_access(16'h1020 + reg_index, 1'b0,
                            64'h0000_0000_0000_0000, saved_fpr);
        abstract_fpr_access(16'h1020 + reg_index, 1'b1,
                            saved_fpr, fpr_value);
        abstract_fpr_access(16'h1020 + reg_index, 1'b0,
                            64'h0000_0000_0000_0000, fpr_value);
        if (fpr_value != saved_fpr)
            $fatal(1, "[DMI TEST] f%0d readback mismatch: value=%016h expected=%016h",
                   reg_index, fpr_value, saved_fpr);
    end

    dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);
    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[17] != 1'b1) && (poll_count < 100)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[17] != 1'b1)
        $fatal(1, {"[DMI TEST] DMSTATUS never reported allresumeack: dmstatus=%08h ",
                   "halted=%0b running=%0b ack=%0b haltreq=%0b resumereq=%0b clear=%0b"},
               dmi_read_data, debug_halted, debug_running, debug_resumeack ,
               u_soc.dm_haltreq, u_soc.dm_resumereq, u_soc.dm_clear_resumeack);

    repeat (20) @(posedge clk);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] second halt never reached allhalted");

    saw_resumeack_clear = 1'b0 ;
    fork
        begin : monitor_second_resume_ack
            repeat (30) begin
                @(posedge clk);
                if      (debug_resumeack == 1'b0) saw_resumeack_clear = 1'b1 ;
            end
        end
        begin : request_second_resume
            dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);
        end
    join
    if (!saw_resumeack_clear)
        $fatal(1, "[DMI TEST] second resume did not clear the previous resumeack");

    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while (((dmi_read_data[17] != 1'b1) || (dmi_read_data[11] != 1'b1)) &&
           (poll_count < 100)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if ((dmi_read_data[17] != 1'b1) || (dmi_read_data[11] != 1'b1))
        $fatal(1, "[DMI TEST] second resume failed: dmstatus=%08h", dmi_read_data);

    repeat (20) @(posedge clk);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] pre-step halt never reached allhalted");

    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b0,
                             32'h0000_0000, dcsr_value);
    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b1,
                             dcsr_value | 32'h0000_0004, dmi_read_data);
    step_retire_before = debug_retire_total ;
    dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);
    repeat (50) @(posedge clk);

    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] single-step did not re-enter Debug Mode");
    if ((debug_retire_total - step_retire_before) != 1)
        $fatal(1, "[DMI TEST] single-step retired %0d instructions instead of one",
               debug_retire_total - step_retire_before);

    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b0,
                             32'h0000_0000, dcsr_value);
    if ((dcsr_value[8:6] != 3'd4) || (dcsr_value[2] != 1'b1))
        $fatal(1, "[DMI TEST] single-step DCSR mismatch: value=%08h", dcsr_value);

    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0,
                             32'h0000_0000, ebreak_return_dpc);

    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h807F_E000);
    dmi_write(DMI_ADDR_SBDATA0, 32'h0010_0073);
    sba_wait_idle(sbcs_value);
    if (sbcs_value[14:12] != SBERROR_NONE)
        $fatal(1, "[DMI TEST] EBREAK injection failed: sbcs=%08h", sbcs_value);

    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b1,
                             (dcsr_value & 32'hFFFF_FFFB) | 32'h0000_8000,
                             dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b1,
                             32'h807F_E000, dmi_read_data);

    ebreak_retire_before = debug_retire_total ;
    dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);
    repeat (50) @(posedge clk);

    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] EBREAK did not enter Debug Mode");
    if ((debug_retire_total - ebreak_retire_before) != 0)
        $fatal(1, "[DMI TEST] EBREAK retired %0d instructions before Debug entry",
               debug_retire_total - ebreak_retire_before);

    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0,
                             32'h0000_0000, dmi_read_data);
    if (dmi_read_data != 32'h807F_E000)
        $fatal(1, "[DMI TEST] EBREAK DPC mismatch: value=%08h", dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b0,
                             32'h0000_0000, dcsr_value);
    if ((dcsr_value[8:6] != 3'd1) || (dcsr_value[15] != 1'b1))
        $fatal(1, "[DMI TEST] EBREAK DCSR mismatch: value=%08h", dcsr_value);

    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b1,
                             ebreak_return_dpc, dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b1,
                             dcsr_value & 32'hFFFF_7FFB, dmi_read_data);

    trigger_dpc = ebreak_return_dpc ;
    abstract_register_access({4'h0, DEBUG_CSR_TDATA2}, 1'b1,
                             trigger_dpc, dmi_read_data);
    abstract_register_access({4'h0, DEBUG_CSR_TDATA1}, 1'b1,
                             32'h2800_1044, dmi_read_data);
    ebreak_retire_before = debug_retire_total ;
    dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);

    repeat (50) @(posedge clk);

    poll_count    = 0     ;
    dmi_read_data = 32'h0 ;
    while ((dmi_read_data[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmi_read_data);
        poll_count++;
    end
    if (dmi_read_data[9] != 1'b1)
        $fatal(1, "[DMI TEST] execute trigger did not enter Debug Mode");
    if ((debug_retire_total - ebreak_retire_before) != 0)
        $fatal(1, "[DMI TEST] execute trigger allowed %0d retirement(s)",
               debug_retire_total - ebreak_retire_before);
    abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0,
                             32'h0000_0000, dmi_read_data);
    if (dmi_read_data != trigger_dpc)
        $fatal(1, "[DMI TEST] execute trigger DPC mismatch: value=%08h expected=%08h",
               dmi_read_data, trigger_dpc);
    abstract_register_access({4'h0, DEBUG_CSR_DCSR}, 1'b0,
                             32'h0000_0000, dcsr_value);
    if (dcsr_value[8:6] != 3'd2)
        $fatal(1, "[DMI TEST] execute trigger cause mismatch: dcsr=%08h", dcsr_value);
    abstract_register_access({4'h0, DEBUG_CSR_TDATA1}, 1'b1,
                             32'h0000_0000, dmi_read_data);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);

    $display("[DMI TEST] PASS: JTAG DTM/CDC, halt/resume/step/EBREAK/DRET, Program Buffer, execute trigger, GPR/FPR/CSR access, and 8/16/32-bit SBA passed at dpc=0x%08h cause=%0d prv=%0d",
             debug_dpc, debug_cause, debug_prv);
`endif
`ifdef DEBUG_FP_HALT_TEST

    begin : fp_halt_test
        logic [31:0] fh_dpc      ;
        logic [31:0] fh_flags    ;
        logic [31:0] fh_loop     ;
        logic [31:0] fh_dmstatus ;
        logic [4:0]  fh_expect   ;
        int          fh_off      ;
        int unsigned fh_round    ;
        int unsigned fh_poll     ;
        int unsigned fh_errors   ;
        int unsigned fh_inside   ;
        int unsigned fh_outside  ;
        int unsigned fh_fpu_wait ;
        int unsigned fh_hits [16];
        string       fh_hist     ;

        fh_errors  = 0 ;
        fh_inside  = 0 ;
        fh_outside = 0 ;
        fh_fpu_wait = 0 ;
        foreach (fh_hits[i]) fh_hits[i] = 0 ;

        repeat (3000) @(posedge clk);
        dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
        for (fh_round = 0; fh_round < `FP_HALT_ROUNDS; fh_round++) begin
            repeat (fh_round % 293) @(posedge clk);
            fh_fpu_busy_seen = 1'b0 ;
            dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
            fh_poll     = 0 ;
            fh_dmstatus = 0 ;
            while ((fh_dmstatus[9] != 1'b1) && (fh_poll < 2000)) begin
                dmi_read(DMI_ADDR_DMSTATUS, fh_dmstatus);
                fh_poll++;
            end
            if (fh_dmstatus[9] != 1'b1)
                $fatal(1, "[FP HALT] round %0d: the hart never halted", fh_round);
            if (fh_fpu_busy_seen) fh_fpu_wait++;

            abstract_register_access({4'h0, DEBUG_CSR_DPC}, 1'b0, 32'h0000_0000, fh_dpc  );
            abstract_register_access(16'h0001             , 1'b0, 32'h0000_0000, fh_flags);
            abstract_register_access(16'h1000 + 16'd31    , 1'b0, 32'h0000_0000, fh_loop );
            fh_off = int'(fh_dpc) - int'(fh_loop) ;
            if ((fh_loop != 32'h0) && (fh_off >= 0) && (fh_off <= 60) && ((fh_off % 4) == 0)) begin
                fh_inside++;
                fh_hits[fh_off / 4]++;
                if      (fh_off ==  0) fh_expect = (fh_flags[4:0] == 5'h00) ? 5'h00 : 5'h1F ;
                else if (fh_off <=  4) fh_expect = 5'h00 ;
                else if (fh_off <= 16) fh_expect = 5'h01 ;
                else if (fh_off <= 24) fh_expect = 5'h11 ;
                else if (fh_off <= 32) fh_expect = 5'h19 ;
                else if (fh_off <= 40) fh_expect = 5'h1D ;
                else                   fh_expect = 5'h1F ;
                if (fh_flags[4:0] != fh_expect) begin
                    fh_errors++;
                    $display("[FP HALT] ERROR round %0d: dpc = loop + %0d, fflags = %02h, expected %02h",
                             fh_round, fh_off, fh_flags[4:0], fh_expect);
                end
            end
            else fh_outside++;

            dmi_write(DMI_ADDR_DMCONTROL, 32'h4000_0001);
            fh_poll     = 0 ;
            fh_dmstatus = 0 ;
            while ((fh_dmstatus[17] != 1'b1) && (fh_poll < 200)) begin
                dmi_read(DMI_ADDR_DMSTATUS, fh_dmstatus);
                fh_poll++;
            end
            if (fh_dmstatus[17] != 1'b1)
                $fatal(1, "[FP HALT] round %0d: no resume acknowledgement", fh_round);
        end

        fh_hist = "" ;
        foreach (fh_hits[i]) fh_hist = {fh_hist, $sformatf(" +%0d:%0d", 4 * i, fh_hits[i])} ;
        $display("[FP HALT] %0d rounds: %0d halts inside the loop, %0d outside, %0d waited for an older FP instruction; halts per offset:%s",
                 `FP_HALT_ROUNDS, fh_inside, fh_outside, fh_fpu_wait, fh_hist);

        if (fh_fpu_wait == 0)
            $fatal(1, "[FP HALT] FAIL: no halt waited for an FP instruction, so nothing was tested");
        if (fh_errors != 0)
            $fatal(1, "[FP HALT] FAIL: %0d rounds read flags that do not match dpc", fh_errors);
        $display("[FP HALT] PASS: fflags matched dpc in all %0d halts inside the loop; the program now runs to its end for the scoreboard", fh_inside);
    end
`endif
end

`ifdef DEBUG_RESET_INTEGRATION_TEST

initial begin : debug_reset_integration_test
    logic [31:0] dmstatus_value ;
    logic [63:0] mtime_before   ;
    int unsigned poll_count     ;
    int unsigned retire_before  ;
    logic [31:0] sysctl_value   ;
    logic [31:0] watchdog_count_a   ;
    logic [31:0] watchdog_count_b   ;
    logic [63:0] mtime_a        ;
    logic [63:0] mtime_b        ;

    wait (rstn == 1'b1);
    wait ((runtime_trace_pkg::sb_pass == 924) && (runtime_trace_pkg::sb_fail == 0));
    repeat (10) @(posedge clk);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);

    sba_write32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_CTRL_OFFSET, 32'h0000_0005);
    mtime_a = soc_mtime ;
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_COUNT_OFFSET, watchdog_count_a);
    repeat (50) @(posedge clk);
    mtime_b = soc_mtime ;
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_COUNT_OFFSET, watchdog_count_b);
    if ((mtime_b <= mtime_a) || (watchdog_count_b <= watchdog_count_a))
        $fatal(1, "[SYSCTL FREEZE] mtime %0d -> %0d, watchdog count %0d -> %0d: both must count while the hart runs", mtime_a, mtime_b, watchdog_count_a, watchdog_count_b);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count     = 0     ;
    dmstatus_value = 32'h0 ;
    while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
        poll_count++;
    end
    if (dmstatus_value[9] != 1'b1)
        $fatal(1, "[RESET TEST] pre-reset halt never reached allhalted: state=%0d haltreq=%0b quiescent=%0b next_pc_valid=%0b fetch_idle=%0b fetch_empty=%0b lsu_drained=%0b",
               u_soc.u_core.u_hart_debug_ctrl.debug_state_q, u_soc.hart_haltreq,
               u_soc.u_core.debug_core_quiescent, u_soc.u_core.debug_next_pc_valid,
               u_soc.u_core.debug_fetch_idle, u_soc.u_core.fetch_queue_empty,
               u_soc.u_core.lsu_drained);

    mtime_a = soc_mtime ;
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_COUNT_OFFSET, watchdog_count_a);
    repeat (200) @(posedge clk);
    mtime_b = soc_mtime ;
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_COUNT_OFFSET, watchdog_count_b);
    if ((mtime_b != mtime_a) || (watchdog_count_b != watchdog_count_a))
        $fatal(1, "[SYSCTL FREEZE] mtime %0d -> %0d, watchdog count %0d -> %0d: both must stand still while the hart is halted", mtime_a, mtime_b, watchdog_count_a, watchdog_count_b);
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_RESET_CAUSE_OFFSET, sysctl_value);
    if (sysctl_value != 32'h0000_0001)
        $fatal(1, "[SYSCTL CAUSE] RESET_CAUSE after power on = %08h, expected 00000001 (POR)", sysctl_value);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h1000_0001);
    mtime_before  = soc_mtime          ;
    retire_before = debug_retire_total ;
    dmi_write(DMI_ADDR_DMCONTROL, 32'h2000_0009);
    repeat (3) @(posedge clk);

    if (!debug_hartreset || !debug_dmactive || u_soc.core_rstn || !u_soc.soc_rstn)
        $fatal(1, {"[RESET TEST] hartreset scope mismatch: hartreset=%0b dmactive=%0b ",
                   "core_rstn=%0b soc_rstn=%0b"}, debug_hartreset, debug_dmactive ,
               u_soc.core_rstn, u_soc.soc_rstn);
    dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
    if (!dmstatus_value[13])
        $fatal(1, "[RESET TEST] hart was not reported unavailable during hartreset");

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    poll_count     = 0     ;
    dmstatus_value = 32'h0 ;
    while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
        poll_count++;
    end
    if (dmstatus_value[9] != 1'b1)
        $fatal(1, "[RESET TEST] hartreset release did not halt the restarted hart");
    if (debug_retire_total != retire_before)
        $fatal(1, "[RESET TEST] halt-on-reset allowed %0d retirement(s)",
               debug_retire_total - retire_before);
    if (debug_dpc != `PROG_START_ADDR)
        $fatal(1, "[RESET TEST] hartreset DPC=%08h expected reset vector=%08h",
               debug_dpc, `PROG_START_ADDR);
    if (soc_mtime < mtime_before)
        $fatal(1, "[RESET TEST] hartreset incorrectly reset the platform timer");
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_RESET_CAUSE_OFFSET, sysctl_value);
    if (sysctl_value != 32'h0000_0001)
        $fatal(1, "[SYSCTL CAUSE] RESET_CAUSE after a hartreset = %08h, expected 00000001: a hartreset is not recorded", sysctl_value);
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_CTRL_OFFSET, sysctl_value);
    if (sysctl_value != 32'h0000_0005)
        $fatal(1, "[SYSCTL CAUSE] WDOG_CTRL after a hartreset = %08h, expected 00000005: a hartreset does not reset the SoC", sysctl_value);

    mtime_before  = soc_mtime          ;
    retire_before = debug_retire_total ;
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_000B);
    repeat (3) @(posedge clk);

    if (!debug_ndmreset || !debug_dmactive || u_soc.core_rstn || u_soc.soc_rstn)
        $fatal(1, {"[RESET TEST] ndmreset scope mismatch: ndmreset=%0b dmactive=%0b ",
                   "core_rstn=%0b soc_rstn=%0b"}, debug_ndmreset, debug_dmactive ,
               u_soc.core_rstn, u_soc.soc_rstn);
    dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
    if (!dmstatus_value[13])
        $fatal(1, "[RESET TEST] hart was not reported unavailable during ndmreset");

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    poll_count     = 0     ;
    dmstatus_value = 32'h0 ;
    while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin
        dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
        poll_count++;
    end
    if (dmstatus_value[9] != 1'b1)
        $fatal(1, "[RESET TEST] ndmreset release did not halt the restarted hart");
    if (debug_retire_total != retire_before)
        $fatal(1, "[RESET TEST] ndmreset halt-on-reset allowed %0d retirement(s)",
               debug_retire_total - retire_before);
    if (soc_mtime >= mtime_before)
        $fatal(1, "[RESET TEST] ndmreset did not reset the platform timer");

    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_RESET_CAUSE_OFFSET, sysctl_value);
    if (sysctl_value != 32'h0000_0005)
        $fatal(1, "[SYSCTL CAUSE] RESET_CAUSE after the ndmreset = %08h, expected 00000005 (POR and NDM)", sysctl_value);
    sba_read32(`SOC_SYSCTL_BASE_ADDR + `SYSCTL_WDOG_CTRL_OFFSET, sysctl_value);
    if (sysctl_value != 32'h0000_0000)
        $fatal(1, "[SYSCTL CAUSE] WDOG_CTRL after the ndmreset = %08h, expected 0: the SoC reset switches the watchdog off", sysctl_value);

    dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
    if (!dmstatus_value[18] || !dmstatus_value[5])
        $fatal(1, "[RESET TEST] reset status/capability mismatch: dmstatus=%08h",
               dmstatus_value);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h1000_0005);

    $display("[SYSCTL TEST] PASS: mtime and the watchdog count stand still while halted, RESET_CAUSE records POR and NDM only, a hartreset is not recorded");
    $display("[RESET TEST] PASS: hartreset, ndmreset, havereset, and halt-on-reset");
    scoreboard_report_all();
    bus_error_report();
    $finish;
end
`endif

`ifdef DEBUG_RESET_WIDTH_TEST

int unsigned rw_low_clocks = 0 ;
bit          rw_count_on   = 1'b0 ;
always @(posedge clk) if (rw_count_on && !u_soc.core_rstn) rw_low_clocks++ ;

initial begin : debug_reset_width_test
    logic [31:0] dmstatus_value ;
    int unsigned poll_count     ;
    int unsigned retire_before  ;
    int unsigned hold           ;
    int unsigned widths [4]     ;

    wait (rstn == 1'b1);
    wait ((runtime_trace_pkg::sb_pass == 924) && (runtime_trace_pkg::sb_fail == 0));
    repeat (10) @(posedge clk);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    poll_count = 0; dmstatus_value = 32'h0;
    while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value); poll_count++; end
    if (dmstatus_value[9] != 1'b1) $fatal(1, "[RESET WIDTH TEST] pre-reset halt never reached allhalted");

    for (int k = 0; k < 4; k++) begin
        hold = (k == 0) ? 0 : (k == 1) ? 10 : (k == 2) ? 100 : 1000 ;
        dmi_write(DMI_ADDR_DMCONTROL, 32'h1000_0001);
        retire_before = debug_retire_total ;
        rw_low_clocks = 0 ; rw_count_on = 1'b1 ;
        dmi_write(DMI_ADDR_DMCONTROL, 32'h2000_0009);
        repeat (hold) @(posedge clk);
        dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
        poll_count = 0; dmstatus_value = 32'h0;
        while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value); poll_count++; end
        rw_count_on = 1'b0 ;
        widths[k] = rw_low_clocks ;
        if (dmstatus_value[9] != 1'b1) $fatal(1, "[RESET WIDTH TEST] pulse %0d (hold %0d): the restarted hart did not halt", k, hold);
        if (debug_retire_total != retire_before) $fatal(1, "[RESET WIDTH TEST] pulse %0d (hold %0d): %0d instruction(s) retired between reset and halt", k, hold, debug_retire_total - retire_before);
        if (debug_dpc != `PROG_START_ADDR) $fatal(1, "[RESET WIDTH TEST] pulse %0d: DPC=%08h expected the reset vector %08h", k, debug_dpc, `PROG_START_ADDR);
        if (rw_low_clocks == 0) $fatal(1, "[RESET WIDTH TEST] pulse %0d: core_rstn never went low", k);
        dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);
        if (!dmstatus_value[18] || !dmstatus_value[19]) $fatal(1, "[RESET WIDTH TEST] pulse %0d: havereset not set: dmstatus=%08h", k, dmstatus_value);
    end
    $display("[RESET WIDTH TEST] core_rstn low for %0d, %0d, %0d and %0d clocks (the first is the shortest pulse the DM can make)", widths[0], widths[1], widths[2], widths[3]);
    $display("[RESET WIDTH TEST] PASS: halt at the reset vector with no retirement after each of 4 hartreset widths");
    scoreboard_report_all();
    bus_error_report();
    $finish;
end
`endif

`ifdef DEBUG_ROM_FETCH_CHECK

int unsigned rom_fetch_small = 0, rom_fetch_line = 0, ram_fetch_line = 0, ram_fetch_small = 0;
always @(posedge clk) begin
    if (rstn && u_soc.mst_a_valid[u_soc.MST_IFETCH] && u_soc.mst_a_ready[u_soc.MST_IFETCH] && (u_soc.mst_a[u_soc.MST_IFETCH].opcode == 3'd4)) begin
        if ((u_soc.mst_a[u_soc.MST_IFETCH].address & ~`SOC_BOOT_ROM_ADDR_MASK) == `SOC_BOOT_ROM_BASE_ADDR) begin
            if (u_soc.mst_a[u_soc.MST_IFETCH].size >= 4) rom_fetch_line++; else rom_fetch_small++;
        end else begin
            if (u_soc.mst_a[u_soc.MST_IFETCH].size >= 4) ram_fetch_line++; else ram_fetch_small++;
        end
    end
end
final begin
    $display("ROM-FETCH-CHECK rom_word_fetches=%0d rom_line_refills=%0d ram_line_refills=%0d ram_word_fetches=%0d : %s", rom_fetch_small, rom_fetch_line, ram_fetch_line, ram_fetch_small,
             ((rom_fetch_small > 0) && (rom_fetch_line == 0)) ? "PASS (ROM fetch bypasses the I-cache)" : "FAIL");
end
`endif

`ifdef DEBUG_PLATFORM_SBA_TEST

initial begin : debug_platform_sba_test
    logic [31:0] v1, v2, v3, sbcs_v, st_v;
    logic [63:0] m0, m1;
    int unsigned polls, n_chk, n_err;
    n_chk = 0; n_err = 0;
    wait (rstn == 1'b1);
    repeat (40000) @(posedge clk);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);

    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1840_BFF8); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    st_v = sbcs_v;
    n_chk++; if (sbcs_v[14:12] != 3'd0) begin n_err++; $display("[PLAT FAIL] A2-033 SBA read of MTIME while running: sberror=%0d", sbcs_v[14:12]); end
    repeat (200) @(posedge clk);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1840_BFF8); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    n_chk++; if (!((v1 != 0) && (v2 > v1))) begin n_err++; $display("[PLAT FAIL] A2-033 MTIME read twice through SBA while running must advance: %0d then %0d", v1, v2); end
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1800_1000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1800_1000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    n_chk++; if (!(v1[3] && v2[3])) begin n_err++; $display("[PLAT FAIL] A1-064 pending read must show TIMER0 (ID 3) pending and a read has no side effect: %08h %08h", v1, v2); end
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1800_2000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1800_1000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    n_chk++; if (!(v1[3] && v2[3])) begin n_err++; $display("[PLAT FAIL] A1-064 enable read has no side effect: enable=%08h pending=%08h", v1, v2); end

    dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
    polls = 0; v1 = 0;
    while ((v1[9] != 1'b1) && (polls < 2000)) begin dmi_read(DMI_ADDR_DMSTATUS, v1); polls++; end
    if (v1[9] != 1'b1) $fatal(1, "[PLAT TEST] hart did not halt");
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);

    m0 = soc_mtime; repeat (3000) @(posedge clk); m1 = soc_mtime;
    n_chk++; if (!(m1 > m0)) begin n_err++; $display("[PLAT FAIL] A2-014 MTIME did not advance during 3000 halted cycles: %0d -> %0d", m0, m1); end
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1840_BFF8); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    repeat (300) @(posedge clk);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1840_BFF8); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    n_chk++; if (!((sbcs_v[14:12] == 0) && (v2 > v1))) begin n_err++; $display("[PLAT FAIL] A2-014/A2-033 SBA MTIME reads while halted: %0d then %0d sberror=%0d", v1, v2, sbcs_v[14:12]); end

    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1820_0004); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1820_0004); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h1800_1000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v3);
    n_chk++; if (!((v1 == 32'd3) && (v2 == 32'd0) && (v3[3] == 1'b0))) begin n_err++; $display("[PLAT FAIL] A1-064 SBA claim: first=%0d (want 3) second=%0d (want 0) pending=%08h (bit 3 want 0)", v1, v2, v3); end
    $display("[PLAT INFO] A1-064 SBA read of the PLIC claim register DID claim the interrupt (side effect), as a CPU read does");

    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8205_0000); dmi_write(DMI_ADDR_SBDATA0, 32'hA5A5_0080); sba_wait_idle(sbcs_v);
    n_chk++; if (sbcs_v[14:12] != 0) begin n_err++; $display("[PLAT FAIL] A4-080 SBA alias write sberror=%0d", sbcs_v[14:12]); end
    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8205_0000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0000); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v3);
    n_chk++; if (v2 != 32'hA5A5_0080) begin n_err++; $display("[PLAT FAIL] A4-080 alias read-back %08h", v2); end
    $display("[PLAT INFO] A4-080 primary before alias write=%08h, alias reads %08h, primary after=%08h (%s)", v1, v2, v3, (v3 == v1) ? "stale cached value survives: documented incoherence" : "primary shows the alias data: no incoherence in this case");
    n_chk++; if (v3 != v1) begin n_err++; $display("[PLAT FAIL] A4-080 expected the cached primary line to stay stale"); end

    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0100); dmi_write(DMI_ADDR_SBDATA0, 32'h1111_0074); sba_wait_idle(sbcs_v);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0110); dmi_write(DMI_ADDR_SBDATA0, 32'h2222_0074); sba_wait_idle(sbcs_v);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0120); dmi_write(DMI_ADDR_SBDATA0, 32'h3333_0074);
    dmi_write(DMI_ADDR_SBCS, 32'h0000_0000); dmi_read(DMI_ADDR_SBCS, sbcs_v);
    sba_wait_idle(sbcs_v);
    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0130); dmi_write(DMI_ADDR_SBDATA0, 32'h4444_0074); sba_wait_idle(sbcs_v);
    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8205_0100); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8205_0110); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v2);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8205_0120); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v3);
    n_chk++; if (!((v1 == 32'h1111_0074) && (v2 == 32'h2222_0074) && (v3 == 32'h3333_0074))) begin n_err++; $display("[PLAT FAIL] A4-074 sequential SBA writes in RAM: %08h %08h %08h", v1, v2, v3); end

    dmi_write(DMI_ADDR_SBCS, 32'h0004_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0200); dmi_write(DMI_ADDR_SBDATA0, 32'hC0FF_EE82);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_000B);
    repeat (3) @(posedge clk);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    polls = 0; v1 = 0;
    while ((v1[9] != 1'b1) && (polls < 4000)) begin dmi_read(DMI_ADDR_DMSTATUS, v1); polls++; end
    n_chk++; if (v1[9] != 1'b1) begin n_err++; $display("[PLAT FAIL] A4-082 hart not halted after ndmreset"); end
    dmi_write(DMI_ADDR_SBCS, 32'h0014_0000);
    dmi_write(DMI_ADDR_SBADDRESS0, 32'h8005_0200); sba_wait_idle(sbcs_v); dmi_read(DMI_ADDR_SBDATA0, v1);
    n_chk++; if (v1 != 32'hC0FF_EE82) begin n_err++; $display("[PLAT FAIL] A4-082 data written by SBA just before ndmreset: read back %08h", v1); end

    $display("PLAT-SBA checks=%0d errors=%0d", n_chk, n_err);
    if (n_err == 0) $display("PLAT-SBA RESULT : ALL PASS (%0d checks)", n_chk);
    else            $display("PLAT-SBA RESULT : FAIL (%0d errors)", n_err);
    $finish;
end
`endif

`ifdef DEBUG_RESET_RELEASE_TEST

int unsigned release_window_clocks = 0 ;
int unsigned release_violations    = 0 ;

always @(negedge clk) begin : release_window_monitor
    if (u_soc.dm_dmactive && !u_soc.core_rstn) begin
        if (!u_soc.hart_reset_active                 ) release_window_clocks++ ;
        if (!u_soc.u_debug_module.i_hart_unavailable) release_violations++    ;
    end
end

initial begin : debug_reset_release_test
    logic [31:0] dmstatus_value ;
    logic [31:0] gpr_value      ;
    int unsigned poll_count     ;
    int unsigned round          ;
    logic [1:0] boot_mode_first ;
    logic [1:0] boot_mode_seen  ;

    wait (rstn == 1'b1);
    wait ((runtime_trace_pkg::sb_pass == 924) && (runtime_trace_pkg::sb_fail == 0));
    repeat (10) @(posedge clk);

    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    boot_mode_first = u_soc.u_gpio.u_gpio.boot_mode_q ;
    if (boot_mode_first != 2'(`BOOT_MODE)) $fatal(1, "[RELEASE TEST] BOOT_MODE register %0d, pins were %0d at the first reset", boot_mode_first, 2'(`BOOT_MODE));
    tb_boot_mode = ~2'(`BOOT_MODE) ;
    for (round = 0; round < 2; round++) begin

        dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
        poll_count = 0; dmstatus_value = 32'h0;
        while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value); poll_count++; end
        if (dmstatus_value[9] != 1'b1) $fatal(1, "[RELEASE TEST] round %0d: hart did not halt", round);

        dmi_write(DMI_ADDR_DMCONTROL, (round == 0) ? 32'hA000_0001 : 32'h8000_0003);
        repeat (4) @(posedge clk);
        dmi_write(DMI_ADDR_DMCONTROL, 32'h8000_0001);
        dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value);

        poll_count = 0; dmstatus_value = 32'h0;
        while ((dmstatus_value[9] != 1'b1) && (poll_count < 2000)) begin dmi_read(DMI_ADDR_DMSTATUS, dmstatus_value); poll_count++; end
        if (dmstatus_value[9] != 1'b1) $fatal(1, "[RELEASE TEST] round %0d: hart did not come back halted", round);
        abstract_register_access(16'h1005, 1'b0, 32'h0, gpr_value);
        dmi_write(DMI_ADDR_DMCONTROL, 32'h1000_0001);

        boot_mode_seen = u_soc.u_gpio.u_gpio.boot_mode_q ;
        if (round == 0) begin
            if (boot_mode_seen != boot_mode_first) $fatal(1, "[RELEASE TEST] hartreset re-captured BOOT_MODE: %0d, was %0d", boot_mode_seen, boot_mode_first);
            $display("[RELEASE TEST] hartreset: BOOT_MODE stays %0d with the pins at %0d", boot_mode_seen, tb_boot_mode);
        end
        else begin
            if (boot_mode_seen != tb_boot_mode) $fatal(1, "[RELEASE TEST] ndmreset did not re-capture BOOT_MODE: %0d, pins are %0d", boot_mode_seen, tb_boot_mode);
            $display("[RELEASE TEST] ndmreset: BOOT_MODE re-captured as %0d (pins %0d)", boot_mode_seen, tb_boot_mode);
        end
    end

    if (release_window_clocks == 0)
        $fatal(1, "[RELEASE TEST] the release window never occurred: nothing was tested");
    if (release_violations != 0)
        $fatal(1, "[RELEASE TEST] the debug module saw an available hart for %0d clock(s) of the %0d with core_rstn low after a release",
               release_violations, release_window_clocks);
    $display("[RELEASE TEST] PASS: debug module saw the hart unavailable for all %0d clocks of the release window", release_window_clocks);
    scoreboard_report_all();
    bus_error_report();
    $finish;
end
`endif

`ifdef DEBUG_RESET_SWEEP

`ifndef SWEEP_WAIT
    `define SWEEP_WAIT 40000
`endif
`ifndef SWEEP_LAST
    `define SWEEP_LAST 40
`endif
`ifndef SWEEP_LOADS
    `define SWEEP_LOADS 4
`endif
`ifndef SWEEP_FIRST_KIND
    `define SWEEP_FIRST_KIND 0
`endif
`ifndef SWEEP_LAST_KIND
    `define SWEEP_LAST_KIND 2
`endif

int unsigned sweep_rounds        = 0 ;
int unsigned sweep_stale_i       = 0 ;
int unsigned sweep_stale_d       = 0 ;
int unsigned sweep_wrong_i       = 0 ;
int unsigned sweep_wrong_d       = 0 ;
int unsigned sweep_i_checked     = 0 ;
int unsigned sweep_d_checked     = 0 ;
int unsigned sweep_d_ram_loads   = 0 ;
int unsigned sweep_d_requests    = 0 ;
int unsigned sweep_d_responses   = 0 ;
int unsigned sweep_hit_i [16]    ;
int unsigned sweep_hit_d [16]    ;

logic [31:0] sweep_i_addr_q [$] ;
logic [31:0] sweep_d_addr_q [$] ;
logic [3:0]  sweep_d_bmsk_q [$] ;
logic        sweep_d_wren_q [$] ;
logic [31:0] sweep_d_want_q [$] ;
logic [31:0] sweep_shadow [int unsigned] ;

function automatic logic [31:0] sweep_ram_word(input logic [31:0] addr);
    logic [31:0] offset ;
    offset = {addr[31:2], 2'b00} & ((2**`RAM_ADDR_WIDTH) - 1) ;
    return {u_soc.u_ram.u_ram.mem[offset + 3], u_soc.u_ram.u_ram.mem[offset + 2], u_soc.u_ram.u_ram.mem[offset + 1], u_soc.u_ram.u_ram.mem[offset]} ;
endfunction

function automatic logic [31:0] sweep_word(input logic [31:0] addr);
    if (sweep_shadow.exists(addr[31:2])) return sweep_shadow[addr[31:2]] ;
    else                                 return sweep_ram_word(addr)     ;
endfunction

initial begin
    for (int s = 0; s < 16; s++) begin sweep_hit_i[s] = 0; sweep_hit_d[s] = 0; end
end

int unsigned sweep_hit_div = 0, sweep_hit_fpu = 0, sweep_hit_csr = 0;
int unsigned sweep_csr_age = 1000;
always @(posedge clk) begin if (u_soc.u_core.csr_wren_active) sweep_csr_age <= 0; else if (sweep_csr_age < 1000) sweep_csr_age <= sweep_csr_age + 1; end
always @(negedge u_soc.core_rstn) begin : sweep_state_at_reset
    if (!u_soc.u_core.div_idle) sweep_hit_div++ ;
    if (u_soc.u_core.fpu_busy) sweep_hit_fpu++ ;
    if (sweep_csr_age <= 12) sweep_hit_csr++ ;
    sweep_hit_i[u_soc.g_icache.u_icache.curr_state]++ ;
    sweep_hit_d[u_soc.g_dcache.u_dcache.curr_state]++ ;
end

always @(posedge clk) begin : sweep_response_checker
    logic [31:0] addr_v ;
    logic [31:0] want_v ;
    logic [31:0] word_v ;
    logic [3:0]  bmsk_v ;
    logic        wren_v ;
    if (!u_soc.core_rstn) begin
        sweep_i_addr_q.delete() ;
        sweep_d_addr_q.delete() ;
        sweep_d_bmsk_q.delete() ;
        sweep_d_wren_q.delete() ;
        sweep_d_want_q.delete() ;
    end
    else begin

        if (u_soc.imem_core_valid && u_soc.core_imem_ready) begin
            if (sweep_i_addr_q.size() == 0) begin
                sweep_stale_i++ ;
                $display("[RESET SWEEP] t=%0t instruction response 0x%08h with no request outstanding", $time, u_soc.imem_core_data);
            end
            else begin
                addr_v = sweep_i_addr_q.pop_front() ;
                sweep_i_checked++ ;
                if ((!u_soc.ifetch_err) && (u_soc.imem_core_data !== sweep_ram_word(addr_v))) begin
                    sweep_wrong_i++ ;
                    $display("[RESET SWEEP] t=%0t fetch of 0x%08h answered 0x%08h, the RAM image has 0x%08h", $time, addr_v, u_soc.imem_core_data, sweep_ram_word(addr_v));
                end
            end
        end
        if (u_soc.core_imem_valid && u_soc.imem_core_ready) sweep_i_addr_q.push_back(u_soc.core_imem_addr) ;

        if (u_soc.lsu_core_valid && u_soc.core_lsu_ready) begin
            sweep_d_responses++ ;
            if (sweep_d_addr_q.size() == 0) begin
                sweep_stale_d++ ;
                $display("[RESET SWEEP] t=%0t data response 0x%08h with no request outstanding", $time, u_soc.lsu_core_rdata);
            end
            else begin
                addr_v = sweep_d_addr_q.pop_front() ;
                bmsk_v = sweep_d_bmsk_q.pop_front() ;
                wren_v = sweep_d_wren_q.pop_front() ;
                want_v = sweep_d_want_q.pop_front() ;
                if (!wren_v) begin
                    sweep_d_checked++ ;
                    if (bmsk_v != 4'h0) sweep_d_ram_loads++ ;
                    word_v = u_soc.lsu_core_rdata ;
                    for (int lane = 0; lane < 4; lane++) begin
                        if (bmsk_v[lane] && (!u_soc.lsu_err) && (word_v[8*lane +: 8] !== want_v[8*lane +: 8])) begin
                            sweep_wrong_d++ ;
                            $display("[RESET SWEEP] t=%0t load of 0x%08h lane %0d answered 0x%02h, expected 0x%02h", $time, addr_v, lane, word_v[8*lane +: 8], want_v[8*lane +: 8]);
                        end
                    end
                end
            end
        end
        if (u_soc.core_lsu_valid && u_soc.lsu_core_ready) begin
            sweep_d_requests++ ;
            addr_v = u_soc.core_lsu_addr ;
            if ((u_soc.core_lsu_amo_en) || ((addr_v & ~`SOC_DCACHE_ADDR_MASK) != `SOC_RAM_BASE_ADDR)) begin
                sweep_shadow.delete(addr_v[31:2]) ;
                sweep_d_want_q.push_back(32'h0) ;
                sweep_d_bmsk_q.push_back(4'h0)  ;
            end
            else begin
                sweep_d_want_q.push_back(sweep_word(addr_v)) ;
                sweep_d_bmsk_q.push_back(u_soc.core_lsu_bmsk) ;
                if (u_soc.core_lsu_wren) begin
                    word_v = sweep_word(addr_v) ;
                    for (int lane = 0; lane < 4; lane++) if (u_soc.core_lsu_bmsk[lane]) word_v[8*lane +: 8] = u_soc.core_lsu_wdata[8*lane +: 8] ;
                    sweep_shadow[addr_v[31:2]] = word_v ;
                end
            end
            sweep_d_addr_q.push_back(addr_v) ;
            sweep_d_wren_q.push_back(u_soc.core_lsu_wren) ;
        end
    end
end

initial begin : debug_reset_sweep_test
    int unsigned wait_count ;
    int unsigned ram_loads_before ;

    wait (rstn == 1'b1);
    repeat (3000) @(posedge clk);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);

    for (int kind = `SWEEP_FIRST_KIND; kind <= `SWEEP_LAST_KIND; kind++) begin
        for (int offset = 0; offset <= `SWEEP_LAST; offset++) begin

            wait_count = 0 ;
            case (kind)
                0:       while (!(u_soc.g_icache.u_icache.REFILL_A_st) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
                1:       while (!(u_soc.g_dcache.u_dcache.EVICT_A_st ) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
                3:       while (!(!u_soc.u_core.div_idle) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
                4:       while (!(u_soc.u_core.fpu_busy) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
                5:       while (!(u_soc.u_core.csr_wren_active) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
                default: while (!(u_soc.g_dcache.u_dcache.REFILL_A_st) && (wait_count < `SWEEP_WAIT)) begin @(posedge clk); wait_count++; end
            endcase
            if (wait_count == `SWEEP_WAIT) begin
                $display("[RESET SWEEP] stuck: I-cache state %0d, D-cache state %0d, core_rstn %0b, fetch valid/ready %0b/%0b, response valid/ready %0b/%0b, pc 0x%08h, retired %0d",
                         u_soc.g_icache.u_icache.curr_state, u_soc.g_dcache.u_dcache.curr_state, u_soc.core_rstn, u_soc.core_imem_valid, u_soc.imem_core_ready,
                         u_soc.imem_core_valid, u_soc.core_imem_ready, u_soc.core_imem_addr, debug_retire_total);
            end
            if (wait_count == `SWEEP_WAIT)
                $fatal(1, "[RESET SWEEP] RESULT : FAIL kind %0d offset %0d: the restarted program never reached the cache state again", kind, offset);
            repeat (offset) @(posedge clk);
            dmi_write(DMI_ADDR_DMCONTROL, 32'h2000_0001);
            repeat (3) @(posedge clk);
            dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
            sweep_rounds++ ;

            ram_loads_before = sweep_d_ram_loads ;
            wait_count       = 0 ;
            while ((sweep_d_ram_loads < ram_loads_before + `SWEEP_LOADS) && (wait_count < 200000)) begin @(posedge clk); wait_count++; end
            if (wait_count == 200000)
                $fatal(1, "[RESET SWEEP] RESULT : FAIL kind %0d offset %0d: the restarted program made no RAM load in 200000 clocks", kind, offset);
            if ((sweep_stale_i + sweep_stale_d + sweep_wrong_i + sweep_wrong_d) != 0)
                $fatal(1, "[RESET SWEEP] RESULT : FAIL kind %0d offset %0d: stale i/d %0d/%0d, wrong i/d %0d/%0d", kind, offset,
                       sweep_stale_i, sweep_stale_d, sweep_wrong_i, sweep_wrong_d);
        end
    end
    $display("[RESET SWEEP] %0d resets, %0d fetch and %0d RAM load responses checked; reset hit I-cache REFILL_A/D/COMMIT = %0d/%0d/%0d, D-cache EVICT_A/D = %0d/%0d, REFILL_A/D/COMMIT = %0d/%0d/%0d",
             sweep_rounds, sweep_i_checked, sweep_d_ram_loads,
             sweep_hit_i[5], sweep_hit_i[6], sweep_hit_i[7], sweep_hit_d[3], sweep_hit_d[4], sweep_hit_d[5], sweep_hit_d[6], sweep_hit_d[7]);
    if ((sweep_rounds != 0) && ((`SWEEP_FIRST_KIND == 0) && (sweep_hit_i[5] + sweep_hit_i[6] + sweep_hit_i[7] == 0) ||
                                (`SWEEP_FIRST_KIND <= 1) && (`SWEEP_LAST_KIND >= 1) && (sweep_hit_d[3] + sweep_hit_d[4] == 0) ||
                                (`SWEEP_FIRST_KIND <= 2) && (`SWEEP_LAST_KIND >= 2) && (sweep_hit_d[5] + sweep_hit_d[6] + sweep_hit_d[7] == 0)))
        $fatal(1, "[RESET SWEEP] RESULT : FAIL the sweep never reset the hart inside a refill or a write-back: nothing was tested");
    $display("[RESET SWEEP] resets with the divider busy / FPU busy / CSR write committing = %0d/%0d/%0d", sweep_hit_div, sweep_hit_fpu, sweep_hit_csr);
    if ((sweep_rounds != 0) && (((`SWEEP_FIRST_KIND <= 3) && (`SWEEP_LAST_KIND >= 3) && (sweep_hit_div == 0)) || ((`SWEEP_FIRST_KIND <= 4) && (`SWEEP_LAST_KIND >= 4) && (sweep_hit_fpu == 0)) ||
                                ((`SWEEP_FIRST_KIND <= 5) && (`SWEEP_LAST_KIND >= 5) && (sweep_hit_csr == 0))))
        $fatal(1, "[RESET SWEEP] RESULT : FAIL the sweep never reset the hart while the divider, the FPU or a CSR write was active: nothing was tested");
    $display("[RESET SWEEP] PASS: %0d hartresets inside cache transactions, no stale and no wrong response", sweep_rounds);

end

final begin : debug_reset_sweep_summary
    $display("[RESET SWEEP] END: %0d resets, %0d fetch and %0d load responses checked (%0d from RAM; data port: %0d requests, %0d responses), stale i/d %0d/%0d, wrong i/d %0d/%0d",
             sweep_rounds, sweep_i_checked, sweep_d_checked, sweep_d_ram_loads, sweep_d_requests, sweep_d_responses, sweep_stale_i, sweep_stale_d, sweep_wrong_i, sweep_wrong_d);
    if ((sweep_stale_i + sweep_stale_d + sweep_wrong_i + sweep_wrong_d) != 0) $display("[RESET SWEEP] RESULT : FAIL");
end
`endif

int uart_log_fd ;

logic periph_dead_en ;
logic periph_dead    ;

initial periph_dead_en = $test$plusargs("PERIPH_DEAD") ;

assign periph_dead      = (periph_dead_en) && ((periph_offset & ~32'h3F) == (`SIM_DEAD_ADDR & `SOC_PERIPH_ADDR_MASK)) ;
`ifdef PAD_HOOK

wire         pad_hook_wr   = soc_periph_valid && periph_soc_ready && soc_periph_wren ;
wire  [31:0] pad_off       = periph_offset - (`SIM_PAD_ADDR & `SOC_PERIPH_ADDR_MASK) ;

always_ff @(posedge clk, negedge rstn) begin : pad_hook_register
    if (!rstn) begin
        pad_in_q      <= 32'h0000_0000 ;
        pad_out_snap  <= 32'h0000_0000 ;
        pad_oe_snap   <= 32'h0000_0000 ;
        pad_uart_snap <= 4'h0          ;
        pad_uart_d    <= 4'h0          ;
    end else begin
        pad_uart_d <= {soc_uart3_tx, soc_uart2_tx, soc_uart1_tx, soc_uart0_tx} ;
        if (pad_hook_wr && (pad_off == 32'h00)) pad_in_q <= soc_periph_wdata ;
        else if (pad_hook_wr && (pad_off == 32'h04)) begin
            pad_out_snap  <= pad_out_w ;
            pad_oe_snap   <= pad_oe_w  ;
            pad_uart_snap <= pad_uart_d ;
        end
    end
end

logic [31:0] pad_exp_out ;
logic [31:0] pad_exp_oe  ;
time         pad_edge_time ;
int          pad_chk_count = 0 ;
int          pad_chk_bad   = 0 ;

task automatic pad_function_now();
    logic [3:0] f ;
    for (int p = 0; p < `GPIO_NUM_PIN; p++) begin
        f = u_soc.gpio_pinmux[p*4 +: 4] ;
        pad_exp_out[p] = 1'b0 ;
        pad_exp_oe[p]  = 1'b0 ;
        if (f == 4'h0) begin
            pad_exp_out[p] = u_soc.gpio_out_raw[p] ;
            pad_exp_oe[p]  = u_soc.gpio_oe_raw[p]  ;
        end
        else if ((f == 4'h1) && (p == 1)) begin pad_exp_out[p] = soc_uart0_tx ; pad_exp_oe[p] = 1'b1 ; end
        else if ((f == 4'h1) && (p == 3)) begin pad_exp_out[p] = soc_uart1_tx ; pad_exp_oe[p] = 1'b1 ; end
    end
endtask

always @(posedge clk) begin : pad_check_sample
    pad_edge_time = $time ;
    pad_function_now();
end

always @(negedge clk) if (rstn) begin : pad_check_compare
    pad_chk_count++ ;
    if ((pad_out_w !== pad_exp_out) || (pad_oe_w !== pad_exp_oe)) begin
        pad_chk_bad++ ;
        if (pad_chk_bad < 5) $display("FAILED: PAD-CHECK t=%0t out=%08h/%08h oe=%08h/%08h (pad / function one clock earlier)", $time, pad_out_w, pad_exp_out, pad_oe_w, pad_exp_oe);
    end
end

always @(pad_out_w or pad_oe_w) if (rstn && ($time != pad_edge_time)) begin
    pad_chk_bad++ ;
    if (pad_chk_bad < 5) $display("FAILED: PAD-CHECK pad changed between clock edges at t=%0t", $time);
end

final $display("PAD-CHECK %s - %0d compares", (pad_chk_bad == 0) ? "PASS" : "FAILED", pad_chk_count);

assign periph_soc_rdata = (periph_offset == (`SIM_QSPI_ADDR & `SOC_PERIPH_ADDR_MASK)) ? {30'h0, qspi_ready_q} :
                          (pad_off == 32'h00) ? pad_in_q                   :
                          (pad_off == 32'h08) ? pad_out_snap               :
                          (pad_off == 32'h0C) ? pad_oe_snap                :
                          (pad_off == 32'h10) ? {28'h0, pad_uart_snap}     : 32'h0000_0000 ;
`else
assign periph_soc_rdata = (periph_offset == (`SIM_QSPI_ADDR & `SOC_PERIPH_ADDR_MASK)) ? {30'h0, qspi_ready_q} : 32'h0000_0000 ;
`endif
assign periph_soc_valid = ~periph_dead  ;
assign periph_soc_ready = ~periph_dead  ;

assign periph_soc_err   = ((periph_offset & ~32'h3F) == (`SIM_BUSERR_ADDR & `SOC_PERIPH_ADDR_MASK)) ;

int device_window_req = 0 ;
always @(posedge clk) begin
    if (rstn && soc_periph_valid && periph_soc_ready &&
        ((periph_offset & ~32'h7F) == (`SIM_BUSERR_ADDR & `SOC_PERIPH_ADDR_MASK)))
        device_window_req++;
end

string uart_line = "" ;

task static uart_putc(byte unsigned ch);
    if (ch == 8'h0A) begin
        $display("%s", uart_line);
        uart_line = "" ;
    end
    else if (ch != 8'h0D && ch != 8'h00) uart_line = {uart_line, string'(ch)} ;
    if (uart_log_fd != 0) begin
        $fwrite(uart_log_fd, "%c", ch);
        $fflush(uart_log_fd);
    end
endtask

final begin
    if (uart_line != "") $display("%s", uart_line);
end

initial begin
    uart_log_fd = $fopen("uart_log.txt", "w") ;
    if (uart_log_fd == 0) begin
        $display("[UART] cannot open uart_log.txt");
        $finish;
    end
end

always @(posedge clk) begin
    if (soc_periph_valid && periph_soc_ready && soc_periph_wren) begin

        if (soc_periph_bmsk[0] && (periph_offset != (`SIM_HALT_ADDR & `SOC_PERIPH_ADDR_MASK))
                                && (periph_offset != (`SIM_IRQ_ADDR  & `SOC_PERIPH_ADDR_MASK))
                                && (periph_offset != (`SIM_STAT_ADDR & `SOC_PERIPH_ADDR_MASK))
                                && (periph_offset != (`SIM_SYSCTL_ADDR & `SOC_PERIPH_ADDR_MASK))
                                && (periph_offset != (`SIM_QSPI_ADDR & `SOC_PERIPH_ADDR_MASK))
                                && ((periph_offset & ~32'h3F) != (`SIM_BUSERR_ADDR & `SOC_PERIPH_ADDR_MASK)))
            uart_putc(soc_periph_wdata[7:0]);
    end
end

final begin
    if (uart_log_fd != 0) begin
        $fflush(uart_log_fd);
        $fclose(uart_log_fd);
    end
end

int  ram_denied         = 0 ;

logic [31:0] lsu_req_addr [int] ;
always @(posedge clk) begin : ram_error_monitor
    if (rstn) begin
        if (u_soc.mst_a_valid[`SOC_MST_LSU] && u_soc.mst_a_ready[`SOC_MST_LSU])
            lsu_req_addr[u_soc.mst_a[`SOC_MST_LSU].source] = u_soc.mst_a[`SOC_MST_LSU].address;
        if (u_soc.mst_d_valid[`SOC_MST_LSU] && u_soc.mst_d_ready[`SOC_MST_LSU] && u_soc.mst_d[`SOC_MST_LSU].denied &&
            lsu_req_addr.exists(u_soc.mst_d[`SOC_MST_LSU].source) &&
            ((lsu_req_addr[u_soc.mst_d[`SOC_MST_LSU].source] & ~`SOC_RAM_ADDR_MASK) == `SOC_RAM_BASE_ADDR))
            ram_denied++;
    end
end

task automatic ram_check_report();
    $display("");
    $display("============================================================");
    $display("  Main memory check");
    $display("============================================================");
    $display("  Load / store errors from main memory: %0d", ram_denied);
    $display("  Requests to the device test window  : %0d", device_window_req);
    $display("------------------------------------------------------------");
    if (ram_denied == 0)
        $display("%s  RESULT : main memory refused no load or store%s", `BOLD_GREEN, `COLOR_RESET);
    else
        $display("%s  RESULT : FAIL - main memory refused a load or store%s",
                 `BOLD_RED, `COLOR_RESET);
`ifdef DEVICE_WINDOW_EXPECT
    if (device_window_req == `DEVICE_WINDOW_EXPECT)
        $display("%s  RESULT : every device access reached the device once%s", `BOLD_GREEN, `COLOR_RESET);
    else
        $display("%s  RESULT : FAIL - %0d device requests, the program makes %0d%s",
                 `BOLD_RED, device_window_req, `DEVICE_WINDOW_EXPECT, `COLOR_RESET);
`endif
    $display("============================================================");
endtask

int bus_err_ifetch = 0;
int bus_err_load   = 0;
int bus_err_store  = 0;
int refused_ifetch = 0;
logic refused_ifetch_q = 1'b0 ;

always @(posedge clk) begin
    refused_ifetch_q <= u_soc.u_core.imem_fault_pre;
    if (rstn & u_soc.u_core.imem_fault_pre & ~refused_ifetch_q) refused_ifetch++;
end

always @(posedge clk) begin
    if (rstn) begin
        if (soc_imem_access_fault) begin
            bus_err_ifetch++;
            $display("%s[BUS ] time = %9t | INSTRUCTION access fault, fetch address 0x%08h%s",
                     `COLOR_RED, $time, u_soc.core_imem_addr, `COLOR_RESET);
        end
        if (soc_load_access_fault) begin
            bus_err_load++;
            $display("%s[BUS ] time = %9t | LOAD access fault, address 0x%08h%s",
                     `COLOR_RED, $time, u_soc.core_lsu_addr, `COLOR_RESET);
        end
        if (soc_store_access_fault) begin
            bus_err_store++;
            $display("%s[BUS ] time = %9t | STORE access fault, address 0x%08h%s",
                     `COLOR_RED, $time, u_soc.core_lsu_addr, `COLOR_RESET);
        end
    end
end

task automatic bus_error_report();
    int total ;
    total = bus_err_ifetch + bus_err_load + bus_err_store ;

    $display("");
    $display("============================================================");
    $display("  Bus error report");
    $display("============================================================");
    $display("  Instruction access faults : %0d", bus_err_ifetch);
    $display("  Load        access faults : %0d", bus_err_load  );
    $display("  Store       access faults : %0d", bus_err_store );
    $display("  Refused fetches (not sent) : %0d", refused_ifetch);
    $display("------------------------------------------------------------");
    if (total == 0) begin
        $display("%s  RESULT : no unmapped access%s", `BOLD_GREEN, `COLOR_RESET);
    end
    else begin
        $display("%s  RESULT : %0d denied access(es) - check the SoC memory map in%s",
                 `BOLD_RED, total, `COLOR_RESET);
        $display("%s           00_src/include/global_defines.svh%s", `BOLD_RED, `COLOR_RESET);
    end
    $display("============================================================");
    $display("");
    ram_check_report();
endtask

`ifdef SIM
    bit sim_halted = 1'b0;

    always @(posedge clk) begin : proc_halt_monitor
        if (rstn && u_soc.core_lsu_valid && u_soc.lsu_core_ready && u_soc.core_lsu_wren
                 && (u_soc.core_lsu_addr == `SIM_HALT_ADDR)) begin
            if (u_soc.core_lsu_wdata == `SIM_HALT_MAGIC) begin
                sim_halted = 1'b1 ;
                $display("");
                $display("%s============================================================%s",
                         `BOLD_GREEN, `COLOR_RESET);
                $display("%s  HALT : the program wrote 0x%08h to 0x%08h%s",
                         `BOLD_GREEN, u_soc.core_lsu_wdata, u_soc.core_lsu_addr, `COLOR_RESET);
                $display("%s         time = %0t - the program ended itself, not a timeout%s",
                         `BOLD_GREEN, $time, `COLOR_RESET);
                $display("%s============================================================%s",
                         `BOLD_GREEN, `COLOR_RESET);
                $display("");
                bus_error_report();
                $finish;
            end
            else begin
                $display("%s[HALT] time = %9t | store to the halt address with data 0x%08h, expected 0x%08h - IGNORED%s",
                         `COLOR_YELLOW, $time, u_soc.core_lsu_wdata,
                         `SIM_HALT_MAGIC, `COLOR_RESET);
            end
        end
    end

`include "core_pc_trace.svh"

`ifndef SIM_HEARTBEAT_OFF
    int unsigned hb_cycle_cnt ;
    int unsigned hb_tick_cnt  ;
    int unsigned hb_retired   ;

    always @(posedge clk) begin : proc_heartbeat
        if (!rstn) begin
            hb_cycle_cnt <= 0 ;
            hb_tick_cnt  <= 0 ;
            hb_retired   <= 0 ;
        end
        else begin
            hb_cycle_cnt <= hb_cycle_cnt + 1 ;
            hb_tick_cnt  <= hb_tick_cnt  + 1 ;

            hb_retired <= hb_retired + `CORE_RETIRE_COUNT(u_soc.u_core) ;

            if (hb_tick_cnt == `SIM_HEARTBEAT_CYCLES) begin
                hb_tick_cnt <= 0 ;
                $display("[HB] cycle=%0d  time=%0t  retired=%0d  pc=0x%08h",
                         hb_cycle_cnt, $time, hb_retired, u_soc.core_imem_addr);
            end
        end
    end
`endif

`ifdef SELF_HALTING_TEST

    int unsigned stall_cnt = 0;

    always @(posedge clk) begin : proc_retire_watchdog
        if (!rstn) begin
            stall_cnt <= 0 ;
        end
        else if (u_soc.u_core.instr_retired) begin
            stall_cnt <= 0 ;
        end
        else begin
            stall_cnt <= stall_cnt + 1 ;

            if (stall_cnt == `SIM_STALL_LIMIT) begin
                $display("");
                $display("%s============================================================%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("%s  STALL : no instruction retired for %0d cycles%s",
                         `BOLD_RED, `SIM_STALL_LIMIT, `COLOR_RESET);
                $display("%s          time = %0t%s", `BOLD_RED, $time, `COLOR_RESET);
                $display("%s------------------------------------------------------------%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("  fetch : addr 0x%08h  valid %0b  ready %0b",
                         u_soc.core_imem_addr, u_soc.core_imem_valid, u_soc.core_imem_ready);
                $display("  lsu   : addr 0x%08h  wren %0b  wdata 0x%08h  bmsk 0x%1h",
                         u_soc.core_lsu_addr, u_soc.core_lsu_wren,
                         u_soc.core_lsu_wdata, u_soc.core_lsu_bmsk);
                $display("          valid %0b  ready(bus->core) %0b  rsp_valid %0b  rsp_ready %0b",
                         u_soc.core_lsu_valid, u_soc.lsu_core_ready,
                         u_soc.lsu_core_valid, u_soc.core_lsu_ready);
                $display("  amo   : en %0b  op 0x%1h", u_soc.core_lsu_amo_en,
                         u_soc.core_lsu_amo_op);
                $display("%s------------------------------------------------------------%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("%s  A fetch or LSU request that is valid with no response is a bus%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("%s  hang; both quiet is a software loop at the fetch address above.%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("%s============================================================%s",
                         `BOLD_RED, `COLOR_RESET);
                $display("");
                bus_error_report();
                $finish;
            end
        end
    end

    initial begin : proc_cycle_budget
        repeat (`RUNTIME_CYCLES) @(posedge clk);
        $display("");
        $display("%s[BUDGET] %0d cycles elapsed and no halt store was seen.%s",
                 `BOLD_YELLOW, `RUNTIME_CYCLES, `COLOR_RESET);
        bus_error_report();
        $finish;
    end

`endif

`ifdef SELF_HALTING_TEST
    final begin : proc_halt_final
        if (!sim_halted) begin
            $display("%s[HALT] no halt store was seen - this run ended on the %0d cycle budget.%s",
                     `BOLD_YELLOW, `RUNTIME_CYCLES, `COLOR_RESET);
            $display("%s       Either the program never reached core_halt(), or it needs more%s",
                     `BOLD_YELLOW, `COLOR_RESET);
            $display("%s       time: re-run with RUNTIME_CYCLES=<n> and check uart.txt for how%s",
                     `BOLD_YELLOW, `COLOR_RESET);
            $display("%s       far the report got.%s", `BOLD_YELLOW, `COLOR_RESET);
        end
    end
`endif
`endif

`ifdef ISA_TEST

`include "core_scoreboard_taps.svh"

initial begin
    runtime_trace_load(`TRACEFILE);
    repeat (`RUNTIME_CYCLES) @(posedge clk);
    scoreboard_report_all();
    bus_error_report();
    $finish;
end
`endif

`ifdef SIM
int commit_fd      ;
bit commit_on      ;
bit commit_stopped ;
int commit_count   ;
int commit_limit   ;

initial begin
    commit_on = $test$plusargs("COMMIT_LOG") ;
    if      (!$value$plusargs("COMMIT_LIMIT=%d", commit_limit)) commit_limit = 20_000_000 ;
    if (commit_on) begin
        commit_fd = $fopen("commit_trace.txt", "w") ;
        if (commit_fd == 0) begin
            $display("[COMMIT] cannot open commit_trace.txt - trace disabled");
            commit_on = 1'b0 ;
        end
    end
end

`define SB_CSR_TRACE(ADDR, PATH)                                                       \
    if ((u_soc.u_core.u_core_execute.csr_wren || u_soc.u_core.xret_taken) &&            \
        u_soc.u_core.u_core_execute.u_csr_regfile.PATH.i_en)                           \
        $fwrite(commit_fd, "[CSR] %03h %08h\n", ADDR,                                  \
                u_soc.u_core.u_core_execute.u_csr_regfile.PATH.i_d);

always @(posedge clk) begin : csr_write_trace
    if (commit_on && !commit_stopped) begin

        `SB_CSR_TRACE(12'h300, u_csr_mstatus.u_mstatus_reg  )
        `SB_CSR_TRACE(12'h306, u_csr_mcounteren.u_mcounteren_reg)
    end
end

always @(posedge clk) begin : commit_trace
    if (commit_on && !commit_stopped) begin
        if (commit_count >= commit_limit) begin
            commit_stopped <= 1'b1 ;
            $fwrite(commit_fd, "[COMMIT-TRUNCATED] line cap %0d reached\n", commit_limit);
            $fflush(commit_fd);
        end
        else if (u_soc.u_core.instr_retired) begin
            commit_count <= commit_count + 1 ;
            $fwrite(commit_fd, "[COMMIT] %08h\n",
                    u_soc.u_core.u_core_decode.dcd_abt_pkg.pc);
        end
    end
end
`endif

`include "core_retire_trace.svh"

`ifdef OPENOCD_REMOTE_BITBANG
logic jtag_trace_reset_active_q ;
logic jtag_trace_haltreq_q      ;
logic jtag_trace_pending_q      ;
logic jtag_trace_halted_q       ;
logic jtag_trace_running_q      ;

always @(posedge clk) begin : proc_jtag_debug_state_trace
    if ((jtag_trace_reset_active_q !== u_soc.hart_reset_active     ) |
        (jtag_trace_haltreq_q      !== u_soc.dm_haltreq            ) |
        (jtag_trace_pending_q      !== u_soc.resethalt_pending_q   ) |
        (jtag_trace_halted_q       !== debug_halted                ) |
        (jtag_trace_running_q      !== debug_running               )) begin
        $display("[JTAG STATE] time=%0t reset=%0b haltreq=%0b pending=%0b halted=%0b running=%0b state=%0d",
                 $time, u_soc.hart_reset_active, u_soc.dm_haltreq,
                 u_soc.resethalt_pending_q, debug_halted, debug_running ,
                 u_soc.u_core.u_hart_debug_ctrl.debug_state_q);
    end

    jtag_trace_reset_active_q <= u_soc.hart_reset_active   ;
    jtag_trace_haltreq_q      <= u_soc.dm_haltreq          ;
    jtag_trace_pending_q      <= u_soc.resethalt_pending_q ;
    jtag_trace_halted_q       <= debug_halted              ;
    jtag_trace_running_q      <= debug_running             ;
end
`endif

`ifdef SIM_BOOT_ROM_LOADER

int unsigned boot_model_errors ;
logic [31:0] boot_retired      ;

`ifdef SIM
`ifndef SIM_HEARTBEAT_OFF
assign boot_retired = hb_retired ;
`else
assign boot_retired = 32'h0 ;
`endif
`else
assign boot_retired = 32'h0 ;
`endif

int unsigned boot_min_ignored ;

initial begin : min_ignored_frames_plusarg
    if (!$value$plusargs("MIN_IGNORED_FRAMES=%d", boot_min_ignored)) boot_min_ignored = 0 ;
end

int unsigned sd_min_reads ;
int unsigned sd_max_cmds  ;

initial begin : sd_expect_plusargs
    if (!$value$plusargs("SD_MIN_READS=%d", sd_min_reads)) sd_min_reads = 0 ;
    if (!$value$plusargs("SD_MAX_CMDS=%d", sd_max_cmds)) sd_max_cmds = 32'hFFFF_FFFF ;
end

logic sd_reads_low   ;
logic sd_cmds_high   ;
int unsigned sd_protocol_errors ;
assign sd_reads_low        = (u_sd_card.read_blocks < sd_min_reads) ;
assign sd_cmds_high        = (u_sd_card.cmd_count > sd_max_cmds) ;
assign sd_protocol_errors  = u_sd_card.crc_errors + u_sd_card.address_errors + u_sd_card.illegal_count ;
assign boot_model_errors = ((u_spi_flash.ignored_frames < boot_min_ignored) ? 1 : 0) + u_spi_flash.period_violation + u_spi_flash.setup_violation + u_spi_flash.hold_violation
                         + u_spi_flash.cs_setup_violation + u_spi_flash.cs_hold_violation + u_spi_flash.cs_deselect_violation
                         + u_spi_flash.sck_level_violation + u_spi_flash.unknown_command + u_spi_flash.short_frame
                         + ((sd_reads_low) ? 1 : 0) + ((sd_cmds_high) ? 1 : 0) + sd_protocol_errors ;

boot_uart_bfm #(
    .BIT_CLKS       (`TB_UART_BIT_CLKS    )
) u_boot_uart_bfm (
    .i_clk          (clk                  ),
    .i_rstn         (rstn                 ),
    .i_uart_tx      (soc_uart0_tx         ),
    .o_uart_rx      (uart0_rx_line        ),
    .i_fetch_addr   (u_soc.core_imem_addr ),
    .i_retired      (boot_retired         ),
    .i_model_errors (boot_model_errors    )
);

time         sck_last_rise = 0 ;
time         scl_last_rise = 0 ;
time         sck_min_gap   = 64'hFFFF_FFFF_FFFF ;
time         scl_min_gap   = 64'hFFFF_FFFF_FFFF ;
int unsigned sck_rise_count = 0 ;
int unsigned scl_rise_count = 0 ;

always @(posedge soc_qspi0_sck) begin : sck_period_monitor
    if (!soc_qspi0_cs_n[0]) begin
        sck_rise_count = sck_rise_count + 1 ;
        if (sck_last_rise != 0 && ($time - sck_last_rise) < sck_min_gap) sck_min_gap = $time - sck_last_rise ;
        sck_last_rise = $time ;
    end
    else begin
        sck_last_rise = 0 ;
    end
end

always @(posedge i2c_scl_line) begin : scl_period_monitor
    scl_rise_count = scl_rise_count + 1 ;
    if (scl_last_rise != 0 && ($time - scl_last_rise) < scl_min_gap) scl_min_gap = $time - scl_last_rise ;
    scl_last_rise = $time ;
end

final begin : boot_model_report
    $display("[FLASH] frames=%0d read_frames=%0d bytes_read=%0d last_address=0x%06h last_command=0x%02h", u_spi_flash.frame_count, u_spi_flash.read_frame_count, u_spi_flash.data_clocks / 8, u_spi_flash.last_address, u_spi_flash.last_command);
    $display("[FLASH] wake_0xAB=%0d ignored_frames=%0d (required at least %0d) first_command_at=%0d ns", u_spi_flash.wake_count, u_spi_flash.ignored_frames, boot_min_ignored, u_spi_flash.first_frame_ns);
    $display("[FLASH] violations: period=%0d setup=%0d hold=%0d cs_setup=%0d cs_hold=%0d cs_deselect=%0d sck_level=%0d unknown_command=%0d short_frame=%0d",
             u_spi_flash.period_violation, u_spi_flash.setup_violation, u_spi_flash.hold_violation, u_spi_flash.cs_setup_violation,
             u_spi_flash.cs_hold_violation, u_spi_flash.cs_deselect_violation, u_spi_flash.sck_level_violation, u_spi_flash.unknown_command, u_spi_flash.short_frame);
    $display("[SPI]   SCK rising edges=%0d, shortest period=%0d ns = %0d clocks", sck_rise_count, sck_min_gap, sck_min_gap / `CLK_DUR);
    $display("[SD]    commands=%0d read_blocks=%0d (required at least %0d) write_blocks=%0d crc_errors=%0d address_errors=%0d illegal=%0d (commands allowed at most %0d)",
             u_sd_card.cmd_count, u_sd_card.read_blocks, sd_min_reads, u_sd_card.write_blocks, u_sd_card.crc_errors, u_sd_card.address_errors, u_sd_card.illegal_count, sd_max_cmds);
    $display("[EEPROM] starts=%0d stops=%0d bytes_read=%0d bytes_written=%0d address_nacks=%0d", u_i2c_eeprom.start_count, u_i2c_eeprom.stop_count, u_i2c_eeprom.read_count, u_i2c_eeprom.write_count, u_i2c_eeprom.nack_count);
    $display("[I2C]   SCL rising edges=%0d, shortest period=%0d ns = %0d clocks", scl_rise_count, scl_min_gap, scl_min_gap / `CLK_DUR);
end
`endif

final begin : qspi_flash_report
    if ((u_qspi_flash.frames != 0) || (u_qspi_flash.errors_total() != 0)) begin
        if (u_qspi_flash.errors_total() == 0) $display("QSPI-FLASH PASS - %0d frames, %0d bytes out, %0d bytes in, no contention, X, timing or protocol error", u_qspi_flash.frames, u_qspi_flash.bytes_out, u_qspi_flash.bytes_in);
        else $display("QSPI-FLASH FAILED - contention=%0d x=%0d timing=%0d protocol=%0d", u_qspi_flash.err_contention, u_qspi_flash.err_x, u_qspi_flash.err_timing, u_qspi_flash.err_proto);
    end
end

final begin
    $display("\n\n\n%s", `COLOR_RESET);
end

`ifdef SECOND_RESET_TEST

initial begin : second_reset_pulses
    int unsigned len [3] = '{1, 2, 5} ;
    real         off [3] = '{0.3, 1.1, 1.7} ;
    wait (rstn == 1'b1);
    for (int k = 0; k < 3; k++) begin
        repeat (80000) @(posedge clk);
        #(off[k]);
        rstn = 1'b0 ;
        repeat (len[k]) @(posedge clk);
        #(off[k] + 0.5);
        rstn = 1'b1 ;
        $display("[SECOND RESET] pulse %0d: i_rstn low for %0d clock(s), released %0.1f ns after a clock edge, time %0t", k + 1, len[k], off[k] + 0.5, $time);
    end
end
`endif

`ifdef SYSCTL_TEST

logic sysctl_event_ndm ;
logic sysctl_event_por ;
int unsigned sysctl_start_count = 0 ;

always @(posedge clk) begin : sysctl_start_monitor

    if (rstn && soc_periph_valid && periph_soc_ready && soc_periph_wren && (periph_offset == (`SIM_SYSCTL_ADDR & `SOC_PERIPH_ADDR_MASK)) && (soc_periph_wdata[7:0] == 8'd3)) begin
        sysctl_start_count++ ;
        if (sysctl_start_count > 1)
            $fatal(1, "[SYSCTL TEST] the power-on phase started %0d times: a reset cleared RESET_CAUSE (POR bit lost its history)", sysctl_start_count);
    end
end

always @(posedge clk) begin : sysctl_hook_monitor
    sysctl_event_ndm <= 1'b0 ;
    sysctl_event_por <= 1'b0 ;
    if (rstn && soc_periph_valid && periph_soc_ready && soc_periph_wren && (periph_offset == (`SIM_SYSCTL_ADDR & `SOC_PERIPH_ADDR_MASK))) begin
        sysctl_event_ndm <= (soc_periph_wdata[7:0] == 8'd1) ;
        sysctl_event_por <= (soc_periph_wdata[7:0] == 8'd2) ;
    end
end

initial begin : sysctl_reset_sequence
    wait (rstn == 1'b1);

    @(posedge sysctl_event_ndm);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0003);
    repeat (6) @(posedge clk);
    if (u_soc.soc_rstn || u_soc.core_rstn)
        $fatal(1, "[SYSCTL TEST] the ndmreset did not reset the SoC and the hart: core_rstn=%0b soc_rstn=%0b", u_soc.core_rstn, u_soc.soc_rstn);
    if (u_soc.u_sysctl.u_sysctl.cause_q[2] !== 1'b1)
        $fatal(1, "[SYSCTL TEST] RESET_CAUSE bit NDM is not set during the ndmreset: cause=%04b", u_soc.u_sysctl.u_sysctl.cause_q);
    dmi_write(DMI_ADDR_DMCONTROL, 32'h0000_0001);
    $display("[SYSCTL TEST] ndmreset requested through the debug module, released at %0t", $time);

    @(posedge sysctl_event_por);
    @(negedge clk);
    rstn = 1'b0 ;
    repeat (5) @(posedge clk);
    #0.7;
    rstn = 1'b1 ;
    repeat (80) @(posedge clk);
    if (!u_soc.sys_rstn || !u_soc.soc_rstn)
        $fatal(1, "[SYSCTL TEST] the resets did not release after the pad reset: sys_rstn=%0b soc_rstn=%0b", u_soc.sys_rstn, u_soc.soc_rstn);
    if (u_soc.u_sysctl.u_sysctl.cause_q !== 4'b0001)
        $fatal(1, "[SYSCTL TEST] RESET_CAUSE after the pad reset = %04b, expected 0001 (POR only)", u_soc.u_sysctl.u_sysctl.cause_q);
    if (u_soc.u_sysctl.u_sysctl.watchdog_enable_q !== 1'b0)
        $fatal(1, "[SYSCTL TEST] the watchdog is still enabled after the pad reset");
    $display("[SYSCTL TEST] PASS: the pad reset sets RESET_CAUSE to POR only, ndmreset recorded NDM through the debug module");
    $finish;
end
`endif

`ifdef SCAN_TEST

task automatic scan_check_follow(input string what, input bit expect_high);
    #0.2;
    if ((u_soc.sys_rstn !== expect_high) || (u_soc.core_rstn !== expect_high) || (u_soc.soc_rstn !== expect_high) || (u_soc.command_rstn !== expect_high))
        $fatal(1, "[SCAN TEST] %s: i_rstn=%0b but sys/core/soc/command = %b%b%b%b", what, rstn, u_soc.sys_rstn, u_soc.core_rstn, u_soc.soc_rstn, u_soc.command_rstn);
endtask

initial begin : scan_mode_sequence
    wait (rstn == 1'b1);
    repeat (200) @(posedge clk);
    tb_scan_mode = 1'b1 ;
    repeat (4) @(posedge clk);

    #0.7 rstn = 1'b0 ;
    scan_check_follow("scan mode, pad reset asserted", 1'b0);
    repeat (3) @(posedge clk);
    #0.7 rstn = 1'b1 ;
    scan_check_follow("scan mode, pad reset released (no stretch, no synchronizer delay)", 1'b1);
    repeat (100) @(posedge clk);
    tb_scan_mode = 1'b0 ;

    repeat (4) @(posedge clk);
    #0.7 rstn = 1'b0 ;
    repeat (3) @(posedge clk);
    #0.7 rstn = 1'b1 ;
    repeat (20) @(posedge clk);
    if (u_soc.sys_rstn !== 1'b0)
        $fatal(1, "[SCAN TEST] normal mode: sys_rstn is already high 20 clocks after the pad reset, the 32 clock stretch is missing");
    repeat (40) @(posedge clk);
    if ((u_soc.sys_rstn !== 1'b1) || (u_soc.soc_rstn !== 1'b1) || (u_soc.core_rstn !== 1'b1))
        $fatal(1, "[SCAN TEST] normal mode: the resets did not release after the stretch");
    $display("[SCAN TEST] PASS: scan mode follows the pad reset at once, normal mode keeps the 32 clock stretch");
end
`endif

endmodule
