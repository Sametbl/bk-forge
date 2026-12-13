/*
 * Filename    : tl_uh_xbar_slave_port.sv
 * Module Name : tl_uh_xbar_slave_port
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Request side of one crossbar output: arbitrates the masters that target one slave.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_xbar_slave_port #(
    parameter int NUM_MASTER = 4
)(

    input  logic                         i_clk          ,
    input  logic                         i_rstn         ,

    input  tl_a_chan_t [NUM_MASTER -1:0] i_mst_a        ,
    input  logic [NUM_MASTER -1:0]       i_mst_request  ,
    output logic [NUM_MASTER -1:0]       o_mst_grant    ,

    output tl_a_chan_t                   o_slv_a        ,
    output logic                         o_slv_a_valid  ,
    input  logic                         i_slv_a_ready  ,

    output logic                         o_first        ,
    output logic                         o_last
);

logic burst_busy     ;
logic offer_stalled  ;
logic last_handshake ;
logic grant_locked   ;
logic grant_valid    ;
logic select_valid   ;

assign grant_locked = (burst_busy | offer_stalled) ;

tl_uh_rr_arbiter #(
    .N      (NUM_MASTER ),
    .FIXED  (1'b0       )
) u_a_arbiter (
    .i_clk      (i_clk          ),
    .i_rstn     (i_rstn         ),
    .i_req      (i_mst_request  ),
    .i_hold     (grant_locked   ),
    .i_advance  (last_handshake ),
    .o_grant    (o_mst_grant    ),
    .o_index    (               ),
    .o_valid    (grant_valid    )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : offer_stalled_register
    if      (!i_rstn) offer_stalled <= 1'b0                                       ;
    else              offer_stalled <= (grant_valid & select_valid & ~i_slv_a_ready) ;
end

logic [$bits(tl_a_chan_t) -1:0][NUM_MASTER -1:0] payload_bit ;

genvar payload_idx, master_bit ;
generate
    for (payload_idx = 0; payload_idx < $bits(tl_a_chan_t); payload_idx++) begin : gen_payload_bit
        for (master_bit = 0; master_bit < NUM_MASTER; master_bit++) begin : gen_master_bit
            assign payload_bit[payload_idx][master_bit] = (o_mst_grant[master_bit] & i_mst_a[master_bit][payload_idx]) ;
        end
        assign o_slv_a[payload_idx] = (|payload_bit[payload_idx]) ;
    end
endgenerate

assign select_valid  = (|(i_mst_request & o_mst_grant)) ;
assign o_slv_a_valid = (grant_valid & select_valid)      ;

assign last_handshake = (o_slv_a_valid & i_slv_a_ready & o_last) ;

tl_uh_beat_tracker #(
    .D_CHANNEL  (1'b0 )
) u_a_beat_tracker (
    .i_clk       (i_clk          ),
    .i_rstn      (i_rstn         ),
    .i_clear     (1'b0           ),
    .i_opcode    (o_slv_a.opcode ),
    .i_size      (o_slv_a.size   ),
    .i_valid     (o_slv_a_valid  ),
    .i_ready     (i_slv_a_ready  ),
    .o_first     (o_first        ),
    .o_last      (o_last         ),
    .o_beat_idx  (               ),
    .o_num_beat  (               ),
    .o_busy      (burst_busy     )
);

`ifdef SIM
int sim_errors = 0 ;

a_one_master_per_slave: assert property (@(posedge i_clk) disable iff (!i_rstn)
    $onehot0(o_mst_grant))
  else begin $error("tl_uh_xbar_slave_port: slave granted to more than one master"); sim_errors++; end

a_offer_holds: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_slv_a_valid && !i_slv_a_ready |=> o_slv_a_valid && $stable(o_slv_a))
  else begin $error("tl_uh_xbar_slave_port: an offered request changed before the slave accepted it"); sim_errors++; end
`endif

endmodule
