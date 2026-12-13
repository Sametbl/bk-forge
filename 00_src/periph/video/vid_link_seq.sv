/*
 * Filename    : vid_link_seq.sv
 * Module Name : vid_link_seq
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Receive sequencer of the video link: request, wait, header, payload, checks, retries, recovery.
 */

module vid_link_seq
    import vid_pkg::*;
#(
    parameter int unsigned BURST_BYTES = 2048
)(

    input  logic         i_clk            ,
    input  logic         i_rstn           ,

    input  logic         i_enable         ,
    input  logic         i_start          ,
    input  logic         i_abort          ,
    input  logic         i_auto           ,
    input  logic [2:0]   i_retry_max      ,
    input  logic [31:0]  i_timeout        ,
    input  logic [31:0]  i_expect_len     ,
    input  logic [31:0]  i_req_id         ,
    input  logic [15:0]  i_req_x          ,
    input  logic [15:0]  i_req_y          ,
    input  logic [15:0]  i_req_w          ,
    input  logic [15:0]  i_req_h          ,
    input  logic [7:0]   i_req_format     ,
    input  logic [1:0]   i_req_mode       ,
    input  logic [15:0]  i_req_tag        ,
    input  logic         i_data_ready     ,
    input  logic         i_room           ,
    input  logic         i_fifo_empty     ,

    output logic         o_txn_start      ,
    output logic         o_txn_abort      ,
    output logic [5:0]   o_txn_head_count ,
    output logic [2:0]   o_txn_dummy      ,
    output logic [23:0]  o_txn_data_count ,
    input  logic         i_txn_done       ,
    input  logic [5:0]   i_head_index     ,
    output logic [7:0]   o_head_byte      ,
    output logic [3:0]   o_head_tag       ,
    input  logic         i_head_take      ,
    input  logic         i_rx_valid       ,
    input  logic [7:0]   i_rx_byte        ,
    input  logic [23:0]  i_rx_index       ,
    output logic         o_rx_ready       ,

    output logic         o_pay_valid      ,
    output logic [7:0]   o_pay_byte       ,
    output logic         o_pay_first      ,
    output logic         o_pay_last       ,
    output logic         o_pay_ok         ,
    output logic         o_pay_term       ,
    input  logic         i_pay_ready      ,
    output logic [17:0]  o_row_bytes      ,

    output logic         o_busy           ,
    output logic [3:0]   o_state          ,
    output logic [31:0]  o_frame_id       ,
    output logic [31:0]  o_hdr_frame_id   ,
    output logic [15:0]  o_hdr_x          ,
    output logic [15:0]  o_hdr_y          ,
    output logic [15:0]  o_hdr_w          ,
    output logic [15:0]  o_hdr_h          ,
    output logic         o_pay_crc_ok     ,
    output logic         o_hdr_ok         ,
    output logic         o_len_ok         ,
    output logic         o_id_ok          ,
    output logic [3:0]   o_result         ,
    output logic [7:0]   o_retries        ,

    output logic         o_end            ,
    output logic [3:0]   o_cause
);

localparam int unsigned SETTLE_CLKS = 24   ;
localparam int unsigned HDR_TRIES   = 3    ;

typedef enum logic [3:0] {
    S_IDLE    ,
    S_LAUNCH  ,
    S_RUN     ,
    S_SETTLE  ,
    S_WAIT    ,
    S_EVAL    ,
    S_PAYWAIT ,
    S_TERM    ,
    S_END
} state_t ;

state_t curr_state ;
state_t next_state ;
kind_t  kind_q     ;
cause_t cause_q    ;
logic   IDLE_st    ;
logic   LAUNCH_st  ;
logic   RUN_st     ;
logic   SETTLE_st  ;
logic   WAIT_st    ;
logic   EVAL_st    ;
logic   PAYWAIT_st ;
logic   TERM_st    ;
logic   END_st     ;

assign IDLE_st    = (curr_state == S_IDLE   ) ;
assign LAUNCH_st  = (curr_state == S_LAUNCH ) ;
assign RUN_st     = (curr_state == S_RUN    ) ;
assign SETTLE_st  = (curr_state == S_SETTLE ) ;
assign WAIT_st    = (curr_state == S_WAIT   ) ;
assign EVAL_st    = (curr_state == S_EVAL   ) ;
assign PAYWAIT_st = (curr_state == S_PAYWAIT) ;
assign TERM_st    = (curr_state == S_TERM   ) ;
assign END_st     = (curr_state == S_END    ) ;

logic        start_q    ;
logic        begin_now  ;
logic        abort_q    ;
logic [31:0] req_id_q   ;
logic [15:0] req_x_q    ;
logic [15:0] req_y_q    ;
logic [15:0] req_w_q    ;
logic [15:0] req_h_q    ;
logic [1:0]  req_mode_q ;
logic [15:0] req_tag_q  ;
logic [15:0][7:0] req_body ;

assign begin_now = (IDLE_st) & (i_enable) & ((start_q) | (i_auto)) & (i_fifo_empty) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : start_register
    if      (!i_rstn  ) start_q <= 1'b0 ;
    else if (begin_now) start_q <= 1'b0 ;
    else if (i_abort  ) start_q <= 1'b0 ;
    else if ((i_start) & (i_enable)) start_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abort_register
    if      (!i_rstn                                  ) abort_q <= 1'b0 ;
    else if (IDLE_st                                  ) abort_q <= 1'b0 ;
    else if ((i_abort) & ~(END_st)                    ) abort_q <= 1'b1 ;
end

vid_link_req u_req (
    .i_clk       (i_clk        ),
    .i_rstn      (i_rstn       ),
    .i_load      (begin_now    ),
    .i_id        (i_req_id     ),
    .i_x         (i_req_x      ),
    .i_y         (i_req_y      ),
    .i_w         (i_req_w      ),
    .i_h         (i_req_h      ),
    .i_format    (i_req_format ),
    .i_mode      (i_req_mode   ),
    .i_tag       (i_req_tag    ),
    .o_id        (req_id_q     ),
    .o_x         (req_x_q      ),
    .o_y         (req_y_q      ),
    .o_w         (req_w_q      ),
    .o_h         (req_h_q      ),
    .o_mode      (req_mode_q   ),
    .o_tag       (req_tag_q    ),
    .o_body      (req_body     )
);

logic [31:0] hdr_frame_id ;
logic [15:0] hdr_x        ;
logic [15:0] hdr_y        ;
logic [15:0] hdr_w        ;
logic [15:0] hdr_h        ;
logic [7:0]  hdr_result   ;
logic [15:0] hdr_sequence ;
logic [31:0] hdr_length   ;
logic [31:0] hdr_pay_crc  ;
logic        header_bad   ;
logic        result_stale ;
logic        result_other ;
logic        id_bad       ;
logic        len_bad      ;
logic [2:0]  hdr_tries_q  ;
logic [2:0]  pay_tries_q  ;
logic        eval_retry   ;
logic        eval_hdr_err ;
logic        eval_result  ;
logic        eval_resp_err ;
logic        eval_good    ;

assign eval_retry    = (EVAL_st) & (header_bad) & (hdr_tries_q < 3'(HDR_TRIES))                       ;
assign eval_hdr_err  = (EVAL_st) & (header_bad) & ~(eval_retry)                                       ;
assign eval_result   = (EVAL_st) & ~(header_bad) & ((result_stale) | (result_other))                  ;
assign eval_resp_err = (EVAL_st) & ~(header_bad) & ~(result_stale) & ~(result_other) & ((id_bad) | (len_bad)) ;
assign eval_good     = (EVAL_st) & ~(header_bad) & ~(result_stale) & ~(result_other) & ~(id_bad) & ~(len_bad) ;

logic [31:0] timer_q      ;
logic        timed_out    ;
logic        settle_end   ;
logic [31:0] offset_q     ;
logic [23:0] burst_q      ;
logic [31:0] remaining    ;
logic [23:0] burst_next   ;
logic        last_burst   ;
logic        pay_ok_q     ;
logic        stream_open_q ;
logic        pay_take     ;
logic        term_take    ;
logic        run_done     ;
logic        pay_done     ;
logic        crc_fail     ;
logic        crc_retry    ;

assign timed_out  = (WAIT_st) & (i_timeout != 32'h0) & (timer_q >= i_timeout) & ~(i_data_ready) & ~(abort_q) ;
assign settle_end = (SETTLE_st) & (timer_q >= 32'(SETTLE_CLKS))                     ;
assign remaining  = hdr_length - offset_q                                           ;
assign burst_next = (remaining > 32'(BURST_BYTES)) ? 24'(BURST_BYTES) : remaining[23:0] ;
assign last_burst = ((offset_q + {8'h0, burst_q}) == hdr_length)                    ;
assign run_done   = (RUN_st) & (i_txn_done)                                         ;
assign pay_done   = (run_done) & (kind_q == K_PAY) & (last_burst)                   ;
assign crc_fail   = (pay_done) & ~(pay_ok_q) & (pay_tries_q >= i_retry_max)         ;
assign crc_retry  = (pay_done) & ~(pay_ok_q) & (pay_tries_q <  i_retry_max)         ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= S_IDLE     ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    next_state = curr_state ;
    case (curr_state)
        S_IDLE    : if (begin_now) next_state = S_LAUNCH ;
        S_LAUNCH  : next_state = S_RUN ;
        S_RUN     : begin
            if (run_done) begin
                if      (abort_q                                   ) next_state = (kind_q == K_ABT) ? S_END : S_TERM ;
                else if (kind_q == K_REQ                           ) next_state = S_SETTLE  ;
                else if (kind_q == K_HDR                           ) next_state = S_EVAL    ;
                else if (kind_q == K_ABT                           ) next_state = S_END     ;
                else if ((pay_done) & ~(crc_retry)                 ) next_state = S_END     ;
                else                                                 next_state = S_PAYWAIT ;
            end
        end
        S_SETTLE  : begin
            if      (abort_q   ) next_state = S_TERM ;
            else if (settle_end) next_state = S_WAIT ;
        end
        S_WAIT    : begin
            if      (abort_q    ) next_state = S_TERM   ;
            else if (i_data_ready) next_state = S_LAUNCH ;
            else if (timed_out  ) next_state = S_LAUNCH ;
        end
        S_EVAL    : begin
            if      (abort_q                              ) next_state = S_TERM   ;
            else if ((eval_retry) | (eval_hdr_err) | (eval_resp_err)) next_state = S_LAUNCH ;
            else if (eval_result                          ) next_state = S_END    ;
            else                                            next_state = S_PAYWAIT ;
        end
        S_PAYWAIT : begin
            if      (abort_q) next_state = S_TERM   ;
            else if (i_room ) next_state = S_LAUNCH ;
        end
        S_TERM    : if ((~stream_open_q) | (term_take)) next_state = S_LAUNCH ;
        S_END     : next_state = S_IDLE ;
        default   : next_state = S_IDLE ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : kind_register
    if      (!i_rstn                                 ) kind_q <= K_REQ ;
    else if (begin_now                               ) kind_q <= K_REQ ;
    else if ((WAIT_st) & (i_data_ready) & ~(abort_q) ) kind_q <= K_HDR ;
    else if ((timed_out) | (eval_hdr_err) | (eval_resp_err)) kind_q <= K_ABT ;
    else if (eval_retry                              ) kind_q <= K_HDR ;
    else if (eval_good                               ) kind_q <= K_PAY ;
    else if ((PAYWAIT_st) & (i_room) & ~(abort_q)    ) kind_q <= K_PAY ;
    else if ((TERM_st) & (next_state == S_LAUNCH)    ) kind_q <= K_ABT ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cause_register
    if      (!i_rstn                      ) cause_q <= C_GOOD    ;
    else if (begin_now                    ) cause_q <= C_GOOD    ;
    else if (abort_q                      ) cause_q <= C_ABORTED ;
    else if (timed_out                    ) cause_q <= C_TIMEOUT ;
    else if (eval_hdr_err                 ) cause_q <= C_HDR     ;
    else if ((eval_result) & (result_stale)) cause_q <= C_STALE  ;
    else if (eval_result                  ) cause_q <= C_FPGA    ;
    else if ((eval_resp_err) & (id_bad)   ) cause_q <= C_ID      ;
    else if (eval_resp_err                ) cause_q <= C_LEN     ;
    else if (crc_fail                     ) cause_q <= C_CRC     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timer_register
    if      (!i_rstn                    ) timer_q <= 32'h0              ;
    else if (~((SETTLE_st) | (WAIT_st)) ) timer_q <= 32'h0              ;
    else if (settle_end                 ) timer_q <= 32'h0              ;
    else                                  timer_q <= timer_q + 32'h1    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tries_register
    if (!i_rstn) begin
        hdr_tries_q <= 3'd0 ;
        pay_tries_q <= 3'd0 ;
    end
    else if (begin_now) begin
        hdr_tries_q <= 3'd0 ;
        pay_tries_q <= 3'd0 ;
    end
    else begin
        if (eval_retry) hdr_tries_q <= hdr_tries_q + 3'd1 ;
        if (crc_retry) pay_tries_q <= pay_tries_q + 3'd1 ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : offset_register
    if      (!i_rstn                                          ) offset_q <= 32'h0                        ;
    else if ((EVAL_st) | (begin_now)                          ) offset_q <= 32'h0                        ;
    else if (pay_done                                         ) offset_q <= 32'h0                        ;
    else if ((run_done) & (kind_q == K_PAY)                   ) offset_q <= offset_q + {8'h0, burst_q}   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : burst_register
    if      (!i_rstn                                  ) burst_q <= 24'h0        ;
    else if ((PAYWAIT_st) & (i_room)                  ) burst_q <= burst_next   ;
end

logic        is_req    ;
logic        is_hdr    ;
logic        is_pay    ;
logic [31:0] req_crc   ;

assign is_req = (kind_q == K_REQ) ;
assign is_hdr = (kind_q == K_HDR) ;
assign is_pay = (kind_q == K_PAY) ;

assign o_txn_start = (LAUNCH_st)                                         ;
assign o_txn_abort = (RUN_st) & (abort_q) & (kind_q != K_ABT)            ;

vid_link_head u_head (
    .i_kind        (kind_q           ),
    .i_burst       (burst_q          ),
    .i_offset      (offset_q[23:0]   ),
    .i_head_index  (i_head_index     ),
    .i_req_body    (req_body         ),
    .i_req_crc     (req_crc          ),
    .o_head_count  (o_txn_head_count ),
    .o_dummy_count (o_txn_dummy      ),
    .o_data_count  (o_txn_data_count ),
    .o_head_byte   (o_head_byte      ),
    .o_head_tag    (o_head_tag       )
);

logic        crc_init    ;
logic        crc_valid   ;
logic [7:0]  crc_byte    ;
logic [31:0] crc_value   ;
logic [31:0] crc_next    ;
logic        rx_take     ;
logic        hdr_take    ;
logic        req_arg_take ;

assign rx_take      = (i_rx_valid) & (o_rx_ready)                                                       ;
assign hdr_take     = (rx_take) & (is_hdr)                                                              ;
assign req_arg_take = (i_head_take) & (is_req) & (i_head_index != 6'd0) & (i_head_index <= 6'd16)       ;
assign crc_init     = (LAUNCH_st) & ~((is_pay) & (offset_q != 32'h0))                                   ;
assign crc_valid    = (req_arg_take) | ((hdr_take) & (i_rx_index < 24'd28)) | ((rx_take) & (is_pay))     ;
assign crc_byte     = (is_req) ? o_head_byte : i_rx_byte                                                ;
assign req_crc      = crc_value                                                                         ;

vid_crc32 u_crc (
    .i_clk       (i_clk      ),
    .i_rstn      (i_rstn     ),
    .i_init      (crc_init   ),
    .i_valid     (crc_valid  ),
    .i_byte      (crc_byte   ),
    .o_crc       (crc_value  ),
    .o_crc_next  (crc_next   )
);

vid_hdr u_hdr (
    .i_clk          (i_clk          ),
    .i_rstn         (i_rstn         ),
    .i_take         (hdr_take       ),
    .i_index        (i_rx_index[4:0]),
    .i_byte         (i_rx_byte      ),
    .i_crc          (crc_value      ),
    .i_req_id       (req_id_q       ),
    .i_req_x        (req_x_q        ),
    .i_req_y        (req_y_q        ),
    .i_req_w        (req_w_q        ),
    .i_req_h        (req_h_q        ),
    .i_req_mode     (req_mode_q     ),
    .i_req_tag      (req_tag_q      ),
    .i_expect_len   (i_expect_len   ),
    .o_frame_id     (hdr_frame_id   ),
    .o_x            (hdr_x          ),
    .o_y            (hdr_y          ),
    .o_width        (hdr_w          ),
    .o_height       (hdr_h          ),
    .o_format       (               ),
    .o_result       (hdr_result     ),
    .o_sequence     (hdr_sequence   ),
    .o_length       (hdr_length     ),
    .o_pay_crc      (hdr_pay_crc    ),
    .o_header_bad   (header_bad     ),
    .o_result_stale (result_stale   ),
    .o_result_other (result_other   ),
    .o_id_bad       (id_bad         ),
    .o_len_bad      (len_bad        )
);

logic [31:0] byte_number ;
logic        byte_first  ;
logic        byte_last   ;
logic        last_ok     ;

assign byte_number  = offset_q + {8'h0, i_rx_index}                                         ;
assign byte_first   = (byte_number == 32'h0)                                                ;
assign byte_last    = ((byte_number + 32'h1) == hdr_length)                                 ;
assign last_ok      = (crc_next == hdr_pay_crc)                                             ;
assign o_pay_valid  = (RUN_st) & (is_pay) & ~(abort_q) & (i_rx_valid)                       ;
assign o_pay_byte   = i_rx_byte                                                             ;
assign o_pay_first  = (byte_first)                                                          ;
assign o_pay_last   = (byte_last)                                                           ;
assign o_pay_ok     = (last_ok)                                                             ;
assign o_pay_term   = (TERM_st) & (stream_open_q)                                           ;
assign o_rx_ready   = (is_pay) ? ((i_pay_ready) & ~(abort_q)) : 1'b1                        ;
assign pay_take     = (o_pay_valid) & (i_pay_ready)                                         ;
assign term_take    = (o_pay_term) & (i_pay_ready)                                          ;
assign o_row_bytes  = {1'b0, hdr_w, 1'b0}                                                   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : stream_open_register
    if      (!i_rstn                          ) stream_open_q <= 1'b0 ;
    else if (term_take                        ) stream_open_q <= 1'b0 ;
    else if ((pay_take) & (byte_last)         ) stream_open_q <= 1'b0 ;
    else if ((pay_take) & (byte_first)        ) stream_open_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pay_ok_register
    if      (!i_rstn                          ) pay_ok_q <= 1'b0   ;
    else if (begin_now                        ) pay_ok_q <= 1'b0   ;
    else if ((pay_take) & (byte_last)         ) pay_ok_q <= last_ok ;
end

logic [31:0] frame_id_q ;
logic        hdr_ok_q   ;
logic        len_ok_q   ;
logic        id_ok_q    ;

assign o_busy         = ~(IDLE_st)                                         ;
assign o_state        = 4'(curr_state)                                     ;
assign o_frame_id     = frame_id_q                                         ;
assign o_hdr_frame_id = hdr_frame_id                                       ;
assign o_hdr_x        = hdr_x                                              ;
assign o_hdr_y        = hdr_y                                              ;
assign o_hdr_w        = hdr_w                                              ;
assign o_hdr_h        = hdr_h                                              ;
assign o_pay_crc_ok   = pay_ok_q                                           ;
assign o_hdr_ok       = hdr_ok_q                                           ;
assign o_len_ok       = len_ok_q                                           ;
assign o_id_ok        = id_ok_q                                            ;
assign o_result       = hdr_result[3:0]                                    ;
assign o_retries      = {2'b00, hdr_tries_q, pay_tries_q}                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : frame_id_register
    if      (!i_rstn                          ) frame_id_q <= 32'h0        ;
    else if ((END_st) & (cause_q == C_GOOD)   ) frame_id_q <= hdr_frame_id ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : check_flag_register
    if (!i_rstn) begin
        hdr_ok_q <= 1'b0 ;
        len_ok_q <= 1'b0 ;
        id_ok_q  <= 1'b0 ;
    end
    else if (begin_now) begin
        hdr_ok_q <= 1'b0 ;
        len_ok_q <= 1'b0 ;
        id_ok_q  <= 1'b0 ;
    end
    else if (EVAL_st) begin
        hdr_ok_q <= ~(header_bad)  ;
        len_ok_q <= ~(len_bad)     ;
        id_ok_q  <= ~(id_bad)      ;
    end
end

assign o_end   = (END_st)  ;
assign o_cause = cause_q   ;

endmodule
