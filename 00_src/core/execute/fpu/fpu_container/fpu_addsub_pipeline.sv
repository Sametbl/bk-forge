/*
 * Filename    : fpu_addsub_pipeline.sv
 * Module Name : fpu_addsub_pipeline
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Four-stage binary32/binary64 add/subtract with held completion.
 */

import fpu_pkg::*;

module fpu_addsub_pipeline #(
    parameter int FLOAT_WIDTH = 32
) (
    input  logic                        i_clk     ,
    input  logic                        i_rstn    ,
    input  logic                        i_flush   ,
    input  logic                        i_start   ,
    input  logic                        i_ack     ,
    input  logic [FLOAT_WIDTH -1:0]     i_a       ,
    input  logic [FLOAT_WIDTH -1:0]     i_b       ,
    input  logic                        i_sub     ,
    input  logic [2:0]                  i_rm      ,
    output logic [FLOAT_WIDTH -1:0]     o_result  ,
    output logic [FFLAG_W -1:0]         o_flags   ,
    output logic                        o_valid   ,
    output logic                        o_ready
);

localparam int                      EXP_WIDTH   = (FLOAT_WIDTH == 64) ? 11 : 8                             ;
localparam int                      FRAC_WIDTH  = FLOAT_WIDTH - EXP_WIDTH - 1                              ;
localparam int                      MANT_WIDTH  = FRAC_WIDTH + 1                                           ;
localparam int                      EXP_BITS    = EXP_WIDTH + 2                                            ;
localparam int                      EXP_BIAS    = (1 << (EXP_WIDTH - 1)) - 1                               ;
localparam int                      ALIGN_WIDTH = MANT_WIDTH + 3                                           ;
localparam int                      SUM_WIDTH   = MANT_WIDTH + 4                                           ;
localparam int                      SHIFT_WIDTH = $clog2(ALIGN_WIDTH + 1)                                  ;

typedef struct packed {
    logic [2:0] rm        ;
    logic       sign      ;
    logic       nan       ;
    logic       inf       ;
    logic       inf_sign  ;
    logic       zero_sign ;
    logic       invalid   ;
} special_t;

typedef struct packed {
    special_t                    special    ;
    logic                        subtract   ;
    logic [MANT_WIDTH -1:0]      large_mant ;
    logic [MANT_WIDTH -1:0]      small_mant ;
    logic signed [EXP_BITS -1:0] exponent   ;
    logic [SHIFT_WIDTH -1:0]     distance   ;
} order_t;

typedef struct packed {
    special_t                    special  ;
    logic signed [EXP_BITS -1:0] exponent ;
    logic [SUM_WIDTH -1:0]       sum      ;
} sum_t;

typedef struct packed {
    special_t                    special  ;
    logic signed [EXP_BITS -1:0] exponent ;
    logic [MANT_WIDTH -1:0]      mantissa ;
    logic                        guard    ;
    logic                        roundbit ;
    logic                        sticky   ;
    logic                        zero     ;
} normalize_t;

order_t                           order_d        ;
order_t                           order_q        ;
sum_t                             sum_d          ;
sum_t                             sum_q          ;
normalize_t                       normalize_d    ;
normalize_t                       normalize_q    ;
logic [2:0]                       stage_valid_q  ;
logic                             result_valid_q ;
logic                             advance        ;
logic [FLOAT_WIDTH +FFLAG_W -1:0] result_d       ;
logic [FLOAT_WIDTH +FFLAG_W -1:0] result_q       ;

logic [EXP_WIDTH -1:0]       field_a             ;
logic [EXP_WIDTH -1:0]       field_b             ;
logic [FRAC_WIDTH -1:0]      fraction_a          ;
logic [FRAC_WIDTH -1:0]      fraction_b          ;
logic [MANT_WIDTH -1:0]      mantissa_a          ;
logic [MANT_WIDTH -1:0]      mantissa_b          ;
logic [EXP_WIDTH -1:0]       effective_field_a   ;
logic [EXP_WIDTH -1:0]       effective_field_b   ;
logic [EXP_WIDTH -1:0]       large_field         ;
logic                        exponent_a_larger   ;
logic signed [EXP_BITS -1:0] large_exponent      ;
logic signed [EXP_BITS -1:0] exponent_difference ;
logic                        sign_a              ;
logic                        sign_b              ;
logic                        subtract            ;
logic                        a_larger            ;
logic                        zero_a              ;
logic                        zero_b              ;
logic                        inf_a               ;
logic                        inf_b               ;
logic                        nan_a               ;
logic                        nan_b               ;
logic                        snan_a              ;
logic                        snan_b              ;
logic                        infinity_cancel     ;
special_t                    special_d           ;

assign field_a           = i_a[FRAC_WIDTH +: EXP_WIDTH]                              ;
assign field_b           = i_b[FRAC_WIDTH +: EXP_WIDTH]                              ;
assign fraction_a        = i_a[FRAC_WIDTH -1:0]                                      ;
assign fraction_b        = i_b[FRAC_WIDTH -1:0]                                      ;
assign mantissa_a        = {|field_a, fraction_a}                                    ;
assign mantissa_b        = {|field_b, fraction_b}                                    ;
assign effective_field_a = (|field_a) ? field_a : EXP_WIDTH'(1)                      ;
assign effective_field_b = (|field_b) ? field_b : EXP_WIDTH'(1)                      ;
assign exponent_a_larger = field_a >= field_b                                        ;
assign large_field       = exponent_a_larger ? effective_field_a : effective_field_b ;
assign sign_a            = i_a[FLOAT_WIDTH -1]                                       ;
assign sign_b            = i_b[FLOAT_WIDTH -1] ^ i_sub                               ;
assign subtract          = sign_a ^ sign_b                                           ;
assign zero_a            = ~(|i_a[FLOAT_WIDTH -2:0])                                 ;
assign zero_b            = ~(|i_b[FLOAT_WIDTH -2:0])                                 ;
assign inf_a             = (&field_a) & ~(|fraction_a)                               ;
assign inf_b             = (&field_b) & ~(|fraction_b)                               ;
assign nan_a             = (&field_a) & (|fraction_a)                                ;
assign nan_b             = (&field_b) & (|fraction_b)                                ;
assign snan_a            = nan_a & ~fraction_a[FRAC_WIDTH -1]                        ;
assign snan_b            = nan_b & ~fraction_b[FRAC_WIDTH -1]                        ;
assign infinity_cancel   = inf_a & inf_b & subtract                                  ;

assign large_exponent      = $signed({2'b00, large_field}) - EXP_BITS'(EXP_BIAS)                                                                                                                       ;
assign exponent_difference = exponent_a_larger ? $signed({2'b00, effective_field_a}) - $signed({2'b00, effective_field_b}) : $signed({2'b00, effective_field_b}) - $signed({2'b00, effective_field_a}) ;

prim_adder #(.WIDTH(FLOAT_WIDTH - 1)) u_magnitude_compare (
    .i_a     (i_a[FLOAT_WIDTH -2:0] ),
    .i_b     (i_b[FLOAT_WIDTH -2:0] ),
    .i_sub   (1'b1                  ),
    .o_sum   (                      ),
    .o_cout  (a_larger              )
);

assign special_d = {i_rm, a_larger ? sign_a : sign_b, nan_a | nan_b | infinity_cancel,
                    inf_a | inf_b, inf_a ? sign_a : sign_b,
                    (zero_a & zero_b & ~subtract) ? sign_a : (i_rm == FRM_RDN), snan_a | snan_b | infinity_cancel} ;
assign order_d = {special_d, subtract, a_larger ? mantissa_a : mantissa_b, a_larger ? mantissa_b : mantissa_a,
                  large_exponent, (exponent_difference > EXP_BITS'(ALIGN_WIDTH)) ? SHIFT_WIDTH'(ALIGN_WIDTH) : exponent_difference[SHIFT_WIDTH -1:0]} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : order_register
    if      (!i_rstn          ) order_q <= '0      ;
    else if (i_start & advance) order_q <= order_d ;
end

logic [ALIGN_WIDTH -1:0] aligned_mantissa ;
logic                    align_lost       ;
logic [SUM_WIDTH -1:0]   arithmetic_sum   ;
logic [SUM_WIDTH -1:0]   sticky_sum       ;

prim_shift_right_jam #(.WIDTH(ALIGN_WIDTH)) u_align (
    .i_data   ({order_q.small_mant, 3'b000} ),
    .i_shamt  (order_q.distance             ),
    .o_data   (aligned_mantissa             ),
    .o_lost   (align_lost                   )
);

prim_adder #(.WIDTH(SUM_WIDTH)) u_add (
    .i_a     ({1'b0, order_q.large_mant, 3'b000} ),
    .i_b     ({1'b0, aligned_mantissa}           ),
    .i_sub   (order_q.subtract                   ),
    .o_sum   (arithmetic_sum                     ),
    .o_cout  (                                   )
);

assign sticky_sum = {arithmetic_sum[SUM_WIDTH -1:1], arithmetic_sum[0] | (order_q.subtract & align_lost)} ;
assign sum_d      = {order_q.special, order_q.exponent, sticky_sum}                                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sum_register
    if      (!i_rstn                   ) sum_q <= '0    ;
    else if (stage_valid_q[0] & advance) sum_q <= sum_d ;
end

logic [SHIFT_WIDTH -1:0]     leading_zeros       ;
logic                        all_zero            ;
logic [ALIGN_WIDTH -1:0]     shifted_sum         ;
logic                        carry_out           ;
logic                        already_normal      ;
logic [MANT_WIDTH -1:0]      normalized_mantissa ;
logic [2:0]                  normalized_grs      ;
logic signed [EXP_BITS -1:0] normalized_exponent ;

prim_leading_zero_counter #(.WIDTH(ALIGN_WIDTH)) u_lzc (
    .i_data      (sum_q.sum[ALIGN_WIDTH -1:0] ),
    .o_nlz       (leading_zeros               ),
    .o_all_zero  (all_zero                    )
);

assign shifted_sum    = sum_q.sum[ALIGN_WIDTH -1:0] << leading_zeros ;
assign carry_out      = sum_q.sum[SUM_WIDTH -1]                      ;
assign already_normal = sum_q.sum[SUM_WIDTH -2]                      ;

always_comb begin : normalized_mantissa_select
    if      (carry_out     ) normalized_mantissa = sum_q.sum[SUM_WIDTH -1:4]     ;
    else if (already_normal) normalized_mantissa = sum_q.sum[SUM_WIDTH -2:3]     ;
    else                     normalized_mantissa = shifted_sum[ALIGN_WIDTH -1:3] ;
end

always_comb begin : normalized_grs_select
    if      (carry_out     ) normalized_grs = {sum_q.sum[3:2], |sum_q.sum[1:0]} ;
    else if (already_normal) normalized_grs = sum_q.sum[2:0]                    ;
    else                     normalized_grs = shifted_sum[2:0]                  ;
end

always_comb begin : normalized_exponent_select
    if      (carry_out     ) normalized_exponent = sum_q.exponent + EXP_BITS'(1)                              ;
    else if (already_normal) normalized_exponent = sum_q.exponent                                             ;
    else                     normalized_exponent = sum_q.exponent - $signed(EXP_BITS'({1'b0, leading_zeros})) ;
end

assign normalize_d = {sum_q.special, normalized_exponent, normalized_mantissa, normalized_grs, ~(|sum_q.sum)} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : normalize_register
    if      (!i_rstn                   ) normalize_q <= '0          ;
    else if (stage_valid_q[1] & advance) normalize_q <= normalize_d ;
end

logic [FLOAT_WIDTH -1:0] rounded_result  ;
logic [FLOAT_WIDTH -1:0] selected_result ;
logic                    round_overflow  ;
logic                    round_underflow ;
logic                    round_inexact   ;
logic                    use_datapath    ;
localparam logic [FLOAT_WIDTH -1:0] CANON_NAN   = {1'b0, {EXP_WIDTH{1'b1}}, 1'b1, {(FRAC_WIDTH -1){1'b0}}} ;

generate
    if (FLOAT_WIDTH == 64) begin : gen_double
        f64_round u_round (
            .i_sign    (normalize_q.special.sign), .i_exp(normalize_q.exponent), .i_mant(normalize_q.mantissa                  ),
            .i_g       (normalize_q.guard), .i_r(normalize_q.roundbit), .i_s(normalize_q.sticky), .i_rm(normalize_q.special.rm ),
            .o_result  (rounded_result), .o_of(round_overflow), .o_uf(round_underflow), .o_nx(round_inexact                    )
        );
    end
    else begin : gen_single
        f32_round u_round (
            .i_sign    (normalize_q.special.sign), .i_exp(normalize_q.exponent), .i_mant(normalize_q.mantissa                  ),
            .i_g       (normalize_q.guard), .i_r(normalize_q.roundbit), .i_s(normalize_q.sticky), .i_rm(normalize_q.special.rm ),
            .o_result  (rounded_result), .o_of(round_overflow), .o_uf(round_underflow), .o_nx(round_inexact                    )
        );
    end
endgenerate

always_comb begin : result_select
    if      (normalize_q.special.nan) selected_result = CANON_NAN                                                             ;
    else if (normalize_q.special.inf) selected_result = {normalize_q.special.inf_sign, {EXP_WIDTH{1'b1}}, {FRAC_WIDTH{1'b0}}} ;
    else if (normalize_q.zero       ) selected_result = {normalize_q.special.zero_sign, {(FLOAT_WIDTH -1){1'b0}}}             ;
    else                              selected_result = rounded_result                                                        ;
end

assign use_datapath = ~normalize_q.special.nan & ~normalize_q.special.inf & ~normalize_q.zero ;
assign result_d = {selected_result, normalize_q.special.invalid, 1'b0,
                   use_datapath & round_overflow, use_datapath & round_underflow, use_datapath & round_inexact} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : result_register
    if      (!i_rstn                   ) result_q <= '0       ;
    else if (stage_valid_q[2] & advance) result_q <= result_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : stage_valid_register
    if      (!i_rstn) stage_valid_q <= '0                            ;
    else if (i_flush) stage_valid_q <= '0                            ;
    else if (advance) stage_valid_q <= {stage_valid_q[1:0], i_start} ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : result_valid_register
    if      (!i_rstn) result_valid_q <= 1'b0             ;
    else if (i_flush) result_valid_q <= 1'b0             ;
    else if (advance) result_valid_q <= stage_valid_q[2] ;
end

assign advance  = ~result_valid_q | i_ack                   ;
assign o_result = result_q[FLOAT_WIDTH +FFLAG_W -1:FFLAG_W] ;
assign o_flags  = result_q[FFLAG_W -1:0]                    ;
assign o_valid  = result_valid_q & ~i_flush                 ;
assign o_ready  = advance & ~i_flush                        ;

`ifdef SIM
initial begin : parameter_check
    if ((FLOAT_WIDTH != 32) && (FLOAT_WIDTH != 64)) $fatal(1, "\033[31mFAIL: unsupported FLOAT_WIDTH = %0d\033[0m", FLOAT_WIDTH);
end
`endif

endmodule
