/*
 * Filename    : csr_counter64.sv
 * Module Name : csr_counter64
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] 64-bit machine counter, the shared body of mcycle and minstret.
 */

`include "global_defines.svh"
module csr_counter64 #(
    parameter logic [11:0] ADDR_LO = 12'hB00 ,
    parameter logic [11:0] ADDR_HI = 12'hB80
)(

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,
    input  logic         i_count_en     ,
    input  logic [1:0]   i_count_more   ,
    input  logic         i_count_back   ,
    input  logic         i_inhibit      ,
    output logic [63:0]  o_count
);

logic [63:0] count_d      ;
logic [63:0] count_q      ;
logic [63:0] count_sum    ;
logic [63:0] count_step   ;
logic        lo_addr_hit  ;
logic        hi_addr_hit  ;
logic        lo_wren      ;
logic        hi_wren      ;
logic        increment    ;
logic        decrement    ;
logic        count_down   ;
logic        count_update ;

assign lo_addr_hit  = (i_csr_waddr == ADDR_LO)        ;
assign hi_addr_hit  = (i_csr_waddr == ADDR_HI)        ;
assign lo_wren      = (i_csr_wren & lo_addr_hit)      ;
assign hi_wren      = (i_csr_wren & hi_addr_hit)      ;
assign increment    = (i_count_en   & ~i_inhibit)                 ;
assign decrement    = (i_count_back & ~i_inhibit)                 ;
assign count_update = (lo_wren | hi_wren | increment | decrement) ;

assign count_down = (decrement) & ~(increment)                                              ;
assign count_step = (count_down) ? 64'd1 : {61'h0, 3'(i_count_more) + {2'b00, ~decrement}} ;

prim_adder_64bit u_count_incrementer (
    .i_a     (count_q     ),
    .i_b     (count_step  ),
    .i_sub   (count_down  ),
    .o_sum   (count_sum   ),
    .o_cout  (            )
);

always_comb begin : counter_next_value
    if      (lo_wren) count_d = {count_q[63:32], i_csr_wdata     } ;
    else if (hi_wren) count_d = {i_csr_wdata   , count_q[31: 0]  } ;
    else              count_d = count_sum                          ;
end

prim_register #(.WIDTH(64)) u_count_reg (
    .i_clk   (i_clk        ),
    .i_rstn  (i_rstn       ),
    .i_en    (count_update ),
    .i_d     (count_d      ),
    .o_q     (count_q      )
);

assign o_count = count_q ;

endmodule
