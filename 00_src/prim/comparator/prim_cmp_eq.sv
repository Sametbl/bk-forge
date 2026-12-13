/*
 * Filename    : prim_cmp_eq.sv
 * Module Name : prim_cmp_eq
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Equality comparator: o_eq = (i_a == i_b).
 */

`include "global_defines.svh"

module prim_cmp_eq #(
    parameter int WIDTH = 5
)(
    input  logic [WIDTH -1:0] i_a  ,
    input  logic [WIDTH -1:0] i_b  ,
    output logic              o_eq
);

always_comb begin : equal_compare
    o_eq = (i_a == i_b) ;
end

endmodule
