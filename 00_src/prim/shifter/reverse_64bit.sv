/*
 * Filename    : reverse_64bit.sv
 * Module Name : reverse_64bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bit reversal of a 64-bit word: o_data[k] = i_data[63 - k].
 */

`include "global_defines.svh"

module reverse_64bit (
    input  logic [63:0] i_data ,
    output logic [63:0] o_data
);

genvar bit_index ;
generate
    for (bit_index = 0; bit_index < 64; bit_index++) begin : g_reverse
        assign o_data[bit_index] = i_data[63 - bit_index] ;
    end
endgenerate

endmodule
