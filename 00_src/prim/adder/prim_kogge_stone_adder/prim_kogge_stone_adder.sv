/*
 * Filename    : prim_kogge_stone_adder.sv
 * Module Name : prim_kogge_stone_adder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Kogge-Stone parallel-prefix adder and subtractor of any width.
 */

`include "global_defines.svh"

module prim_kogge_stone_adder #(
    parameter int WIDTH = 32
)(
    input  logic [WIDTH -1:0] i_a    ,
    input  logic [WIDTH -1:0] i_b    ,
    input  logic              i_sub  ,
    output logic [WIDTH -1:0] o_sum  ,
    output logic              o_cout
);

localparam int LEVELS = (WIDTH <= 1) ? 1 : $clog2(WIDTH) ;

logic [WIDTH -1:0] b_inv ;
logic              cin   ;

assign cin   = i_sub                ;
assign b_inv = i_b ^ {WIDTH{i_sub}} ;

logic [WIDTH -1:0] G [0:LEVELS] ;
logic [WIDTH -1:0] P [0:LEVELS] ;

assign G[0] = (i_a & b_inv) ;
assign P[0] = (i_a ^ b_inv) ;

genvar lv, gi, ci, si ;
generate
    for (lv = 1; lv <= LEVELS; lv++) begin : gen_level
        localparam int D = (1 << (lv - 1)) ;

        for (gi = 0; gi < WIDTH; gi++) begin : gen_gp
            if (gi < D) begin : gen_0
                assign G[lv][gi] = G[lv -1][gi] ;
                assign P[lv][gi] = P[lv -1][gi] ;
            end
            else begin : gen_1
                assign G[lv][gi] = G[lv -1][gi] | (P[lv -1][gi] & G[lv -1][gi -D]) ;
                assign P[lv][gi] = P[lv -1][gi] & P[lv -1][gi -D]                  ;
            end
        end
    end
endgenerate

logic [WIDTH:0]    carry ;
logic [WIDTH -1:0] sum   ;

assign carry[0] = cin ;

generate
    for (ci = 1; ci <= WIDTH; ci++) begin : gen_carry
        assign carry[ci] = G[LEVELS][ci -1] | (P[LEVELS][ci -1] & carry[0]) ;
    end
endgenerate

generate
    for (si = 0; si < WIDTH; si++) begin : gen_sum
        assign sum[si] = P[0][si] ^ carry[si] ;
    end
endgenerate

assign o_sum  = sum          ;
assign o_cout = carry[WIDTH] ;

endmodule
