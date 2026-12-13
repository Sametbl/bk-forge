/*
 * Filename    : right_shift16_32bit.sv
 * Module Name : right_shift16_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fixed right shift by 16 of a 32-bit word; the vacated top bits are i_bit_in.
 */

`include "global_defines.svh"

module right_shift16_32bit (
    input  logic [31:0] i_data   ,
    input  logic        i_bit_in ,
    output logic [31:0] o_data
);

assign o_data[31:16] = {16{i_bit_in}} ;
assign o_data[15:0]  = i_data[31:16]  ;

endmodule
