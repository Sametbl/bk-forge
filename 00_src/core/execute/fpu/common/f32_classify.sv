/*
 * Filename    : f32_classify.sv
 * Module Name : f32_classify
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Decodes one binary32 operand into the facts every FPU unit needs.
 */

import fpu_pkg::*;

module f32_classify (
    input  logic [F32_W -1:0]      i_float        ,

    output logic                   o_sign         ,
    output logic [F32_EXP_W -1:0]  o_exp_field    ,
    output logic [F32_FRAC_W -1:0] o_frac         ,

    output logic                   o_is_zero      ,
    output logic                   o_is_subnrm    ,
    output logic                   o_is_normal    ,
    output logic                   o_is_inf       ,
    output logic                   o_is_nan       ,
    output logic                   o_is_snan      ,
    output logic                   o_is_qnan      ,

    output logic [F32_MANT_W -1:0] o_mant         ,
    output logic signed [9:0]      o_exp
);

logic                   sign         ;
logic [F32_EXP_W -1:0]  exp_field    ;
logic [F32_FRAC_W -1:0] frac         ;
logic                   exp_all_zero ;
logic                   exp_all_one  ;
logic                   frac_zero    ;
logic                   hidden_bit   ;
logic                   is_zero      ;
logic                   is_subnrm    ;
logic                   is_normal    ;
logic                   is_inf       ;
logic                   is_nan       ;
logic                   is_snan      ;
logic                   is_qnan      ;

assign sign      = (i_float[31])    ;
assign exp_field = (i_float[30:23]) ;
assign frac      = (i_float[22: 0]) ;

assign exp_all_zero = (exp_field == {F32_EXP_W{1'b0}})       ;
assign exp_all_one  = (exp_field == {F32_EXP_W{1'b1}})       ;
assign frac_zero    = (frac      == {F32_FRAC_W{1'b0}})      ;
assign is_zero      = ( exp_all_zero &  frac_zero)           ;
assign is_subnrm    = ( exp_all_zero & ~frac_zero)           ;
assign is_normal    = (~exp_all_zero & ~exp_all_one)         ;
assign is_inf       = ( exp_all_one  &  frac_zero)           ;
assign is_nan       = ( exp_all_one  & ~frac_zero)           ;
assign is_snan      = ( is_nan       & ~frac[F32_FRAC_W -1]) ;
assign is_qnan      = ( is_nan       &  frac[F32_FRAC_W -1]) ;

assign hidden_bit = (~exp_all_zero) ;

assign o_sign      = (sign     )                                                                 ;
assign o_exp_field = (exp_field)                                                                 ;
assign o_frac      = (frac     )                                                                 ;
assign o_is_zero   = (is_zero  )                                                                 ;
assign o_is_subnrm = (is_subnrm)                                                                 ;
assign o_is_normal = (is_normal)                                                                 ;
assign o_is_inf    = (is_inf   )                                                                 ;
assign o_is_nan    = (is_nan   )                                                                 ;
assign o_is_snan   = (is_snan  )                                                                 ;
assign o_is_qnan   = (is_qnan  )                                                                 ;
assign o_mant      = ({hidden_bit, frac})                                                        ;
assign o_exp       = (exp_all_zero) ? 10'sd0 - 10'sd126 : $signed({2'b00, exp_field}) - 10'sd127 ;

endmodule
