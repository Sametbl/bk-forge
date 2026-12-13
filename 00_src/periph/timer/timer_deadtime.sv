/*
 * Filename    : timer_deadtime.sv
 * Module Name : timer_deadtime
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Complementary output pair with dead-time insertion.
 */

`include "global_defines.svh"

module timer_deadtime #(
    parameter int unsigned DTG_W = `TIMER_DTG_W
)(

    input  logic              i_clk     ,
    input  logic              i_rstn    ,

    input  logic              i_ref     ,
    input  logic [DTG_W -1:0] i_dtg     ,

    output logic              o_out     ,
    output logic              o_outn
);

localparam logic [DTG_W -1:0] DTG_ZERO = {DTG_W{1'b0}}             ;
localparam logic [DTG_W -1:0] DTG_ONE  = {{(DTG_W-1){1'b0}}, 1'b1} ;

logic ref_delay_q ;
logic ref_change  ;
logic dt_enabled  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ref_delay_register
    if (!i_rstn) ref_delay_q <= 1'b0  ;
    else         ref_delay_q <= i_ref ;
end

assign ref_change = (i_ref ^ ref_delay_q) ;
assign dt_enabled = (i_dtg != DTG_ZERO  ) ;

logic [DTG_W -1:0] gap_cnt_q   ;
logic [DTG_W -1:0] gap_next    ;
logic              gap_running ;

assign gap_running = (gap_cnt_q != DTG_ZERO) ;

always_comb begin : gap_next_select
    if      (ref_change) gap_next = i_dtg - DTG_ONE     ;
    else                 gap_next = gap_cnt_q - DTG_ONE ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : gap_counter_register
    if      (!i_rstn                ) gap_cnt_q <= DTG_ZERO ;
    else if (ref_change & dt_enabled) gap_cnt_q <= gap_next ;
    else if (ref_change             ) gap_cnt_q <= DTG_ZERO ;
    else if (gap_running            ) gap_cnt_q <= gap_next ;
end

logic blank ;

assign blank  = (dt_enabled & (ref_change | gap_running)) ;
assign o_out  = (~blank &  i_ref) ;
assign o_outn = (~blank & ~i_ref) ;

`ifdef SIM

logic [DTG_W -1:0] db_dt_gap   ;
logic              db_dt_blank ;

assign db_dt_gap   = (gap_cnt_q) ;
assign db_dt_blank = (blank    ) ;
`endif

endmodule
