/*
 * Filename    : f32_f2i.sv
 * Module Name : f32_f2i
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : binary32 to integer conversion, FCVT.W.S and FCVT.WU.S.
 */

import fpu_pkg::*;

module f32_f2i (
    input  logic [F32_W -1:0]      i_a       ,
    input  logic                   i_signed  ,
    input  logic [2:0]             i_rm      ,
    output logic [31:0]            o_int     ,
    output logic [FFLAG_W -1:0]    o_flags
);

localparam int FIELD_W = 35                  ;
localparam int SHAMT_W = $clog2(FIELD_W + 1) ;

logic                   sign_a    ;
logic                   a_is_zero ;
logic                   a_is_inf  ;
logic                   a_is_nan  ;
logic [F32_MANT_W -1:0] mant_a    ;
logic [7:0]             exp_field ;

logic [SHAMT_W -1:0] shift_amt    ;
logic                exp_too_big  ;
logic [FIELD_W -1:0] field_in     ;
logic [FIELD_W -1:0] field        ;
logic [31:0]         int_part     ;
logic                g_bit        ;
logic                r_bit        ;
logic                s_bit        ;
logic                tail_nonzero ;

logic        inc       ;
logic [31:0] magnitude ;
logic [31:0] negated   ;

logic        signed_ok   ;
logic        unsigned_ok ;
logic        in_range    ;
logic        out_high    ;
logic [31:0] saturated   ;
logic        invalid     ;

f32_classify u_classify_a (
    .i_float      (i_a       ),
    .o_sign       (sign_a    ),
    .o_exp_field  (exp_field ),
    .o_frac       (          ),
    .o_is_zero    (a_is_zero ),
    .o_is_subnrm  (          ),
    .o_is_normal  (          ),
    .o_is_inf     (a_is_inf  ),
    .o_is_nan     (a_is_nan  ),
    .o_is_snan    (          ),
    .o_is_qnan    (          ),
    .o_mant       (mant_a    ),
    .o_exp        (          )
);

assign exp_too_big = (exp_field > 8'd158)                                                                                              ;
assign shift_amt   = exp_too_big ? SHAMT_W'(0) : (exp_field <= 8'd123) ? SHAMT_W'(FIELD_W) : (SHAMT_W'(158) - exp_field[SHAMT_W -1:0]) ;
assign field_in    = ({mant_a, 11'b000_0000_0000})                                                                                     ;

prim_shift_right_jam #(
    .WIDTH  (FIELD_W )
) u_align (
    .i_data   (field_in  ),
    .i_shamt  (shift_amt ),
    .o_data   (field     ),
    .o_lost   (          )
);

assign int_part     = (field[FIELD_W -1:3])   ;
assign g_bit        = (field[2])              ;
assign r_bit        = (field[1])              ;
assign s_bit        = (field[0])              ;
assign tail_nonzero = (g_bit | r_bit | s_bit) ;

f32_round_inc u_inc (
    .i_rm    (i_rm        ),
    .i_sign  (sign_a      ),
    .i_lsb   (int_part[0] ),
    .i_g     (g_bit       ),
    .i_r     (r_bit       ),
    .i_s     (s_bit       ),
    .o_inc   (inc         )
);

assign magnitude = int_part + {31'd0, inc} ;

prim_adder_32bit u_negate (
    .i_a     (~int_part     ),
    .i_b     ({31'd0, ~inc} ),
    .i_sub   (1'b0          ),
    .o_sum   (negated       ),
    .o_cout  (              )
);

assign signed_ok   = sign_a ? (~int_part[31] | ((int_part == 32'h8000_0000) & ~inc)) : (~int_part[31] & (~(&int_part[30:0]) | ~inc)) ;
assign unsigned_ok = sign_a ? ((int_part == 32'd0) & ~inc) : (~(&int_part) | ~inc)                                                   ;
assign in_range    = (~exp_too_big & ~a_is_nan & ~a_is_inf & ((i_signed) ? signed_ok : unsigned_ok))                                 ;

assign out_high  = (a_is_nan | ~sign_a)                                                                                     ;
assign saturated = (i_signed) ? ((out_high) ? 32'h7FFF_FFFF : 32'h8000_0000) : ((out_high) ? 32'hFFFF_FFFF : 32'h0000_0000) ;
assign invalid   = (~in_range)                                                                                              ;

always_comb begin : result_select
    if      (~in_range        ) o_int = saturated       ;
    else if (i_signed & sign_a) o_int = negated         ;
    else                        o_int = magnitude[31:0] ;
end

assign o_flags[FFLAG_NV] = (invalid                ) ;
assign o_flags[FFLAG_DZ] = (1'b0                   ) ;
assign o_flags[FFLAG_OF] = (1'b0                   ) ;
assign o_flags[FFLAG_UF] = (1'b0                   ) ;
assign o_flags[FFLAG_NX] = (~invalid & tail_nonzero) ;

endmodule
