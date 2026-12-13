/*
 * Filename    : fetch_ras_event.sv
 * Module Name : fetch_ras_event
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Turns a predicted-taken call or return that Fetch has accepted into a push or pop of the speculative return stack.
 */

import riscv_pkg::*;

module fetch_ras_event (

    input  logic         i_event_valid  ,
    input  br_class_e    i_event_class  ,
    input  logic [31:0]  i_word_pc      ,
    input  logic [31:0]  i_word         ,
    input  logic         i_event_high   ,

    output logic         o_spec_push    ,
    output logic [31:0]  o_spec_link    ,
    output logic         o_spec_pop
);

logic        instr_full  ;
logic [31:0] link_offset ;

assign instr_full = (i_event_high) ? (i_word[17:16] == 2'b11) : (i_word[1:0] == 2'b11) ;

assign link_offset = ((i_event_high) ? 32'd2 : 32'd0) + ((instr_full) ? 32'd4 : 32'd2) ;

prim_adder_32bit u_link_adder (
    .i_a     ({i_word_pc[31:2], 2'b00} ),
    .i_b     (link_offset              ),
    .i_sub   (1'b0                     ),
    .o_sum   (o_spec_link              ),
    .o_cout  (                         )
);

assign o_spec_push = (i_event_valid) & (i_event_class == BR_CALL) ;
assign o_spec_pop  = (i_event_valid) & (i_event_class == BR_RET ) ;

endmodule
