/*
 * Filename    : debug_sba_cache_bridge.sv
 * Module Name : debug_sba_cache_bridge
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Halted-hart SBA bridge into the write-back data cache.
 */

module debug_sba_cache_bridge (

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic [31:0]  i_debug_addr        ,
    input  logic [31:0]  i_debug_wdata       ,
    input  logic [3:0]   i_debug_bmsk        ,
    input  logic         i_debug_wren        ,
    input  logic         i_debug_valid       ,
    output logic         o_debug_ready       ,
    output logic [31:0]  o_debug_rdata       ,
    output logic         o_debug_rsp_valid   ,
    input  logic         i_debug_rsp_ready   ,
    output logic         o_debug_rsp_error   ,
    output logic         o_busy              ,

    output logic [31:0]  o_cache_addr        ,
    output logic [31:0]  o_cache_wdata       ,
    output logic [3:0]   o_cache_bmsk        ,
    output logic         o_cache_wren        ,
    output logic         o_cache_valid       ,
    input  logic         i_cache_ready       ,
    input  logic [31:0]  i_cache_rdata       ,
    input  logic         i_cache_rsp_valid   ,
    output logic         o_cache_rsp_ready   ,
    input  logic         i_cache_rsp_error   ,

    output logic         o_maint_req         ,
    input  logic         i_maint_busy
);

typedef enum logic [1:0] {
    BRIDGE_IDLE      ,
    BRIDGE_CACHE_RSP ,
    BRIDGE_MAINT     ,
    BRIDGE_RESPONSE
} bridge_state_e ;

bridge_state_e bridge_state_q ;
bridge_state_e bridge_state_d ;
logic          IDLE_st        ;
logic          CACHE_RSP_st   ;
logic          MAINT_st       ;
logic          RESPONSE_st    ;

assign IDLE_st      = (bridge_state_q == BRIDGE_IDLE     ) ;
assign CACHE_RSP_st = (bridge_state_q == BRIDGE_CACHE_RSP) ;
assign MAINT_st     = (bridge_state_q == BRIDGE_MAINT    ) ;
assign RESPONSE_st  = (bridge_state_q == BRIDGE_RESPONSE ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : bridge_state_register
    if      (!i_rstn) bridge_state_q <= BRIDGE_IDLE    ;
    else              bridge_state_q <= bridge_state_d ;
end

logic request_accept        ;
logic cache_response_accept ;
logic response_accept       ;
logic write_q               ;
logic write_needs_maint     ;
logic drop_q                ;
logic drop_answer           ;

assign drop_answer           = (drop_q) | ((~IDLE_st) & (~i_debug_rsp_ready))    ;
assign request_accept        = (i_debug_valid) & (o_debug_ready)                 ;
assign cache_response_accept = (i_cache_rsp_valid) & (o_cache_rsp_ready)         ;
assign response_accept       = (o_debug_rsp_valid) & (i_debug_rsp_ready)         ;
assign write_needs_maint     = (write_q) & (~i_cache_rsp_error) & (~drop_answer) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : drop_register
    if      (!i_rstn            ) drop_q <= 1'b0 ;
    else if (IDLE_st            ) drop_q <= 1'b0 ;
    else if (~i_debug_rsp_ready ) drop_q <= 1'b1 ;
end

always_comb begin : bridge_state_next
    case (bridge_state_q)
        BRIDGE_IDLE      : if      (request_accept                             ) bridge_state_d = BRIDGE_CACHE_RSP ;
                           else                                                  bridge_state_d = BRIDGE_IDLE      ;

        BRIDGE_CACHE_RSP : if      (cache_response_accept & drop_answer        ) bridge_state_d = BRIDGE_IDLE      ;
                           else if (cache_response_accept & write_needs_maint  ) bridge_state_d = BRIDGE_MAINT     ;
                           else if (cache_response_accept                      ) bridge_state_d = BRIDGE_RESPONSE  ;
                           else                                                  bridge_state_d = BRIDGE_CACHE_RSP ;

        BRIDGE_MAINT     : if      (!i_maint_busy & drop_answer                ) bridge_state_d = BRIDGE_IDLE      ;
                           else if (!i_maint_busy                              ) bridge_state_d = BRIDGE_RESPONSE  ;
                           else                                                  bridge_state_d = BRIDGE_MAINT     ;

        BRIDGE_RESPONSE  : if      (response_accept | drop_answer              ) bridge_state_d = BRIDGE_IDLE      ;
                           else                                                  bridge_state_d = BRIDGE_RESPONSE  ;

        default          :                                                       bridge_state_d = BRIDGE_IDLE      ;
    endcase
end

logic [31:0] response_data_q  ;
logic        response_error_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_write_register
    if      (!i_rstn       ) write_q <= 1'b0         ;
    else if (request_accept) write_q <= i_debug_wren ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : response_data_register
    if      (!i_rstn              ) response_data_q <= 32'h0000_0000 ;
    else if (cache_response_accept) response_data_q <= i_cache_rdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : response_error_register
    if      (!i_rstn              ) response_error_q <= 1'b0              ;
    else if (cache_response_accept) response_error_q <= i_cache_rsp_error ;
end

assign o_debug_ready     = (IDLE_st) & (i_cache_ready)    ;
assign o_debug_rdata     = response_data_q                ;
assign o_debug_rsp_valid = (RESPONSE_st) & (~drop_answer) ;
assign o_debug_rsp_error = response_error_q               ;
assign o_busy            = ~IDLE_st                       ;

assign o_cache_addr      = i_debug_addr                ;
assign o_cache_wdata     = i_debug_wdata               ;
assign o_cache_bmsk      = i_debug_bmsk                ;
assign o_cache_wren      = i_debug_wren                ;
assign o_cache_valid     = (IDLE_st) & (i_debug_valid) ;
assign o_cache_rsp_ready = CACHE_RSP_st                ;

assign o_maint_req = (cache_response_accept) & (write_needs_maint) ;

`ifdef SIM
a_single_request: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (~IDLE_st) |-> !o_debug_ready)
  else $error("debug_sba_cache_bridge: accepted more than one cached SBA request");

a_write_waits_for_maintenance: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_maint_req |=> MAINT_st)
  else $error("debug_sba_cache_bridge: cached SBA write skipped maintenance");
`endif

endmodule
