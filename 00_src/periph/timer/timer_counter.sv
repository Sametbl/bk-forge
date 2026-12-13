/*
 * Filename    : timer_counter.sv
 * Module Name : timer_counter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The counting core: an up / down / centre-aligned counter with a repetition counter.
 */

`include "global_defines.svh"

module timer_counter #(
    parameter int unsigned WIDTH = `TIMER_COUNT_W ,
    parameter int unsigned RCR_W = `TIMER_RCR_W
)(

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  logic              i_tick         ,

    input  logic              i_dir_cfg      ,
    input  logic [1:0]        i_cms          ,
    input  logic              i_dir_ext_en   ,
    input  logic              i_dir_ext      ,

    input  logic [WIDTH -1:0] i_arr          ,
    input  logic [WIDTH -1:0] i_arr_next     ,
    input  logic [RCR_W -1:0] i_rcr          ,

    input  logic              i_udis         ,
    input  logic              i_urs          ,

    input  logic              i_reinit       ,
    input  logic              i_cnt_wr       ,
    input  logic [WIDTH -1:0] i_cnt_wdata    ,

    output logic [WIDTH -1:0] o_cnt          ,
    output logic              o_dir          ,
    output logic [RCR_W -1:0] o_rep_cnt      ,

    output logic              o_ovf          ,
    output logic              o_unf          ,
    output logic              o_uev          ,
    output logic              o_uev_irq
);

localparam logic [WIDTH -1:0] ZERO     = {WIDTH{1'b0}}             ;
localparam logic [WIDTH -1:0] ONE      = {{(WIDTH-1){1'b0}}, 1'b1} ;

logic centre_mode ;
logic dir_tri_q   ;
logic dir_now     ;

assign centre_mode = (i_cms != 2'b00) ;

always_comb begin : direction_select
    if      (centre_mode ) dir_now = dir_tri_q ;
    else if (i_dir_ext_en) dir_now = i_dir_ext ;
    else                   dir_now = i_dir_cfg ;
end

logic at_top      ;
logic at_bottom   ;
logic arr_is_zero ;
logic wrap_up     ;
logic wrap_down   ;

assign at_top      = (o_cnt == i_arr)                ;
assign at_bottom   = (o_cnt == ZERO )                ;
assign arr_is_zero = (i_arr == ZERO )                ;
assign wrap_up     = (i_tick & ~dir_now & at_top   ) ;
assign wrap_down   = (i_tick &  dir_now & at_bottom) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : triangle_direction_register
    if      (!i_rstn                ) dir_tri_q <= 1'b0 ;
    else if (i_reinit               ) dir_tri_q <= 1'b0 ;
    else if (centre_mode & wrap_up  ) dir_tri_q <= 1'b1 ;
    else if (centre_mode & wrap_down) dir_tri_q <= 1'b0 ;
end

logic [WIDTH -1:0] cnt_step   ;
logic [WIDTH -1:0] cnt_wrap   ;
logic [WIDTH -1:0] cnt_reinit ;
logic [WIDTH -1:0] arr_reload ;
logic [WIDTH -1:0] cnt_next   ;
logic              any_wrap   ;
logic              cnt_en     ;

assign any_wrap = (wrap_up | wrap_down)                     ;
assign cnt_step = (dir_now) ? (o_cnt - ONE) : (o_cnt + ONE) ;

assign arr_reload = (o_uev) ? i_arr_next : i_arr ;

always_comb begin : cnt_wrap_select
    if      (centre_mode & arr_is_zero) cnt_wrap = ZERO        ;
    else if (centre_mode & wrap_up    ) cnt_wrap = i_arr - ONE ;
    else if (centre_mode              ) cnt_wrap = ONE         ;
    else if (wrap_up                  ) cnt_wrap = ZERO        ;
    else                                cnt_wrap = arr_reload  ;
end

always_comb begin : cnt_reinit_select
    if      (centre_mode) cnt_reinit = ZERO       ;
    else if (i_dir_cfg  ) cnt_reinit = arr_reload ;
    else                  cnt_reinit = ZERO       ;
end

always_comb begin : cnt_next_select
    if      (i_reinit) cnt_next = cnt_reinit  ;
    else if (i_cnt_wr) cnt_next = i_cnt_wdata ;
    else if (any_wrap) cnt_next = cnt_wrap    ;
    else               cnt_next = cnt_step    ;
end

assign cnt_en = (i_reinit | i_cnt_wr | i_tick) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : cnt_register
    if      (!i_rstn) o_cnt <= ZERO     ;
    else if (cnt_en ) o_cnt <= cnt_next ;
end

localparam logic [RCR_W -1:0] RCR_ZERO = {RCR_W{1'b0}}             ;
localparam logic [RCR_W -1:0] RCR_ONE  = {{(RCR_W-1){1'b0}}, 1'b1} ;

logic              rep_expired   ;
logic [RCR_W -1:0] rep_next      ;
logic              rep_en        ;
logic              uev_from_wrap ;
logic              uev_from_sw   ;
logic              uev_raw       ;

assign rep_expired   = (o_rep_cnt == RCR_ZERO)       ;
assign uev_from_wrap = (any_wrap & rep_expired)      ;
assign uev_from_sw   = (i_reinit)                    ;
assign uev_raw       = (uev_from_wrap | uev_from_sw) ;

always_comb begin : rep_next_select
    if      (i_reinit   ) rep_next = i_rcr               ;
    else if (rep_expired) rep_next = i_rcr               ;
    else                  rep_next = o_rep_cnt - RCR_ONE ;
end

assign rep_en = (i_reinit | any_wrap) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rep_register
    if      (!i_rstn) o_rep_cnt <= RCR_ZERO ;
    else if (rep_en ) o_rep_cnt <= rep_next ;
end

assign o_dir     = (dir_now  )                                          ;
assign o_ovf     = (wrap_up  )                                          ;
assign o_unf     = (wrap_down)                                          ;
assign o_uev     = (uev_raw & ~i_udis)                                  ;
assign o_uev_irq = ((uev_from_wrap | (uev_from_sw & ~i_urs)) & ~i_udis) ;

`ifdef SIM

logic [WIDTH -1:0] db_cnt     ;
logic              db_cnt_dir ;
logic              db_cnt_ovf ;
logic              db_cnt_unf ;
logic              db_cnt_uev ;
logic [RCR_W -1:0] db_cnt_rep ;

assign db_cnt     = (o_cnt    ) ;
assign db_cnt_dir = (o_dir    ) ;
assign db_cnt_ovf = (o_ovf    ) ;
assign db_cnt_unf = (o_unf    ) ;
assign db_cnt_uev = (o_uev    ) ;
assign db_cnt_rep = (o_rep_cnt) ;
`endif

endmodule
