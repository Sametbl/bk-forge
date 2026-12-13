/*
 * Filename    : fpu_mul_pipeline.sv
 * Module Name : fpu_mul_pipeline
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Three-stage binary32/binary64 multiply with held completion.
 */

import fpu_pkg::*;

module fpu_mul_pipeline #(
    parameter int FLOAT_WIDTH = 32
) (
    input  logic                        i_clk     ,
    input  logic                        i_rstn    ,
    input  logic                        i_flush   ,
    input  logic                        i_start   ,
    input  logic                        i_ack     ,
    input  logic [FLOAT_WIDTH -1:0]     i_a       ,
    input  logic [FLOAT_WIDTH -1:0]     i_b       ,
    input  logic [2:0]                  i_rm      ,
    output logic [FLOAT_WIDTH -1:0]     o_result  ,
    output logic [FFLAG_W -1:0]         o_flags   ,
    output logic                        o_valid   ,
    output logic                        o_ready
);

localparam int                      EXP_WIDTH     = (FLOAT_WIDTH == 64) ? 11 : 8                             ;
localparam int                      FRAC_WIDTH    = FLOAT_WIDTH - EXP_WIDTH - 1                              ;
localparam int                      MANT_WIDTH    = FRAC_WIDTH + 1                                           ;
localparam int                      EXP_BITS      = EXP_WIDTH + 2                                            ;
localparam int                      EXP_BIAS      = (1 << (EXP_WIDTH - 1)) - 1                               ;
localparam int                      PRODUCT_WIDTH = 2 * MANT_WIDTH                                           ;

typedef struct packed {
    logic [2:0] rm      ;
    logic       sign    ;
    logic       nan     ;
    logic       inf     ;
    logic       zero    ;
    logic       invalid ;
} special_t;

typedef struct packed {
    special_t                    special    ;
    logic [MANT_WIDTH -1:0]      mantissa_a ;
    logic [MANT_WIDTH -1:0]      mantissa_b ;
    logic signed [EXP_BITS -1:0] exponent   ;
} prenorm_t;

typedef struct packed {
    special_t                    special  ;
    logic signed [EXP_BITS -1:0] exponent ;
    logic [MANT_WIDTH -1:0]      mantissa ;
    logic                        guard    ;
    logic                        roundbit ;
    logic                        sticky   ;
} normalize_t;

prenorm_t                         prenorm_d      ;
prenorm_t                         prenorm_q      ;
normalize_t                       normalize_d    ;
normalize_t                       normalize_q    ;
logic [1:0]                       stage_valid_q  ;
logic                             result_valid_q ;
logic                             advance        ;
logic [FLOAT_WIDTH +FFLAG_W -1:0] result_d       ;
logic [FLOAT_WIDTH +FFLAG_W -1:0] result_q       ;

logic [EXP_WIDTH -1:0]       field_a               ;
logic [EXP_WIDTH -1:0]       field_b               ;
logic [FRAC_WIDTH -1:0]      fraction_a            ;
logic [FRAC_WIDTH -1:0]      fraction_b            ;
logic [MANT_WIDTH -1:0]      mantissa_a            ;
logic [MANT_WIDTH -1:0]      mantissa_b            ;
logic [MANT_WIDTH -1:0]      normalized_a          ;
logic [MANT_WIDTH -1:0]      normalized_b          ;
logic signed [EXP_BITS -1:0] exponent_a            ;
logic signed [EXP_BITS -1:0] exponent_b            ;
logic signed [EXP_BITS -1:0] normalized_exponent_a ;
logic signed [EXP_BITS -1:0] normalized_exponent_b ;
logic signed [EXP_BITS -1:0] exponent_sum          ;
logic                        zero_a                ;
logic                        zero_b                ;
logic                        inf_a                 ;
logic                        inf_b                 ;
logic                        nan_a                 ;
logic                        nan_b                 ;
logic                        snan_a                ;
logic                        snan_b                ;
logic                        infinity_times_zero   ;
special_t                    special_d             ;

assign field_a             = i_a[FRAC_WIDTH +: EXP_WIDTH]                                                           ;
assign field_b             = i_b[FRAC_WIDTH +: EXP_WIDTH]                                                           ;
assign fraction_a          = i_a[FRAC_WIDTH -1:0]                                                                   ;
assign fraction_b          = i_b[FRAC_WIDTH -1:0]                                                                   ;
assign mantissa_a          = {|field_a, fraction_a}                                                                 ;
assign mantissa_b          = {|field_b, fraction_b}                                                                 ;
assign exponent_a          = (|field_a) ? $signed({2'b00, field_a}) - EXP_BITS'(EXP_BIAS) : EXP_BITS'(1 - EXP_BIAS) ;
assign exponent_b          = (|field_b) ? $signed({2'b00, field_b}) - EXP_BITS'(EXP_BIAS) : EXP_BITS'(1 - EXP_BIAS) ;
assign zero_a              = ~(|i_a[FLOAT_WIDTH -2:0])                                                              ;
assign zero_b              = ~(|i_b[FLOAT_WIDTH -2:0])                                                              ;
assign inf_a               = (&field_a) & ~(|fraction_a)                                                            ;
assign inf_b               = (&field_b) & ~(|fraction_b)                                                            ;
assign nan_a               = (&field_a) & (|fraction_a)                                                             ;
assign nan_b               = (&field_b) & (|fraction_b)                                                             ;
assign snan_a              = nan_a & ~fraction_a[FRAC_WIDTH -1]                                                     ;
assign snan_b              = nan_b & ~fraction_b[FRAC_WIDTH -1]                                                     ;
assign infinity_times_zero = (inf_a & zero_b) | (zero_a & inf_b)                                                    ;
assign special_d = {i_rm, i_a[FLOAT_WIDTH -1] ^ i_b[FLOAT_WIDTH -1], nan_a | nan_b | infinity_times_zero,
                    inf_a | inf_b, zero_a | zero_b, snan_a | snan_b | infinity_times_zero} ;

generate
    if (FLOAT_WIDTH == 64) begin : gen_double_prenorm
        f64_prenorm u_prenorm_a (
            .i_mant  (mantissa_a), .i_exp(exponent_a), .o_mant(normalized_a), .o_exp(normalized_exponent_a )
        );
        f64_prenorm u_prenorm_b (
            .i_mant  (mantissa_b), .i_exp(exponent_b), .o_mant(normalized_b), .o_exp(normalized_exponent_b )
        );
    end
    else begin : gen_single_prenorm
        f32_prenorm u_prenorm_a (
            .i_mant  (mantissa_a), .i_exp(exponent_a), .o_mant(normalized_a), .o_exp(normalized_exponent_a )
        );
        f32_prenorm u_prenorm_b (
            .i_mant  (mantissa_b), .i_exp(exponent_b), .o_mant(normalized_b), .o_exp(normalized_exponent_b )
        );
    end
endgenerate

assign exponent_sum = normalized_exponent_a + normalized_exponent_b         ;
assign prenorm_d    = {special_d, normalized_a, normalized_b, exponent_sum} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : prenorm_register
    if      (!i_rstn          ) prenorm_q <= '0        ;
    else if (i_start & advance) prenorm_q <= prenorm_d ;
end

logic [PRODUCT_WIDTH -1:0]   product             ;
logic                        product_msb         ;
logic [MANT_WIDTH -1:0]      normalized_mantissa ;
logic [2:0]                  normalized_grs      ;
logic signed [EXP_BITS -1:0] normalized_exponent ;

prim_multiplier #(
    .DATA_WIDTH    (MANT_WIDTH         ),
    .ARCHITECTURE  ("BOOTH_DADDA_COMB" )
) u_multiplier (
    .i_clk       (i_clk                ),
    .i_rstn      (i_rstn               ),
    .i_flush     (i_flush              ),
    .i_valid     (stage_valid_q[0]     ),
    .i_signed_a  (1'b0                 ),
    .i_signed_b  (1'b0                 ),
    .i_a         (prenorm_q.mantissa_a ),
    .i_b         (prenorm_q.mantissa_b ),
    .o_ready     (                     ),
    .o_done      (                     ),
    .o_product   (product              )
);

assign product_msb         = product[PRODUCT_WIDTH -1]                                                                                                                           ;
assign normalized_mantissa = product_msb ? product[PRODUCT_WIDTH -1:MANT_WIDTH] : product[PRODUCT_WIDTH -2:MANT_WIDTH -1]                                                        ;
assign normalized_grs      = product_msb ? {product[MANT_WIDTH -1:MANT_WIDTH -2], |product[MANT_WIDTH -3:0]} : {product[MANT_WIDTH -2:MANT_WIDTH -3], |product[MANT_WIDTH -4:0]} ;
assign normalized_exponent = product_msb ? prenorm_q.exponent + EXP_BITS'(1) : prenorm_q.exponent                                                                                ;
assign normalize_d         = {prenorm_q.special, normalized_exponent, normalized_mantissa, normalized_grs}                                                                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : normalize_register
    if      (!i_rstn                   ) normalize_q <= '0          ;
    else if (stage_valid_q[0] & advance) normalize_q <= normalize_d ;
end

logic [FLOAT_WIDTH -1:0] rounded_result  ;
logic [FLOAT_WIDTH -1:0] selected_result ;
logic                    round_overflow  ;
logic                    round_underflow ;
logic                    round_inexact   ;
logic                    use_datapath    ;
localparam logic [FLOAT_WIDTH -1:0] CANON_NAN     = {1'b0, {EXP_WIDTH{1'b1}}, 1'b1, {(FRAC_WIDTH -1){1'b0}}} ;

generate
    if (FLOAT_WIDTH == 64) begin : gen_double_round
        f64_round u_round (
            .i_sign    (normalize_q.special.sign), .i_exp(normalize_q.exponent), .i_mant(normalize_q.mantissa                  ),
            .i_g       (normalize_q.guard), .i_r(normalize_q.roundbit), .i_s(normalize_q.sticky), .i_rm(normalize_q.special.rm ),
            .o_result  (rounded_result), .o_of(round_overflow), .o_uf(round_underflow), .o_nx(round_inexact                    )
        );
    end
    else begin : gen_single_round
        f32_round u_round (
            .i_sign    (normalize_q.special.sign), .i_exp(normalize_q.exponent), .i_mant(normalize_q.mantissa                  ),
            .i_g       (normalize_q.guard), .i_r(normalize_q.roundbit), .i_s(normalize_q.sticky), .i_rm(normalize_q.special.rm ),
            .o_result  (rounded_result), .o_of(round_overflow), .o_uf(round_underflow), .o_nx(round_inexact                    )
        );
    end
endgenerate

always_comb begin : result_select
    if      (normalize_q.special.nan ) selected_result = CANON_NAN                                                         ;
    else if (normalize_q.special.inf ) selected_result = {normalize_q.special.sign, {EXP_WIDTH{1'b1}}, {FRAC_WIDTH{1'b0}}} ;
    else if (normalize_q.special.zero) selected_result = {normalize_q.special.sign, {(FLOAT_WIDTH -1){1'b0}}}              ;
    else                               selected_result = rounded_result                                                    ;
end

assign use_datapath = ~normalize_q.special.nan & ~normalize_q.special.inf & ~normalize_q.special.zero ;
assign result_d = {selected_result, normalize_q.special.invalid, 1'b0,
                   use_datapath & round_overflow, use_datapath & round_underflow, use_datapath & round_inexact} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : result_register
    if      (!i_rstn                   ) result_q <= '0       ;
    else if (stage_valid_q[1] & advance) result_q <= result_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : stage_valid_register
    if      (!i_rstn) stage_valid_q <= '0                          ;
    else if (i_flush) stage_valid_q <= '0                          ;
    else if (advance) stage_valid_q <= {stage_valid_q[0], i_start} ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : result_valid_register
    if      (!i_rstn) result_valid_q <= 1'b0             ;
    else if (i_flush) result_valid_q <= 1'b0             ;
    else if (advance) result_valid_q <= stage_valid_q[1] ;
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
