/*
 * Filename    : prim_dadda_reduction_tree.sv
 * Module Name : prim_dadda_reduction_tree
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Dadda-scheduled carry-save reduction of OPERAND_NUM rows to two rows (recursive).
 */

module prim_dadda_reduction_tree #(
    parameter int WIDTH       = 66 ,
    parameter int OPERAND_NUM = 17
)(
    input  logic [(WIDTH*OPERAND_NUM)-1:0] i_operands ,
    output logic [WIDTH-1:0]               o_row_a    ,
    output logic [WIDTH-1:0]               o_row_b
);

localparam int TARGET_NUM = (OPERAND_NUM > 474) ? 474 :
                            (OPERAND_NUM > 316) ? 316 :
                            (OPERAND_NUM > 211) ? 211 :
                            (OPERAND_NUM > 141) ? 141 :
                            (OPERAND_NUM >  94) ?  94 :
                            (OPERAND_NUM >  63) ?  63 :
                            (OPERAND_NUM >  42) ?  42 :
                            (OPERAND_NUM >  28) ?  28 :
                            (OPERAND_NUM >  19) ?  19 :
                            (OPERAND_NUM >  13) ?  13 :
                            (OPERAND_NUM >   9) ?   9 :
                            (OPERAND_NUM >   6) ?   6 :
                            (OPERAND_NUM >   4) ?   4 :
                            (OPERAND_NUM >   3) ?   3 : 2 ;

genvar compressor_index, remainder_index ;
generate
    if (OPERAND_NUM == 1) begin : gen_one_row
        assign o_row_a = i_operands[WIDTH-1:0] ;
        assign o_row_b = {WIDTH{1'b0}}         ;
    end
    else if (OPERAND_NUM == 2) begin : gen_two_rows
        assign o_row_a = i_operands[WIDTH-1:0]         ;
        assign o_row_b = i_operands[(2*WIDTH)-1:WIDTH] ;
    end
    else begin : gen_reduce
        localparam int COMPRESSOR_NUM = OPERAND_NUM - TARGET_NUM   ;
        localparam int CONSUMED_NUM   = 3 * COMPRESSOR_NUM         ;
        localparam int REMAINDER_NUM  = OPERAND_NUM - CONSUMED_NUM ;

        logic [(WIDTH*TARGET_NUM)-1:0] reduced_operands ;

        for (compressor_index = 0; compressor_index < COMPRESSOR_NUM; compressor_index = compressor_index + 1) begin : gen_compressor
            prim_carry_save_3to2 #(
                .WIDTH (WIDTH)
            ) u_carry_save_3to2 (
                .i_a     (i_operands[((3*compressor_index)+1)*WIDTH-1 -: WIDTH]       ),
                .i_b     (i_operands[((3*compressor_index)+2)*WIDTH-1 -: WIDTH]       ),
                .i_c     (i_operands[((3*compressor_index)+3)*WIDTH-1 -: WIDTH]       ),
                .o_sum   (reduced_operands[((2*compressor_index)+1)*WIDTH-1 -: WIDTH] ),
                .o_carry (reduced_operands[((2*compressor_index)+2)*WIDTH-1 -: WIDTH] )
            );
        end

        for (remainder_index = 0; remainder_index < REMAINDER_NUM; remainder_index = remainder_index + 1) begin : gen_remainder
            assign reduced_operands[((2*COMPRESSOR_NUM)+remainder_index+1)*WIDTH-1 -: WIDTH] = i_operands[(CONSUMED_NUM+remainder_index+1)*WIDTH-1 -: WIDTH] ;
        end

        prim_dadda_reduction_tree #(
            .WIDTH       (WIDTH      ),
            .OPERAND_NUM (TARGET_NUM )
        ) u_next_dadda_stage (
            .i_operands (reduced_operands ),
            .o_row_a    (o_row_a          ),
            .o_row_b    (o_row_b          )
        );
    end
endgenerate

`ifdef SIM
initial begin
    assert (WIDTH >= 1)
        else $fatal(1, "prim_dadda_reduction_tree WIDTH must be positive");
    assert ((OPERAND_NUM >= 1) && (OPERAND_NUM <= 711))
        else $fatal(1, "prim_dadda_reduction_tree OPERAND_NUM must be 1..711");
end
`endif

endmodule
