/*
 * Filename    : f32_sqrt.sv
 * Module Name : f32_sqrt
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : IEEE 754 binary32 square root, FSQRT.S.
 */

import fpu_pkg::*;

module f32_sqrt (

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic [F32_W -1:0]      i_a       ,
    input  logic [2:0]             i_rm      ,
    input  logic                   i_valid   ,
    output logic                   o_ready   ,
    output logic [F32_W -1:0]      o_result  ,
    output logic [FFLAG_W -1:0]    o_flags   ,
    output logic                   o_valid   ,
    input  logic                   i_ready
);

localparam int RAD_W  = 52         ;
localparam int ROOT_W = RAD_W >> 1 ;

typedef enum logic [1:0] {
    ST_IDLE ,
    ST_SQRT ,
    ST_DONE
} state_e ;

state_e state      ;
state_e state_next ;

logic                   sign_a    ;
logic                   a_is_zero ;
logic                   a_is_inf  ;
logic                   a_is_nan  ;
logic                   a_is_snan ;
logic [F32_MANT_W -1:0] mant_a    ;
logic signed [9:0]      exp_a     ;
logic [F32_MANT_W -1:0] mant_a_n  ;
logic signed [9:0]      exp_a_n   ;

logic                neg_nonzero ;
logic                result_nan  ;
logic                is_special  ;
logic [F32_W -1:0]   special_res ;
logic [FFLAG_W -1:0] special_flg ;

logic              exp_is_odd ;
logic [RAD_W -1:0] radicand   ;
logic signed [9:0] exp_half   ;

logic              start  ;
logic              cap_en ;
logic [2:0]        rm_q   ;
logic signed [9:0] exp_q  ;

logic               sqrt_start ;
logic [ROOT_W -1:0] root       ;
logic [ROOT_W +3:0] remainder  ;
logic               sqrt_busy  ;
logic               sqrt_done  ;

logic [F32_MANT_W -1:0] mant_norm    ;
logic                   g_norm       ;
logic                   r_norm       ;
logic                   s_norm       ;
logic [F32_W -1:0]      round_result ;
logic                   round_of     ;
logic                   round_uf     ;
logic                   round_nx     ;

f32_classify u_classify_a (
    .i_float      (i_a       ),
    .o_sign       (sign_a    ),
    .o_exp_field  (          ),
    .o_frac       (          ),
    .o_is_zero    (a_is_zero ),
    .o_is_subnrm  (          ),
    .o_is_normal  (          ),
    .o_is_inf     (a_is_inf  ),
    .o_is_nan     (a_is_nan  ),
    .o_is_snan    (a_is_snan ),
    .o_is_qnan    (          ),
    .o_mant       (mant_a    ),
    .o_exp        (exp_a     )
);

f32_prenorm u_prenorm_a (
    .i_mant  (mant_a   ),
    .i_exp   (exp_a    ),
    .o_mant  (mant_a_n ),
    .o_exp   (exp_a_n  )
);

assign neg_nonzero = (sign_a & ~a_is_zero & ~a_is_nan)   ;
assign result_nan  = (a_is_nan | neg_nonzero)            ;
assign is_special  = (result_nan | a_is_zero | a_is_inf) ;

always_comb begin : special_result_select
    if      (result_nan) special_res = F32_CANON_NAN              ;
    else if (a_is_zero ) special_res = {sign_a, 31'h0000_0000  }  ;
    else                 special_res = {1'b0, 8'hFF, 23'h00_0000} ;
end

assign special_flg[FFLAG_NV] = (a_is_snan | neg_nonzero) ;
assign special_flg[FFLAG_DZ] = (1'b0                   ) ;
assign special_flg[FFLAG_OF] = (1'b0                   ) ;
assign special_flg[FFLAG_UF] = (1'b0                   ) ;
assign special_flg[FFLAG_NX] = (1'b0                   ) ;

assign exp_is_odd = (exp_a_n[0])                                                                                                                         ;
assign radicand   = (exp_is_odd) ? ({{(RAD_W-F32_MANT_W-28){1'b0}}, mant_a_n, 28'h000_0000}) : ({{(RAD_W-F32_MANT_W-27){1'b0}}, mant_a_n, 27'h000_0000}) ;
assign exp_half   = (exp_a_n >>> 1)                                                                                                                      ;

assign start      = (i_valid & o_ready)   ;
assign cap_en     = (start             )  ;
assign sqrt_start = (start & ~is_special) ;

prim_register #(.WIDTH(3)) u_rm_reg (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),
    .i_en    (cap_en ),
    .i_d     (i_rm   ),
    .o_q     (rm_q   )
);

prim_register #(.WIDTH(10)) u_exp_reg (
    .i_clk   (i_clk    ),
    .i_rstn  (i_rstn   ),
    .i_en    (cap_en   ),
    .i_d     (exp_half ),
    .o_q     (exp_q    )
);

prim_sqrt_restoring #(
    .WIDTH  (RAD_W )
) u_sqrt (
    .i_clk        (i_clk      ),
    .i_rstn       (i_rstn     ),
    .i_start      (sqrt_start ),
    .i_radicand   (radicand   ),
    .o_root       (root       ),
    .o_remainder  (remainder  ),
    .o_busy       (sqrt_busy  ),
    .o_done       (sqrt_done  )
);

always_comb begin : next_state_select
    case (state)
        ST_IDLE : if      (start & is_special) state_next = ST_DONE ;
                  else if (start             ) state_next = ST_SQRT ;
                  else                         state_next = ST_IDLE ;
        ST_SQRT : if      (sqrt_done         ) state_next = ST_DONE ;
                  else                         state_next = ST_SQRT ;
        ST_DONE : if      (i_ready           ) state_next = ST_IDLE ;
                  else                         state_next = ST_DONE ;
        default :                              state_next = ST_IDLE ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) state <= ST_IDLE    ;
    else              state <= state_next ;
end

assign mant_norm = (root[ROOT_W -1:2]) ;
assign g_norm    = (root[1])           ;
assign r_norm    = (root[0])           ;
assign s_norm    = (|remainder      )  ;

f32_round u_round (
    .i_sign    (1'b0         ),
    .i_exp     (exp_q        ),
    .i_mant    (mant_norm    ),
    .i_g       (g_norm       ),
    .i_r       (r_norm       ),
    .i_s       (s_norm       ),
    .i_rm      (rm_q         ),
    .o_result  (round_result ),
    .o_of      (round_of     ),
    .o_uf      (round_uf     ),
    .o_nx      (round_nx     )
);

assign o_ready = ((state == ST_IDLE) & i_rstn) ;
assign o_valid = ( state == ST_DONE)           ;
logic [F32_W -1:0]   result_q ;
logic [FFLAG_W -1:0] flags_q  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rounded_result_register
    if (!i_rstn) begin
        result_q <= '0 ;
        flags_q  <= '0 ;
    end
    else if (start & is_special) begin
        result_q <= special_res ;
        flags_q  <= special_flg ;
    end
    else if ((state == ST_SQRT) & sqrt_done) begin
        result_q <= round_result                          ;
        flags_q  <= {2'b00, round_of, round_uf, round_nx} ;
    end
end

assign o_result = result_q ;
assign o_flags  = flags_q  ;

endmodule
