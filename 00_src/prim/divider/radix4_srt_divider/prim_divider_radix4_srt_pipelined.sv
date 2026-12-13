/*
 * Filename    : prim_divider_radix4_srt_pipelined.sv
 * Module Name : prim_divider_radix4_srt_pipelined
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Pipelined radix-4 SRT divider of any width, one division accepted per cycle.
 */

module prim_divider_radix4_srt_pipelined #(
    parameter int DATA_WIDTH        = 32 ,
    parameter int PIPELINE_INTERVAL = 1
)(

    input  logic                  i_clk       ,
    input  logic                  i_rstn      ,
    input  logic                  i_flush     ,

    input  logic                  i_valid     ,
    input  logic                  i_signed    ,
    input  logic [DATA_WIDTH-1:0] i_dividend  ,
    input  logic [DATA_WIDTH-1:0] i_divisor   ,
    output logic                  o_ready     ,

    output logic                  o_done      ,
    output logic                  o_dbz       ,
    output logic [DATA_WIDTH-1:0] o_quotient  ,
    output logic [DATA_WIDTH-1:0] o_remainder
);

localparam int ITERATION_NUM = (DATA_WIDTH + 1) / 2 ;
localparam int PAD_WIDTH     = 2 * ITERATION_NUM    ;
localparam int Q_ACC_WIDTH   = PAD_WIDTH + 1        ;
localparam int ARITH_WIDTH   = DATA_WIDTH + 4       ;

logic                   dividend_negative     ;
logic                   divisor_negative      ;
logic                   quotient_sign         ;
logic [DATA_WIDTH-1:0]  dividend_magnitude    ;
logic [DATA_WIDTH-1:0]  divisor_magnitude     ;
logic [ARITH_WIDTH-1:0] divisor_extended      ;
logic [ARITH_WIDTH-1:0] twice_divisor         ;
logic [ARITH_WIDTH-1:0] four_divisor          ;
logic [ARITH_WIDTH-1:0] three_divisor         ;
logic [ARITH_WIDTH-1:0] five_divisor          ;
logic                   unused_dividend_carry ;
logic                   unused_divisor_carry  ;
logic                   unused_three_carry    ;
logic                   unused_five_carry     ;

assign o_ready = ~i_flush ;

assign dividend_negative = i_signed & i_dividend[DATA_WIDTH-1]  ;
assign divisor_negative  = i_signed & i_divisor[DATA_WIDTH-1]   ;
assign quotient_sign     = dividend_negative ^ divisor_negative ;

prim_ripple_adder #(
    .WIDTH (DATA_WIDTH)
) u_dividend_magnitude_adder (
    .i_a    ({DATA_WIDTH{1'b0}}    ),
    .i_b    (i_dividend            ),
    .i_sub  (dividend_negative     ),
    .o_sum  (dividend_magnitude    ),
    .o_cout (unused_dividend_carry )
);

prim_ripple_adder #(
    .WIDTH (DATA_WIDTH)
) u_divisor_magnitude_adder (
    .i_a    ({DATA_WIDTH{1'b0}}   ),
    .i_b    (i_divisor            ),
    .i_sub  (divisor_negative     ),
    .o_sum  (divisor_magnitude    ),
    .o_cout (unused_divisor_carry )
);

assign divisor_extended = {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, divisor_magnitude} ;
assign twice_divisor    = divisor_extended << 1                                 ;
assign four_divisor     = divisor_extended << 2                                 ;

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_three_divisor_adder (
    .i_a    (divisor_extended   ),
    .i_b    (twice_divisor      ),
    .i_sub  (1'b0               ),
    .o_sum  (three_divisor      ),
    .o_cout (unused_three_carry )
);

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_five_divisor_adder (
    .i_a    (divisor_extended  ),
    .i_b    (four_divisor      ),
    .i_sub  (1'b0              ),
    .o_sum  (five_divisor      ),
    .o_cout (unused_five_carry )
);

typedef struct packed {
    logic signed [ARITH_WIDTH-1:0] remainder         ;
    logic        [PAD_WIDTH-1:0]   dividend_shift    ;
    logic signed [ARITH_WIDTH-1:0] divisor           ;
    logic signed [ARITH_WIDTH-1:0] three_divisor     ;
    logic signed [ARITH_WIDTH-1:0] five_divisor      ;
    logic        [Q_ACC_WIDTH-1:0] quotient_positive ;
    logic        [Q_ACC_WIDTH-1:0] quotient_negative ;
    logic        [DATA_WIDTH-1:0]  dividend_raw      ;
    logic                          dividend_negative ;
    logic                          quotient_sign     ;
    logic                          divide_by_zero    ;
} input_stage_t ;

input_stage_t input_stage_data ;
input_stage_t input_stage_q    ;
logic         input_valid_q    ;

assign input_stage_data.remainder         = '0                                                   ;
assign input_stage_data.dividend_shift    = {{(PAD_WIDTH-DATA_WIDTH){1'b0}}, dividend_magnitude} ;
assign input_stage_data.divisor           = divisor_extended                                     ;
assign input_stage_data.three_divisor     = three_divisor                                        ;
assign input_stage_data.five_divisor      = five_divisor                                         ;
assign input_stage_data.quotient_positive = '0                                                   ;
assign input_stage_data.quotient_negative = '0                                                   ;
assign input_stage_data.dividend_raw      = i_dividend                                           ;
assign input_stage_data.dividend_negative = dividend_negative                                    ;
assign input_stage_data.quotient_sign     = quotient_sign                                        ;
assign input_stage_data.divide_by_zero    = i_divisor == {DATA_WIDTH{1'b0}}                      ;

always_ff @(posedge i_clk) begin : input_stage_register
    if (i_valid && o_ready) input_stage_q <= input_stage_data ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : input_valid_register
    if      (!i_rstn) input_valid_q <= 1'b0              ;
    else if (i_flush) input_valid_q <= 1'b0              ;
    else              input_valid_q <= i_valid & o_ready ;
end

logic                          chain_valid             ;
logic signed [ARITH_WIDTH-1:0] chain_remainder         ;
logic        [PAD_WIDTH-1:0]   chain_dividend_shift    ;
logic signed [ARITH_WIDTH-1:0] chain_divisor           ;
logic signed [ARITH_WIDTH-1:0] chain_three_divisor     ;
logic signed [ARITH_WIDTH-1:0] chain_five_divisor      ;
logic        [Q_ACC_WIDTH-1:0] chain_quotient_positive ;
logic        [Q_ACC_WIDTH-1:0] chain_quotient_negative ;
logic        [DATA_WIDTH-1:0]  chain_dividend_raw      ;
logic                          chain_dividend_negative ;
logic                          chain_quotient_sign     ;
logic                          chain_divide_by_zero    ;
logic                          unused_chain_data       ;

prim_divider_radix4_srt_pipeline_chain #(
    .DATA_WIDTH          (DATA_WIDTH        ),
    .ARITH_WIDTH         (ARITH_WIDTH       ),
    .DIGIT_WIDTH         (PAD_WIDTH         ),
    .Q_ACC_WIDTH         (Q_ACC_WIDTH       ),
    .REMAINING_ITERATION (ITERATION_NUM     ),
    .PIPELINE_INTERVAL   (PIPELINE_INTERVAL ),
    .PIPELINE_LEVEL      (0                 )
) u_srt_pipeline_chain (
    .i_clk               (i_clk                           ),
    .i_rstn              (i_rstn                          ),
    .i_flush             (i_flush                         ),
    .i_valid             (input_valid_q                   ),
    .i_remainder         (input_stage_q.remainder         ),
    .i_dividend_shift    (input_stage_q.dividend_shift    ),
    .i_divisor           (input_stage_q.divisor           ),
    .i_three_divisor     (input_stage_q.three_divisor     ),
    .i_five_divisor      (input_stage_q.five_divisor      ),
    .i_quotient_positive (input_stage_q.quotient_positive ),
    .i_quotient_negative (input_stage_q.quotient_negative ),
    .i_dividend_raw      (input_stage_q.dividend_raw      ),
    .i_dividend_negative (input_stage_q.dividend_negative ),
    .i_quotient_sign     (input_stage_q.quotient_sign     ),
    .i_divide_by_zero    (input_stage_q.divide_by_zero    ),
    .o_valid             (chain_valid                     ),
    .o_remainder         (chain_remainder                 ),
    .o_dividend_shift    (chain_dividend_shift            ),
    .o_divisor           (chain_divisor                   ),
    .o_three_divisor     (chain_three_divisor             ),
    .o_five_divisor      (chain_five_divisor              ),
    .o_quotient_positive (chain_quotient_positive         ),
    .o_quotient_negative (chain_quotient_negative         ),
    .o_dividend_raw      (chain_dividend_raw              ),
    .o_dividend_negative (chain_dividend_negative         ),
    .o_quotient_sign     (chain_quotient_sign             ),
    .o_divide_by_zero    (chain_divide_by_zero            )
);

assign unused_chain_data = ^chain_dividend_shift ^ ^chain_three_divisor ^ ^chain_five_divisor ;

logic [ARITH_WIDTH-1:0] quotient_negative_adjusted ;
logic [ARITH_WIDTH-1:0] quotient_magnitude_wide    ;
logic [ARITH_WIDTH-1:0] remainder_magnitude_wide   ;
logic                   unused_q_adjust_carry      ;
logic                   unused_q_convert_carry     ;
logic                   unused_r_correct_carry     ;
logic                   unused_correction_high     ;
logic                   correction_valid_q         ;
logic [DATA_WIDTH-1:0]  quotient_magnitude_q       ;
logic [DATA_WIDTH-1:0]  remainder_magnitude_q      ;
logic [DATA_WIDTH-1:0]  correction_dividend_raw_q  ;
logic                   correction_dividend_neg_q  ;
logic                   correction_quotient_sign_q ;
logic                   correction_dbz_q           ;

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_negative_quotient_adjuster (
    .i_a    ({{(ARITH_WIDTH-Q_ACC_WIDTH){1'b0}}, chain_quotient_negative} ),
    .i_b    ({{(ARITH_WIDTH-1){1'b0}}, chain_remainder[ARITH_WIDTH-1]}    ),
    .i_sub  (1'b0                                                         ),
    .o_sum  (quotient_negative_adjusted                                   ),
    .o_cout (unused_q_adjust_carry                                        )
);

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_quotient_converter (
    .i_a    ({{(ARITH_WIDTH-Q_ACC_WIDTH){1'b0}}, chain_quotient_positive} ),
    .i_b    (quotient_negative_adjusted                                   ),
    .i_sub  (1'b1                                                         ),
    .o_sum  (quotient_magnitude_wide                                      ),
    .o_cout (unused_q_convert_carry                                       )
);

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_remainder_corrector (
    .i_a    (chain_remainder                                                      ),
    .i_b    (chain_remainder[ARITH_WIDTH-1] ? chain_divisor : {ARITH_WIDTH{1'b0}} ),
    .i_sub  (1'b0                                                                 ),
    .o_sum  (remainder_magnitude_wide                                             ),
    .o_cout (unused_r_correct_carry                                               )
);

assign unused_correction_high = ^quotient_magnitude_wide[ARITH_WIDTH-1:DATA_WIDTH] ^ ^remainder_magnitude_wide[ARITH_WIDTH-1:DATA_WIDTH] ;

always_ff @(posedge i_clk, negedge i_rstn) begin : correction_valid_register
    if      (!i_rstn) correction_valid_q <= 1'b0        ;
    else if (i_flush) correction_valid_q <= 1'b0        ;
    else              correction_valid_q <= chain_valid ;
end

always_ff @(posedge i_clk) begin : correction_data_register
    if (chain_valid && !i_flush) begin
        quotient_magnitude_q       <= quotient_magnitude_wide[DATA_WIDTH-1:0]  ;
        remainder_magnitude_q      <= remainder_magnitude_wide[DATA_WIDTH-1:0] ;
        correction_dividend_raw_q  <= chain_dividend_raw                       ;
        correction_dividend_neg_q  <= chain_dividend_negative                  ;
        correction_quotient_sign_q <= chain_quotient_sign                      ;
        correction_dbz_q           <= chain_divide_by_zero                     ;
    end
end

logic [DATA_WIDTH-1:0] quotient_signed     ;
logic [DATA_WIDTH-1:0] remainder_signed    ;
logic                  unused_q_sign_carry ;
logic                  unused_r_sign_carry ;

prim_ripple_adder #(
    .WIDTH (DATA_WIDTH)
) u_quotient_sign_adder (
    .i_a    ({DATA_WIDTH{1'b0}}         ),
    .i_b    (quotient_magnitude_q       ),
    .i_sub  (correction_quotient_sign_q ),
    .o_sum  (quotient_signed            ),
    .o_cout (unused_q_sign_carry        )
);

prim_ripple_adder #(
    .WIDTH (DATA_WIDTH)
) u_remainder_sign_adder (
    .i_a    ({DATA_WIDTH{1'b0}}        ),
    .i_b    (remainder_magnitude_q     ),
    .i_sub  (correction_dividend_neg_q ),
    .o_sum  (remainder_signed          ),
    .o_cout (unused_r_sign_carry       )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn) o_done <= 1'b0               ;
    else if (i_flush) o_done <= 1'b0               ;
    else              o_done <= correction_valid_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dbz_register
    if      (!i_rstn) o_dbz <= 1'b0                                  ;
    else if (i_flush) o_dbz <= 1'b0                                  ;
    else              o_dbz <= correction_valid_q & correction_dbz_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : quotient_output_register
    if      (!i_rstn                       ) o_quotient <= '0                                                ;
    else if (correction_valid_q && !i_flush) o_quotient <= correction_dbz_q ? {DATA_WIDTH{1'b1}} : quotient_signed ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : remainder_output_register
    if      (!i_rstn                       ) o_remainder <= '0                                                        ;
    else if (correction_valid_q && !i_flush) o_remainder <= correction_dbz_q ? correction_dividend_raw_q : remainder_signed ;
end

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Pipelined radix-4 SRT DATA_WIDTH must be 2..1024");
    assert (PIPELINE_INTERVAL >= 0)
        else $fatal(1, "Pipelined radix-4 SRT PIPELINE_INTERVAL must be nonnegative");
end
`endif

endmodule
