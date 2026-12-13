/*
 * Filename    : prd_ras.sv
 * Module Name : prd_ras
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Return Address Stack, the target predictor for RET.
 */

`include "global_defines.svh"

module prd_ras #(
    parameter int ENTRIES = `PRD_RAS_ENTRIES                     ,
    parameter int PTR_W   = (ENTRIES <= 1) ? 1 : $clog2(ENTRIES)
)(

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic         i_push         ,
    input  logic [31:0]  i_push_addr    ,

    input  logic         i_pop          ,
    output logic [31:0]  o_top          ,
    output logic         o_valid        ,

    input  logic                  i_load        ,
    input  logic [PTR_W -1:0]     i_load_ptr    ,
    input  logic [PTR_W :0]       i_load_count  ,
    input  logic [31:0]           i_load_top    ,
    input  logic [ENTRIES -1:0][31:0] i_load_stack ,

    output logic [PTR_W -1:0]     o_next_ptr    ,
    output logic [PTR_W :0]       o_next_count  ,
    output logic [31:0]           o_next_top    ,
    output logic [ENTRIES -1:0][31:0] o_next_stack
);

logic push_only    ;
logic pop_only     ;
logic push_and_pop ;

assign push_only    = (i_push) & ~(i_pop ) ;
assign pop_only     = (i_pop ) & ~(i_push) ;
assign push_and_pop = (i_push) &  (i_pop ) ;

logic [PTR_W -1:0] ptr_d      ;
logic [PTR_W -1:0] ptr_q      ;
logic              ptr_en     ;
logic [PTR_W -1:0] top_index  ;
logic [PTR_W -1:0] next_index ;

assign top_index  = ptr_q - PTR_W'(1)        ;
assign next_index = ptr_q - PTR_W'(2)        ;
assign ptr_en     = (push_only) | (pop_only) ;

always_comb begin : stack_pointer_next
    if      (push_only) ptr_d = ptr_q + PTR_W'(1) ;
    else                ptr_d = ptr_q - PTR_W'(1) ;
end

assign o_next_ptr = (ptr_en) ? ptr_d : ptr_q ;

prim_register #(.WIDTH(PTR_W)) u_stack_pointer_reg (
    .i_clk   (i_clk                                ),
    .i_rstn  (i_rstn                               ),
    .i_en    (ptr_en | i_load                      ),
    .i_d     ((i_load) ? i_load_ptr : ptr_d        ),
    .o_q     (ptr_q                                )
);

logic [PTR_W:0] count_q     ;
logic [PTR_W:0] count_d     ;
logic           count_en    ;
logic           count_full  ;
logic           count_empty ;

assign count_full  = (count_q == (PTR_W+1)'(ENTRIES))                      ;
assign count_empty = (count_q == (PTR_W+1)'(0)      )                      ;
assign count_en    = (push_only & ~count_full) | (pop_only & ~count_empty) ;

always_comb begin : occupancy_next
    if      (push_only) count_d = count_q + (PTR_W+1)'(1) ;
    else                count_d = count_q - (PTR_W+1)'(1) ;
end

assign o_next_count = (count_en) ? count_d : count_q ;

prim_register #(.WIDTH(PTR_W+1)) u_occupancy_reg (
    .i_clk   (i_clk                                  ),
    .i_rstn  (i_rstn                                 ),
    .i_en    (count_en | i_load                      ),
    .i_d     ((i_load) ? i_load_count : count_d      ),
    .o_q     (count_q                                )
);

logic [ENTRIES -1:0][31:0] stack ;
logic [PTR_W -1:0] wr_index        ;

always_comb begin : write_index_select
    if      (push_and_pop) wr_index = top_index ;
    else                   wr_index = ptr_q     ;
end

always_ff @(posedge i_clk) begin : stack_write
    if      (i_load) stack           <= i_load_stack ;
    else if (i_push) stack[wr_index] <= i_push_addr  ;
end

always_comb begin : stack_next
    o_next_stack = stack ;
    if (i_push) o_next_stack[wr_index] = i_push_addr ;
end

logic [31:0] top_q  ;
logic [31:0] top_d  ;
logic        top_en ;

assign top_en = (i_push) | (pop_only & ~count_empty) ;

always_comb begin : top_of_stack_next
    if      (i_push) top_d = i_push_addr       ;
    else             top_d = stack[next_index] ;
end

assign o_next_top = (top_en) ? top_d : top_q ;

prim_register #(.WIDTH(32)) u_top_of_stack_reg (
    .i_clk   (i_clk                              ),
    .i_rstn  (i_rstn                             ),
    .i_en    (top_en | i_load                    ),
    .i_d     ((i_load) ? i_load_top : top_d      ),
    .o_q     (top_q                              )
);

assign o_top   = top_q        ;
assign o_valid = ~count_empty ;

endmodule
