/*
 * Filename    : prim_divider_radix4_srt_step.sv
 * Module Name : prim_divider_radix4_srt_step
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One combinational maximally redundant radix-4 SRT step (one quotient digit).
 */

module prim_divider_radix4_srt_step #(
    parameter int ARITH_WIDTH = 36 ,
    parameter int DIGIT_WIDTH = 32 ,
    parameter int Q_ACC_WIDTH = 33
)(
    input  logic signed [ARITH_WIDTH-1:0] i_remainder         ,
    input  logic        [DIGIT_WIDTH-1:0] i_dividend_shift    ,
    input  logic signed [ARITH_WIDTH-1:0] i_divisor           ,
    input  logic signed [ARITH_WIDTH-1:0] i_three_divisor     ,
    input  logic signed [ARITH_WIDTH-1:0] i_five_divisor      ,
    input  logic        [Q_ACC_WIDTH-1:0] i_quotient_positive ,
    input  logic        [Q_ACC_WIDTH-1:0] i_quotient_negative ,
    output logic signed [ARITH_WIDTH-1:0] o_remainder         ,
    output logic        [DIGIT_WIDTH-1:0] o_dividend_shift    ,
    output logic        [Q_ACC_WIDTH-1:0] o_quotient_positive ,
    output logic        [Q_ACC_WIDTH-1:0] o_quotient_negative
);

logic signed [ARITH_WIDTH-1:0] partial_remainder_shifted ;
logic signed [ARITH_WIDTH-1:0] twice_partial_remainder   ;
logic        [ARITH_WIDTH-1:0] input_digit_extended      ;

assign input_digit_extended      = {{(ARITH_WIDTH-2){1'b0}}, i_dividend_shift[DIGIT_WIDTH-1 -: 2]} ;
assign partial_remainder_shifted = (i_remainder <<< 2) | input_digit_extended                      ;
assign twice_partial_remainder   = partial_remainder_shifted <<< 1                                 ;

logic signed [3:0]      quotient_digit           ;
logic [ARITH_WIDTH-1:0] quotient_digit_magnitude ;
logic                   quotient_digit_positive  ;

always_comb begin : digit_select
    if      (twice_partial_remainder >=  i_five_divisor ) quotient_digit =  4'sd3 ;
    else if (twice_partial_remainder >=  i_three_divisor) quotient_digit =  4'sd2 ;
    else if (twice_partial_remainder >=  i_divisor      ) quotient_digit =  4'sd1 ;
    else if (twice_partial_remainder <= -i_five_divisor ) quotient_digit = -4'sd3 ;
    else if (twice_partial_remainder <= -i_three_divisor) quotient_digit = -4'sd2 ;
    else if (twice_partial_remainder <= -i_divisor      ) quotient_digit = -4'sd1 ;
    else                                                  quotient_digit =  4'sd0 ;
end

assign quotient_digit_positive  = ~quotient_digit[3] & (quotient_digit != 4'sd0) ;

assign quotient_digit_magnitude = (quotient_digit == 4'sd3) || (quotient_digit == -4'sd3) ? i_three_divisor     :
                                  (quotient_digit == 4'sd2) || (quotient_digit == -4'sd2) ? (i_divisor <<< 1)   :
                                  (quotient_digit == 4'sd1) || (quotient_digit == -4'sd1) ? i_divisor           :
                                                                                            {ARITH_WIDTH{1'b0}} ;

logic unused_adder_carry ;

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_recurrence_adder (
    .i_a    (partial_remainder_shifted ),
    .i_b    (quotient_digit_magnitude  ),
    .i_sub  (quotient_digit_positive   ),
    .o_sum  (o_remainder               ),
    .o_cout (unused_adder_carry        )
);

logic [Q_ACC_WIDTH-1:0] positive_digit_extended ;
logic [Q_ACC_WIDTH-1:0] negative_digit_extended ;

assign o_dividend_shift = i_dividend_shift << 2 ;

assign positive_digit_extended = {{(Q_ACC_WIDTH-2){1'b0}},
                                  quotient_digit == 4'sd3 ? 2'b11 :
                                  quotient_digit == 4'sd2 ? 2'b10 :
                                  quotient_digit == 4'sd1 ? 2'b01 : 2'b00} ;

assign negative_digit_extended = {{(Q_ACC_WIDTH-2){1'b0}},
                                  quotient_digit == -4'sd3 ? 2'b11 :
                                  quotient_digit == -4'sd2 ? 2'b10 :
                                  quotient_digit == -4'sd1 ? 2'b01 : 2'b00} ;

assign o_quotient_positive = (i_quotient_positive << 2) | positive_digit_extended ;
assign o_quotient_negative = (i_quotient_negative << 2) | negative_digit_extended ;

`ifdef SIM
initial begin
    assert ((ARITH_WIDTH >= 6) && (DIGIT_WIDTH >= 2) && (Q_ACC_WIDTH >= 3))
        else $fatal(1, "Invalid radix-4 SRT step widths");
end
`endif

endmodule
