/*
 * Filename    : f32_class.sv
 * Module Name : f32_class
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Operand classification, FCLASS.S.
 */

import fpu_pkg::*;

module f32_class (
    input  logic [F32_W -1:0]      i_a       ,
    output logic [31:0]            o_class   ,
    output logic [FFLAG_W -1:0]    o_flags
);

logic sign_a      ;
logic a_is_zero   ;
logic a_is_subnrm ;
logic a_is_normal ;
logic a_is_inf    ;
logic a_is_snan   ;
logic a_is_qnan   ;

f32_classify u_classify_a (
    .i_float      (i_a         ),
    .o_sign       (sign_a      ),
    .o_exp_field  (            ),
    .o_frac       (            ),
    .o_is_zero    (a_is_zero   ),
    .o_is_subnrm  (a_is_subnrm ),
    .o_is_normal  (a_is_normal ),
    .o_is_inf     (a_is_inf    ),
    .o_is_nan     (            ),
    .o_is_snan    (a_is_snan   ),
    .o_is_qnan    (a_is_qnan   ),
    .o_mant       (            ),
    .o_exp        (            )
);

assign o_class[FCLASS_NEG_INF]    = (a_is_inf    &  sign_a)  ;
assign o_class[FCLASS_NEG_NORMAL] = (a_is_normal &  sign_a)  ;
assign o_class[FCLASS_NEG_SUBNRM] = (a_is_subnrm &  sign_a)  ;
assign o_class[FCLASS_NEG_ZERO]   = (a_is_zero   &  sign_a)  ;
assign o_class[FCLASS_POS_ZERO]   = (a_is_zero   & ~sign_a)  ;
assign o_class[FCLASS_POS_SUBNRM] = (a_is_subnrm & ~sign_a)  ;
assign o_class[FCLASS_POS_NORMAL] = (a_is_normal & ~sign_a)  ;
assign o_class[FCLASS_POS_INF]    = (a_is_inf    & ~sign_a)  ;
assign o_class[FCLASS_SNAN]       = (a_is_snan             ) ;
assign o_class[FCLASS_QNAN]       = (a_is_qnan             ) ;
assign o_class[31:10]             = (22'd0                 ) ;
assign o_flags[FFLAG_NV]          = (1'b0)                   ;
assign o_flags[FFLAG_DZ]          = (1'b0)                   ;
assign o_flags[FFLAG_OF]          = (1'b0)                   ;
assign o_flags[FFLAG_UF]          = (1'b0)                   ;
assign o_flags[FFLAG_NX]          = (1'b0)                   ;

endmodule
