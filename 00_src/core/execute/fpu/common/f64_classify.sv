/*
 * Filename    : f64_classify.sv
 * Module Name : f64_classify
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Decodes one binary64 operand into the facts every FPU unit needs.
 */

import fpu_pkg::*;

module f64_classify (
    input  logic [F64_W -1:0]      i_double       ,

    output logic                   o_sign         ,
    output logic [F64_EXP_W -1:0]  o_exp_field    ,
    output logic [F64_FRAC_W -1:0] o_frac         ,

    output logic                   o_is_zero      ,
    output logic                   o_is_subnrm    ,
    output logic                   o_is_normal    ,
    output logic                   o_is_inf       ,
    output logic                   o_is_nan       ,
    output logic                   o_is_snan      ,
    output logic                   o_is_qnan      ,

    output logic [F64_MANT_W -1:0] o_mant         ,
    output logic signed [12:0]     o_exp
);

logic                   sign         ;
logic [F64_EXP_W -1:0]  exp_field    ;
logic [F64_FRAC_W -1:0] frac         ;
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

assign sign      = (i_double[63])    ;
assign exp_field = (i_double[62:52]) ;
assign frac      = (i_double[51: 0]) ;

assign exp_all_zero = (exp_field == {F64_EXP_W{1'b0}})       ;
assign exp_all_one  = (exp_field == {F64_EXP_W{1'b1}})       ;
assign frac_zero    = (frac      == {F64_FRAC_W{1'b0}})      ;
assign is_zero      = ( exp_all_zero &  frac_zero)           ;
assign is_subnrm    = ( exp_all_zero & ~frac_zero)           ;
assign is_normal    = (~exp_all_zero & ~exp_all_one)         ;
assign is_inf       = ( exp_all_one  &  frac_zero)           ;
assign is_nan       = ( exp_all_one  & ~frac_zero)           ;
assign is_snan      = ( is_nan       & ~frac[F64_FRAC_W -1]) ;
assign is_qnan      = ( is_nan       &  frac[F64_FRAC_W -1]) ;

assign hidden_bit = (~exp_all_zero) ;

assign o_sign      = (sign     )                                                                   ;
assign o_exp_field = (exp_field)                                                                   ;
assign o_frac      = (frac     )                                                                   ;
assign o_is_zero   = (is_zero  )                                                                   ;
assign o_is_subnrm = (is_subnrm)                                                                   ;
assign o_is_normal = (is_normal)                                                                   ;
assign o_is_inf    = (is_inf   )                                                                   ;
assign o_is_nan    = (is_nan   )                                                                   ;
assign o_is_snan   = (is_snan  )                                                                   ;
assign o_is_qnan   = (is_qnan  )                                                                   ;
assign o_mant      = ({hidden_bit, frac})                                                          ;
assign o_exp       = (exp_all_zero) ? 13'sd0 - 13'sd1022 : $signed({2'b00, exp_field}) - 13'sd1023 ;

endmodule
