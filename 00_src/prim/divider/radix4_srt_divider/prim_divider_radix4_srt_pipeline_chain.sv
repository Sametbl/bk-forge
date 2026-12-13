/*
 * Filename    : prim_divider_radix4_srt_pipeline_chain.sv
 * Module Name : prim_divider_radix4_srt_pipeline_chain
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Unrolled chain of REMAINING_ITERATION radix-4 SRT steps, a register every PIPELINE_INTERVAL steps (recursive).
 */

module prim_divider_radix4_srt_pipeline_chain #(
    parameter int DATA_WIDTH          = 32 ,
    parameter int ARITH_WIDTH         = 36 ,
    parameter int DIGIT_WIDTH         = 32 ,
    parameter int Q_ACC_WIDTH         = 33 ,
    parameter int REMAINING_ITERATION = 16 ,
    parameter int PIPELINE_INTERVAL   = 1  ,
    parameter int PIPELINE_LEVEL      = 0
)(

    input  logic                          i_clk               ,
    input  logic                          i_rstn              ,
    input  logic                          i_flush             ,

    input  logic                          i_valid             ,
    input  logic signed [ARITH_WIDTH-1:0] i_remainder         ,
    input  logic        [DIGIT_WIDTH-1:0] i_dividend_shift    ,
    input  logic signed [ARITH_WIDTH-1:0] i_divisor           ,
    input  logic signed [ARITH_WIDTH-1:0] i_three_divisor     ,
    input  logic signed [ARITH_WIDTH-1:0] i_five_divisor      ,
    input  logic        [Q_ACC_WIDTH-1:0] i_quotient_positive ,
    input  logic        [Q_ACC_WIDTH-1:0] i_quotient_negative ,
    input  logic        [DATA_WIDTH-1:0]  i_dividend_raw      ,
    input  logic                          i_dividend_negative ,
    input  logic                          i_quotient_sign     ,
    input  logic                          i_divide_by_zero    ,

    output logic                          o_valid             ,
    output logic signed [ARITH_WIDTH-1:0] o_remainder         ,
    output logic        [DIGIT_WIDTH-1:0] o_dividend_shift    ,
    output logic signed [ARITH_WIDTH-1:0] o_divisor           ,
    output logic signed [ARITH_WIDTH-1:0] o_three_divisor     ,
    output logic signed [ARITH_WIDTH-1:0] o_five_divisor      ,
    output logic        [Q_ACC_WIDTH-1:0] o_quotient_positive ,
    output logic        [Q_ACC_WIDTH-1:0] o_quotient_negative ,
    output logic        [DATA_WIDTH-1:0]  o_dividend_raw      ,
    output logic                          o_dividend_negative ,
    output logic                          o_quotient_sign     ,
    output logic                          o_divide_by_zero
);

localparam bit REGISTER_LEVEL = (PIPELINE_INTERVAL > 0) && (((PIPELINE_LEVEL + 1) % PIPELINE_INTERVAL) == 0) ;

logic unused_control ;

assign unused_control = i_clk ^ i_rstn ^ i_flush ;

generate
    if (REMAINING_ITERATION == 0) begin : gen_chain_end
        assign o_valid             = i_valid             ;
        assign o_remainder         = i_remainder         ;
        assign o_dividend_shift    = i_dividend_shift    ;
        assign o_divisor           = i_divisor           ;
        assign o_three_divisor     = i_three_divisor     ;
        assign o_five_divisor      = i_five_divisor      ;
        assign o_quotient_positive = i_quotient_positive ;
        assign o_quotient_negative = i_quotient_negative ;
        assign o_dividend_raw      = i_dividend_raw      ;
        assign o_dividend_negative = i_dividend_negative ;
        assign o_quotient_sign     = i_quotient_sign     ;
        assign o_divide_by_zero    = i_divide_by_zero    ;
    end
    else begin : gen_chain_step
        typedef struct packed {
            logic signed [ARITH_WIDTH-1:0] remainder         ;
            logic        [DIGIT_WIDTH-1:0] dividend_shift    ;
            logic signed [ARITH_WIDTH-1:0] divisor           ;
            logic signed [ARITH_WIDTH-1:0] three_divisor     ;
            logic signed [ARITH_WIDTH-1:0] five_divisor      ;
            logic        [Q_ACC_WIDTH-1:0] quotient_positive ;
            logic        [Q_ACC_WIDTH-1:0] quotient_negative ;
            logic        [DATA_WIDTH-1:0]  dividend_raw      ;
            logic                          dividend_negative ;
            logic                          quotient_sign     ;
            logic                          divide_by_zero    ;
        } stage_t ;

        stage_t step_data  ;
        stage_t next_data  ;
        logic   step_valid ;
        logic   next_valid ;

        prim_divider_radix4_srt_step #(
            .ARITH_WIDTH (ARITH_WIDTH ),
            .DIGIT_WIDTH (DIGIT_WIDTH ),
            .Q_ACC_WIDTH (Q_ACC_WIDTH )
        ) u_srt_step (
            .i_remainder         (i_remainder                 ),
            .i_dividend_shift    (i_dividend_shift            ),
            .i_divisor           (i_divisor                   ),
            .i_three_divisor     (i_three_divisor             ),
            .i_five_divisor      (i_five_divisor              ),
            .i_quotient_positive (i_quotient_positive         ),
            .i_quotient_negative (i_quotient_negative         ),
            .o_remainder         (step_data.remainder         ),
            .o_dividend_shift    (step_data.dividend_shift    ),
            .o_quotient_positive (step_data.quotient_positive ),
            .o_quotient_negative (step_data.quotient_negative )
        );

        assign step_valid                  = i_valid             ;
        assign step_data.divisor           = i_divisor           ;
        assign step_data.three_divisor     = i_three_divisor     ;
        assign step_data.five_divisor      = i_five_divisor      ;
        assign step_data.dividend_raw      = i_dividend_raw      ;
        assign step_data.dividend_negative = i_dividend_negative ;
        assign step_data.quotient_sign     = i_quotient_sign     ;
        assign step_data.divide_by_zero    = i_divide_by_zero    ;

        if (REGISTER_LEVEL) begin : gen_pipeline_register
            stage_t data_q  ;
            logic   valid_q ;

            always_ff @(posedge i_clk) begin : data_register
                if (step_valid && !i_flush) data_q <= step_data ;
            end

            always_ff @(posedge i_clk, negedge i_rstn) begin : valid_register
                if      (!i_rstn) valid_q <= 1'b0       ;
                else if (i_flush) valid_q <= 1'b0       ;
                else              valid_q <= step_valid ;
            end

            assign next_data  = data_q  ;
            assign next_valid = valid_q ;
        end
        else begin : gen_combinational_connection
            assign next_data  = step_data  ;
            assign next_valid = step_valid ;
        end

        prim_divider_radix4_srt_pipeline_chain #(
            .DATA_WIDTH          (DATA_WIDTH              ),
            .ARITH_WIDTH         (ARITH_WIDTH             ),
            .DIGIT_WIDTH         (DIGIT_WIDTH             ),
            .Q_ACC_WIDTH         (Q_ACC_WIDTH             ),
            .REMAINING_ITERATION (REMAINING_ITERATION - 1 ),
            .PIPELINE_INTERVAL   (PIPELINE_INTERVAL       ),
            .PIPELINE_LEVEL      (PIPELINE_LEVEL + 1      )
        ) u_next_srt_level (
            .i_clk               (i_clk                       ),
            .i_rstn              (i_rstn                      ),
            .i_flush             (i_flush                     ),
            .i_valid             (next_valid                  ),
            .i_remainder         (next_data.remainder         ),
            .i_dividend_shift    (next_data.dividend_shift    ),
            .i_divisor           (next_data.divisor           ),
            .i_three_divisor     (next_data.three_divisor     ),
            .i_five_divisor      (next_data.five_divisor      ),
            .i_quotient_positive (next_data.quotient_positive ),
            .i_quotient_negative (next_data.quotient_negative ),
            .i_dividend_raw      (next_data.dividend_raw      ),
            .i_dividend_negative (next_data.dividend_negative ),
            .i_quotient_sign     (next_data.quotient_sign     ),
            .i_divide_by_zero    (next_data.divide_by_zero    ),
            .o_valid             (o_valid                     ),
            .o_remainder         (o_remainder                 ),
            .o_dividend_shift    (o_dividend_shift            ),
            .o_divisor           (o_divisor                   ),
            .o_three_divisor     (o_three_divisor             ),
            .o_five_divisor      (o_five_divisor              ),
            .o_quotient_positive (o_quotient_positive         ),
            .o_quotient_negative (o_quotient_negative         ),
            .o_dividend_raw      (o_dividend_raw              ),
            .o_dividend_negative (o_dividend_negative         ),
            .o_quotient_sign     (o_quotient_sign             ),
            .o_divide_by_zero    (o_divide_by_zero            )
        );
    end
endgenerate

`ifdef SIM
initial begin
    assert (REMAINING_ITERATION >= 0)
        else $fatal(1, "SRT pipeline iteration count cannot be negative");
    assert (PIPELINE_INTERVAL >= 0)
        else $fatal(1, "SRT pipeline interval cannot be negative");
end
`endif

endmodule
