/*
 * Filename    : fpu_fma_pipeline.sv
 * Module Name : fpu_fma_pipeline
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Seven-stage exact binary32/binary64 fused multiply-add pipeline.
 */

import fpu_pkg::*;

module fpu_fma_pipeline #(
    parameter int WIDTH = 32
) (
    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic                   i_flush   ,
    input  logic                   i_valid   ,
    input  logic                   i_ready   ,
    input  logic [WIDTH -1:0]      i_a       ,
    input  logic [WIDTH -1:0]      i_b       ,
    input  logic [WIDTH -1:0]      i_c       ,
    input  logic [1:0]             i_op      ,
    input  logic [2:0]             i_rm      ,
    output logic                   o_valid   ,
    output logic                   o_ready   ,
    output logic [WIDTH -1:0]      o_result  ,
    output logic [FFLAG_W -1:0]    o_flags
);

localparam int                MANT_W    = (WIDTH == 64) ? F64_MANT_W : F32_MANT_W                       ;
localparam int                EXP_W     = (WIDTH == 64) ? 13 : 10                                       ;
localparam int                FIELD_W   = (WIDTH == 64) ? F64_EXP_W : F32_EXP_W                         ;
localparam int                PROD_W    = 2 *MANT_W                                                     ;
localparam int                SUM_HI    = MANT_W +3                                                     ;
localparam int                SUM_LO    = 3                                                             ;
localparam int                SUM_W     = SUM_HI +PROD_W +SUM_LO                                        ;
localparam int                SHAMT_W   = $clog2(SUM_W +1)                                              ;
localparam int                C_TOP_D   = SUM_HI +1                                                     ;
localparam logic [WIDTH -1:0] CANON_NAN = (WIDTH == 64) ? WIDTH'(F64_CANON_NAN) : WIDTH'(F32_CANON_NAN) ;

typedef struct packed {
    logic [2:0] rm            ;
    logic       sign_product  ;
    logic       subtract      ;
    logic       result_nan    ;
    logic       result_inf    ;
    logic       infinity_sign ;
    logic       zero_sign     ;
    logic       invalid       ;
} control_t ;

typedef struct packed {
    control_t                control      ;
    logic [2:0][MANT_W -1:0] mantissa     ;
    logic [2:0][EXP_W -1:0]  exponent     ;
    logic                    product_zero ;
    logic                    addend_zero  ;
} prenorm_t ;

typedef struct packed {
    control_t                 control  ;
    logic [PROD_W -1:0]       product  ;
    logic [MANT_W -1:0]       addend   ;
    logic [SHAMT_W -1:0]      distance ;
    logic signed [EXP_W -1:0] exponent ;
} multiply_t ;

typedef struct packed {
    control_t                 control  ;
    logic [SUM_W -1:0]        product  ;
    logic [SUM_W -1:0]        addend   ;
    logic signed [EXP_W -1:0] exponent ;
} align_t ;

typedef struct packed {
    control_t                 control  ;
    logic [SUM_W:0]           sum      ;
    logic signed [EXP_W -1:0] exponent ;
} sum_t ;

typedef struct packed {
    control_t                 control   ;
    logic [SUM_W -1:0]        magnitude ;
    logic [SHAMT_W -1:0]      zeros     ;
    logic                     zero      ;
    logic                     sign      ;
    logic signed [EXP_W -1:0] exponent  ;
} magnitude_t ;

typedef struct packed {
    control_t                 control  ;
    logic [MANT_W -1:0]       mantissa ;
    logic [2:0]               grs      ;
    logic                     zero     ;
    logic                     sign     ;
    logic signed [EXP_W -1:0] exponent ;
} normalize_t ;

typedef struct packed {
    logic [WIDTH -1:0]   value ;
    logic [FFLAG_W -1:0] flags ;
} result_t ;

logic [6:0] valid_q     ;
logic       advance     ;
prenorm_t   prenorm_d   ;
prenorm_t   prenorm_q   ;
multiply_t  multiply_d  ;
multiply_t  multiply_q  ;
align_t     align_d     ;
align_t     align_q     ;
sum_t       sum_d       ;
sum_t       sum_q       ;
magnitude_t magnitude_d ;
magnitude_t magnitude_q ;
normalize_t normalize_d ;
normalize_t normalize_q ;
result_t    result_d    ;
result_t    result_q    ;

assign advance = ~valid_q[6] | i_ready ;

logic [2:0][WIDTH -1:0]  operands     ;
logic [2:0]              signs        ;
logic [2:0]              is_zero      ;
logic [2:0]              is_inf       ;
logic [2:0]              is_nan       ;
logic [2:0]              is_snan      ;
logic [2:0][MANT_W -1:0] mantissas    ;
logic [2:0][EXP_W -1:0]  exponents    ;
logic                    sign_product ;
logic                    sign_addend  ;
logic                    zero_by_inf  ;
logic                    product_inf  ;
logic                    inf_sub_inf  ;
logic                    both_zero    ;

assign operands     = {i_c, i_b, i_a}                                       ;
assign sign_product = signs[0] ^signs[1] ^i_op[1]                           ;
assign sign_addend  = signs[2] ^i_op[0]                                     ;
assign zero_by_inf  = (is_zero[0] &is_inf[1]) |(is_inf[0] &is_zero[1])      ;
assign product_inf  = (is_inf[0] |is_inf[1]) &~(|is_nan[1:0]) &~zero_by_inf ;
assign inf_sub_inf  = product_inf &is_inf[2] &(sign_product ^sign_addend)   ;
assign both_zero    = (is_zero[0] |is_zero[1]) &is_zero[2]                  ;

generate
    for (genvar operand = 0; operand < 3; operand = operand +1) begin : gen_operand
        if (WIDTH == 64) begin : gen_double
            f64_classify u_classify (
                .i_double     (operands[operand]  ),
                .o_sign       (signs[operand]     ),
                .o_exp_field  (                   ),
                .o_frac       (                   ),
                .o_is_zero    (is_zero[operand]   ),
                .o_is_subnrm  (                   ),
                .o_is_normal  (                   ),
                .o_is_inf     (is_inf[operand]    ),
                .o_is_nan     (is_nan[operand]    ),
                .o_is_snan    (is_snan[operand]   ),
                .o_is_qnan    (                   ),
                .o_mant       (mantissas[operand] ),
                .o_exp        (exponents[operand] )
            );

            f64_prenorm u_prenorm (
                .i_mant  (mantissas[operand]          ),
                .i_exp   (exponents[operand]          ),
                .o_mant  (prenorm_d.mantissa[operand] ),
                .o_exp   (prenorm_d.exponent[operand] )
            );
        end else begin : gen_single
            f32_classify u_classify (
                .i_float      (operands[operand]  ),
                .o_sign       (signs[operand]     ),
                .o_exp_field  (                   ),
                .o_frac       (                   ),
                .o_is_zero    (is_zero[operand]   ),
                .o_is_subnrm  (                   ),
                .o_is_normal  (                   ),
                .o_is_inf     (is_inf[operand]    ),
                .o_is_nan     (is_nan[operand]    ),
                .o_is_snan    (is_snan[operand]   ),
                .o_is_qnan    (                   ),
                .o_mant       (mantissas[operand] ),
                .o_exp        (exponents[operand] )
            );

            f32_prenorm u_prenorm (
                .i_mant  (mantissas[operand]          ),
                .i_exp   (exponents[operand]          ),
                .o_mant  (prenorm_d.mantissa[operand] ),
                .o_exp   (prenorm_d.exponent[operand] )
            );
        end
    end
endgenerate

assign prenorm_d.control.rm            = i_rm                                                                          ;
assign prenorm_d.control.sign_product  = sign_product                                                                  ;
assign prenorm_d.control.subtract      = sign_product ^sign_addend                                                     ;
assign prenorm_d.control.result_nan    = (|is_nan) |zero_by_inf |inf_sub_inf                                           ;
assign prenorm_d.control.result_inf    = ~prenorm_d.control.result_nan &(product_inf |is_inf[2])                       ;
assign prenorm_d.control.infinity_sign = product_inf ? sign_product : sign_addend                                      ;
assign prenorm_d.control.zero_sign     = (both_zero &(sign_product == sign_addend)) ? sign_product : (i_rm == FRM_RDN) ;
assign prenorm_d.control.invalid       = (|is_snan) |zero_by_inf |inf_sub_inf                                          ;
assign prenorm_d.product_zero          = is_zero[0] |is_zero[1]                                                        ;
assign prenorm_d.addend_zero           = is_zero[2]                                                                    ;

logic signed [EXP_W -1:0] product_exponent ;
logic signed [EXP_W -1:0] top_exponent     ;
logic signed [EXP_W -1:0] raw_distance     ;
logic                     distance_low     ;
logic                     distance_high    ;
logic                     anchor_addend    ;

prim_multiplier #(
    .DATA_WIDTH    (MANT_W             ),
    .ARCHITECTURE  ("BOOTH_DADDA_COMB" )
) u_multiply (
    .i_clk       (i_clk                 ),
    .i_rstn      (i_rstn                ),
    .i_flush     (i_flush               ),
    .i_valid     (valid_q[0]            ),
    .i_signed_a  (1'b0                  ),
    .i_signed_b  (1'b0                  ),
    .i_a         (prenorm_q.mantissa[0] ),
    .i_b         (prenorm_q.mantissa[1] ),
    .o_ready     (                      ),
    .o_done      (                      ),
    .o_product   (multiply_d.product    )
);

assign product_exponent    = $signed(prenorm_q.exponent[0]) +$signed(prenorm_q.exponent[1])                                             ;
assign top_exponent        = product_exponent +EXP_W'(C_TOP_D)                                                                          ;
assign raw_distance        = top_exponent -$signed(prenorm_q.exponent[2])                                                               ;
assign distance_low        = raw_distance <= EXP_W'(0)                                                                                  ;
assign distance_high       = raw_distance > EXP_W'(SUM_W)                                                                               ;
assign anchor_addend       = prenorm_q.product_zero |(~prenorm_q.addend_zero &distance_low)                                             ;
assign multiply_d.control  = prenorm_q.control                                                                                          ;
assign multiply_d.addend   = prenorm_q.mantissa[2]                                                                                      ;
assign multiply_d.distance = (anchor_addend |distance_low) ? SHAMT_W'(0) : distance_high ? SHAMT_W'(SUM_W) : raw_distance[SHAMT_W -1:0] ;
assign multiply_d.exponent = anchor_addend ? $signed(prenorm_q.exponent[2]) : top_exponent                                              ;

prim_shift_right_jam #(.WIDTH(SUM_W)) u_align (
    .i_data   ({multiply_q.addend, {(SUM_W -MANT_W){1'b0}}} ),
    .i_shamt  (multiply_q.distance                          ),
    .o_data   (align_d.addend                               ),
    .o_lost   (                                             )
);

assign align_d.control  = multiply_q.control                                   ;
assign align_d.product  = {{SUM_HI{1'b0}}, multiply_q.product, {SUM_LO{1'b0}}} ;
assign align_d.exponent = multiply_q.exponent                                  ;

prim_adder #(.WIDTH(SUM_W +1)) u_accumulate (
    .i_a     ({1'b0, align_q.product}  ),
    .i_b     ({1'b0, align_q.addend }  ),
    .i_sub   (align_q.control.subtract ),
    .o_sum   (sum_d.sum                ),
    .o_cout  (                         )
);

assign sum_d.control  = align_q.control  ;
assign sum_d.exponent = align_q.exponent ;

logic [SUM_W -1:0] negated_sum ;

prim_adder #(.WIDTH(SUM_W)) u_absolute_value (
    .i_a     ({SUM_W{1'b0}}         ),
    .i_b     (sum_q.sum[SUM_W -1:0] ),
    .i_sub   (1'b1                  ),
    .o_sum   (negated_sum           ),
    .o_cout  (                      )
);

assign magnitude_d.magnitude = sum_q.sum[SUM_W] ? negated_sum : sum_q.sum[SUM_W -1:0] ;
assign magnitude_d.control   = sum_q.control                                          ;
assign magnitude_d.sign      = sum_q.control.sign_product ^sum_q.sum[SUM_W]           ;
assign magnitude_d.exponent  = sum_q.exponent                                         ;

prim_leading_zero_counter #(.WIDTH(SUM_W)) u_zero_count (
    .i_data      (magnitude_d.magnitude ),
    .o_nlz       (magnitude_d.zeros     ),
    .o_all_zero  (magnitude_d.zero      )
);

logic [SUM_W -1:0] normalized_magnitude ;

prim_shift_left #(.WIDTH(SUM_W)) u_normalize (
    .i_data   (magnitude_q.magnitude ),
    .i_shamt  (magnitude_q.zeros     ),
    .o_data   (normalized_magnitude  )
);

assign normalize_d.control  = magnitude_q.control                                                                      ;
assign normalize_d.mantissa = normalized_magnitude[SUM_W -1 -: MANT_W]                                                 ;
assign normalize_d.grs      = {normalized_magnitude[SUM_W -MANT_W -1 -: 2], |normalized_magnitude[SUM_W -MANT_W -3:0]} ;
assign normalize_d.zero     = magnitude_q.zero                                                                         ;
assign normalize_d.sign     = magnitude_q.sign                                                                         ;
assign normalize_d.exponent = magnitude_q.exponent -$signed({{(EXP_W -SHAMT_W){1'b0}}, magnitude_q.zeros})             ;

logic [WIDTH -1:0] rounded_value ;
logic              round_of      ;
logic              round_uf      ;
logic              round_nx      ;
logic              use_datapath  ;

generate
    if (WIDTH == 64) begin : gen_round_double
        f64_round u_round (
            .i_sign    (normalize_q.sign       ),
            .i_exp     (normalize_q.exponent   ),
            .i_mant    (normalize_q.mantissa   ),
            .i_g       (normalize_q.grs[2]     ),
            .i_r       (normalize_q.grs[1]     ),
            .i_s       (normalize_q.grs[0]     ),
            .i_rm      (normalize_q.control.rm ),
            .o_result  (rounded_value          ),
            .o_of      (round_of               ),
            .o_uf      (round_uf               ),
            .o_nx      (round_nx               )
        );
    end else begin : gen_round_single
        f32_round u_round (
            .i_sign    (normalize_q.sign       ),
            .i_exp     (normalize_q.exponent   ),
            .i_mant    (normalize_q.mantissa   ),
            .i_g       (normalize_q.grs[2]     ),
            .i_r       (normalize_q.grs[1]     ),
            .i_s       (normalize_q.grs[0]     ),
            .i_rm      (normalize_q.control.rm ),
            .o_result  (rounded_value          ),
            .o_of      (round_of               ),
            .o_uf      (round_uf               ),
            .o_nx      (round_nx               )
        );
    end
endgenerate

always_comb begin : special_result_selection
    if      (normalize_q.control.result_nan) result_d.value = CANON_NAN                                                                 ;
    else if (normalize_q.control.result_inf) result_d.value = {normalize_q.control.infinity_sign, {FIELD_W{1'b1}}, {(MANT_W -1){1'b0}}} ;
    else if (normalize_q.zero              ) result_d.value = {normalize_q.control.zero_sign, {(WIDTH -1){1'b0}}}                       ;
    else                                     result_d.value = rounded_value                                                             ;
end

assign use_datapath   = ~normalize_q.control.result_nan &~normalize_q.control.result_inf &~normalize_q.zero                         ;
assign result_d.flags = {normalize_q.control.invalid, 1'b0, use_datapath &round_of, use_datapath &round_uf, use_datapath &round_nx} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : valid_register
    if      (!i_rstn) valid_q <= '0                      ;
    else if (i_flush) valid_q <= '0                      ;
    else if (advance) valid_q <= {valid_q[5:0], i_valid} ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : prenorm_register
    if      (!i_rstn          ) prenorm_q <= '0        ;
    else if (i_valid & advance) prenorm_q <= prenorm_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : multiply_register
    if      (!i_rstn             ) multiply_q <= '0         ;
    else if (valid_q[0] & advance) multiply_q <= multiply_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : align_register
    if      (!i_rstn             ) align_q <= '0      ;
    else if (valid_q[1] & advance) align_q <= align_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sum_register
    if      (!i_rstn             ) sum_q <= '0    ;
    else if (valid_q[2] & advance) sum_q <= sum_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : magnitude_register
    if      (!i_rstn             ) magnitude_q <= '0          ;
    else if (valid_q[3] & advance) magnitude_q <= magnitude_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : normalize_register
    if      (!i_rstn             ) normalize_q <= '0          ;
    else if (valid_q[4] & advance) normalize_q <= normalize_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : result_register
    if      (!i_rstn             ) result_q <= '0       ;
    else if (valid_q[5] & advance) result_q <= result_d ;
end

assign o_valid  = valid_q[6] &~i_flush ;
assign o_ready  = advance &~i_flush    ;
assign o_result = result_q.value       ;
assign o_flags  = result_q.flags       ;

`ifdef SIM
initial begin : parameter_check
    assert ((WIDTH == 32) || (WIDTH == 64)) else $fatal(1, "Unsupported FMA width = %0d", WIDTH);
end
`endif

endmodule
