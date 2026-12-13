/*
 * Filename    : timer_channel.sv
 * Module Name : timer_channel
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One capture / compare channel: CCR and its shadow, comparator, output stage.
 */

`include "global_defines.svh"
import timer_pkg::*;

module timer_channel #(
    parameter int unsigned WIDTH = `TIMER_COUNT_W ,
    parameter int unsigned DTG_W = `TIMER_DTG_W
)(

    input  logic              i_clk               ,
    input  logic              i_rstn              ,

    input  logic [WIDTH -1:0] i_cnt               ,
    input  logic              i_tick              ,
    input  logic              i_uev               ,

    input  timer_ch_cfg_t     i_cfg               ,
    input  logic              i_ccpe_glb          ,
    input  logic              i_moe               ,
    input  logic              i_ossr              ,
    input  logic              i_ossi              ,
    input  logic [DTG_W -1:0] i_dtg               ,
    input  logic              i_etrf              ,

    input  logic              i_ccr_wr            ,
    input  logic [WIDTH -1:0] i_ccr_wdata         ,
    input  logic              i_ccg               ,
    input  logic              i_cc_pending        ,

    input  logic              i_ti_rise           ,
    input  logic              i_ti_fall           ,

    output logic [WIDTH -1:0] o_ccr_read          ,
    output logic [WIDTH -1:0] o_ccr_active        ,
    output logic              o_cc_event          ,
    output logic              o_cc_overcapture    ,
    output logic              o_ocref             ,

    output logic              o_ch                ,
    output logic              o_chn
);

logic is_output  ;
logic is_input   ;
logic preload_en ;

assign is_output  = (i_cfg.ccs == `TIMER_CCS_OUTPUT) ;
assign is_input   = ~is_output                       ;
assign preload_en = (i_cfg.ocpe | i_ccpe_glb)        ;

logic cap_edge  ;
logic cap_event ;
logic cap_take  ;

always_comb begin : capture_edge_select
    if      (i_cfg.ccnp) cap_edge = (i_ti_rise | i_ti_fall) ;
    else if (i_cfg.ccp ) cap_edge = (i_ti_fall            ) ;
    else                 cap_edge = (i_ti_rise            ) ;
end

assign cap_event = (cap_edge & is_input & i_cfg.cce) ;

logic [2:0] cap_div_q   ;
logic [2:0] cap_div_msk ;

assign cap_div_msk = 3'((1 << int'(i_cfg.icpsc)) - 1)                         ;
assign cap_take    = (cap_event & ((cap_div_q & cap_div_msk) == cap_div_msk)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : capture_divider_register
    if      (!i_rstn   ) cap_div_q <= 3'd0             ;
    else if (!i_cfg.cce) cap_div_q <= 3'd0             ;
    else if (cap_event ) cap_div_q <= cap_div_q + 3'd1 ;
end

logic cnt_equal     ;
logic cnt_equal_q   ;
logic compare_fast  ;
logic compare_slow  ;
logic compare_match ;

assign cnt_equal = (i_cnt == o_ccr_active) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : cnt_equal_register
    if (!i_rstn) cnt_equal_q <= 1'b0      ;
    else         cnt_equal_q <= cnt_equal ;
end

assign compare_fast  = (cnt_equal & ~cnt_equal_q)                               ;
assign compare_slow  = (cnt_equal &  i_tick     )                               ;
assign compare_match = (is_output & (i_cfg.ocfe ? compare_fast : compare_slow)) ;

logic [WIDTH -1:0] ccr_preload_q  ;
logic [WIDTH -1:0] ccr_active_d   ;
logic              ccr_active_en  ;
logic              ccr_preload_en ;
logic              capture_now    ;

assign capture_now = ((cap_take | (i_ccg & is_input))) ;

assign ccr_preload_en = (i_ccr_wr) & (is_output) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ccr_preload_register
    if      (!i_rstn       ) ccr_preload_q <= '0          ;
    else if (ccr_preload_en) ccr_preload_q <= i_ccr_wdata ;
end

always_comb begin : ccr_active_d_select
    if      (capture_now) ccr_active_d = i_cnt         ;
    else if (preload_en ) ccr_active_d = ccr_preload_q ;
    else                  ccr_active_d = i_ccr_wdata   ;
end

always_comb begin : ccr_active_en_select
    if      (capture_now) ccr_active_en = 1'b1     ;
    else if (!is_output ) ccr_active_en = 1'b0     ;
    else if (preload_en ) ccr_active_en = i_uev    ;
    else                  ccr_active_en = i_ccr_wr ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ccr_active_register
    if      (!i_rstn      ) o_ccr_active <= '0           ;
    else if (ccr_active_en) o_ccr_active <= ccr_active_d ;
end

logic pwm1_level ;
logic ocref_q    ;
logic ocref_d    ;
logic ocref_en   ;
logic ocref_raw  ;
logic ocref_clr  ;

assign pwm1_level = (i_cnt < o_ccr_active) ;

always_comb begin : ocref_d_select
    case (i_cfg.ocm)
        `TIMER_OCM_ACTIVE   : ocref_d = 1'b1     ;
        `TIMER_OCM_INACTIVE : ocref_d = 1'b0     ;
        `TIMER_OCM_TOGGLE   : ocref_d = ~ocref_q ;
        default             : ocref_d = ocref_q  ;
    endcase
end

always_comb begin : ocref_en_select
    case (i_cfg.ocm)
        `TIMER_OCM_ACTIVE   ,
        `TIMER_OCM_INACTIVE ,
        `TIMER_OCM_TOGGLE : ocref_en = compare_match ;
        default           : ocref_en = 1'b0          ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ocref_register
    if      (!i_rstn ) ocref_q <= 1'b0    ;
    else if (ocref_en) ocref_q <= ocref_d ;
end

always_comb begin : ocref_raw_select
    case (i_cfg.ocm)
        `TIMER_OCM_FORCE_LOW  : ocref_raw = 1'b0        ;
        `TIMER_OCM_FORCE_HIGH : ocref_raw = 1'b1        ;
        `TIMER_OCM_PWM1       : ocref_raw = pwm1_level  ;
        `TIMER_OCM_PWM2       : ocref_raw = ~pwm1_level ;
        default               : ocref_raw = ocref_q     ;
    endcase
end

assign ocref_clr = (i_cfg.occe & i_etrf) ;

logic dt_out  ;
logic dt_outn ;

timer_deadtime #(
    .DTG_W  (DTG_W )
) u_deadtime (
    .i_clk   (i_clk   ),
    .i_rstn  (i_rstn  ),
    .i_ref   (o_ocref ),
    .i_dtg   (i_dtg   ),
    .o_out   (dt_out  ),
    .o_outn  (dt_outn )
);

logic inactive_ch  ;
logic inactive_chn ;
logic ch_driven    ;
logic chn_driven   ;
logic ch_d         ;
logic chn_d        ;

assign inactive_ch  = (i_cfg.ccp )           ;
assign inactive_chn = (i_cfg.ccnp)           ;
assign ch_driven    = (i_cfg.ccp  ^ dt_out ) ;
assign chn_driven   = (i_cfg.ccnp ^ dt_outn) ;

always_comb begin : ch_output_select
    if      (!i_moe   ) ch_d = (i_ossi ? i_cfg.ois : inactive_ch) ;
    else if (i_cfg.cce) ch_d = (ch_driven                       ) ;
    else                ch_d = (i_ossr ? inactive_ch : i_cfg.ois) ;
end

always_comb begin : chn_output_select
    if      (!i_moe    ) chn_d = (i_ossi ? i_cfg.oisn : inactive_chn) ;
    else if (i_cfg.ccne) chn_d = (chn_driven                        ) ;
    else                 chn_d = (i_ossr ? inactive_chn : i_cfg.oisn) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : output_register
    if (!i_rstn) begin
        o_ch  <= 1'b0 ;
        o_chn <= 1'b0 ;
    end
    else begin
        o_ch  <= ch_d  ;
        o_chn <= chn_d ;
    end
end

assign o_ocref          = (ocref_raw & ~ocref_clr )                  ;
assign o_ccr_read       = (is_output ? ccr_preload_q : o_ccr_active) ;
assign o_cc_event       = (compare_match | cap_take | i_ccg        ) ;
assign o_cc_overcapture = (cap_take & i_cc_pending                 ) ;

`ifdef SIM

logic [WIDTH -1:0] db_ch_ccr_pre ;
logic [WIDTH -1:0] db_ch_ccr_act ;
logic              db_ch_match   ;
logic              db_ch_capture ;
logic              db_ch_ocref   ;
logic              db_ch_out     ;
logic              db_ch_outn    ;

assign db_ch_ccr_pre = (ccr_preload_q  ) ;
assign db_ch_ccr_act = (o_ccr_active   ) ;
assign db_ch_match   = (compare_match  ) ;
assign db_ch_capture = (cap_take       ) ;
assign db_ch_ocref   = (o_ocref        ) ;
assign db_ch_out     = (o_ch           ) ;
assign db_ch_outn    = (o_chn          ) ;
`endif

endmodule
