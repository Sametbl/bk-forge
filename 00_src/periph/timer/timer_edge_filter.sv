/*
 * Filename    : timer_edge_filter.sv
 * Module Name : timer_edge_filter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Polarity normalisation, clock domain crossing and digital noise filter.
 */

`include "global_defines.svh"
import timer_pkg::*;

module timer_edge_filter (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic         i_pin          ,
    input  logic         i_polarity     ,
    input  logic [3:0]   i_code         ,

    output logic         o_level        ,
    output logic         o_rise         ,
    output logic         o_fall
);

logic pin_normalized ;
logic pin_sync1_q    ;
logic pin_sync2_q    ;
logic pin_candidate  ;

assign pin_normalized = (i_polarity) ? ~(i_pin) : (i_pin) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : pin_synchroniser
    if (!i_rstn) begin
        pin_sync1_q <= 1'b0           ;
        pin_sync2_q <= 1'b0           ;
    end
    else begin
        pin_sync1_q <= pin_normalized ;
        pin_sync2_q <= pin_sync1_q    ;
    end
end

assign pin_candidate = (pin_sync2_q) ;

logic [TIMER_FILT_W :0]   filt_len     ;
logic [TIMER_FILT_W -1:0] run_q        ;
logic [TIMER_FILT_W :0]   run_next     ;
logic                     cand_differs ;
logic                     run_complete ;
logic                     level_q      ;

assign filt_len     = (i_code == 4'd0) ? (TIMER_FILT_W+1)'(1) : ((TIMER_FILT_W+1)'(1) << i_code) ;
assign cand_differs = (pin_candidate != level_q)                                                 ;
assign run_next     = {1'b0, run_q} + (TIMER_FILT_W+1)'(1)                                       ;
assign run_complete = (cand_differs) & (run_next >= filt_len)                                    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : run_counter_register
    if      (!i_rstn      ) run_q <= {TIMER_FILT_W{1'b0}}        ;
    else if (!cand_differs) run_q <= {TIMER_FILT_W{1'b0}}        ;
    else if (run_complete ) run_q <= {TIMER_FILT_W{1'b0}}        ;
    else                    run_q <= run_next[TIMER_FILT_W -1:0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : level_register
    if      (!i_rstn     ) level_q <= 1'b0          ;
    else if (run_complete) level_q <= pin_candidate ;
end

logic level_delay_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : level_delay_register
    if (!i_rstn) level_delay_q <= 1'b0    ;
    else         level_delay_q <= level_q ;
end

assign o_level = ( level_q                  ) ;
assign o_rise  = ( level_q & ~level_delay_q ) ;
assign o_fall  = (~level_q &  level_delay_q ) ;

`ifdef SIM

logic [TIMER_FILT_W -1:0] db_filt_run   ;
logic                     db_filt_cand  ;
logic                     db_filt_level ;

assign db_filt_run   = (run_q        ) ;
assign db_filt_cand  = (pin_candidate) ;
assign db_filt_level = (level_q      ) ;
`endif

endmodule
