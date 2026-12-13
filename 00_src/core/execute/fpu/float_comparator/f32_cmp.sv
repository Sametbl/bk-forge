/*
 * Filename    : f32_cmp.sv
 * Module Name : f32_cmp
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Comparison and selection: FEQ.S, FLT.S, FLE.S, FMIN.S and FMAX.S.
 */

import fpu_pkg::*;

module f32_cmp (
    input  logic [F32_W -1:0]      i_a       ,
    input  logic [F32_W -1:0]      i_b       ,
    input  logic [2:0]             i_op      ,
    output logic [F32_W -1:0]      o_result  ,
    output logic [31:0]            o_int     ,
    output logic [FFLAG_W -1:0]    o_flags
);

logic sign_a    ;
logic sign_b    ;
logic a_is_zero ;
logic b_is_zero ;
logic a_is_nan  ;
logic b_is_nan  ;
logic a_is_snan ;
logic b_is_snan ;

logic [F32_W -1:0] mag_a      ;
logic [F32_W -1:0] mag_b      ;
logic              mag_a_lt_b ;
logic              mag_b_lt_a ;
logic              bits_eq    ;
logic              both_zero  ;
logic              eq_ord     ;
logic              lt_ord     ;
logic              le_ord     ;
logic              lt_mm      ;

logic op_is_eq     ;
logic op_is_lt     ;
logic op_is_le     ;
logic op_is_min    ;
logic op_is_max    ;
logic op_is_minmax ;
logic op_signaling ;

logic any_nan  ;
logic any_snan ;
logic both_nan ;

logic              cmp_bit    ;
logic [F32_W -1:0] minmax_res ;

f32_classify u_classify_a (
    .i_float      (i_a       ),
    .o_sign       (sign_a    ),
    .o_exp_field  (          ),
    .o_frac       (          ),
    .o_is_zero    (a_is_zero ),
    .o_is_subnrm  (          ),
    .o_is_normal  (          ),
    .o_is_inf     (          ),
    .o_is_nan     (a_is_nan  ),
    .o_is_snan    (a_is_snan ),
    .o_is_qnan    (          ),
    .o_mant       (          ),
    .o_exp        (          )
);

f32_classify u_classify_b (
    .i_float      (i_b       ),
    .o_sign       (sign_b    ),
    .o_exp_field  (          ),
    .o_frac       (          ),
    .o_is_zero    (b_is_zero ),
    .o_is_subnrm  (          ),
    .o_is_normal  (          ),
    .o_is_inf     (          ),
    .o_is_nan     (b_is_nan  ),
    .o_is_snan    (b_is_snan ),
    .o_is_qnan    (          ),
    .o_mant       (          ),
    .o_exp        (          )
);

assign any_nan  = (a_is_nan  | b_is_nan ) ;
assign any_snan = (a_is_snan | b_is_snan) ;
assign both_nan = (a_is_nan  & b_is_nan ) ;

assign mag_a = ({1'b0, i_a[F32_W -2:0]}) ;
assign mag_b = ({1'b0, i_b[F32_W -2:0]}) ;

prim_cmp_lt_32bit u_mag_a_lt_b (
    .i_a          (mag_a      ),
    .i_b          (mag_b      ),
    .i_signed_en  (1'b0       ),
    .o_lt         (mag_a_lt_b )
);

prim_cmp_lt_32bit u_mag_b_lt_a (
    .i_a          (mag_b      ),
    .i_b          (mag_a      ),
    .i_signed_en  (1'b0       ),
    .o_lt         (mag_b_lt_a )
);

prim_cmp_eq #(
    .WIDTH  (F32_W )
) u_bits_eq (
    .i_a   (i_a     ),
    .i_b   (i_b     ),
    .o_eq  (bits_eq )
);

assign both_zero = (a_is_zero & b_is_zero) ;

assign eq_ord = (bits_eq | both_zero) ;

assign lt_ord = ( sign_a & ~sign_b & ~both_zero)
              | (~sign_a & ~sign_b &  mag_a_lt_b)
              | ( sign_a &  sign_b &  mag_b_lt_a);

assign le_ord = (lt_ord | eq_ord) ;

assign lt_mm = (both_zero) ? (sign_a & ~sign_b) : lt_ord ;

assign op_is_le     = (i_op == CMP_LE )       ;
assign op_is_lt     = (i_op == CMP_LT )       ;
assign op_is_eq     = (i_op == CMP_EQ )       ;
assign op_is_min    = (i_op == CMP_MIN)       ;
assign op_is_max    = (i_op == CMP_MAX)       ;
assign op_is_minmax = (op_is_min | op_is_max) ;

assign op_signaling = (op_is_lt | op_is_le) ;

always_comb begin : cmp_bit_select
    if      (any_nan ) cmp_bit = (1'b0  ) ;
    else if (op_is_eq) cmp_bit = (eq_ord) ;
    else if (op_is_lt) cmp_bit = (lt_ord) ;
    else if (op_is_le) cmp_bit = (le_ord) ;
    else               cmp_bit = (1'b0  ) ;
end

always_comb begin : minmax_select
    if      (both_nan ) minmax_res = (F32_CANON_NAN      ) ;
    else if (a_is_nan ) minmax_res = (i_b                ) ;
    else if (b_is_nan ) minmax_res = (i_a                ) ;
    else if (op_is_max) minmax_res = ((lt_mm) ? i_b : i_a) ;
    else                minmax_res = ((lt_mm) ? i_a : i_b) ;
end

assign o_result          = (minmax_res              )                                       ;
assign o_int             = ({31'd0, cmp_bit}        )                                       ;
assign o_flags[FFLAG_NV] = (op_is_minmax) ? any_snan : (op_signaling) ? any_nan  : any_snan ;
assign o_flags[FFLAG_DZ] = (1'b0)                                                           ;
assign o_flags[FFLAG_OF] = (1'b0)                                                           ;
assign o_flags[FFLAG_UF] = (1'b0)                                                           ;
assign o_flags[FFLAG_NX] = (1'b0)                                                           ;

endmodule
