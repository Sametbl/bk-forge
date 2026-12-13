/*
 * Filename    : tl_uh_dev_adapter.sv
 * Module Name : tl_uh_dev_adapter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bridge from a TileLink TL-UH slave port to the simple memory interface of a device.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_dev_adapter #(
    parameter int                    MAX_SIZE      = TL_MAX_SIZE       ,
    parameter int                    MAX_AMO_SIZE  = TL_BEAT_LSB       ,
    parameter bit                    SUPPORT_BURST = 1'b1              ,
    parameter int                    AMO_MODE      = 1                 ,
    parameter bit                    WRITE_ACK     = 1'b1              ,
    parameter logic [TL_ADDR_W -1:0] ADDR_MASK     = {TL_ADDR_W{1'b1}} ,
    parameter logic [TL_DATA_W -1:0] DENIED_DATA   = {TL_DATA_W{1'b1}} ,
    parameter int                    TIMEOUT       = 2048
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  tl_a_chan_t             i_a            ,
    input  logic                   i_a_valid      ,
    output logic                   o_a_ready      ,

    output tl_d_chan_t             o_d            ,
    output logic                   o_d_valid      ,
    input  logic                   i_d_ready      ,

    output logic [TL_ADDR_W -1:0]  o_mem_addr     ,
    output logic [TL_DATA_W -1:0]  o_mem_wdata    ,
    output logic [TL_MASK_W -1:0]  o_mem_bmsk     ,
    output logic                   o_mem_wren     ,
    output logic                   o_mem_amo_en   ,
    output logic [3:0]             o_mem_amo_op   ,
    output logic                   o_mem_valid    ,
    input  logic                   i_mem_ready    ,

    input  logic [TL_DATA_W -1:0]  i_mem_rdata    ,
    input  logic                   i_mem_valid    ,
    input  logic                   i_mem_err      ,
    output logic                   o_mem_ready
);

localparam int AMO_DENY    = 0                                                              ;
localparam int AMO_ADAPTER = 1                                                              ;
localparam int AMO_DEVICE  = 2                                                              ;
localparam int WORD_AW     = TL_ADDR_W - TL_BEAT_LSB                                        ;
localparam int TMO_W       = (TIMEOUT > 1) ? $clog2(TIMEOUT) : 1                            ;

localparam int SLV_BEATS   = (MAX_SIZE > TL_BEAT_LSB) ? (1 << (MAX_SIZE - TL_BEAT_LSB)) : 1 ;
localparam int SLV_IDX_W   = (SLV_BEATS > 1) ? $clog2(SLV_BEATS) : 1                        ;

logic a_hs              ;
logic a_first           ;
logic a_last            ;
logic d_hs              ;
logic d_last            ;
logic response_turnover ;
logic req_is_hint       ;
logic req_denied        ;
logic kind_put_q        ;
logic proc_last         ;
logic mem_req_hs        ;
logic mem_done          ;
logic mem_timeout       ;
logic amo_write_back    ;

typedef enum logic [2:0] {
    IDLE    ,
    ACCEPT  ,
    REQ     ,
    WAIT    ,
    AMO_WR  ,
    AMO_ACK ,
    SINK    ,
    RESP
} state_t ;

state_t curr_state ;
state_t next_state ;
state_t proc_next  ;
state_t proc_cont  ;
state_t tmo_next   ;
logic   IDLE_st    ;
logic   ACCEPT_st  ;
logic   REQ_st     ;
logic   WAIT_st    ;
logic   AMO_WR_st  ;
logic   AMO_ACK_st ;
logic   SINK_st    ;
logic   RESP_st    ;
logic   next_hs    ;

assign IDLE_st    = (curr_state == IDLE   ) ;
assign ACCEPT_st  = (curr_state == ACCEPT ) ;
assign REQ_st     = (curr_state == REQ    ) ;
assign WAIT_st    = (curr_state == WAIT   ) ;
assign AMO_WR_st  = (curr_state == AMO_WR ) ;
assign AMO_ACK_st = (curr_state == AMO_ACK) ;
assign SINK_st    = (curr_state == SINK   ) ;
assign RESP_st    = (curr_state == RESP   ) ;

assign proc_next  = (amo_write_back) ? AMO_WR : RESP ;
assign proc_cont  = (kind_put_q    ) ? ACCEPT : REQ  ;
assign tmo_next   = ((kind_put_q) & (~proc_last)) ? SINK : RESP ;
assign next_hs    = (response_turnover & a_hs)       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        IDLE    : if      (a_hs & req_denied &  a_last   ) next_state = RESP      ;
                  else if (a_hs & req_denied & ~a_last   ) next_state = SINK      ;
                  else if (a_hs & req_is_hint            ) next_state = RESP      ;
                  else if (a_hs                          ) next_state = REQ       ;
                  else                                     next_state = IDLE      ;

        ACCEPT  : if      (a_hs                          ) next_state = REQ       ;
                  else                                     next_state = ACCEPT    ;

        REQ     : if      (mem_timeout                   ) next_state = tmo_next  ;
                  else if (mem_done &  proc_last         ) next_state = proc_next ;
                  else if (mem_done                      ) next_state = proc_cont ;
                  else if (mem_req_hs                    ) next_state = WAIT      ;
                  else                                     next_state = REQ       ;

        WAIT    : if      (mem_timeout                   ) next_state = tmo_next  ;
                  else if (mem_done &  proc_last         ) next_state = proc_next ;
                  else if (mem_done                      ) next_state = proc_cont ;
                  else                                     next_state = WAIT      ;

        AMO_WR  : if      (mem_done | mem_timeout        ) next_state = RESP      ;
                  else if (mem_req_hs                    ) next_state = AMO_ACK   ;
                  else                                     next_state = AMO_WR    ;

        AMO_ACK : if      (mem_done | mem_timeout        ) next_state = RESP      ;
                  else                                     next_state = AMO_ACK   ;

        SINK    : if      (a_hs & a_last                 ) next_state = RESP      ;
                  else                                     next_state = SINK      ;

        RESP    : if      (next_hs & req_denied &  a_last) next_state = RESP      ;
                  else if (next_hs & req_denied & ~a_last) next_state = SINK      ;
                  else if (next_hs & req_is_hint         ) next_state = RESP      ;
                  else if (next_hs                       ) next_state = REQ       ;
                  else if (response_turnover             ) next_state = IDLE      ;
                  else                                     next_state = RESP      ;

        default :                                          next_state = IDLE      ;
    endcase
end

logic [2:0]            rsp_opcode_q ;
logic [TL_SIZE_W -1:0] size_q       ;
logic [TL_BCNT_W -1:0] d_beat_idx   ;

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
    .o_beat_idx  (d_beat_idx   ),
    .o_num_beat  (             ),
    .o_busy      (             )
);

assign response_turnover = (d_hs & d_last & RESP_st) ;

logic req_is_get         ;
logic req_is_put         ;
logic req_is_atomic      ;
logic size_too_big       ;
logic burst_refused      ;
logic atomic_refused     ;
logic opcode_illegal     ;
logic address_misaligned ;
logic mask_illegal       ;
logic param_illegal      ;

assign req_is_get     =  (i_a.opcode == TL_GET)                                               ;
assign req_is_put     = ((i_a.opcode == TL_PUT_FULL_DATA) | (i_a.opcode == TL_PUT_PART_DATA)) ;
assign req_is_atomic  = ((i_a.opcode == TL_ARITHMETIC   ) | (i_a.opcode == TL_LOGICAL      )) ;
assign req_is_hint    =  (i_a.opcode == TL_INTENT)                                            ;

assign size_too_big       = (i_a.size   > TL_SIZE_W'(MAX_SIZE)) ;
assign opcode_illegal     = (i_a.opcode > TL_INTENT) ;
assign burst_refused      = (~SUPPORT_BURST) & (i_a.size > TL_BEAT_SIZE) ;
assign atomic_refused     = (req_is_atomic ) & ((AMO_MODE == AMO_DENY) | (i_a.size > TL_SIZE_W'(MAX_AMO_SIZE))) ;

assign address_misaligned = (~tl_addr_aligned(i_a.address, i_a.size)) ;
assign mask_illegal       = (~tl_a_mask_legal(i_a.opcode, i_a.mask, i_a.address, i_a.size)) ;
assign param_illegal      = (~tl_a_param_legal(i_a.opcode, i_a.param)) ;
assign req_denied         = (size_too_big | burst_refused | atomic_refused | opcode_illegal |
                             address_misaligned | mask_illegal | param_illegal) ;

logic [2:0]              rsp_opcode_d ;
logic [2:0]              a_opcode_q   ;
logic [2:0]              a_param_q    ;
logic [TL_SOURCE_W -1:0] source_q     ;
logic [WORD_AW -1:0]     base_word_d  ;
logic [WORD_AW -1:0]     base_word_q  ;
logic                    denied_q     ;
logic                    capture_en   ;
logic                    kind_get_q   ;
logic                    kind_amo_q   ;

always_comb begin : rsp_opcode_select
    if      (req_is_put   ) rsp_opcode_d = TL_ACCESS_ACK      ;
    else if (req_is_atomic) rsp_opcode_d = TL_ACCESS_ACK_DATA ;
    else if (req_is_get   ) rsp_opcode_d = TL_ACCESS_ACK_DATA ;
    else if (req_is_hint  ) rsp_opcode_d = TL_HINT_ACK        ;
    else                    rsp_opcode_d = TL_ACCESS_ACK      ;
end

assign base_word_d = (i_a.address[TL_ADDR_W -1:TL_BEAT_LSB])                                ;
assign capture_en  = (a_hs & a_first & IDLE_st) | (a_hs & a_first & response_turnover)      ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_header_register
    if (!i_rstn) begin
        size_q       <= '0           ;
        source_q     <= '0           ;
        denied_q     <= '0           ;
        a_param_q    <= '0           ;
        a_opcode_q   <= '0           ;
        base_word_q  <= '0           ;
        rsp_opcode_q <= '0           ;
    end
    else if (capture_en) begin
        size_q       <= i_a.size     ;
        source_q     <= i_a.source   ;
        denied_q     <= req_denied   ;
        a_param_q    <= i_a.param    ;
        a_opcode_q   <= i_a.opcode   ;
        base_word_q  <= base_word_d  ;
        rsp_opcode_q <= rsp_opcode_d ;
    end
end

assign kind_get_q = ( a_opcode_q == TL_GET)                                               ;
assign kind_put_q = ((a_opcode_q == TL_PUT_FULL_DATA) | (a_opcode_q == TL_PUT_PART_DATA)) ;
assign kind_amo_q = ((a_opcode_q == TL_ARITHMETIC   ) | (a_opcode_q == TL_LOGICAL      )) ;

logic [TL_BNUM_W -1:0] msg_beats       ;
logic [TL_DATA_W -1:0] beat_data_q     ;
logic [TL_MASK_W -1:0] beat_mask_q     ;
logic                  beat_capture_en ;
logic [TL_BCNT_W -1:0] beat_idx_d      ;
logic [TL_BCNT_W -1:0] beat_idx_q      ;
logic                  beat_idx_en     ;

assign msg_beats = (size_q <= TL_BEAT_SIZE) ? TL_BNUM_W'(1) : (TL_BNUM_W'(1) << (size_q - TL_BEAT_SIZE)) ;
assign proc_last = ({1'b0, beat_idx_q} == (msg_beats - TL_BNUM_W'(1)))                                   ;

assign beat_capture_en = (a_hs) & (IDLE_st | ACCEPT_st | response_turnover)          ;
assign beat_idx_d      = (capture_en) ? {TL_BCNT_W{1'b0}} : (beat_idx_q + TL_BCNT_W'(1)) ;
assign beat_idx_en     = (capture_en) | (mem_done & ~proc_last)                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : beat_register
    if (!i_rstn) begin
        beat_data_q <= {TL_DATA_W{1'b0}} ;
        beat_mask_q <= {TL_MASK_W{1'b0}} ;
    end
    else if (beat_capture_en) begin
        beat_data_q <= i_a.data          ;
        beat_mask_q <= i_a.mask          ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : beat_idx_register
    if      (!i_rstn    ) beat_idx_q <= {TL_BCNT_W{1'b0}} ;
    else if (beat_idx_en) beat_idx_q <= beat_idx_d        ;
end

logic                  mem_rsp_hs    ;
logic                  mem_need_rsp  ;
logic [WORD_AW -1:0]   mem_word_addr ;
logic [TL_DATA_W -1:0] amo_result_q  ;
logic                  mem_wait_st   ;
logic [TMO_W -1:0]     tmo_cnt_q     ;
logic                  late_set      ;
logic [TMO_W -1:0]     late_cnt_q    ;
logic                  late_q        ;

assign o_mem_ready = 1'b1                        ;
assign mem_req_hs  = (o_mem_valid & i_mem_ready) ;
assign mem_rsp_hs  = (i_mem_valid & o_mem_ready) ;

always_comb begin : mem_need_rsp_select
    if (REQ_st) mem_need_rsp = (kind_get_q | kind_amo_q | WRITE_ACK) ;
    else        mem_need_rsp = WRITE_ACK                             ;
end

assign mem_done = (REQ_st     & mem_req_hs & (mem_rsp_hs | ~mem_need_rsp)) |
                  (AMO_WR_st  & mem_req_hs & (mem_rsp_hs | ~WRITE_ACK   )) |
                  (WAIT_st    & mem_rsp_hs                               ) |
                  (AMO_ACK_st & mem_rsp_hs                               ) ;

assign mem_wait_st = (REQ_st | WAIT_st | AMO_WR_st | AMO_ACK_st)                                             ;
assign mem_timeout = (TIMEOUT != 0) & mem_wait_st & (~mem_done) & (tmo_cnt_q == TMO_W'(TIMEOUT - 1)) ;
assign late_set    = (mem_timeout) & ((WAIT_st | AMO_ACK_st) | (mem_req_hs & mem_need_rsp))                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : timeout_counter_register
    if      (!i_rstn                               ) tmo_cnt_q <= {TMO_W{1'b0}}    ;
    else if (~mem_wait_st | mem_done | mem_timeout ) tmo_cnt_q <= {TMO_W{1'b0}}    ;
    else                                             tmo_cnt_q <= tmo_cnt_q + 1'b1 ;
end

assign late_q = (late_cnt_q != {TMO_W{1'b0}}) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : late_answer_window_register
    if      (!i_rstn   ) late_cnt_q <= {TMO_W{1'b0}}      ;
    else if (late_set  ) late_cnt_q <= TMO_W'(TIMEOUT -1) ;
    else if (mem_rsp_hs) late_cnt_q <= {TMO_W{1'b0}}      ;
    else if (late_q    ) late_cnt_q <= late_cnt_q - 1'b1  ;
end

assign mem_word_addr = (base_word_q + WORD_AW'(beat_idx_q))                               ;
assign o_mem_addr    = ({mem_word_addr, {TL_BEAT_LSB{1'b0}}}) & ADDR_MASK                 ;
assign o_mem_amo_op  = {(a_opcode_q == TL_LOGICAL), a_param_q}                            ;
assign o_mem_amo_en  = ((AMO_MODE == AMO_DEVICE) & kind_amo_q & REQ_st & (~late_q))       ;
assign o_mem_wdata   = (AMO_WR_st) ? amo_result_q : beat_data_q                           ;
assign o_mem_bmsk    = (beat_mask_q)                                                      ;
assign o_mem_wren    = (AMO_WR_st | kind_put_q | ((AMO_MODE == AMO_DEVICE) & kind_amo_q)) ;
assign o_mem_valid   = ((REQ_st | AMO_WR_st) & (~late_q))                                 ;

logic [TL_DATA_W -1:0] alu_result     ;
logic                  alu_take       ;
logic                  amo_capture_en ;

generate
    if (AMO_MODE == AMO_ADAPTER) begin : gen_atomic_alu
        tl_uh_atomic_alu #(
            .DATA_WIDTH  (TL_DATA_W )
        ) u_atomic_alu (
            .i_opcode       (a_opcode_q  ),
            .i_param        (a_param_q   ),
            .i_old_data     (i_mem_rdata ),
            .i_operand      (beat_data_q ),
            .i_mask         (beat_mask_q ),
            .i_carry_in     (1'b0        ),
            .i_lt_in        (1'b0        ),
            .i_last_beat    (1'b1        ),
            .o_result       (alu_result  ),
            .o_carry_out    (            ),
            .o_lt_out       (            ),
            .o_take_result  (alu_take    )
        );
    end
    else begin : gen_no_atomic_alu
        assign alu_result = {TL_DATA_W{1'b0}} ;
        assign alu_take   = 1'b0              ;
    end
endgenerate

assign amo_write_back = ((AMO_MODE == AMO_ADAPTER) & kind_amo_q & alu_take) ;
assign amo_capture_en = (mem_done & kind_amo_q & (REQ_st | WAIT_st))        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : amo_result_register
    if      (!i_rstn       ) amo_result_q <= {TL_DATA_W{1'b0}} ;
    else if (amo_capture_en) amo_result_q <= alu_result        ;
end

logic [TL_DATA_W -1:0] rsp_buf [0:SLV_BEATS -1] ;
logic                  rsp_buf_we               ;
logic [SLV_IDX_W -1:0] wr_buf_idx               ;
logic [SLV_IDX_W -1:0] d_buf_idx                ;
logic                  err_d                    ;
logic                  err_q                    ;
logic                  err_en                   ;

assign rsp_buf_we = (mem_done & (kind_get_q | kind_amo_q) & (REQ_st | WAIT_st)) ;
assign wr_buf_idx = (beat_idx_q[SLV_IDX_W -1:0])                                ;
assign d_buf_idx  = (d_beat_idx[SLV_IDX_W -1:0])                                ;

always_ff @(posedge i_clk) begin : response_buffer_write
    if (rsp_buf_we) rsp_buf[wr_buf_idx] <= i_mem_rdata ;
end

assign err_d  = (capture_en) ? 1'b0 : (err_q | (mem_done & i_mem_err) | mem_timeout) ;
assign err_en = (capture_en | mem_done | mem_timeout)                                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : err_register
    if      (!i_rstn) err_q <= 1'b0  ;
    else if (err_en ) err_q <= err_d ;
end

logic rsp_has_data ;
logic rsp_denied   ;

assign o_a_ready    = (IDLE_st | ACCEPT_st | SINK_st | (RESP_st & i_d_ready & d_last))         ;
assign o_d_valid    = (RESP_st)                                                                ;
assign rsp_has_data = ((rsp_opcode_q == TL_ACCESS_ACK_DATA) | (rsp_opcode_q == TL_GRANT_DATA)) ;
assign rsp_denied   = (denied_q | err_q)                                                       ;

assign o_d.opcode   = (rsp_opcode_q             ) ;
assign o_d.param    = (TL_D_PARAM_ZERO          ) ;
assign o_d.size     = (size_q                   ) ;
assign o_d.source   = (source_q                 ) ;
assign o_d.sink     = ({TL_SINK_W{1'b0}}        ) ;
assign o_d.denied   = (rsp_denied               ) ;
assign o_d.corrupt  = (rsp_denied & rsp_has_data) ;

always_comb begin : response_data_select
    if      (~rsp_has_data) o_d.data = {TL_DATA_W{1'b0}}  ;
    else if (rsp_denied   ) o_d.data = DENIED_DATA        ;
    else                    o_d.data = rsp_buf[d_buf_idx] ;
end

`ifdef SIM

logic [TL_DBG_NAME_W -1:0] db_dev_state_name    ;
logic [TL_DBG_NAME_W -1:0] db_dev_a_opcode_name ;
logic [TL_DBG_NAME_W -1:0] db_dev_a_param_name  ;
logic [TL_DBG_NAME_W -1:0] db_dev_a_kind_name   ;
logic [TL_DBG_NAME_W -1:0] db_dev_d_opcode_name ;
logic [TL_DBG_NAME_W -1:0] db_dev_denied_name   ;
logic [TL_ADDR_W -1:0]     db_dev_mem_addr      ;
logic [TL_DATA_W -1:0]     db_dev_mem_wdata     ;
logic [TL_DATA_W -1:0]     db_dev_mem_rdata     ;
logic [TL_MASK_W -1:0]     db_dev_mem_bmsk      ;
logic                      db_dev_mem_wren      ;
logic                      db_dev_mem_req_hs    ;
logic                      db_dev_mem_rsp_hs    ;
logic                      db_dev_a_hs          ;
logic                      db_dev_d_hs          ;
logic [TL_BCNT_W -1:0]     db_dev_beat_idx      ;
logic [TL_BNUM_W -1:0]     db_dev_msg_beats     ;

always_comb begin : debug_state_name
    case (curr_state)
        IDLE       : db_dev_state_name = "IDLE            " ;
        ACCEPT     : db_dev_state_name = "ACCEPT beat     " ;
        REQ        : db_dev_state_name = "DEV request     " ;
        WAIT       : db_dev_state_name = "DEV wait        " ;
        AMO_WR     : db_dev_state_name = "AMO writeback   " ;
        AMO_ACK    : db_dev_state_name = "AMO wb ack      " ;
        SINK       : db_dev_state_name = "SINK A beats    " ;
        RESP       : db_dev_state_name = "RESP            " ;
        default    : db_dev_state_name = "ILLEGAL         " ;
    endcase
end

assign db_dev_a_opcode_name = tl_dbg_a_opcode_name(i_a.opcode              ) ;
assign db_dev_a_param_name  = tl_dbg_a_param_name (i_a.opcode, i_a.param   ) ;
assign db_dev_a_kind_name   = tl_dbg_a_kind_name  (i_a.opcode              ) ;
assign db_dev_d_opcode_name = tl_dbg_d_opcode_name(rsp_opcode_q            ) ;
assign db_dev_denied_name   = tl_dbg_yes_no       (rsp_denied              ) ;
assign db_dev_mem_addr      = (o_mem_addr                )                   ;
assign db_dev_mem_wdata     = (o_mem_wdata               )                   ;
assign db_dev_mem_rdata     = (i_mem_rdata               )                   ;
assign db_dev_mem_bmsk      = (o_mem_bmsk                )                   ;
assign db_dev_mem_wren      = (o_mem_wren                )                   ;
assign db_dev_mem_req_hs    = (mem_req_hs                )                   ;
assign db_dev_mem_rsp_hs    = (mem_rsp_hs                )                   ;
assign db_dev_a_hs          = (a_hs                      )                   ;
assign db_dev_d_hs          = (d_hs                      )                   ;
assign db_dev_beat_idx      = (beat_idx_q                )                   ;
assign db_dev_msg_beats     = (msg_beats                 )                   ;

`endif

endmodule
