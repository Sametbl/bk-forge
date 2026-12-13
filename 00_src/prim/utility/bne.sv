/*
 * Filename    : bne.sv
 * Module Name : bne
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Boundary nibble encoder: from the eight nibble all-zero flags, the index of the first non-zero nibble.
 */

`include "global_defines.svh"

module bne (
    input  logic [7:0] i_a        ,
    output logic [2:0] o_y        ,
    output logic       o_all_zero
);

wire [7:0] a ;

assign a = i_a ;

assign o_all_zero = a[7] & a[6] & a[5] & a[4] & a[3] & a[2] & a[1] & a[0]                     ;
assign o_y[2]     = a[7] & a[6] & a[5] & a[4]                                                 ;
assign o_y[1]     = a[7] &  a[6] & (~a[5] | ~a[4] | (a[3] & a[2]) )                           ;
assign o_y[0]     = (a[7] & (~a[6] | (a[5] & ~a[4]))) | (a[7] & a[5] & a[3] & (~a[2] | a[1])) ;

endmodule
