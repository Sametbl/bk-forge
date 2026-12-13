/*
 * Filename    : spi_tl_wrapper.sv
 * Module Name : spi_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The SPI master behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module spi_tl_wrapper #(
    parameter logic [31:0] BASE_ADDR = 32'h1920_0000 ,
    parameter logic [31:0] ADDR_MASK = 32'h0000_FFFF ,
    parameter logic [15:0] DIV_RESET = 16'd4         ,
    parameter logic [15:0] IDLE_RESET= 16'd16        ,
    parameter logic [31:0] ID_VALUE  = 32'h5350_4901 ,
    parameter int unsigned FIFO_DEPTH= 64
)(

    input  logic         i_clk        ,
    input  logic         i_rstn       ,

    input  tl_a_chan_t   i_a          ,
    input  logic         i_a_valid    ,
    output logic         o_a_ready    ,

    output tl_d_chan_t   o_d          ,
    output logic         o_d_valid    ,
    input  logic         i_d_ready    ,

    output logic         o_sck        ,
    output logic         o_mosi       ,
    input  logic         i_miso       ,
    output logic [3:0]   o_cs_n       ,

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
) u_spi_dev (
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

spi #(
    .BASE_ADDR  (BASE_ADDR ),
    .ADDR_MASK  (ADDR_MASK ),
    .DIV_RESET  (DIV_RESET ),
    .IDLE_RESET (IDLE_RESET),
    .ID_VALUE   (ID_VALUE  ),
    .FIFO_DEPTH (FIFO_DEPTH)
) u_spi (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_bus_addr    (mem_addr      ),
    .i_bus_wdata   (mem_wdata     ),
    .i_bus_bmask   (mem_bmsk      ),
    .i_bus_wren    (mem_wren      ),
    .i_bus_valid   (mem_valid     ),
    .o_bus_rdata   (mem_rdata     ),
    .o_bus_hit     (mem_hit       ),
    .o_sck         (o_sck         ),
    .o_mosi        (o_mosi        ),
    .i_miso        (i_miso        ),
    .o_cs_n        (o_cs_n        ),
    .o_intr        (o_intr        )
);

endmodule
