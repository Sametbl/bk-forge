/*
 * Filename    : soc_output_check.sv
 * Module Name : soc_output_check
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 
 */

`include "global_defines.svh"

module soc_output_check #(parameter int SETTLE = 100, parameter int NUM_TIMER_CH = 1)(
    input logic i_clk,
    input logic i_rstn,
    input logic [63:0] o_mtime,
    input logic [31:0] o_periph_addr,
    input logic [31:0] o_periph_wdata,
    input logic [3:0] o_periph_bmsk,
    input logic  o_periph_wren,
    input logic  o_periph_valid,
    input logic  o_periph_ready,
    input logic [12:0] o_sdram_addr,
    input logic [1:0] o_sdram_ba,
    input logic  o_sdram_cas_n,
    input logic  o_sdram_cke,
    input logic  o_sdram_cs_n,
    input logic [1:0] o_sdram_dqm,
    input logic  o_sdram_ras_n,
    input logic  o_sdram_we_n,
    input logic  o_uart0_tx,
    input logic  o_uart0_rts_n,
    input logic  o_uart1_tx,
    input logic  o_uart1_rts_n,
    input logic  o_uart2_tx,
    input logic  o_uart3_tx,
    input logic  o_qspi0_sck,
    input logic [3:0] o_qspi0_io,
    input logic [3:0] o_qspi0_io_oe,
    input logic [3:0] o_qspi0_cs_n,
    input logic  o_i2c0_scl_oe,
    input logic  o_i2c0_sda_oe,
    input logic  o_spi1_sck,
    input logic  o_spi1_mosi,
    input logic [3:0] o_spi1_cs_n,
    input logic  o_spi2_sck,
    input logic  o_spi2_mosi,
    input logic [3:0] o_spi2_cs_n,
    input logic  o_i2c1_scl_oe,
    input logic  o_i2c1_sda_oe,
    input logic  o_qspi1_sck,
    input logic [3:0] o_qspi1_io,
    input logic [3:0] o_qspi1_io_oe,
    input logic [3:0] o_qspi1_cs_n,
    input logic [`GPIO_NUM_PIN -1:0] o_gpio_out,
    input logic [`GPIO_NUM_PIN -1:0] o_gpio_oe,
    input logic [NUM_TIMER_CH -1:0] o_timer0_ch,
    input logic [NUM_TIMER_CH -1:0] o_timer0_chn,
    input logic  o_timer0_trgo,
    input logic [NUM_TIMER_CH -1:0] o_timer1_ch,
    input logic [NUM_TIMER_CH -1:0] o_timer2_ch,
    input logic [NUM_TIMER_CH -1:0] o_timer3_ch,
    input logic  o_dmi_req_ready,
    input logic [31:0] o_dmi_rsp_data,
    input logic [1:0] o_dmi_rsp_resp,
    input logic  o_dmi_rsp_valid,
    input logic  o_jtag_tdo,
    input logic  o_debug_halted,
    input logic  o_debug_running,
    input logic  o_debug_resumeack,
    input logic [31:0] o_debug_dpc,
    input logic [2:0] o_debug_cause,
    input logic [1:0] o_debug_prv,
    input logic  o_debug_ndmreset,
    input logic  o_debug_hartreset,
    input logic  o_debug_dmactive,
    input logic  o_imem_access_fault,
    input logic  o_load_access_fault,
    input logic  o_store_access_fault,
    input logic  o_bus_unmapped,
    input logic dummy
);

int unsigned since_release ;
int unsigned samples       ;
bit bad_o_mtime ;
bit bad_o_periph_addr ;
bit bad_o_periph_wdata ;
bit bad_o_periph_bmsk ;
bit bad_o_periph_wren ;
bit bad_o_periph_valid ;
bit bad_o_periph_ready ;
bit bad_o_sdram_addr ;
bit bad_o_sdram_ba ;
bit bad_o_sdram_cas_n ;
bit bad_o_sdram_cke ;
bit bad_o_sdram_cs_n ;
bit bad_o_sdram_dqm ;
bit bad_o_sdram_ras_n ;
bit bad_o_sdram_we_n ;
bit bad_o_uart0_tx ;
bit bad_o_uart0_rts_n ;
bit bad_o_uart1_tx ;
bit bad_o_uart1_rts_n ;
bit bad_o_uart2_tx ;
bit bad_o_uart3_tx ;
bit bad_o_qspi0_sck ;
bit bad_o_qspi0_io ;
bit bad_o_qspi0_io_oe ;
bit bad_o_qspi0_cs_n ;
bit bad_o_i2c0_scl_oe ;
bit bad_o_i2c0_sda_oe ;
bit bad_o_spi1_sck ;
bit bad_o_spi1_mosi ;
bit bad_o_spi1_cs_n ;
bit bad_o_spi2_sck ;
bit bad_o_spi2_mosi ;
bit bad_o_spi2_cs_n ;
bit bad_o_i2c1_scl_oe ;
bit bad_o_i2c1_sda_oe ;
bit bad_o_qspi1_sck ;
bit bad_o_qspi1_io ;
bit bad_o_qspi1_io_oe ;
bit bad_o_qspi1_cs_n ;
bit bad_o_gpio_out ;
bit bad_o_gpio_oe ;
bit bad_o_timer0_ch ;
bit bad_o_timer0_chn ;
bit bad_o_timer0_trgo ;
bit bad_o_timer1_ch ;
bit bad_o_timer2_ch ;
bit bad_o_timer3_ch ;
bit bad_o_dmi_req_ready ;
bit bad_o_dmi_rsp_data ;
bit bad_o_dmi_rsp_resp ;
bit bad_o_dmi_rsp_valid ;
bit bad_o_jtag_tdo ;
bit bad_o_debug_halted ;
bit bad_o_debug_running ;
bit bad_o_debug_resumeack ;
bit bad_o_debug_dpc ;
bit bad_o_debug_cause ;
bit bad_o_debug_prv ;
bit bad_o_debug_ndmreset ;
bit bad_o_debug_hartreset ;
bit bad_o_debug_dmactive ;
bit bad_o_imem_access_fault ;
bit bad_o_load_access_fault ;
bit bad_o_store_access_fault ;
bit bad_o_bus_unmapped ;
int unsigned violations    ;

always @(posedge i_clk or negedge i_rstn) begin
    if (!i_rstn) since_release <= 0 ;
    else         since_release <= since_release + 1 ;
end

always @(negedge i_clk) begin
    if (i_rstn && since_release >= SETTLE) begin
        samples++ ;
        if (($isunknown(o_mtime))) begin violations++ ; if (!bad_o_mtime) begin bad_o_mtime = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_mtime is unknown (%b) at %0t", o_mtime, $time) ; end end
        if (($isunknown(o_periph_addr))) begin violations++ ; if (!bad_o_periph_addr) begin bad_o_periph_addr = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_addr is unknown (%b) at %0t", o_periph_addr, $time) ; end end
        if (($isunknown(o_periph_wdata))) begin violations++ ; if (!bad_o_periph_wdata) begin bad_o_periph_wdata = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_wdata is unknown (%b) at %0t", o_periph_wdata, $time) ; end end
        if (($isunknown(o_periph_bmsk))) begin violations++ ; if (!bad_o_periph_bmsk) begin bad_o_periph_bmsk = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_bmsk is unknown (%b) at %0t", o_periph_bmsk, $time) ; end end
        if (($isunknown(o_periph_wren))) begin violations++ ; if (!bad_o_periph_wren) begin bad_o_periph_wren = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_wren is unknown (%b) at %0t", o_periph_wren, $time) ; end end
        if (($isunknown(o_periph_valid))) begin violations++ ; if (!bad_o_periph_valid) begin bad_o_periph_valid = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_valid is unknown (%b) at %0t", o_periph_valid, $time) ; end end
        if (($isunknown(o_periph_ready))) begin violations++ ; if (!bad_o_periph_ready) begin bad_o_periph_ready = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_periph_ready is unknown (%b) at %0t", o_periph_ready, $time) ; end end
        if (($countbits(o_sdram_addr, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_addr) begin bad_o_sdram_addr = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_addr is unknown (%b) at %0t", o_sdram_addr, $time) ; end end
        if (($countbits(o_sdram_ba, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_ba) begin bad_o_sdram_ba = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_ba is unknown (%b) at %0t", o_sdram_ba, $time) ; end end
        if (($countbits(o_sdram_cas_n, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_cas_n) begin bad_o_sdram_cas_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_cas_n is unknown (%b) at %0t", o_sdram_cas_n, $time) ; end end
        if (($countbits(o_sdram_cke, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_cke) begin bad_o_sdram_cke = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_cke is unknown (%b) at %0t", o_sdram_cke, $time) ; end end
        if (($countbits(o_sdram_cs_n, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_cs_n) begin bad_o_sdram_cs_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_cs_n is unknown (%b) at %0t", o_sdram_cs_n, $time) ; end end
        if (($countbits(o_sdram_dqm, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_dqm) begin bad_o_sdram_dqm = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_dqm is unknown (%b) at %0t", o_sdram_dqm, $time) ; end end
        if (($countbits(o_sdram_ras_n, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_ras_n) begin bad_o_sdram_ras_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_ras_n is unknown (%b) at %0t", o_sdram_ras_n, $time) ; end end
        if (($countbits(o_sdram_we_n, 1'bx) != 0)) begin violations++ ; if (!bad_o_sdram_we_n) begin bad_o_sdram_we_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_sdram_we_n is unknown (%b) at %0t", o_sdram_we_n, $time) ; end end
        if (($isunknown(o_uart0_tx))) begin violations++ ; if (!bad_o_uart0_tx) begin bad_o_uart0_tx = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart0_tx is unknown (%b) at %0t", o_uart0_tx, $time) ; end end
        if (($isunknown(o_uart0_rts_n))) begin violations++ ; if (!bad_o_uart0_rts_n) begin bad_o_uart0_rts_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart0_rts_n is unknown (%b) at %0t", o_uart0_rts_n, $time) ; end end
        if (($isunknown(o_uart1_tx))) begin violations++ ; if (!bad_o_uart1_tx) begin bad_o_uart1_tx = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart1_tx is unknown (%b) at %0t", o_uart1_tx, $time) ; end end
        if (($isunknown(o_uart1_rts_n))) begin violations++ ; if (!bad_o_uart1_rts_n) begin bad_o_uart1_rts_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart1_rts_n is unknown (%b) at %0t", o_uart1_rts_n, $time) ; end end
        if (($isunknown(o_uart2_tx))) begin violations++ ; if (!bad_o_uart2_tx) begin bad_o_uart2_tx = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart2_tx is unknown (%b) at %0t", o_uart2_tx, $time) ; end end
        if (($isunknown(o_uart3_tx))) begin violations++ ; if (!bad_o_uart3_tx) begin bad_o_uart3_tx = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_uart3_tx is unknown (%b) at %0t", o_uart3_tx, $time) ; end end
        if (($isunknown(o_qspi0_sck))) begin violations++ ; if (!bad_o_qspi0_sck) begin bad_o_qspi0_sck = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi0_sck is unknown (%b) at %0t", o_qspi0_sck, $time) ; end end
        if (($isunknown(o_qspi0_io))) begin violations++ ; if (!bad_o_qspi0_io) begin bad_o_qspi0_io = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi0_io is unknown (%b) at %0t", o_qspi0_io, $time) ; end end
        if (($isunknown(o_qspi0_io_oe))) begin violations++ ; if (!bad_o_qspi0_io_oe) begin bad_o_qspi0_io_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi0_io_oe is unknown (%b) at %0t", o_qspi0_io_oe, $time) ; end end
        if (($isunknown(o_qspi0_cs_n))) begin violations++ ; if (!bad_o_qspi0_cs_n) begin bad_o_qspi0_cs_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi0_cs_n is unknown (%b) at %0t", o_qspi0_cs_n, $time) ; end end
        if (($isunknown(o_i2c0_scl_oe))) begin violations++ ; if (!bad_o_i2c0_scl_oe) begin bad_o_i2c0_scl_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_i2c0_scl_oe is unknown (%b) at %0t", o_i2c0_scl_oe, $time) ; end end
        if (($isunknown(o_i2c0_sda_oe))) begin violations++ ; if (!bad_o_i2c0_sda_oe) begin bad_o_i2c0_sda_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_i2c0_sda_oe is unknown (%b) at %0t", o_i2c0_sda_oe, $time) ; end end
        if (($isunknown(o_spi1_sck))) begin violations++ ; if (!bad_o_spi1_sck) begin bad_o_spi1_sck = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi1_sck is unknown (%b) at %0t", o_spi1_sck, $time) ; end end
        if (($isunknown(o_spi1_mosi))) begin violations++ ; if (!bad_o_spi1_mosi) begin bad_o_spi1_mosi = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi1_mosi is unknown (%b) at %0t", o_spi1_mosi, $time) ; end end
        if (($isunknown(o_spi1_cs_n))) begin violations++ ; if (!bad_o_spi1_cs_n) begin bad_o_spi1_cs_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi1_cs_n is unknown (%b) at %0t", o_spi1_cs_n, $time) ; end end
        if (($isunknown(o_spi2_sck))) begin violations++ ; if (!bad_o_spi2_sck) begin bad_o_spi2_sck = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi2_sck is unknown (%b) at %0t", o_spi2_sck, $time) ; end end
        if (($isunknown(o_spi2_mosi))) begin violations++ ; if (!bad_o_spi2_mosi) begin bad_o_spi2_mosi = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi2_mosi is unknown (%b) at %0t", o_spi2_mosi, $time) ; end end
        if (($isunknown(o_spi2_cs_n))) begin violations++ ; if (!bad_o_spi2_cs_n) begin bad_o_spi2_cs_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_spi2_cs_n is unknown (%b) at %0t", o_spi2_cs_n, $time) ; end end
        if (($isunknown(o_i2c1_scl_oe))) begin violations++ ; if (!bad_o_i2c1_scl_oe) begin bad_o_i2c1_scl_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_i2c1_scl_oe is unknown (%b) at %0t", o_i2c1_scl_oe, $time) ; end end
        if (($isunknown(o_i2c1_sda_oe))) begin violations++ ; if (!bad_o_i2c1_sda_oe) begin bad_o_i2c1_sda_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_i2c1_sda_oe is unknown (%b) at %0t", o_i2c1_sda_oe, $time) ; end end
        if (($isunknown(o_qspi1_sck))) begin violations++ ; if (!bad_o_qspi1_sck) begin bad_o_qspi1_sck = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi1_sck is unknown (%b) at %0t", o_qspi1_sck, $time) ; end end
        if (($isunknown(o_qspi1_io))) begin violations++ ; if (!bad_o_qspi1_io) begin bad_o_qspi1_io = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi1_io is unknown (%b) at %0t", o_qspi1_io, $time) ; end end
        if (($isunknown(o_qspi1_io_oe))) begin violations++ ; if (!bad_o_qspi1_io_oe) begin bad_o_qspi1_io_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi1_io_oe is unknown (%b) at %0t", o_qspi1_io_oe, $time) ; end end
        if (($isunknown(o_qspi1_cs_n))) begin violations++ ; if (!bad_o_qspi1_cs_n) begin bad_o_qspi1_cs_n = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_qspi1_cs_n is unknown (%b) at %0t", o_qspi1_cs_n, $time) ; end end
        if (($isunknown(o_gpio_out))) begin violations++ ; if (!bad_o_gpio_out) begin bad_o_gpio_out = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_gpio_out is unknown (%b) at %0t", o_gpio_out, $time) ; end end
        if (($isunknown(o_gpio_oe))) begin violations++ ; if (!bad_o_gpio_oe) begin bad_o_gpio_oe = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_gpio_oe is unknown (%b) at %0t", o_gpio_oe, $time) ; end end
        if (($isunknown(o_timer0_ch))) begin violations++ ; if (!bad_o_timer0_ch) begin bad_o_timer0_ch = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer0_ch is unknown (%b) at %0t", o_timer0_ch, $time) ; end end
        if (($isunknown(o_timer0_chn))) begin violations++ ; if (!bad_o_timer0_chn) begin bad_o_timer0_chn = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer0_chn is unknown (%b) at %0t", o_timer0_chn, $time) ; end end
        if (($isunknown(o_timer0_trgo))) begin violations++ ; if (!bad_o_timer0_trgo) begin bad_o_timer0_trgo = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer0_trgo is unknown (%b) at %0t", o_timer0_trgo, $time) ; end end
        if (($isunknown(o_timer1_ch))) begin violations++ ; if (!bad_o_timer1_ch) begin bad_o_timer1_ch = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer1_ch is unknown (%b) at %0t", o_timer1_ch, $time) ; end end
        if (($isunknown(o_timer2_ch))) begin violations++ ; if (!bad_o_timer2_ch) begin bad_o_timer2_ch = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer2_ch is unknown (%b) at %0t", o_timer2_ch, $time) ; end end
        if (($isunknown(o_timer3_ch))) begin violations++ ; if (!bad_o_timer3_ch) begin bad_o_timer3_ch = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_timer3_ch is unknown (%b) at %0t", o_timer3_ch, $time) ; end end
        if (($isunknown(o_dmi_req_ready))) begin violations++ ; if (!bad_o_dmi_req_ready) begin bad_o_dmi_req_ready = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_dmi_req_ready is unknown (%b) at %0t", o_dmi_req_ready, $time) ; end end
        if (($isunknown(o_dmi_rsp_data))) begin violations++ ; if (!bad_o_dmi_rsp_data) begin bad_o_dmi_rsp_data = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_dmi_rsp_data is unknown (%b) at %0t", o_dmi_rsp_data, $time) ; end end
        if (($isunknown(o_dmi_rsp_resp))) begin violations++ ; if (!bad_o_dmi_rsp_resp) begin bad_o_dmi_rsp_resp = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_dmi_rsp_resp is unknown (%b) at %0t", o_dmi_rsp_resp, $time) ; end end
        if (($isunknown(o_dmi_rsp_valid))) begin violations++ ; if (!bad_o_dmi_rsp_valid) begin bad_o_dmi_rsp_valid = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_dmi_rsp_valid is unknown (%b) at %0t", o_dmi_rsp_valid, $time) ; end end
        if (($isunknown(o_jtag_tdo))) begin violations++ ; if (!bad_o_jtag_tdo) begin bad_o_jtag_tdo = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_jtag_tdo is unknown (%b) at %0t", o_jtag_tdo, $time) ; end end
        if (($isunknown(o_debug_halted))) begin violations++ ; if (!bad_o_debug_halted) begin bad_o_debug_halted = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_halted is unknown (%b) at %0t", o_debug_halted, $time) ; end end
        if (($isunknown(o_debug_running))) begin violations++ ; if (!bad_o_debug_running) begin bad_o_debug_running = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_running is unknown (%b) at %0t", o_debug_running, $time) ; end end
        if (($isunknown(o_debug_resumeack))) begin violations++ ; if (!bad_o_debug_resumeack) begin bad_o_debug_resumeack = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_resumeack is unknown (%b) at %0t", o_debug_resumeack, $time) ; end end
        if (($isunknown(o_debug_dpc))) begin violations++ ; if (!bad_o_debug_dpc) begin bad_o_debug_dpc = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_dpc is unknown (%b) at %0t", o_debug_dpc, $time) ; end end
        if (($isunknown(o_debug_cause))) begin violations++ ; if (!bad_o_debug_cause) begin bad_o_debug_cause = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_cause is unknown (%b) at %0t", o_debug_cause, $time) ; end end
        if (($isunknown(o_debug_prv))) begin violations++ ; if (!bad_o_debug_prv) begin bad_o_debug_prv = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_prv is unknown (%b) at %0t", o_debug_prv, $time) ; end end
        if (($isunknown(o_debug_ndmreset))) begin violations++ ; if (!bad_o_debug_ndmreset) begin bad_o_debug_ndmreset = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_ndmreset is unknown (%b) at %0t", o_debug_ndmreset, $time) ; end end
        if (($isunknown(o_debug_hartreset))) begin violations++ ; if (!bad_o_debug_hartreset) begin bad_o_debug_hartreset = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_hartreset is unknown (%b) at %0t", o_debug_hartreset, $time) ; end end
        if (($isunknown(o_debug_dmactive))) begin violations++ ; if (!bad_o_debug_dmactive) begin bad_o_debug_dmactive = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_debug_dmactive is unknown (%b) at %0t", o_debug_dmactive, $time) ; end end
        if (($isunknown(o_imem_access_fault))) begin violations++ ; if (!bad_o_imem_access_fault) begin bad_o_imem_access_fault = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_imem_access_fault is unknown (%b) at %0t", o_imem_access_fault, $time) ; end end
        if (($isunknown(o_load_access_fault))) begin violations++ ; if (!bad_o_load_access_fault) begin bad_o_load_access_fault = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_load_access_fault is unknown (%b) at %0t", o_load_access_fault, $time) ; end end
        if (($isunknown(o_store_access_fault))) begin violations++ ; if (!bad_o_store_access_fault) begin bad_o_store_access_fault = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_store_access_fault is unknown (%b) at %0t", o_store_access_fault, $time) ; end end
        if (($isunknown(o_bus_unmapped))) begin violations++ ; if (!bad_o_bus_unmapped) begin bad_o_bus_unmapped = 1'b1 ; $error("SOC-OUTPUT-CHECK: o_bus_unmapped is unknown (%b) at %0t", o_bus_unmapped, $time) ; end end
    end
end

int unsigned reset_checked ;
always @(negedge i_clk) begin
    if (i_rstn && since_release == 8) begin
        reset_checked++ ; if (o_gpio_oe !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_gpio_oe is %b a few clocks after reset, expected the reset value", o_gpio_oe) ; end
        reset_checked++ ; if (o_uart0_tx !== 1'b1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_uart0_tx is %b a few clocks after reset, expected the reset value", o_uart0_tx) ; end
        reset_checked++ ; if (o_uart1_tx !== 1'b1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_uart1_tx is %b a few clocks after reset, expected the reset value", o_uart1_tx) ; end
        reset_checked++ ; if (o_uart2_tx !== 1'b1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_uart2_tx is %b a few clocks after reset, expected the reset value", o_uart2_tx) ; end
        reset_checked++ ; if (o_uart3_tx !== 1'b1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_uart3_tx is %b a few clocks after reset, expected the reset value", o_uart3_tx) ; end
        reset_checked++ ; if (o_qspi0_cs_n !== '1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi0_cs_n is %b a few clocks after reset, expected the reset value", o_qspi0_cs_n) ; end
        reset_checked++ ; if (o_qspi0_sck !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi0_sck is %b a few clocks after reset, expected the reset value", o_qspi0_sck) ; end
        reset_checked++ ; if (o_qspi1_cs_n !== '1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi1_cs_n is %b a few clocks after reset, expected the reset value", o_qspi1_cs_n) ; end
        reset_checked++ ; if (o_qspi1_sck !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi1_sck is %b a few clocks after reset, expected the reset value", o_qspi1_sck) ; end
        reset_checked++ ; if (o_i2c0_scl_oe !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_i2c0_scl_oe is %b a few clocks after reset, expected the reset value", o_i2c0_scl_oe) ; end
        reset_checked++ ; if (o_i2c0_sda_oe !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_i2c0_sda_oe is %b a few clocks after reset, expected the reset value", o_i2c0_sda_oe) ; end
        reset_checked++ ; if (o_spi1_cs_n !== '1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_spi1_cs_n is %b a few clocks after reset, expected the reset value", o_spi1_cs_n) ; end
        reset_checked++ ; if (o_spi1_sck !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_spi1_sck is %b a few clocks after reset, expected the reset value", o_spi1_sck) ; end
        reset_checked++ ; if (o_spi2_cs_n !== '1) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_spi2_cs_n is %b a few clocks after reset, expected the reset value", o_spi2_cs_n) ; end
        reset_checked++ ; if (o_spi2_sck !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_spi2_sck is %b a few clocks after reset, expected the reset value", o_spi2_sck) ; end
        reset_checked++ ; if (o_i2c1_scl_oe !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_i2c1_scl_oe is %b a few clocks after reset, expected the reset value", o_i2c1_scl_oe) ; end
        reset_checked++ ; if (o_i2c1_sda_oe !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_i2c1_sda_oe is %b a few clocks after reset, expected the reset value", o_i2c1_sda_oe) ; end
        reset_checked++ ; if (o_timer0_ch !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_timer0_ch is %b a few clocks after reset, expected the reset value", o_timer0_ch) ; end
        reset_checked++ ; if (o_timer1_ch !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_timer1_ch is %b a few clocks after reset, expected the reset value", o_timer1_ch) ; end
        reset_checked++ ; if (o_timer2_ch !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_timer2_ch is %b a few clocks after reset, expected the reset value", o_timer2_ch) ; end
        reset_checked++ ; if (o_timer3_ch !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_timer3_ch is %b a few clocks after reset, expected the reset value", o_timer3_ch) ; end
        reset_checked++ ; if (o_periph_valid !== 1'b0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_periph_valid is %b a few clocks after reset, expected the reset value", o_periph_valid) ; end
    end
end

int unsigned reset_low_checked ;

bit clock_started ;
always @(posedge i_clk) clock_started <= 1'b1 ;
always @(negedge i_clk) begin
    bit low_at_edge ;
    low_at_edge = (!i_rstn) && (clock_started) ;
    #1 ;
    if ((low_at_edge) && (!i_rstn)) begin
        reset_low_checked++ ; if (o_qspi0_io_oe !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi0_io_oe is %b while i_rstn is low, no pad may be driven in reset", o_qspi0_io_oe) ; end
        reset_low_checked++ ; if (o_qspi1_io_oe !== '0) begin violations++ ; $error("SOC-OUTPUT-CHECK: o_qspi1_io_oe is %b while i_rstn is low, no pad may be driven in reset", o_qspi1_io_oe) ; end
    end
end

final begin
    if (samples == 0) $display("SOC-OUTPUT-CHECK : no scan happened") ;
    else if (violations == 0) $display("SOC-OUTPUT-CHECK PASS - %0d scans of 65 outputs, none unknown, %0d reset values checked, %0d checks in reset", samples, reset_checked, reset_low_checked) ;
    else $display("SOC-OUTPUT-CHECK FAILED - %0d unknown outputs in %0d scans", violations, samples) ;
end

endmodule

bind soc soc_output_check #(.NUM_TIMER_CH(NUM_TIMER_CH)) u_soc_output_check (.*, .dummy(1'b0));
