/*
 * Filename    : soc_de10_bkforce_wrapper.sv
 * Module Name : soc_de10_bkforce_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : DE10 board wrapper of the SoC
 */

`include "global_defines.svh"

module soc_de10_bkforce_wrapper #(
    parameter string       BOOT_ROM_INIT_FILE = `SOC_BOOT_ROM_INIT_FILE ,
    parameter logic [31:0] RAM_BASE_ADDR      = `SOC_RAM_BASE_ADDR       ,
    parameter int unsigned ICACHE_SIZE_BYTE = 8192                     ,
    parameter int unsigned DCACHE_SIZE_BYTE = 8192                     ,
    parameter string SDRAM_CAPTURE_PHASE = "2000 ps"                   ,
    parameter string SDRAM_CAPTURE_PLL_MODE = "normal"                 ,
    parameter int unsigned RAM_SIZE_BYTE      = 262144                 ,

    parameter bit          BYPASS_SOC_CLOCK_DIVIDER = 1'b0
)(
    input  logic        CLOCK_50 ,
    input  logic [3:0]  KEY      ,
    input  logic [9:0]  SW       ,
    output logic [9:0]  LEDR     ,
    output logic [6:0]  HEX0     ,
    output logic [6:0]  HEX1     ,
    output logic [6:0]  HEX2     ,
    output logic [6:0]  HEX3     ,
    output logic [6:0]  HEX4     ,
    output logic [6:0]  HEX5     ,
    output logic [7:0]  VGA_R    ,
    output logic [7:0]  VGA_G    ,
    output logic [7:0]  VGA_B    ,
    output logic        VGA_CLK  ,
    output logic        VGA_BLANK_N,
    output logic        VGA_HS   ,
    output logic        VGA_VS   ,
    output logic        VGA_SYNC_N,
    inout  wire logic [35:0] GPIO
);

localparam logic [31:0] BOOT_RESET_VECTOR = `SOC_BOOT_ROM_BASE_ADDR   ;
localparam int unsigned RAM_APERTURE_BYTE = (1 << `SOC_RAM_SIZE_BITS) ;
logic        rstn               ;
logic        soc_clk            ;
logic        sdram_capture_clk  ;
logic        sdram_clock_locked ;
logic        sdram_pll_cpu_clk  ;
logic        sdram_reset_ready  ;
logic [1:0]  soc_clock_divider_q;
logic        vga_pixel_clk      ;
logic        vga_clock_divider_q;
logic [63:0] mtime              ;
logic        debug_halted       ;
logic        debug_running      ;
logic        debug_ndmreset     ;
logic        imem_access_fault  ;
logic        load_access_fault  ;
logic        store_access_fault ;
logic        bus_unmapped       ;
logic [31:0] gpio_in            ;
logic [31:0] gpio_out           ;
logic [31:0] gpio_oe            ;
logic        uart_tx            ;
logic        uart2_tx           ;
logic        uart2_rx           ;
logic        uart3_tx           ;
logic        uart3_rx           ;
logic        qspi0_sck          ;
logic [3:0]  qspi0_io_out       ;
logic [3:0]  qspi0_io_oe        ;
logic [3:0]  qspi0_io_in        ;
logic [3:0]  qspi0_cs_n         ;
logic        i2c0_scl_oe        ;
logic        i2c0_sda_oe        ;
logic [3:0]  timer1_ch          ;
logic [3:0]  timer2_ch          ;
logic [3:0]  timer3_ch          ;
logic        jtag_tck           ;
logic        jtag_tms           ;
logic        jtag_tdi           ;
logic        jtag_tdo           ;
logic [31:0] periph_addr        ;
logic [31:0] periph_wdata       ;
logic [3:0]  periph_bmsk        ;
logic        periph_wren        ;
logic        periph_req_valid   ;
logic        periph_req_ready   ;
logic [31:0] periph_rdata       ;
logic        periph_rsp_valid   ;
logic        periph_rsp_ready   ;
logic        periph_err         ;
genvar       gpio_index         ;

assign rstn             = KEY[0] & sdram_reset_ready ;

generate
    if (BYPASS_SOC_CLOCK_DIVIDER) begin : g_soc_clock_bypass
        assign soc_clk = (`SOC_PLL_CLOCK && `SDRAM_PHASED_CAPTURE) ? sdram_pll_cpu_clk : CLOCK_50;
        always_comb soc_clock_divider_q = 2'b00;
    end
    else begin : g_soc_clock_divide_by_four
        always_ff @(posedge CLOCK_50, negedge rstn) begin
            if (!rstn) soc_clock_divider_q <= 2'b00;
            else       soc_clock_divider_q <= soc_clock_divider_q + 2'b01;
        end
        assign soc_clk = soc_clock_divider_q[1];
    end
endgenerate

always_ff @(posedge CLOCK_50, negedge rstn) begin : proc_vga_clock_divider
    if (!rstn) vga_clock_divider_q <= 1'b0;
    else       vga_clock_divider_q <= ~vga_clock_divider_q;
end

assign vga_pixel_clk = vga_clock_divider_q ;

assign VGA_CLK = ~vga_pixel_clk ;
assign sdram_capture_clk = soc_clk;
assign sdram_clock_locked = 1'b1;
assign sdram_pll_cpu_clk = CLOCK_50;
assign sdram_reset_ready = 1'b1;

generate
    for (gpio_index = 0; gpio_index < 15; gpio_index = gpio_index + 1) begin : g_gpio_header
        assign GPIO[gpio_index] = (gpio_oe[gpio_index]) ? gpio_out[gpio_index] : 1'bz ;
    end
endgenerate

assign gpio_in[15:0]  = {1'b0, GPIO[14:0]}                  ;
assign gpio_in[23:16] = SW[7:0]                             ;
assign gpio_in[31:24] = gpio_out[31:24] & gpio_oe[31:24]    ;

assign GPIO[16]   = 1'bz                    ;
assign uart2_rx   = GPIO[16]                ;
assign GPIO[17]   = uart2_tx                ;
assign GPIO[18]   = 1'bz                    ;
assign uart3_rx   = GPIO[18]                ;
assign GPIO[19]   = uart3_tx                ;
assign GPIO[20]   = qspi0_sck               ;
assign GPIO[21]   = qspi0_io_oe[0] ? qspi0_io_out[0] : 1'bz ;
assign GPIO[22]   = qspi0_io_oe[1] ? qspi0_io_out[1] : 1'bz ;
assign GPIO[23]   = qspi0_cs_n[0]           ;
assign GPIO[24]   = qspi0_cs_n[1]           ;
assign GPIO[15]   = qspi0_cs_n[2]           ;
assign GPIO[25]   = qspi0_io_oe[2] ? qspi0_io_out[2] : 1'bz ;
assign GPIO[26]   = qspi0_io_oe[3] ? qspi0_io_out[3] : 1'bz ;
assign qspi0_io_in = {GPIO[26], GPIO[25], GPIO[22], GPIO[21]} ;
assign GPIO[27]   = i2c0_scl_oe ? 1'b0 : 1'bz ;
assign GPIO[28]   = i2c0_sda_oe ? 1'b0 : 1'bz ;
assign GPIO[29]   = timer1_ch[0]            ;
assign GPIO[30]   = timer2_ch[0]            ;
assign GPIO[31]   = timer3_ch[0]            ;

assign GPIO[34:32] = 'z          ;
assign jtag_tck    = GPIO[32]    ;
assign jtag_tms    = GPIO[33]    ;
assign jtag_tdi    = GPIO[34]    ;
assign GPIO[35]    = jtag_tdo    ;

soc #(
    .BOOT_ROM_INIT_FILE  (BOOT_ROM_INIT_FILE ),
    .RESET_VECTOR        (BOOT_RESET_VECTOR  ),
    .RAM_SIZE_BYTE       (RAM_SIZE_BYTE      ),
    .RAM_BASE_ADDR       (RAM_BASE_ADDR      ),
    .ICACHE_SIZE_BYTE    (ICACHE_SIZE_BYTE   ),
    .DCACHE_SIZE_BYTE    (DCACHE_SIZE_BYTE   ),
    .RAM_CLOCK_HZ        (BYPASS_SOC_CLOCK_DIVIDER ? 50000000 : 12500000),
    .RAM_APERTURE_BYTE   (RAM_APERTURE_BYTE  ),
    .MEM_LATENCY_MAX     (0                  ),
    .MEM_LATENCY_RAND    (0                  )
) u_soc (
    .i_clk                 (soc_clk            ),
    .i_rstn                (rstn               ),
    .i_scan_mode           (1'b0               ),
    .i_irq                 ('0                 ),
    .i_irq_cfg_edge        ('0                 ),
    .i_irq_cfg_active_low  ('0                 ),
    .i_mtime_tick          (1'b1               ),
    .o_mtime               (mtime              ),
    .o_periph_addr         (periph_addr        ),
    .o_periph_wdata        (periph_wdata       ),
    .o_periph_bmsk         (periph_bmsk        ),
    .o_periph_wren         (periph_wren        ),
    .o_periph_valid        (periph_req_valid   ),
    .i_periph_ready        (periph_req_ready   ),
    .i_periph_rdata        (periph_rdata       ),
    .i_periph_valid        (periph_rsp_valid   ),
    .o_periph_ready        (periph_rsp_ready   ),
    .i_periph_err          (periph_err         ),
    .o_uart0_tx            (uart_tx            ),
    .i_uart0_rx            (1'b1               ),
    .o_uart0_rts_n         (                   ),
    .i_uart0_cts_n         (1'b0               ),
    .o_uart1_tx            (                   ),
    .i_uart1_rx            (1'b1               ),
    .o_uart1_rts_n         (                   ),
    .i_uart1_cts_n         (1'b0               ),
    .o_uart2_tx            (uart2_tx           ),
    .i_uart2_rx            (uart2_rx           ),
    .o_uart3_tx            (uart3_tx           ),
    .i_uart3_rx            (uart3_rx           ),
    .o_qspi0_sck           (qspi0_sck          ),
    .o_qspi0_io            (qspi0_io_out       ),
    .o_qspi0_io_oe         (qspi0_io_oe        ),
    .i_qspi0_io            (qspi0_io_in        ),
    .o_qspi0_cs_n          (qspi0_cs_n         ),
    .i_qspi0_data_ready    (1'b0               ),
    .o_i2c0_scl_oe         (i2c0_scl_oe        ),
    .o_i2c0_sda_oe         (i2c0_sda_oe        ),
    .i_i2c0_scl            (GPIO[27]           ),
    .i_i2c0_sda            (GPIO[28]           ),
    .o_spi1_sck            (                   ),
    .o_spi1_mosi           (                   ),
    .i_spi1_miso           (1'b0               ),
    .o_spi1_cs_n           (                   ),
    .o_spi2_sck            (                   ),
    .o_spi2_mosi           (                   ),
    .i_spi2_miso           (1'b0               ),
    .o_spi2_cs_n           (                   ),
    .o_qspi1_sck           (                   ),
    .o_qspi1_io            (                   ),
    .o_qspi1_io_oe         (                   ),
    .i_qspi1_io            (4'b1111            ),
    .o_qspi1_cs_n          (                   ),
    .i_qspi1_data_ready    (1'b0               ),
    .o_i2c1_scl_oe         (                   ),
    .o_i2c1_sda_oe         (                   ),
    .i_i2c1_scl            (1'b1               ),
    .i_i2c1_sda            (1'b1               ),
    .o_timer1_ch           (timer1_ch          ),
    .o_timer2_ch           (timer2_ch          ),
    .o_timer3_ch           (timer3_ch          ),
    .i_gpio_in             (gpio_in            ),
    .i_boot_mode           (SW[9:8]            ),
    .o_gpio_out            (gpio_out           ),
    .o_gpio_oe             (gpio_oe            ),
    .i_timer0_ti           ('0                 ),
    .i_timer0_etr          (1'b0               ),
    .i_timer0_brk          (1'b0               ),
    .i_timer0_trgi         (1'b0               ),
    .o_timer0_ch           (                   ),
    .o_timer0_chn          (                   ),
    .o_timer0_trgo         (                   ),
    .i_dbg_halt            (1'b0               ),
    .i_dmi_req_addr        ('0                 ),
    .i_dmi_req_data        ('0                 ),
    .i_dmi_req_op          ('0                 ),
    .i_dmi_req_valid       (1'b0               ),
    .o_dmi_req_ready       (                   ),
    .o_dmi_rsp_data        (                   ),
    .o_dmi_rsp_resp        (                   ),
    .o_dmi_rsp_valid       (                   ),
    .i_dmi_rsp_ready       (1'b1               ),
    .i_jtag_tck            (jtag_tck           ),
    .i_jtag_trstn          (rstn               ),
    .i_jtag_tms            (jtag_tms           ),
    .i_jtag_tdi            (jtag_tdi           ),
    .o_jtag_tdo            (jtag_tdo           ),
    .o_debug_halted        (debug_halted       ),
    .o_debug_running       (debug_running      ),
    .o_debug_resumeack     (                   ),
    .o_debug_dpc           (                   ),
    .o_debug_cause         (                   ),
    .o_debug_prv           (                   ),
    .o_debug_ndmreset      (debug_ndmreset     ),
    .o_debug_hartreset     (                   ),
    .o_debug_dmactive      (                   ),
    .o_imem_access_fault   (imem_access_fault  ),
    .o_load_access_fault   (load_access_fault  ),
    .o_store_access_fault  (store_access_fault ),
    .o_bus_unmapped        (bus_unmapped       )
);

vga_peripheral u_vga_peripheral (
    .i_clk        (soc_clk          ),
    .i_rstn       (rstn             ),
    .i_bus_addr   (periph_addr      ),
    .i_bus_wdata  (periph_wdata     ),
    .i_bus_bmask  (periph_bmsk      ),
    .i_bus_wren   (periph_wren      ),
    .i_bus_valid  (periph_req_valid ),
    .o_bus_ready  (periph_req_ready ),
    .o_bus_rdata  (periph_rdata     ),
    .o_bus_valid  (periph_rsp_valid ),
    .i_bus_ready  (periph_rsp_ready ),
    .o_bus_err    (periph_err       ),
    .i_pixel_clk  (vga_pixel_clk    ),
    .o_red        (VGA_R            ),
    .o_green      (VGA_G            ),
    .o_blue       (VGA_B            ),
    .o_hsync      (VGA_HS           ),
    .o_vsync      (VGA_VS           ),
    .o_blank_n    (VGA_BLANK_N      ),
    .o_sync_n     (VGA_SYNC_N       )
);

assign LEDR[7:0] = gpio_out[31:24] & gpio_oe[31:24]                              ;
assign LEDR[8]   = gpio_out[30] & gpio_oe[30]                                    ;
assign LEDR[9]   = gpio_out[31] & gpio_oe[31]                                    ;

prim_bintohex u_hex0 (.i_bin(mtime[23:20]), .o_segment(HEX0));
prim_bintohex u_hex1 (.i_bin(mtime[27:24]), .o_segment(HEX1));
prim_bintohex u_hex2 (.i_bin(mtime[31:28]), .o_segment(HEX2));
prim_bintohex u_hex3 (.i_bin(mtime[35:32]), .o_segment(HEX3));
prim_bintohex u_hex4 (.i_bin(mtime[39:36]), .o_segment(HEX4));
prim_bintohex u_hex5 (.i_bin(mtime[43:40]), .o_segment(HEX5));

`ifdef SIM
`endif

endmodule
