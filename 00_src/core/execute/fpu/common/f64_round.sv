/*
 * Filename    : f64_round.sv
 * Module Name : f64_round
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Normalised result in, packed binary64 plus OF/UF/NX out.
 */

import fpu_pkg::*;

module f64_round (
    input  logic                   i_sign    ,
    input  logic signed [12:0]     i_exp     ,
    input  logic [F64_MANT_W -1:0] i_mant    ,
    input  logic                   i_g       ,
    input  logic                   i_r       ,
    input  logic                   i_s       ,
    input  logic [2:0]             i_rm      ,
    output logic [F64_W -1:0]      o_result  ,
    output logic                   o_of      ,
    output logic                   o_uf      ,
    output logic                   o_nx
);

localparam int SRJ_W = F64_MANT_W + 3 ;

logic inc_full      ;
logic carry_full    ;
logic tiny_after    ;
logic exp_below_min ;

logic signed [12:0]     d_sub_raw ;
logic [5:0]             d_sub     ;
logic [SRJ_W -1:0]      srj_in    ;
logic [SRJ_W -1:0]      srj_out   ;
logic [F64_MANT_W -1:0] mant_s    ;
logic                   g_s       ;
logic                   r_s       ;
logic                   s_s       ;

logic                  inc           ;
logic                  mant_all_one  ;
logic                  mant_carry    ;
logic signed [12:0]    exp_final     ;
logic [F64_EXP_W -1:0] exp_field_pre ;
logic [62:0]           packed_pre    ;
logic [62:0]           packed_post   ;

logic              of_gives_inf ;
logic [F64_W -1:0] of_result    ;
logic              tail_nonzero ;

f64_round_inc u_inc_full (
    .i_rm    (i_rm      ),
    .i_sign  (i_sign    ),
    .i_lsb   (i_mant[0] ),
    .i_g     (i_g       ),
    .i_r     (i_r       ),
    .i_s     (i_s       ),
    .o_inc   (inc_full  )
);

assign mant_all_one  = (i_mant == {F64_MANT_W{1'b1}})                                    ;
assign carry_full    = (mant_all_one & inc_full      )                                   ;
assign exp_below_min = (i_exp < 13'sd0 - 13'sd1022   )                                   ;
assign tiny_after    = (exp_below_min & ~((i_exp == (13'sd0 - 13'sd1023)) & carry_full)) ;

assign d_sub_raw = (13'sd0 - 13'sd1022) - i_exp                                                     ;
assign d_sub     = (~exp_below_min      ) ? 6'd0  : (d_sub_raw > 13'sd55 ) ? 6'd55 : d_sub_raw[5:0] ;
assign srj_in    = ({i_mant, i_g, i_r, i_s})                                                        ;

prim_shift_right_jam #(
    .WIDTH  (SRJ_W )
) u_subnormal_shift (
    .i_data   (srj_in  ),
    .i_shamt  (d_sub   ),
    .o_data   (srj_out ),
    .o_lost   (        )
);

assign mant_s = (srj_out[SRJ_W -1:3]) ;
assign g_s    = (srj_out[2])          ;
assign r_s    = (srj_out[1])          ;
assign s_s    = (srj_out[0])          ;

f64_round_inc u_inc_final (
    .i_rm    (i_rm      ),
    .i_sign  (i_sign    ),
    .i_lsb   (mant_s[0] ),
    .i_g     (g_s       ),
    .i_r     (r_s       ),
    .i_s     (s_s       ),
    .o_inc   (inc       )
);

assign exp_field_pre = (exp_below_min) ? {F64_EXP_W{1'b0}} : (i_exp + 13'sd1023) ;
assign packed_pre    = ({exp_field_pre, mant_s[F64_FRAC_W -1:0]})                ;
assign packed_post   = (packed_pre + {62'd0, inc}              )                 ;

assign mant_carry   = ((mant_s == {F64_MANT_W{1'b1}}) & inc)  ;
assign exp_final    = (i_exp + {12'd0, mant_carry}          ) ;
assign tail_nonzero = (g_s | r_s | s_s                      ) ;
assign o_of         = (exp_final > 13'sd1023   )              ;
assign o_uf         = (tiny_after & tail_nonzero)             ;
assign o_nx         = (tail_nonzero | o_of     )              ;

assign of_gives_inf = (i_rm == FRM_RNE) | (i_rm == FRM_RMM) | ((i_rm == FRM_RUP) & ~i_sign) | ((i_rm == FRM_RDN) &  i_sign) ;
assign of_result    = (of_gives_inf) ? {i_sign, 11'h7FF, 52'h0_0000_0000_0000} : {i_sign, 11'h7FE, 52'hF_FFFF_FFFF_FFFF}    ;

assign o_result = (o_of) ? of_result : {i_sign, packed_post} ;

endmodule
