/*
 * Filename    : prim_adder_32bit.sv
 * Module Name : prim_adder_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 32-bit adder and subtractor, a Kogge-Stone adder.
 */

`include "global_defines.svh"

module prim_adder_32bit (
    input  logic [31:0] i_a    ,
    input  logic [31:0] i_b    ,
    input  logic        i_sub  ,
    output logic [31:0] o_sum  ,
    output logic        o_cout
);

prim_kogge_stone_adder #(.WIDTH(32)) u_adder (
    .i_a    (i_a    ),
    .i_b    (i_b    ),
    .i_sub  (i_sub  ),
    .o_sum  (o_sum  ),
    .o_cout (o_cout )
);

endmodule
