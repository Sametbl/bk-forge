/*
 * Filename    : soc_ram_tl.sv
 * Module Name : soc_ram_tl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : soc_ram behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module soc_ram_tl #(
    parameter string       INIT_FILE              = ""                ,
    parameter bit          REQUIRE_IMAGE          = 1'b1              ,
    parameter bit          READ_ONLY              = 1'b0              ,
    parameter bit          ALLOW_PROGRAM_OVERRIDE = 1'b1              ,
    parameter bit          ALLOW_EXTRA_IMAGES     = 1'b1              ,
    parameter int unsigned SIZE                   = 2**23             ,
    parameter int unsigned APERTURE_SIZE          = 2**26             ,
    parameter int unsigned LATENCY_MAX            = 0                 ,
    parameter bit          LATENCY_RAND           = 1'b0              ,
    parameter logic [31:0] ADDR_MASK              = {TL_ADDR_W{1'b1}}
)(

    input  logic         i_clk     ,
    input  logic         i_rstn    ,

    input  tl_a_chan_t   i_a       ,
    input  logic         i_a_valid ,
    output logic         o_a_ready ,
    output tl_d_chan_t   o_d       ,
    output logic         o_d_valid ,
    input  logic         i_d_ready
);

logic [TL_ADDR_W -1:0] mem_req_addr  ;
logic [TL_DATA_W -1:0] mem_req_wdata ;
logic [TL_MASK_W -1:0] mem_req_bmsk  ;
logic                  mem_req_wren  ;
logic                  mem_req_valid ;
logic                  mem_req_ready ;
logic [31:0]           mem_rsp_rdata ;
logic                  mem_rsp_valid ;
logic                  mem_rsp_ready ;
logic                  mem_rsp_oor   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_MAX_SIZE ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB ),
    .SUPPORT_BURST  (1'b1        ),
    .AMO_MODE       (1           ),
    .WRITE_ACK      (1'b1        ),
    .ADDR_MASK      (ADDR_MASK   )
) u_dev (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_a           (i_a           ),
    .i_a_valid     (i_a_valid     ),
    .o_a_ready     (o_a_ready     ),
    .o_d           (o_d           ),
    .o_d_valid     (o_d_valid     ),
    .i_d_ready     (i_d_ready     ),
    .o_mem_addr    (mem_req_addr  ),
    .o_mem_wdata   (mem_req_wdata ),
    .o_mem_bmsk    (mem_req_bmsk  ),
    .o_mem_wren    (mem_req_wren  ),
    .o_mem_amo_en  (              ),
    .o_mem_amo_op  (              ),
    .o_mem_valid   (mem_req_valid ),
    .i_mem_ready   (mem_req_ready ),
    .i_mem_rdata   (mem_rsp_rdata ),
    .i_mem_valid   (mem_rsp_valid ),
    .i_mem_err     (mem_rsp_oor   ),
    .o_mem_ready   (mem_rsp_ready )
);

soc_ram #(
    .INIT_FILE               (INIT_FILE              ),
    .REQUIRE_IMAGE           (REQUIRE_IMAGE          ),
    .READ_ONLY               (READ_ONLY              ),
    .ALLOW_PROGRAM_OVERRIDE  (ALLOW_PROGRAM_OVERRIDE ),
    .ALLOW_EXTRA_IMAGES      (ALLOW_EXTRA_IMAGES     ),
    .SIZE                    (SIZE                   ),
    .APERTURE_SIZE           (APERTURE_SIZE          ),
    .LATENCY_MAX             (LATENCY_MAX            ),
    .LATENCY_RAND            (LATENCY_RAND           )
) u_ram (
    .i_clk    (i_clk         ),
    .i_rstn   (i_rstn        ),
    .i_addr   (mem_req_addr  ),
    .i_wdata  (mem_req_wdata ),
    .i_bmsk   (mem_req_bmsk  ),
    .i_wren   (mem_req_wren  ),
    .i_valid  (mem_req_valid ),
    .i_ready  (mem_rsp_ready ),
    .o_data   (mem_rsp_rdata ),
    .o_valid  (mem_rsp_valid ),
    .o_ready  (mem_req_ready ),
    .o_oor    (mem_rsp_oor   )
);

endmodule
