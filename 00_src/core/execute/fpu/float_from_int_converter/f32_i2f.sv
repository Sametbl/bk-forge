/*
 * Filename    : f32_i2f.sv
 * Module Name : f32_i2f
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Integer to binary32 conversion, FCVT.S.W and FCVT.S.WU.
 */

import fpu_pkg::*;

module f32_i2f (
    input  logic [31:0]            i_int     ,
    input  logic                   i_signed  ,
    input  logic [2:0]             i_rm      ,
    output logic [F32_W -1:0]      o_result  ,
    output logic [FFLAG_W -1:0]    o_flags
);

logic                   is_negative  ;
logic [31:0]            negated      ;
logic [31:0]            magnitude    ;
logic                   is_zero      ;
logic [4:0]             lz_count     ;
logic                   lz_all_zero  ;
logic [31:0]            shifted      ;
logic [F32_MANT_W -1:0] mant_norm    ;
logic                   g_norm       ;
logic                   r_norm       ;
logic                   s_norm       ;
logic signed [9:0]      exp_norm     ;
logic [F32_W -1:0]      round_result ;
logic                   round_of     ;
logic                   round_uf     ;
logic                   round_nx     ;

assign is_negative = (i_signed & i_int[31]) ;

prim_adder_32bit u_negate (
    .i_a     (32'h0000_0000 ),
    .i_b     (i_int         ),
    .i_sub   (1'b1          ),
    .o_sum   (negated       ),
    .o_cout  (              )
);

assign magnitude = (is_negative) ? negated : i_int ;
assign is_zero   = (magnitude == 32'h0000_0000)    ;

prim_leading_zero_counter_32bit u_lzc (
    .i_data      (magnitude   ),
    .o_nlz       (lz_count    ),
    .o_all_zero  (lz_all_zero )
);

prim_shifter_32bit u_shift (
    .i_data   (magnitude         ),
    .i_shamt  ({27'd0, lz_count} ),
    .i_mode   (2'b01             ),
    .o_data   (shifted           )
);

assign mant_norm = (shifted[31:8] ) ;
assign g_norm    = (shifted[7])     ;
assign r_norm    = (shifted[6])     ;
assign s_norm    = (|shifted[5:0] ) ;

assign exp_norm = (10'sd31 - $signed({5'd0, lz_count})) ;

f32_round u_round (
    .i_sign    (is_negative  ),
    .i_exp     (exp_norm     ),
    .i_mant    (mant_norm    ),
    .i_g       (g_norm       ),
    .i_r       (r_norm       ),
    .i_s       (s_norm       ),
    .i_rm      (i_rm         ),
    .o_result  (round_result ),
    .o_of      (round_of     ),
    .o_uf      (round_uf     ),
    .o_nx      (round_nx     )
);

assign o_result          = (is_zero) ? F32_POS_ZERO : round_result ;
assign o_flags[FFLAG_NV] = (1'b0                )                  ;
assign o_flags[FFLAG_DZ] = (1'b0                )                  ;
assign o_flags[FFLAG_OF] = (1'b0                )                  ;
assign o_flags[FFLAG_UF] = (1'b0                )                  ;
assign o_flags[FFLAG_NX] = (~is_zero & round_nx )                  ;

endmodule
