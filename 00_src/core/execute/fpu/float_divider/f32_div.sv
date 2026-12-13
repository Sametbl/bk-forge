/*
 * Filename    : f32_div.sv
 * Module Name : f32_div
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : IEEE 754 binary32 divider, FDIV.S.
 */

import fpu_pkg::*;

module f32_div (

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic [F32_W -1:0]      i_a       ,
    input  logic [F32_W -1:0]      i_b       ,
    input  logic [2:0]             i_rm      ,
    input  logic                   i_valid   ,
    output logic                   o_ready   ,
    output logic [F32_W -1:0]      o_result  ,
    output logic [FFLAG_W -1:0]    o_flags   ,
    output logic                   o_valid   ,
    input  logic                   i_ready
);

localparam int REM_W = F32_MANT_W + 2    ;
localparam int QUO_W = F32_MANT_W + 2    ;
localparam int STEPS = QUO_W             ;
localparam int CNT_W = $clog2(STEPS + 1) ;

typedef enum logic [2:0] {
    ST_IDLE  ,
    ST_PREP  ,
    ST_DIV   ,
    ST_ROUND ,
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
logic                   sign_b    ;
logic                   b_is_zero ;
logic                   b_is_inf  ;
logic                   b_is_nan  ;
logic                   b_is_snan ;
logic [F32_MANT_W -1:0] mant_b    ;
logic signed [9:0]      exp_b     ;
logic [F32_MANT_W -1:0] mant_a_n  ;
logic signed [9:0]      exp_a_n   ;
logic [F32_MANT_W -1:0] mant_b_n  ;
logic signed [9:0]      exp_b_n   ;

logic any_snan     ;
logic any_nan      ;
logic zero_by_zero ;
logic inf_by_inf   ;
logic result_nan   ;
logic div_by_zero  ;
logic result_inf   ;
logic result_zero  ;
logic is_special   ;
logic sign_result  ;

logic                   start       ;
logic                   cap_en      ;
logic [F32_MANT_W -1:0] divisor_q   ;
logic signed [9:0]      exp_diff_q  ;
logic                   sign_q      ;
logic [2:0]             rm_q        ;
logic [F32_W -1:0]      special_res ;
logic [FFLAG_W -1:0]    special_flg ;

logic              a_lt_b    ;
logic [REM_W -1:0] dividend  ;
logic signed [9:0] exp_start ;

logic [REM_W -1:0] rem         ;
logic [REM_W -1:0] rem_next    ;
logic [REM_W -1:0] rem_after   ;
logic [QUO_W -1:0] quo         ;
logic [QUO_W -1:0] quo_next    ;
logic [31:0]       rem_ext     ;
logic [31:0]       div_ext     ;
logic [31:0]       diff_ext    ;
logic              q_bit       ;
logic [CNT_W -1:0] step        ;
logic [CNT_W -1:0] step_next   ;
logic              last_step   ;
logic              sticky_q    ;
logic              sticky_next ;

logic [F32_MANT_W -1:0] mant_norm    ;
logic                   g_norm       ;
logic                   r_norm       ;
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

f32_classify u_classify_b (
    .i_float      (i_b       ),
    .o_sign       (sign_b    ),
    .o_exp_field  (          ),
    .o_frac       (          ),
    .o_is_zero    (b_is_zero ),
    .o_is_subnrm  (          ),
    .o_is_normal  (          ),
    .o_is_inf     (b_is_inf  ),
    .o_is_nan     (b_is_nan  ),
    .o_is_snan    (b_is_snan ),
    .o_is_qnan    (          ),
    .o_mant       (mant_b    ),
    .o_exp        (exp_b     )
);

f32_prenorm u_prenorm_a (
    .i_mant  (mant_a   ),
    .i_exp   (exp_a    ),
    .o_mant  (mant_a_n ),
    .o_exp   (exp_a_n  )
);

f32_prenorm u_prenorm_b (
    .i_mant  (mant_b   ),
    .i_exp   (exp_b    ),
    .o_mant  (mant_b_n ),
    .o_exp   (exp_b_n  )
);

assign sign_result  = (sign_a ^ sign_b)                     ;
assign any_snan     = (a_is_snan | b_is_snan)               ;
assign any_nan      = (a_is_nan  | b_is_nan )               ;
assign zero_by_zero = (a_is_zero & b_is_zero)               ;
assign inf_by_inf   = (a_is_inf  & b_is_inf )               ;
assign result_nan   = (any_nan | zero_by_zero | inf_by_inf) ;

assign div_by_zero = (b_is_zero & ~a_is_zero & ~a_is_nan & ~a_is_inf)     ;
assign result_inf  = (~result_nan & (a_is_inf | b_is_zero))               ;
assign result_zero = (~result_nan & ~result_inf & (a_is_zero | b_is_inf)) ;
assign is_special  = (result_nan | result_inf | result_zero)              ;

always_comb begin : special_result_select
    if      (result_nan) special_res = F32_CANON_NAN                     ;
    else if (result_inf) special_res = {sign_result, 8'hFF, 23'h00_0000} ;
    else                 special_res = {sign_result, 31'h0000_0000     } ;
end

assign special_flg[FFLAG_NV] = (any_snan | zero_by_zero | inf_by_inf) ;
assign special_flg[FFLAG_DZ] = (div_by_zero                         ) ;
assign special_flg[FFLAG_OF] = (1'b0                                ) ;
assign special_flg[FFLAG_UF] = (1'b0                                ) ;
assign special_flg[FFLAG_NX] = (1'b0                                ) ;

logic [F32_MANT_W -1:0] dividend_mant_q ;
logic signed [9:0]      dividend_exp_q  ;
logic signed [9:0]      divisor_exp_q   ;

assign a_lt_b    = (dividend_mant_q < divisor_q)                                     ;
assign dividend  = a_lt_b ? {1'b0, dividend_mant_q, 1'b0} : {2'b00, dividend_mant_q} ;
assign exp_start = dividend_exp_q - divisor_exp_q - $signed({9'd0, a_lt_b})          ;

always_ff @(posedge i_clk, negedge i_rstn) begin : normalized_dividend_register
    if (!i_rstn) begin
        dividend_mant_q <= '0 ;
        dividend_exp_q  <= '0 ;
        divisor_exp_q   <= '0 ;
    end
    else if (cap_en) begin
        dividend_mant_q <= mant_a_n ;
        dividend_exp_q  <= exp_a_n  ;
        divisor_exp_q   <= exp_b_n  ;
    end
end

assign rem_ext = ({{(32-REM_W){1'b0}}, rem      })      ;
assign div_ext = ({{(32-F32_MANT_W){1'b0}}, divisor_q}) ;

prim_adder_32bit u_step_sub (
    .i_a     (rem_ext  ),
    .i_b     (div_ext  ),
    .i_sub   (1'b1     ),
    .o_sum   (diff_ext ),
    .o_cout  (         )
);

assign q_bit       = (~diff_ext[31])                                    ;
assign rem_after   = (q_bit) ? diff_ext[REM_W -1:0] : rem               ;
assign rem_next    = ({rem_after[REM_W -2:0], 1'b0})                    ;
assign quo_next    = ({quo[QUO_W -2:0], q_bit     })                    ;
assign last_step   = (step == CNT_W'(STEPS - 1))                        ;
assign step_next   = (state == ST_DIV) ? (step + CNT_W'(1)) : CNT_W'(0) ;
assign sticky_next = (|rem_after)                                       ;

assign start  = (i_valid & o_ready) ;
assign cap_en = (start           )  ;

prim_register #(.WIDTH(F32_MANT_W)) u_divisor_reg (
    .i_clk   (i_clk     ),
    .i_rstn  (i_rstn    ),
    .i_en    (cap_en    ),
    .i_d     (mant_b_n  ),
    .o_q     (divisor_q )
);

prim_register #(.WIDTH(10)) u_exp_reg (
    .i_clk   (i_clk            ),
    .i_rstn  (i_rstn           ),
    .i_en    (state == ST_PREP ),
    .i_d     (exp_start        ),
    .o_q     (exp_diff_q       )
);

prim_register #(.WIDTH(1)) u_sign_reg (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (cap_en      ),
    .i_d     (sign_result ),
    .o_q     (sign_q      )
);

prim_register #(.WIDTH(3)) u_rm_reg (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),
    .i_en    (cap_en ),
    .i_d     (i_rm   ),
    .o_q     (rm_q   )
);

prim_register #(.WIDTH(REM_W)) u_rem_reg (
    .i_clk   (i_clk                                    ),
    .i_rstn  (i_rstn                                   ),
    .i_en    ((state == ST_PREP) | (state == ST_DIV)   ),
    .i_d     ((state == ST_PREP) ? dividend : rem_next ),
    .o_q     (rem                                      )
);

prim_register #(.WIDTH(QUO_W)) u_quo_reg (
    .i_clk   (i_clk                             ),
    .i_rstn  (i_rstn                            ),
    .i_en    (cap_en | (state == ST_DIV)        ),
    .i_d     (cap_en ? {QUO_W{1'b0}} : quo_next ),
    .o_q     (quo                               )
);

prim_register #(.WIDTH(CNT_W)) u_step_reg (
    .i_clk   (i_clk                          ),
    .i_rstn  (i_rstn                         ),
    .i_en    (cap_en | (state == ST_DIV)     ),
    .i_d     (cap_en ? CNT_W'(0) : step_next ),
    .o_q     (step                           )
);

prim_register #(.WIDTH(1)) u_sticky_reg (
    .i_clk   (i_clk           ),
    .i_rstn  (i_rstn          ),
    .i_en    (state == ST_DIV ),
    .i_d     (sticky_next     ),
    .o_q     (sticky_q        )
);

always_comb begin : next_state_select
    case (state)
        ST_IDLE  : if      (start & is_special) state_next = ST_DONE  ;
                   else if (start             ) state_next = ST_PREP  ;
                   else                         state_next = ST_IDLE  ;
        ST_PREP  :                              state_next = ST_DIV   ;
        ST_DIV   : if      (last_step         ) state_next = ST_ROUND ;
                   else                         state_next = ST_DIV   ;
        ST_ROUND :                              state_next = ST_DONE  ;
        ST_DONE  : if      (i_ready           ) state_next = ST_IDLE  ;
                   else                         state_next = ST_DONE  ;
        default  :                              state_next = ST_IDLE  ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) state <= ST_IDLE    ;
    else              state <= state_next ;
end

assign mant_norm = (quo[QUO_W -1:2]) ;
assign g_norm    = (quo[1])          ;
assign r_norm    = (quo[0])          ;

f32_round u_round (
    .i_sign    (sign_q       ),
    .i_exp     (exp_diff_q   ),
    .i_mant    (mant_norm    ),
    .i_g       (g_norm       ),
    .i_r       (r_norm       ),
    .i_s       (sticky_q     ),
    .i_rm      (rm_q         ),
    .o_result  (round_result ),
    .o_of      (round_of     ),
    .o_uf      (round_uf     ),
    .o_nx      (round_nx     )
);

assign o_ready = (state == ST_IDLE) & i_rstn ;
assign o_valid = (state == ST_DONE)          ;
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
    else if (state == ST_ROUND) begin
        result_q <= round_result                          ;
        flags_q  <= {2'b00, round_of, round_uf, round_nx} ;
    end
end

assign o_result = result_q ;
assign o_flags  = flags_q  ;

endmodule
