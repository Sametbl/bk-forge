/*
 * Filename    : clint_sswi.sv
 * Module Name : clint_sswi
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : ACLINT Supervisor-level Software Interrupt device (SSWI).
 */

`include "global_defines.svh"
module clint_sswi #(
    parameter int          NUM_HART  = 1                                            ,
    parameter logic [31:0] BASE_ADDR = (`CLINT_BASE_ADDR + `CLINT_SSWI_BASE_OFFSET)
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  logic [31:0]            i_bus_addr     ,
    input  logic [31:0]            i_bus_wdata    ,
    input  logic [3:0]             i_bus_bmask    ,
    input  logic                   i_bus_wren     ,
    input  logic                   i_bus_valid    ,

    input  logic [NUM_HART -1:0]   i_ssip_clear   ,

    output logic [31:0]            o_bus_rdata    ,
    output logic                   o_bus_hit      ,
    output logic [NUM_HART -1:0]   o_ssip_set     ,
    output logic [NUM_HART -1:0]   o_ssip
);

logic bus_aligned ;
logic bus_write   ;

assign bus_aligned = (i_bus_addr[1:0] == 2'b00)               ;
assign bus_write   = (i_bus_valid & i_bus_wren) & bus_aligned ;

logic [NUM_HART -1:0] setssip_hit ;
logic [NUM_HART -1:0] setssip_set ;
logic [NUM_HART -1:0] ssip_d      ;
logic [NUM_HART -1:0] ssip_q      ;

generate
for (genvar h = 0; h < NUM_HART; h++) begin : gen_hart_setssip
    localparam logic [31:0] SETSSIP_ADDR = BASE_ADDR + 32'(4*h) ;

    assign setssip_hit[h] = bus_aligned & (i_bus_addr == SETSSIP_ADDR)                     ;
    assign setssip_set[h] = setssip_hit[h] & bus_write & i_bus_bmask[0] & i_bus_wdata[0]   ;
    assign ssip_d[h]      = (ssip_q[h] | setssip_set[h]) & ~i_ssip_clear[h]                ;

    always_ff @(posedge i_clk, negedge i_rstn) begin : ssip_level_register
        if (!i_rstn) ssip_q[h] <= 1'b0      ;
        else         ssip_q[h] <= ssip_d[h] ;
    end
end
endgenerate

assign o_bus_rdata = (32'h0000_0000) ;
assign o_bus_hit   = (|setssip_hit ) ;
assign o_ssip_set  = (setssip_set  ) ;
assign o_ssip      = (ssip_q       ) ;

endmodule
