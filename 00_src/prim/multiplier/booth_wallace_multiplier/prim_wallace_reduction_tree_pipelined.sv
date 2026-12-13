/*
 * Filename    : prim_wallace_reduction_tree_pipelined.sv
 * Module Name : prim_wallace_reduction_tree_pipelined
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Wallace 3:2 reduction of OPERAND_NUM rows to two rows, with a register every PIPELINE_INTERVAL levels.
 */

module prim_wallace_reduction_tree_pipelined #(
    parameter int WIDTH             = 64 ,
    parameter int OPERAND_NUM       = 17 ,
    parameter int PIPELINE_INTERVAL = 0  ,
    parameter int REDUCTION_LEVEL   = 0
)(
    input  logic                           i_clk      ,
    input  logic                           i_rstn     ,
    input  logic                           i_flush    ,
    input  logic                           i_valid    ,
    input  logic [(WIDTH*OPERAND_NUM)-1:0] i_operands ,
    output logic                           o_valid    ,
    output logic [WIDTH-1:0]               o_row_a    ,
    output logic [WIDTH-1:0]               o_row_b
);

localparam int COMPRESSOR_NUM = OPERAND_NUM / 3                                                          ;
localparam int REMAINDER_NUM  = OPERAND_NUM % 3                                                          ;
localparam int NEXT_NUM       = (2 * COMPRESSOR_NUM) + REMAINDER_NUM                                     ;
localparam bit REGISTER_LEVEL = (PIPELINE_INTERVAL > 0) && (((REDUCTION_LEVEL + 1) % PIPELINE_INTERVAL) == 0) ;

logic unused_control ;

assign unused_control = i_clk ^ i_rstn ^ i_flush ;

genvar compressor_index, remainder_index ;
generate
    if (OPERAND_NUM == 1) begin : gen_one_row
        assign o_valid = i_valid               ;
        assign o_row_a = i_operands[WIDTH-1:0] ;
        assign o_row_b = {WIDTH{1'b0}}         ;
    end
    else if (OPERAND_NUM == 2) begin : gen_two_rows
        assign o_valid = i_valid                       ;
        assign o_row_a = i_operands[WIDTH-1:0]         ;
        assign o_row_b = i_operands[(2*WIDTH)-1:WIDTH] ;
    end
    else begin : gen_reduce
        logic [(WIDTH*NEXT_NUM)-1:0] reduced_operands ;
        logic [(WIDTH*NEXT_NUM)-1:0] next_operands    ;
        logic                        next_valid       ;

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
            assign reduced_operands[((2*COMPRESSOR_NUM)+remainder_index+1)*WIDTH-1 -: WIDTH] = i_operands[((3*COMPRESSOR_NUM)+remainder_index+1)*WIDTH-1 -: WIDTH] ;
        end

        if (REGISTER_LEVEL) begin : gen_pipeline_register
            logic                        valid_q    ;
            logic [(WIDTH*NEXT_NUM)-1:0] operands_q ;

            always_ff @(posedge i_clk, negedge i_rstn) begin : valid_register
                if      (!i_rstn) valid_q <= 1'b0    ;
                else if (i_flush) valid_q <= 1'b0    ;
                else              valid_q <= i_valid ;
            end

            always_ff @(posedge i_clk) begin : operands_register
                if (i_valid) operands_q <= reduced_operands ;
            end

            assign next_valid    = valid_q    ;
            assign next_operands = operands_q ;
        end
        else begin : gen_combinational_connection
            assign next_valid    = i_valid          ;
            assign next_operands = reduced_operands ;
        end

        prim_wallace_reduction_tree_pipelined #(
            .WIDTH             (WIDTH               ),
            .OPERAND_NUM       (NEXT_NUM            ),
            .PIPELINE_INTERVAL (PIPELINE_INTERVAL   ),
            .REDUCTION_LEVEL   (REDUCTION_LEVEL + 1 )
        ) u_next_wallace_level (
            .i_clk      (i_clk         ),
            .i_rstn     (i_rstn        ),
            .i_flush    (i_flush       ),
            .i_valid    (next_valid    ),
            .i_operands (next_operands ),
            .o_valid    (o_valid       ),
            .o_row_a    (o_row_a       ),
            .o_row_b    (o_row_b       )
        );
    end
endgenerate

`ifdef SIM
initial begin
    assert (WIDTH >= 1)
        else $fatal(1, "Wallace reduction WIDTH must be positive");
    assert ((OPERAND_NUM >= 1) && (OPERAND_NUM <= 711))
        else $fatal(1, "Wallace reduction OPERAND_NUM must be 1..711");
    assert (PIPELINE_INTERVAL >= 0)
        else $fatal(1, "Wallace PIPELINE_INTERVAL cannot be negative");
end
`endif

endmodule
