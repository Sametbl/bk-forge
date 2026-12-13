/*
 * Filename    : right_shift32_64bit.sv
 * Module Name : right_shift32_64bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fixed right shift by 32 of a 64-bit word; the vacated top bits are i_bit_in.
 */

`include "global_defines.svh"

module right_shift32_64bit (
    input  logic [63:0] i_data   ,
    input  logic        i_bit_in ,
    output logic [63:0] o_data
);

assign o_data[63:32] = {32{i_bit_in}} ;
assign o_data[31:0]  = i_data[63:32]  ;

endmodule
