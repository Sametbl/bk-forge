/*
 * Filename    : tl_uh_xbar_master_port.sv
 * Module Name : tl_uh_xbar_master_port
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Response side of one crossbar input: arbitrates the slaves that answer one master.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_xbar_master_port #(
    parameter int NUM_MASTER   = 4    ,
    parameter int NUM_PORT     = 5    ,
    parameter int MASTER_INDEX = 0
)(

    input  logic                       i_clk          ,
    input  logic                       i_rstn         ,

    input  tl_d_chan_t [NUM_PORT -1:0] i_slv_d        ,
    input  logic [NUM_PORT -1:0]       i_slv_d_valid  ,
    output logic [NUM_PORT -1:0]       o_slv_grant    ,

    output tl_d_chan_t                 o_mst_d        ,
    output logic                       o_mst_d_valid  ,
    input  logic                       i_mst_d_ready  ,

    output logic                       o_first        ,
    output logic                       o_last
);

localparam int MIDX_W  = (NUM_MASTER > 1) ? $clog2(NUM_MASTER) : 1 ;
localparam int TAG_W   = (NUM_MASTER > 1) ? $clog2(NUM_MASTER) : 0 ;
localparam int LOCAL_W = TL_SOURCE_W - TAG_W                       ;

logic burst_busy     ;
logic offer_stalled  ;
logic last_handshake ;
logic grant_locked   ;
logic grant_valid    ;
logic select_valid   ;

logic [NUM_PORT -1:0] request_vec ;

genvar port_idx ;
generate
    for (port_idx = 0; port_idx < NUM_PORT; port_idx++) begin : gen_request_vec
        logic [MIDX_W -1:0] route_idx ;

        if (TAG_W > 0) begin : gen_route_tag
            assign route_idx = (i_slv_d[port_idx].source[TL_SOURCE_W -1 : TL_SOURCE_W -TAG_W]) ;
        end
        else begin : gen_route_single
            assign route_idx = {MIDX_W{1'b0}} ;
        end

        assign request_vec[port_idx] = (i_slv_d_valid[port_idx] & (route_idx == MIDX_W'(MASTER_INDEX))) ;
    end
endgenerate

assign grant_locked = (burst_busy | offer_stalled) ;

tl_uh_rr_arbiter #(
    .N      (NUM_PORT   ),
    .FIXED  (1'b0       )
) u_d_arbiter (
    .i_clk      (i_clk          ),
    .i_rstn     (i_rstn         ),
    .i_req      (request_vec    ),
    .i_hold     (grant_locked   ),
    .i_advance  (last_handshake ),
    .o_grant    (o_slv_grant    ),
    .o_index    (               ),
    .o_valid    (grant_valid    )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : offer_stalled_register
    if      (!i_rstn) offer_stalled <= 1'b0                                          ;
    else              offer_stalled <= (grant_valid & select_valid & ~i_mst_d_ready) ;
end

tl_d_chan_t select_d ;

logic [$bits(tl_d_chan_t) -1:0][NUM_PORT -1:0] payload_bit ;

genvar payload_idx ;
generate
    for (payload_idx = 0; payload_idx < $bits(tl_d_chan_t); payload_idx++) begin : gen_payload_bit
        for (port_idx = 0; port_idx < NUM_PORT; port_idx++) begin : gen_port_bit
            assign payload_bit[payload_idx][port_idx] = (o_slv_grant[port_idx] & i_slv_d[port_idx][payload_idx]) ;
        end
        assign select_d[payload_idx] = (|payload_bit[payload_idx]) ;
    end
endgenerate

assign select_valid  = (|(request_vec & o_slv_grant)) ;
assign o_mst_d_valid = (grant_valid & select_valid)   ;

logic [TL_SOURCE_W -1:0] stripped_source ;

generate
    if (TAG_W > 0) begin : gen_source_strip
        assign stripped_source = {{TAG_W{1'b0}}, select_d.source[LOCAL_W -1:0]} ;
    end
    else begin : gen_source_pass
        assign stripped_source = (select_d.source) ;
    end
endgenerate

assign o_mst_d.opcode  = (select_d.opcode ) ;
assign o_mst_d.param   = (select_d.param  ) ;
assign o_mst_d.size    = (select_d.size   ) ;
assign o_mst_d.source  = (stripped_source ) ;
assign o_mst_d.sink    = (select_d.sink   ) ;
assign o_mst_d.denied  = (select_d.denied ) ;
assign o_mst_d.data    = (select_d.data   ) ;
assign o_mst_d.corrupt = (select_d.corrupt) ;

assign last_handshake = (o_mst_d_valid & i_mst_d_ready & o_last) ;

tl_uh_beat_tracker #(
    .D_CHANNEL  (1'b1 )
) u_d_beat_tracker (
    .i_clk       (i_clk          ),
    .i_rstn      (i_rstn         ),
    .i_clear     (1'b0           ),
    .i_opcode    (o_mst_d.opcode ),
    .i_size      (o_mst_d.size   ),
    .i_valid     (o_mst_d_valid  ),
    .i_ready     (i_mst_d_ready  ),
    .o_first     (o_first        ),
    .o_last      (o_last         ),
    .o_beat_idx  (               ),
    .o_num_beat  (               ),
    .o_busy      (burst_busy     )
);

`ifdef SIM
int sim_errors = 0 ;

a_one_slave_per_master: assert property (@(posedge i_clk) disable iff (!i_rstn)
    $onehot0(o_slv_grant))
  else begin $error("tl_uh_xbar_master_port: master %0d answered by more than one slave", MASTER_INDEX); sim_errors++; end

a_offer_holds: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_mst_d_valid && !i_mst_d_ready |=> o_mst_d_valid && $stable(o_mst_d))
  else begin $error("tl_uh_xbar_master_port: an offered response to master %0d changed before it was accepted", MASTER_INDEX); sim_errors++; end

logic [TL_SOURCE_W -1:0] source_locked ;

always_ff @(posedge i_clk) begin : lock_burst_source
    if (o_mst_d_valid & i_mst_d_ready & o_first) source_locked <= select_d.source ;
end

a_burst_source_stable: assert property (@(posedge i_clk)
    !(o_mst_d_valid & burst_busy & (select_d.source != source_locked)))
  else begin
    $error("[%0t] tl_uh_xbar_master_port: d_source moved from %0h to %0h inside one response burst",
            $time, source_locked, select_d.source);
    sim_errors++;
  end
`endif

endmodule
