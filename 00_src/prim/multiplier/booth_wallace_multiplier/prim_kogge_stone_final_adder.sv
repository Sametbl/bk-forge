/*
 * Filename    : prim_kogge_stone_final_adder.sv
 * Module Name : prim_kogge_stone_final_adder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Kogge-Stone adder without carry in, the final adder of the multiplier trees.
 */

module prim_kogge_stone_final_adder #(
    parameter int WIDTH = 64
)(
    input  logic [WIDTH-1:0] i_a    ,
    input  logic [WIDTH-1:0] i_b    ,
    output logic [WIDTH-1:0] o_sum  ,
    output logic             o_cout
);

localparam int LEVEL_NUM = (WIDTH <= 1) ? 1 : $clog2(WIDTH) ;

logic [LEVEL_NUM:0][WIDTH-1:0] generate_stage  ;
logic [LEVEL_NUM:0][WIDTH-1:0] propagate_stage ;

logic [WIDTH-1:0]              bit_propagate   ;
logic [WIDTH:0]                carry           ;

assign generate_stage[0]  = i_a & i_b          ;
assign propagate_stage[0] = i_a ^ i_b          ;
assign bit_propagate      = propagate_stage[0] ;

genvar level_index, bit_index, carry_index ;
generate
    for (level_index = 0; level_index < LEVEL_NUM; level_index = level_index + 1) begin : gen_prefix_level
        localparam int DISTANCE = 1 << level_index ;

        for (bit_index = 0; bit_index < WIDTH; bit_index = bit_index + 1) begin : gen_prefix_bit
            if (bit_index < DISTANCE) begin : gen_pass
                assign generate_stage[level_index+1][bit_index]  = generate_stage[level_index][bit_index]  ;
                assign propagate_stage[level_index+1][bit_index] = propagate_stage[level_index][bit_index] ;
            end
            else begin : gen_combine
                assign generate_stage[level_index+1][bit_index]  = generate_stage[level_index][bit_index] | (propagate_stage[level_index][bit_index] & generate_stage[level_index][bit_index-DISTANCE]) ;
                assign propagate_stage[level_index+1][bit_index] = propagate_stage[level_index][bit_index] & propagate_stage[level_index][bit_index-DISTANCE]                                           ;
            end
        end
    end
endgenerate

generate
    for (carry_index = 0; carry_index < WIDTH; carry_index = carry_index + 1) begin : gen_carry
        assign carry[carry_index+1] = generate_stage[LEVEL_NUM][carry_index] ;
    end
endgenerate

assign carry[0] = 1'b0 ;

assign o_sum  = bit_propagate ^ carry[WIDTH-1:0] ;
assign o_cout = carry[WIDTH]                     ;

endmodule
