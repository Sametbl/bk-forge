/*
 * Filename    : clint_mswi.sv
 * Module Name : clint_mswi
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : ACLINT Machine-level Software Interrupt device (MSWI).
 */

`include "global_defines.svh"
module clint_mswi #(
    parameter int          NUM_HART  = 1                                            ,
    parameter logic [31:0] BASE_ADDR = (`CLINT_BASE_ADDR + `CLINT_MSWI_BASE_OFFSET)
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  logic [31:0]            i_bus_addr     ,
    input  logic [31:0]            i_bus_wdata    ,
    input  logic [3:0]             i_bus_bmask    ,
    input  logic                   i_bus_wren     ,
    input  logic                   i_bus_valid    ,

    output logic [31:0]            o_bus_rdata    ,
    output logic                   o_bus_hit      ,
    output logic [NUM_HART -1:0]   o_msip
);

logic bus_aligned ;
logic bus_write   ;

assign bus_aligned = (i_bus_addr[1:0] == 2'b00)               ;
assign bus_write   = (i_bus_valid & i_bus_wren) & bus_aligned ;

logic [NUM_HART -1:0] msip_hit    ;
logic [NUM_HART -1:0] msip_wren   ;
logic [NUM_HART -1:0] msip_q      ;
logic [31:0]          rdata_chain [NUM_HART+1] ;

assign rdata_chain[0] = 32'h0000_0000 ;

generate
for (genvar h = 0; h < NUM_HART; h++) begin : gen_hart_msip
    localparam logic [31:0] MSIP_ADDR = BASE_ADDR + 32'(4*h) ;

    assign msip_hit[h]      = bus_aligned & (i_bus_addr == MSIP_ADDR)  ;
    assign msip_wren[h]     = msip_hit[h] & bus_write & i_bus_bmask[0] ;
    assign rdata_chain[h+1] = rdata_chain[h] | {31'h0000_0000, (msip_hit[h] & msip_q[h])} ;

    always_ff @(posedge i_clk, negedge i_rstn) begin : msip_register
        if      (!i_rstn     ) msip_q[h] <= 1'b0           ;
        else if (msip_wren[h]) msip_q[h] <= i_bus_wdata[0] ;
    end
end
endgenerate

logic [31:0] mswi_rdata ;

assign mswi_rdata = rdata_chain[NUM_HART] ;

assign o_bus_rdata = (mswi_rdata) ;
assign o_bus_hit   = (|msip_hit ) ;
assign o_msip      = (msip_q    ) ;

endmodule
