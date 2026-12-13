/*
 * Filename    : plic_tl_wrapper.sv
 * Module Name : plic_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The PLIC behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module plic_tl_wrapper #(
    parameter int          NUM_SOURCE  = `PLIC_NUM_SOURCE  ,
    parameter int          NUM_CONTEXT = `PLIC_NUM_CONTEXT ,
    parameter int          PRIO_WIDTH  = `PLIC_PRIO_WIDTH  ,
    parameter logic [31:0] BASE_ADDR   = `PLIC_BASE_ADDR
)(

    input  logic                        i_clk               ,
    input  logic                        i_rstn              ,

    input  logic [NUM_SOURCE -1:0]      i_irq               ,
    input  logic [NUM_SOURCE -1:0]      i_cfg_edge          ,
    input  logic [NUM_SOURCE -1:0]      i_cfg_active_low    ,

    input  tl_a_chan_t                  i_a                 ,
    input  logic                        i_a_valid           ,
    output logic                        o_a_ready           ,

    output tl_d_chan_t                  o_d                 ,
    output logic                        o_d_valid           ,
    input  logic                        i_d_ready           ,

    output logic [NUM_CONTEXT -1:0]     o_eip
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
) u_plic_dev (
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

plic #(
    .NUM_SOURCE   (NUM_SOURCE  ),
    .NUM_CONTEXT  (NUM_CONTEXT ),
    .PRIO_WIDTH   (PRIO_WIDTH  ),
    .BASE_ADDR    (BASE_ADDR   )
) u_plic (
    .i_clk             (i_clk            ),
    .i_rstn            (i_rstn           ),
    .i_irq             (i_irq            ),
    .i_cfg_edge        (i_cfg_edge       ),
    .i_cfg_active_low  (i_cfg_active_low ),
    .i_bus_addr        (mem_addr         ),
    .i_bus_wdata       (mem_wdata        ),
    .i_bus_bmask       (mem_bmsk         ),
    .i_bus_wren        (mem_wren         ),
    .i_bus_valid       (mem_valid        ),
    .o_bus_rdata       (mem_rdata        ),
    .o_bus_hit         (mem_hit          ),
    .o_eip             (o_eip            )
);

`ifdef SIM
logic        db_plic_hit   ;
logic [31:0] db_plic_addr  ;
logic [31:0] db_plic_rdata ;

assign db_plic_hit   = (mem_hit  ) ;
assign db_plic_addr  = (mem_addr ) ;
assign db_plic_rdata = (mem_rdata) ;
`endif

endmodule
