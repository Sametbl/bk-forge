/*
 * Filename    : gdma_channel.sv
 * Module Name : gdma_channel
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One channel of the general DMA: configuration, start checks, run state, element index and flags.
 */

module gdma_channel #(
    parameter int unsigned                          NUM_REQ       = 13       ,
    parameter logic [NUM_REQ-1:0]                   REQ_TX_MASK   = 13'h0555 ,
    parameter logic [NUM_REQ-1:0][1:0]              REQ_MAX_WIDTH = {2'd1, {6{2'd2}}, {6{2'd1}}} ,
    parameter int unsigned                          NUM_WIN       = 1        ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_BASE      = '0       ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_LAST      = '1
)(

    input  logic                 i_clk          ,
    input  logic                 i_rstn         ,

    input  logic                 i_wr_ctrl      ,
    input  logic                 i_wr_src       ,
    input  logic                 i_wr_dst       ,
    input  logic                 i_wr_count     ,
    input  logic [31:0]          i_wdata        ,
    input  logic                 i_cmd_start    ,
    input  logic                 i_cmd_abort    ,
    input  logic [4:0]           i_clear_flags  ,
    input  logic [NUM_REQ-1:0]   i_owned_others ,

    input  logic                 i_active       ,
    input  logic                 i_elem_ok      ,
    input  logic                 i_elem_err     ,
    input  logic                 i_elem_err_wr  ,

    output logic                 o_want         ,
    output logic [1:0]           o_width        ,
    output logic                 o_periph       ,
    output logic [4:0]           o_req_id       ,
    output logic [31:0]          o_src_addr     ,
    output logic [31:0]          o_dst_addr     ,
    output logic                 o_fifo_on_read ,

    output logic                 o_busy         ,
    output logic [NUM_REQ-1:0]   o_owned        ,
    output logic [4:0]           o_flags        ,
    output logic [3:0]           o_cause        ,
    output logic [15:0]          o_residual     ,
    output logic [9:0]           o_ctrl         ,
    output logic [31:0]          o_src          ,
    output logic [31:0]          o_dst          ,
    output logic [15:0]          o_count
);

localparam logic [3:0] CAUSE_NONE   = 4'd0 ;
localparam logic [3:0] CAUSE_LENGTH = 4'd1 ;
localparam logic [3:0] CAUSE_SOURCE = 4'd2 ;
localparam logic [3:0] CAUSE_WIDTH  = 4'd3 ;
localparam logic [3:0] CAUSE_ALIGN  = 4'd4 ;
localparam logic [3:0] CAUSE_BIND   = 4'd5 ;
localparam logic [3:0] CAUSE_RANGE  = 4'd6 ;
localparam logic [3:0] CAUSE_READ   = 4'd7 ;
localparam logic [3:0] CAUSE_WRITE  = 4'd8 ;

logic        busy_q   ;
logic [9:0]  ctrl_q   ;
logic [31:0] src_q    ;
logic [31:0] dst_q    ;
logic [15:0] count_q  ;
logic        cfg_open ;

assign cfg_open = (~busy_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if      (!i_rstn                   ) ctrl_q  <= 10'h000       ;
    else if (i_wr_ctrl  & cfg_open     ) ctrl_q  <= i_wdata[9:0]  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : src_register
    if      (!i_rstn                   ) src_q   <= 32'h0         ;
    else if (i_wr_src   & cfg_open     ) src_q   <= i_wdata       ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dst_register
    if      (!i_rstn                   ) dst_q   <= 32'h0         ;
    else if (i_wr_dst   & cfg_open     ) dst_q   <= i_wdata       ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : count_register
    if      (!i_rstn                   ) count_q <= 16'h0         ;
    else if (i_wr_count & cfg_open     ) count_q <= i_wdata[15:0] ;
end

logic [1:0] dir      ;
logic [1:0] width    ;
logic [4:0] req_id   ;
logic       circ     ;

assign dir    = ctrl_q[1:0] ;
assign width  = ctrl_q[3:2] ;
assign req_id = ctrl_q[8:4] ;
assign circ   = ctrl_q[9]   ;

logic        dir_is_mem      ;
logic        dir_is_periph   ;
logic        req_id_valid    ;
logic        req_is_tx       ;
logic [1:0]  req_max_width   ;
logic        src_is_mem      ;
logic        dst_is_mem      ;
logic        length_bad      ;
logic        source_bad      ;
logic        width_bad       ;
logic [1:0]  align_mask      ;
logic        align_bad       ;
logic        bind_bad        ;
logic [17:0] span_bytes      ;
logic [32:0] src_end_sum     ;
logic [32:0] dst_end_sum     ;
logic [31:0] src_last        ;
logic [31:0] dst_last        ;
logic        src_wrap        ;
logic        dst_wrap        ;
logic [NUM_WIN-1:0] src_in_win ;
logic [NUM_WIN-1:0] dst_in_win ;
logic        range_bad       ;
logic [3:0]  start_cause     ;

assign dir_is_mem    = (dir == 2'd0)                                                                       ;
assign dir_is_periph = (dir == 2'd1) | (dir == 2'd2)                                                       ;
assign req_id_valid  = (32'(req_id) < NUM_REQ)                                                             ;
assign req_is_tx     = (req_id_valid) & (REQ_TX_MASK[req_id])                                              ;
assign req_max_width = (req_id_valid) ? REQ_MAX_WIDTH[req_id] : 2'd0                                       ;
assign src_is_mem    = (dir_is_mem) | (dir == 2'd1)                                                        ;
assign dst_is_mem    = (dir_is_mem) | (dir == 2'd2)                                                        ;

assign length_bad    = (count_q == 16'h0)                                                                  ;
assign source_bad    = (dir == 2'd3) | ((dir_is_periph) & ((~req_id_valid) | ((dir == 2'd1) != req_is_tx))) ;
assign width_bad     = (width == 2'd3) | ((dir_is_periph) & (width > req_max_width))                       ;
assign align_mask    = (width == 2'd2) ? 2'b11 : ((width == 2'd1) ? 2'b01 : 2'b00)                         ;
assign align_bad     = (|(src_q[1:0] & align_mask)) | (|(dst_q[1:0] & align_mask))                         ;
assign bind_bad      = (dir_is_periph) & (req_id_valid) & (i_owned_others[req_id])                         ;

assign span_bytes    = {2'b00, count_q} << width                                                           ;
assign src_end_sum   = {1'b0, src_q} + {15'b0, span_bytes}                                                 ;
assign dst_end_sum   = {1'b0, dst_q} + {15'b0, span_bytes}                                                 ;
assign src_last      = src_end_sum[31:0] - 32'd1                                                           ;
assign dst_last      = dst_end_sum[31:0] - 32'd1                                                           ;
assign src_wrap      = (src_end_sum[32]) & (|src_end_sum[31:0])                                            ;
assign dst_wrap      = (dst_end_sum[32]) & (|dst_end_sum[31:0])                                            ;

generate
    for (genvar window = 0; window < NUM_WIN; window = window + 1) begin : g_window
        assign src_in_win[window] = (src_q >= MEM_BASE[window]) & (src_last <= MEM_LAST[window]) ;
        assign dst_in_win[window] = (dst_q >= MEM_BASE[window]) & (dst_last <= MEM_LAST[window]) ;
    end
endgenerate

assign range_bad = ((src_is_mem) & ((src_wrap) | (~|src_in_win))) | ((dst_is_mem) & ((dst_wrap) | (~|dst_in_win))) ;

always_comb begin : start_cause_select
    if      (length_bad) start_cause = CAUSE_LENGTH ;
    else if (source_bad) start_cause = CAUSE_SOURCE ;
    else if (width_bad ) start_cause = CAUSE_WIDTH  ;
    else if (align_bad ) start_cause = CAUSE_ALIGN  ;
    else if (bind_bad  ) start_cause = CAUSE_BIND   ;
    else if (range_bad ) start_cause = CAUSE_RANGE  ;
    else                 start_cause = CAUSE_NONE   ;
end

logic        stop_pending_q ;
logic [15:0] index_q        ;
logic [15:0] index_next     ;
logic        start_fire     ;
logic        start_ok       ;
logic        start_refused  ;
logic        elem_end       ;
logic        lap_end        ;
logic        stop_by_error  ;
logic        stop_by_done   ;
logic        abort_req      ;
logic        stop_by_abort  ;
logic        stop_now       ;

assign start_fire    = (i_cmd_start) & (~i_cmd_abort) & (~busy_q)                                          ;
assign start_ok      = (start_fire) & (start_cause == CAUSE_NONE)                                          ;
assign start_refused = (start_fire) & (start_cause != CAUSE_NONE)                                          ;
assign index_next    = index_q + 16'd1                                                                     ;
assign elem_end      = (i_elem_ok) | (i_elem_err)                                                          ;
assign lap_end       = (i_elem_ok) & (index_next == count_q)                                               ;
assign stop_by_error = (i_elem_err)                                                                        ;
assign stop_by_done  = (lap_end) & (~circ)                                                                 ;
assign abort_req     = (stop_pending_q) | ((i_cmd_abort) & (busy_q))                                       ;
assign stop_by_abort = (abort_req) & ((~i_active) | (elem_end)) & (~stop_by_error) & (~stop_by_done)       ;
assign stop_now      = (busy_q) & ((stop_by_error) | (stop_by_done) | (stop_by_abort))                     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_register
    if      (!i_rstn  ) busy_q <= 1'b0 ;
    else if (start_ok ) busy_q <= 1'b1 ;
    else if (stop_now ) busy_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : stop_pending_register
    if      (!i_rstn                                               ) stop_pending_q <= 1'b0 ;
    else if (stop_now                                              ) stop_pending_q <= 1'b0 ;
    else if ((i_cmd_abort) & (busy_q) & (i_active) & (~elem_end)   ) stop_pending_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : index_register
    if      (!i_rstn                                  ) index_q <= 16'h0                       ;
    else if (start_ok                                 ) index_q <= 16'h0                       ;
    else if ((i_wr_count) & (cfg_open)                ) index_q <= 16'h0                       ;
    else if ((busy_q) & (i_elem_ok) & (lap_end) & circ) index_q <= 16'h0                       ;
    else if ((busy_q) & (i_elem_ok)                   ) index_q <= index_next                  ;
end

logic        half_hit   ;
logic        set_done   ;
logic        set_half   ;
logic        set_error  ;
logic        set_abort  ;
logic [3:0]  cause_d    ;
logic [3:0]  cause_q    ;

assign half_hit  = (i_elem_ok) & (count_q >= 16'd2) & (index_next == {1'b0, count_q[15:1]}) ;
assign set_done  = (busy_q) & (lap_end)                                                     ;
assign set_half  = (busy_q) & (half_hit)                                                    ;
assign set_error = (start_refused) | ((busy_q) & (i_elem_err))                              ;
assign set_abort = (busy_q) & (stop_by_abort)                                               ;

always_comb begin : cause_select
    if      (start_refused                  ) cause_d = start_cause                              ;
    else if (busy_q & i_elem_err & i_elem_err_wr) cause_d = CAUSE_WRITE                          ;
    else if (busy_q & i_elem_err                ) cause_d = CAUSE_READ                           ;
    else if (start_ok                           ) cause_d = CAUSE_NONE                           ;
    else                                          cause_d = cause_q                              ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cause_register
    if (!i_rstn) cause_q <= CAUSE_NONE ;
    else         cause_q <= cause_d    ;
end

logic done_q    ;
logic half_q    ;
logic error_q   ;
logic abort_q   ;
logic overrun_q ;
logic overrun_set ;

assign overrun_set = ((set_done) & (done_q) & (~i_clear_flags[0])) | ((set_half) & (half_q) & (~i_clear_flags[1])) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : done_flag
    if      (!i_rstn          ) done_q <= 1'b0 ;
    else if (set_done         ) done_q <= 1'b1 ;
    else if (i_clear_flags[0] ) done_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : half_flag
    if      (!i_rstn          ) half_q <= 1'b0 ;
    else if (set_half         ) half_q <= 1'b1 ;
    else if (i_clear_flags[1] ) half_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : error_flag
    if      (!i_rstn          ) error_q <= 1'b0 ;
    else if (set_error        ) error_q <= 1'b1 ;
    else if (i_clear_flags[2] ) error_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abort_flag
    if      (!i_rstn          ) abort_q <= 1'b0 ;
    else if (set_abort        ) abort_q <= 1'b1 ;
    else if (i_clear_flags[3] ) abort_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : overrun_flag
    if      (!i_rstn          ) overrun_q <= 1'b0 ;
    else if (overrun_set      ) overrun_q <= 1'b1 ;
    else if (i_clear_flags[4] ) overrun_q <= 1'b0 ;
end

logic [31:0] step_bytes ;

assign step_bytes     = {16'b0, index_q} << width                                                      ;
assign o_src_addr     = (src_is_mem) ? (src_q + step_bytes) : src_q                                    ;
assign o_dst_addr     = (dst_is_mem) ? (dst_q + step_bytes) : dst_q                                    ;
assign o_want         = (busy_q) & (~stop_pending_q)                                                   ;
assign o_width        = width                                                                          ;
assign o_periph       = (dir_is_periph)                                                                ;
assign o_req_id       = req_id                                                                         ;
assign o_fifo_on_read = (dir == 2'd2)                                                                  ;
assign o_busy         = (busy_q)                                                                       ;
assign o_owned        = ((busy_q) & (dir_is_periph) & (req_id_valid)) ? (NUM_REQ'(1) << req_id) : '0   ;
assign o_flags        = {overrun_q, abort_q, error_q, half_q, done_q}                                  ;
assign o_cause        = cause_q                                                                        ;
assign o_residual     = count_q - index_q                                                              ;
assign o_ctrl         = ctrl_q                                                                         ;
assign o_src          = src_q                                                                          ;
assign o_dst          = dst_q                                                                          ;
assign o_count        = count_q                                                                        ;

`ifdef SIM
always_ff @(posedge i_clk) begin : assert_index_in_buffer
    if ((i_rstn) & (index_q > count_q))
        $error("[%0t] gdma_channel: index = %0d is beyond COUNT = %0d", $time, index_q, count_q);
end

always_ff @(posedge i_clk) begin : assert_result_only_when_busy
    if ((i_rstn) & (~busy_q) & ((i_elem_ok) | (i_elem_err)) & (i_active))
        $error("[%0t] gdma_channel: an element result arrived for an idle channel", $time);
end
`endif

endmodule
