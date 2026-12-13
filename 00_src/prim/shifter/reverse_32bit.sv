/*
 * Filename    : reverse_32bit.sv
 * Module Name : reverse_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bit reversal of a 32-bit word: o_data[k] = i_data[31 - k].
 */

`include "global_defines.svh"

module reverse_32bit (
    input  logic [31:0] i_data ,
    output logic [31:0] o_data
);

genvar bit_index ;
generate
    for (bit_index = 0; bit_index < 32; bit_index++) begin : g_reverse
        assign o_data[bit_index] = i_data[31 - bit_index] ;
    end
endgenerate

endmodule
