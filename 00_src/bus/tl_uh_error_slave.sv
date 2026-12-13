/*
 * Filename    : tl_uh_error_slave.sv
 * Module Name : tl_uh_error_slave
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Default responder for addresses that belong to no slave.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_error_slave #(
    parameter logic [TL_DATA_W -1:0] DENIED_DATA = {TL_DATA_W{1'b1}}
)(

    input  logic         i_clk     ,
    input  logic         i_rstn    ,

    input  tl_a_chan_t   i_a       ,
    input  logic         i_a_valid ,
    output logic         o_a_ready ,

    output tl_d_chan_t   o_d       ,
    output logic         o_d_valid ,
    input  logic         i_d_ready
);

typedef enum logic [1:0] {
    IDLE ,
    SINK ,
    RESP
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   SINK_st    ;
logic   RESP_st    ;

logic   a_hs       ;
logic   a_first    ;
logic   a_last     ;
logic   d_hs       ;
logic   d_last     ;

assign IDLE_st = (curr_state == IDLE) ;
assign SINK_st = (curr_state == SINK) ;
assign RESP_st = (curr_state == RESP) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        IDLE    : if      (a_hs & a_last) next_state = RESP ;
                  else if (a_hs         ) next_state = SINK ;
                  else                    next_state = IDLE ;

        SINK    : if      (a_hs & a_last) next_state = RESP ;
                  else                    next_state = SINK ;

        RESP    : if      (d_hs & d_last) next_state = IDLE ;
                  else                    next_state = RESP ;

        default :                         next_state = IDLE ;
    endcase
end

logic [2:0]            rsp_opcode_q ;
logic [TL_SIZE_W -1:0] size_q       ;

assign a_hs = (i_a_valid & o_a_ready) ;
assign d_hs = (o_d_valid & i_d_ready) ;

tl_uh_beat_tracker #(
    .D_CHANNEL  (1'b0 )
) u_a_beat_tracker (
    .i_clk       (i_clk      ),
    .i_rstn      (i_rstn     ),
    .i_clear     (1'b0       ),
    .i_opcode    (i_a.opcode ),
    .i_size      (i_a.size   ),
    .i_valid     (i_a_valid  ),
    .i_ready     (o_a_ready  ),
    .o_first     (a_first    ),
    .o_last      (a_last     ),
    .o_beat_idx  (           ),
    .o_num_beat  (           ),
    .o_busy      (           )
);

tl_uh_beat_tracker #(
    .D_CHANNEL  (1'b1 )
) u_d_beat_tracker (
    .i_clk       (i_clk        ),
    .i_rstn      (i_rstn       ),
    .i_clear     (1'b0         ),
    .i_opcode    (rsp_opcode_q ),
    .i_size      (size_q       ),
    .i_valid     (o_d_valid    ),
    .i_ready     (i_d_ready    ),
    .o_first     (             ),
    .o_last      (d_last       ),
    .o_beat_idx  (             ),
    .o_num_beat  (             ),
    .o_busy      (             )
);

logic                    op_needs_data ;
logic                    op_is_intent  ;
logic [2:0]              rsp_opcode_d  ;
logic [TL_SOURCE_W -1:0] source_q      ;
logic                    capture_en    ;

assign op_needs_data = (i_a.opcode == TL_ARITHMETIC) | (i_a.opcode == TL_LOGICAL) | (i_a.opcode == TL_GET) ;
assign op_is_intent  = (i_a.opcode == TL_INTENT)                                                           ;
assign rsp_opcode_d  = (op_needs_data) ? TL_ACCESS_ACK_DATA :
                       (op_is_intent ) ? TL_HINT_ACK        : TL_ACCESS_ACK ;
assign capture_en    = (a_hs & a_first) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_header_register
    if (!i_rstn) begin
        rsp_opcode_q <= 3'd0                ;
        size_q       <= {TL_SIZE_W{1'b0}}   ;
        source_q     <= {TL_SOURCE_W{1'b0}} ;
    end
    else if (capture_en) begin
        rsp_opcode_q <= rsp_opcode_d        ;
        size_q       <= i_a.size            ;
        source_q     <= i_a.source          ;
    end
end

logic rsp_has_data ;

assign o_a_ready    = (IDLE_st | SINK_st)                                                      ;
assign o_d_valid    = (RESP_st)                                                                ;
assign rsp_has_data = ((rsp_opcode_q == TL_ACCESS_ACK_DATA) | (rsp_opcode_q == TL_GRANT_DATA)) ;
assign o_d.opcode   = (rsp_opcode_q      )                                                     ;
assign o_d.param    = (TL_D_PARAM_ZERO   )                                                     ;
assign o_d.size     = (size_q            )                                                     ;
assign o_d.source   = (source_q          )                                                     ;
assign o_d.sink     = ({TL_SINK_W{1'b0}} )                                                     ;
assign o_d.denied   = (1'b1              )                                                     ;
assign o_d.data     = (rsp_has_data) ? DENIED_DATA : {TL_DATA_W{1'b0}}                         ;
assign o_d.corrupt  = (rsp_has_data      )                                                     ;

`ifdef SIM

logic [TL_DBG_NAME_W -1:0] db_err_state_name    ;
logic [TL_DBG_NAME_W -1:0] db_err_a_opcode_name ;
logic [TL_DBG_NAME_W -1:0] db_err_d_opcode_name ;

logic [2:0]              db_err_a_opcode  ;
logic [TL_SIZE_W -1:0]   db_err_a_size    ;
logic [TL_SOURCE_W -1:0] db_err_a_source  ;
logic [TL_ADDR_W -1:0]   db_err_a_address ;
logic                    db_err_a_valid   ;
logic                    db_err_a_ready   ;
logic                    db_err_a_first   ;
logic                    db_err_a_last    ;

logic [2:0]              db_err_d_opcode  ;
logic [TL_SIZE_W -1:0]   db_err_d_size    ;
logic [TL_SOURCE_W -1:0] db_err_d_source  ;
logic [TL_DATA_W -1:0]   db_err_d_data    ;
logic                    db_err_d_denied  ;
logic                    db_err_d_corrupt ;
logic                    db_err_d_valid   ;
logic                    db_err_d_ready   ;
logic                    db_err_d_last    ;

always_comb begin : db_state_decode
    case (curr_state)
        IDLE    : db_err_state_name = "IDLE            " ;
        SINK    : db_err_state_name = "SINK A beats    " ;
        RESP    : db_err_state_name = "RESP denied     " ;
        default : db_err_state_name = "?               " ;
    endcase
end

assign db_err_a_opcode_name = tl_dbg_a_opcode_name(i_a.opcode  ) ;
assign db_err_d_opcode_name = tl_dbg_d_opcode_name(rsp_opcode_q) ;
assign db_err_a_opcode      = (i_a.opcode  )                     ;
assign db_err_a_size        = (i_a.size    )                     ;
assign db_err_a_source      = (i_a.source  )                     ;
assign db_err_a_address     = (i_a.address )                     ;
assign db_err_a_valid       = (i_a_valid   )                     ;
assign db_err_a_ready       = (o_a_ready   )                     ;
assign db_err_a_first       = (a_first     )                     ;
assign db_err_a_last        = (a_last      )                     ;
assign db_err_d_opcode      = (o_d.opcode  )                     ;
assign db_err_d_size        = (o_d.size    )                     ;
assign db_err_d_source      = (o_d.source  )                     ;
assign db_err_d_data        = (o_d.data    )                     ;
assign db_err_d_denied      = (o_d.denied  )                     ;
assign db_err_d_corrupt     = (o_d.corrupt )                     ;
assign db_err_d_valid       = (o_d_valid   )                     ;
assign db_err_d_ready       = (i_d_ready   )                     ;
assign db_err_d_last        = (d_last      )                     ;

`endif

endmodule
