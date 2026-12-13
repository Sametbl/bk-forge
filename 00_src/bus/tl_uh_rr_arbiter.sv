/*
 * Filename    : tl_uh_rr_arbiter.sv
 * Module Name : tl_uh_rr_arbiter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : N input round-robin (or fixed priority) arbiter with burst locking.
 */

`include "global_defines.svh"

module tl_uh_rr_arbiter #(
    parameter int N     = 4    ,
    parameter bit FIXED = 1'b0
)(

    input  logic                                  i_clk     ,
    input  logic                                  i_rstn    ,

    input  logic [N -1:0]                         i_req     ,
    input  logic                                  i_hold    ,
    input  logic                                  i_advance ,
    output logic [N -1:0]                         o_grant   ,
    output logic [((N > 1) ? $clog2(N) : 1) -1:0] o_index   ,
    output logic                                  o_valid
);

localparam int IDX_W = (N > 1) ? $clog2(N) : 1 ;

logic [N -1:0]     mask_hi  ;
logic [N -1:0]     req_hi   ;
logic [N -1:0]     grant_hi ;
logic [N -1:0]     grant_lo ;
logic [N -1:0]     grant_rr ;
logic [IDX_W -1:0] rr_ptr   ;

assign mask_hi  = ({N{1'b1}} << rr_ptr)                        ;
assign req_hi   = (i_req  &  mask_hi              )            ;
assign grant_hi = (req_hi & (~req_hi + {{(N-1){1'b0}}, 1'b1})) ;
assign grant_lo = (i_req  & (~i_req  + {{(N-1){1'b0}}, 1'b1})) ;
assign grant_rr = (|req_hi) ? grant_hi : grant_lo              ;

logic [N -1:0] grant_new  ;
logic [N -1:0] grant_hold ;

assign grant_new = (FIXED ) ? grant_lo   : grant_rr  ;
assign o_grant   = (i_hold) ? grant_hold : grant_new ;
assign o_valid   = (|o_grant)                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : grant_hold_register
    if      (!i_rstn) grant_hold <= {N{1'b0}} ;
    else if (~i_hold) grant_hold <= o_grant   ;
end

logic [IDX_W -1:0] rr_ptr_next ;

assign rr_ptr_next = (o_index == IDX_W'(N-1)) ? {IDX_W{1'b0}} : (o_index + IDX_W'(1)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rr_ptr_register
    if      (!i_rstn  ) rr_ptr <= {IDX_W{1'b0}} ;
    else if (i_advance) rr_ptr <= rr_ptr_next   ;
end

logic [IDX_W -1:0][N -1:0] grant_index_bit ;

genvar index_bit, grant_index ;
generate
    for (index_bit = 0; index_bit < IDX_W; index_bit = index_bit + 1) begin : g_index_bit
        for (grant_index = 0; grant_index < N; grant_index = grant_index + 1) begin : g_grant_index
            localparam logic [IDX_W -1:0] GRANT_INDEX_VALUE = IDX_W'(grant_index) ;

            assign grant_index_bit[index_bit][grant_index] = o_grant[grant_index] & GRANT_INDEX_VALUE[index_bit] ;
        end

        assign o_index[index_bit] = |grant_index_bit[index_bit] ;
    end
endgenerate

`ifdef SIM

grant_is_one_hot0: assert property (@(posedge i_clk) disable iff (!i_rstn)
    $onehot0(o_grant))
  else $error("tl_uh_rr_arbiter: more than one requester granted, grant = %b", o_grant);

grant_implies_request: assert property (@(posedge i_clk) disable iff (!i_rstn)
    ~i_hold |-> ((o_grant & ~i_req) == {N{1'b0}}))
  else $error("tl_uh_rr_arbiter: grant %b goes to a requester that does not ask, req = %b", o_grant, i_req);

grant_stable_while_hold: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_hold |-> (o_grant == $past(o_grant)))
  else $error("tl_uh_rr_arbiter: grant moved from %b to %b inside a burst", $past(o_grant), o_grant);

grant_is_known: assert property (@(posedge i_clk) disable iff (!i_rstn)
    !$isunknown(o_grant))
  else $error("tl_uh_rr_arbiter: grant is X or Z, req = %b hold = %b", i_req, i_hold);

`endif

`ifdef SIM

logic [N -1:0]     db_arb_req       ;
logic [N -1:0]     db_arb_grant     ;
logic [IDX_W -1:0] db_arb_grant_idx ;
logic              db_arb_granted   ;
logic [IDX_W -1:0] db_arb_rr_ptr    ;
logic              db_arb_hold      ;
logic              db_arb_advance   ;

assign db_arb_req       = (i_req    ) ;
assign db_arb_grant     = (o_grant  ) ;
assign db_arb_grant_idx = (o_index  ) ;
assign db_arb_granted   = (o_valid  ) ;
assign db_arb_rr_ptr    = (rr_ptr   ) ;
assign db_arb_hold      = (i_hold   ) ;
assign db_arb_advance   = (i_advance) ;

genvar db_port_idx ;
generate
    for (db_port_idx = 0; db_port_idx < N; db_port_idx++) begin : gen_db_port
        logic db_req   ;
        logic db_grant ;

        assign db_req   = (i_req  [db_port_idx]) ;
        assign db_grant = (o_grant[db_port_idx]) ;
    end
endgenerate

`endif

endmodule
