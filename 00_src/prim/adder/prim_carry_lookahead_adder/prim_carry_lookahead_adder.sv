/*
 * Filename    : prim_carry_lookahead_adder.sv
 * Module Name : prim_carry_lookahead_adder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Carry-lookahead adder and subtractor of any width, in groups of four bits.
 */

`include "global_defines.svh"

module prim_carry_lookahead_adder #(
    parameter int WIDTH = 32
)(
    input  logic [WIDTH -1:0] i_a    ,
    input  logic [WIDTH -1:0] i_b    ,
    input  logic              i_sub  ,
    output logic [WIDTH -1:0] o_sum  ,
    output logic              o_cout
);

logic [WIDTH -1:0] b_inv          ;
logic [WIDTH -1:0] propagate      ;
logic [WIDTH -1:0] carry_generate ;
logic [WIDTH:0]    carry          ;

assign b_inv          = i_b ^ {WIDTH{i_sub}} ;
assign propagate      = i_a ^ b_inv          ;
assign carry_generate = i_a & b_inv          ;
assign carry[0]       = i_sub                ;

genvar bit_index ;
generate
    for (bit_index = 0; bit_index < WIDTH; bit_index = bit_index + 1) begin : g_carry
        if ((bit_index % 4) == 0) begin : g_bit_0
            assign carry[bit_index +1] = carry_generate[bit_index] |
                                         (propagate[bit_index] & carry[bit_index]) ;
        end
        else if ((bit_index % 4) == 1) begin : g_bit_1
            assign carry[bit_index +1] = carry_generate[bit_index] |
                                         (propagate[bit_index] & carry_generate[bit_index -1]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & carry[bit_index -1]) ;
        end
        else if ((bit_index % 4) == 2) begin : g_bit_2
            assign carry[bit_index +1] = carry_generate[bit_index] |
                                         (propagate[bit_index] & carry_generate[bit_index -1]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & carry_generate[bit_index -2]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & propagate[bit_index -2] & carry[bit_index -2]) ;
        end
        else begin : g_bit_3
            assign carry[bit_index +1] = carry_generate[bit_index] |
                                         (propagate[bit_index] & carry_generate[bit_index -1]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & carry_generate[bit_index -2]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & propagate[bit_index -2] & carry_generate[bit_index -3]) |
                                         (propagate[bit_index] & propagate[bit_index -1] & propagate[bit_index -2] & propagate[bit_index -3] & carry[bit_index -3]) ;
        end
    end
endgenerate

assign o_sum  = propagate ^ carry[WIDTH -1:0] ;
assign o_cout = carry[WIDTH]                  ;

endmodule
