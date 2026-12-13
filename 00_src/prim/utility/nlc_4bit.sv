/*
 * Filename    : nlc_4bit.sv
 * Module Name : nlc_4bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Leading-zero count of a 4-bit nibble (the NLC cell of the 32-bit leading zero counter).
 */

`include "global_defines.svh"

module nlc_4bit (
    input  logic [3:0] i_X        ,
    output logic [1:0] o_zero     ,
    output logic       o_all_zero
);

logic A, B, C, D ;

assign A          = i_X[3]            ;
assign B          = i_X[2]            ;
assign C          = i_X[1]            ;
assign D          = i_X[0]            ;
assign o_all_zero = ~(A | B | C | D)  ;
assign o_zero[1]  = ~(A | B)          ;
assign o_zero[0]  = ~( (~B & C) | A ) ;

endmodule
