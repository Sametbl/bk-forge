/*
 * Filename    : soc_boot_rom_tl.sv
 * Module Name : soc_boot_rom_tl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Chip boot ROM (generated case table) behind the SoC TileLink TL-UH device adapter.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module soc_boot_rom_tl #(
    parameter logic [31:0] ADDR_MASK = `SOC_BOOT_ROM_ADDR_MASK
)(

    input  logic       i_clk     ,
    input  logic       i_rstn    ,

    input  tl_a_chan_t i_a       ,
    input  logic       i_a_valid ,
    output logic       o_a_ready ,
    output tl_d_chan_t o_d       ,
    output logic       o_d_valid ,
    input  logic       i_d_ready
);

logic [TL_ADDR_W -1:0] mem_req_addr  ;
logic [TL_DATA_W -1:0] mem_req_wdata ;
logic [TL_MASK_W -1:0] mem_req_bmsk  ;
logic                  mem_req_wren  ;
logic                  mem_req_valid ;
logic                  mem_req_ready ;
logic [TL_DATA_W -1:0] mem_rsp_rdata ;
logic                  mem_rsp_valid ;
logic                  mem_rsp_ready ;
logic                  mem_rsp_err   ;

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
    .i_mem_err     (mem_rsp_err   ),
    .o_mem_ready   (mem_rsp_ready )
);

logic        busy_q     ;
logic        err_q      ;
logic        mem_accept ;
logic        busy_done  ;
logic [31:0] rom_q      ;

assign mem_req_ready = (~busy_q) | (mem_rsp_ready) ;
assign mem_accept    = (mem_req_valid) & (mem_req_ready) ;
assign busy_done     = (busy_q) & (mem_rsp_ready) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_register
    if      (!i_rstn   ) busy_q <= 1'b0 ;
    else if (mem_accept) busy_q <= 1'b1 ;
    else if (busy_done ) busy_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : error_register
    if      (!i_rstn   ) err_q <= 1'b0         ;
    else if (mem_accept) err_q <= mem_req_wren ;
end

soc_boot_rom_array u_rom (
    .i_clk   (i_clk                      ),
    .i_en    (mem_accept & ~mem_req_wren ),
    .i_addr  (mem_req_addr[15:2]         ),
    .o_data  (rom_q                      )
);

assign mem_rsp_rdata = (rom_q ) ;
assign mem_rsp_valid = (busy_q) ;
assign mem_rsp_err   = (err_q ) ;

logic unused ;
assign unused = ^{mem_req_wdata, mem_req_bmsk} ;

endmodule
