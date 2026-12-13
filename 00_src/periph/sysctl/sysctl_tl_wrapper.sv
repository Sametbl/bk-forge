/*
 * Filename    : sysctl_tl_wrapper.sv
 * Module Name : sysctl_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : System control (reset cause, software reset, watchdog) behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module sysctl_tl_wrapper #(
    parameter logic [31:0] BASE_ADDR = `SYSCTL_BASE_ADDR ,
    parameter logic [31:0] CLOCK_HZ  = 32'd150_000_000
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,
    input  logic         i_sys_rstn         ,

    input  tl_a_chan_t   i_a                ,
    input  logic         i_a_valid          ,
    output logic         o_a_ready          ,

    output tl_d_chan_t   o_d                ,
    output logic         o_d_valid          ,
    input  logic         i_d_ready          ,

    input  logic         i_hart_halted      ,
    input  logic         i_ndmreset         ,

    output logic         o_watchdog_bark_interrupt ,
    output logic         o_watchdog_bite           ,
    output logic         o_soft_reset
);

logic [TL_ADDR_W -1:0] mem_addr  ;
logic [TL_DATA_W -1:0] mem_wdata ;
logic [TL_MASK_W -1:0] mem_bmsk  ;
logic                  mem_wren  ;
logic                  mem_valid ;
logic [31:0]           mem_rdata ;
logic                  mem_hit   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_sysctl_dev (
    .i_clk         (i_clk     ),
    .i_rstn        (i_rstn    ),
    .i_a           (i_a       ),
    .i_a_valid     (i_a_valid ),
    .o_a_ready     (o_a_ready ),
    .o_d           (o_d       ),
    .o_d_valid     (o_d_valid ),
    .i_d_ready     (i_d_ready ),
    .o_mem_addr    (mem_addr  ),
    .o_mem_wdata   (mem_wdata ),
    .o_mem_bmsk    (mem_bmsk  ),
    .o_mem_wren    (mem_wren  ),
    .o_mem_amo_en  (          ),
    .o_mem_amo_op  (          ),
    .o_mem_valid   (mem_valid ),
    .i_mem_ready   (1'b1      ),
    .i_mem_rdata   (mem_rdata ),
    .i_mem_valid   (mem_valid ),
    .i_mem_err     (1'b0      ),
    .o_mem_ready   (          )
);

sysctl #(
    .BASE_ADDR  (BASE_ADDR ),
    .CLOCK_HZ   (CLOCK_HZ  )
) u_sysctl (
    .i_clk             (i_clk             ),
    .i_rstn            (i_rstn            ),
    .i_sys_rstn        (i_sys_rstn        ),
    .i_bus_addr        (mem_addr          ),
    .i_bus_wdata       (mem_wdata         ),
    .i_bus_bmask       (mem_bmsk          ),
    .i_bus_wren        (mem_wren          ),
    .i_bus_valid       (mem_valid         ),
    .o_bus_rdata       (mem_rdata         ),
    .o_bus_hit         (mem_hit           ),
    .i_hart_halted     (i_hart_halted     ),
    .i_wdt_tick        (1'b0              ),
    .i_ndmreset        (i_ndmreset        ),
    .o_watchdog_bark_interrupt (o_watchdog_bark_interrupt ),
    .o_watchdog_bite           (o_watchdog_bite           ),
    .o_soft_reset              (o_soft_reset              )
);

endmodule
