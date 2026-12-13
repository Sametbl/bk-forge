/*
 * Filename    : right_shift4_32bit.sv
 * Module Name : right_shift4_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fixed right shift by 4 of a 32-bit word; the vacated top bits are i_bit_in.
 */

`include "global_defines.svh"

module right_shift4_32bit (
    input  logic [31:0] i_data   ,
    input  logic        i_bit_in ,
    output logic [31:0] o_data
);

assign o_data[31:28] = {4{i_bit_in}} ;
assign o_data[27:0]  = i_data[31:4]  ;

endmodule
