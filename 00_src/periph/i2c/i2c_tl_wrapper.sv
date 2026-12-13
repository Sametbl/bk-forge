/*
 * Filename    : i2c_tl_wrapper.sv
 * Module Name : i2c_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The I2C master behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module i2c_tl_wrapper #(
    parameter logic [31:0] BASE_ADDR       = `I2C0_BASE_ADDR ,
    parameter logic [31:0] ADDR_MASK       = 32'h0000_FFFF   ,
    parameter int unsigned FIFO_DEPTH      = 16              ,
    parameter int unsigned CMD_DEPTH       = 8               ,
    parameter int unsigned FILTER_STAGES   = 3               ,
    parameter bit          MULTI_MASTER    = 1'b0            ,
    parameter int unsigned BUSY_LIMIT      = 16000000        ,
    parameter int unsigned STRETCH_LIMIT   = 16000000        ,
    parameter logic [15:0] SCL_LOW_RESET   = 16'd250         ,
    parameter logic [15:0] SCL_HIGH_RESET  = 16'd240         ,
    parameter logic [31:0] VERSION         = 32'h0001_0200
)(

    input  logic         i_clk         ,
    input  logic         i_rstn        ,

    input  tl_a_chan_t   i_a           ,
    input  logic         i_a_valid     ,
    output logic         o_a_ready     ,

    output tl_d_chan_t   o_d           ,
    output logic         o_d_valid     ,
    input  logic         i_d_ready     ,

    output logic         o_scl_oe      ,
    output logic         o_sda_oe      ,
    input  logic         i_scl         ,
    input  logic         i_sda         ,

    output logic         o_intr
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
) u_i2c_dev (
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

i2c #(
    .BASE_ADDR       (BASE_ADDR       ),
    .ADDR_MASK       (ADDR_MASK       ),
    .FIFO_DEPTH      (FIFO_DEPTH      ),
    .CMD_DEPTH       (CMD_DEPTH       ),
    .FILTER_STAGES   (FILTER_STAGES   ),
    .MULTI_MASTER    (MULTI_MASTER    ),
    .BUSY_LIMIT      (BUSY_LIMIT      ),
    .STRETCH_LIMIT   (STRETCH_LIMIT   ),
    .SCL_LOW_RESET   (SCL_LOW_RESET   ),
    .SCL_HIGH_RESET  (SCL_HIGH_RESET  ),
    .VERSION         (VERSION         )
) u_i2c (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_bus_addr    (mem_addr      ),
    .i_bus_wdata   (mem_wdata     ),
    .i_bus_bmask   (mem_bmsk      ),
    .i_bus_wren    (mem_wren      ),
    .i_bus_valid   (mem_valid     ),
    .o_bus_rdata   (mem_rdata     ),
    .o_bus_hit     (mem_hit       ),
    .o_scl_oe      (o_scl_oe      ),
    .o_sda_oe      (o_sda_oe      ),
    .i_scl         (i_scl         ),
    .i_sda         (i_sda         ),
    .o_intr        (o_intr        )
);

endmodule
