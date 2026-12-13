/*
 * Filename    : saturation_adder_2bit.sv
 * Module Name : saturation_adder_2bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Used to control 2-bit predictor for BTB.
 */

`include "global_defines.svh"
module saturation_adder_2bit(
    input           i_en      ,
    input           i_sub     ,
    input  [1:0]    i_bin     ,
    output [1:0]    o_bin
);

logic [1:0] result ;

assign result[0] = (
    (~i_en  &  i_bin[0]            ) |
    (~i_sub &  i_bin[0] & i_bin[1] ) |
    (i_en   & ~i_bin[0] & i_bin[1] ) |
    (i_en   & ~i_bin[0] & ~i_sub   )
);

assign result[1] = (
    (i_bin[0] & i_bin[1]        ) |
    (~i_en  & i_bin[1]          ) |
    (~i_sub & i_bin[1]          ) |
    (i_en   & i_bin[0] & ~i_sub )
);

assign o_bin = result ;

endmodule
