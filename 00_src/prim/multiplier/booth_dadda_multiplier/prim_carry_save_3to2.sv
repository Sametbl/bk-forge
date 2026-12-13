/*
 * Filename    : prim_carry_save_3to2.sv
 * Module Name : prim_carry_save_3to2
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 3:2 carry-save compressor: three rows in, a sum row and a carry row out.
 */

module prim_carry_save_3to2 #(
    parameter int WIDTH = 66
)(
    input  logic [WIDTH-1:0] i_a     ,
    input  logic [WIDTH-1:0] i_b     ,
    input  logic [WIDTH-1:0] i_c     ,
    output logic [WIDTH-1:0] o_sum   ,
    output logic [WIDTH-1:0] o_carry
);

logic [WIDTH-1:0] carry_unshifted ;

assign carry_unshifted = (i_a & i_b) | (i_a & i_c) | (i_b & i_c) ;

assign o_sum   = i_a ^ i_b ^ i_c         ;
assign o_carry = carry_unshifted << 1'b1 ;

endmodule
