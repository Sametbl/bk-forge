/*
 * Filename    : vid_txn.sv
 * Module Name : vid_txn
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One chip-select transaction on a QSPI stream port: head bytes, dummy bytes, then data out or data in.
 */

module vid_txn (

    input  logic         i_clk            ,
    input  logic         i_rstn           ,

    input  logic         i_start          ,
    input  logic         i_abort          ,
    input  logic [5:0]   i_head_count     ,
    input  logic [2:0]   i_dummy_count    ,
    input  logic [23:0]  i_data_count     ,
    input  logic         i_data_write     ,
    output logic         o_busy           ,
    output logic         o_done           ,

    output logic [5:0]   o_head_index     ,
    input  logic [7:0]   i_head_byte      ,
    input  logic [3:0]   i_head_tag       ,
    output logic         o_head_take      ,

    input  logic         i_tx_valid       ,
    input  logic [7:0]   i_tx_byte        ,
    output logic         o_tx_ready       ,

    output logic         o_rx_valid       ,
    output logic [7:0]   o_rx_byte        ,
    output logic [23:0]  o_rx_index       ,
    input  logic         i_rx_ready       ,

    output logic         o_q_cs_on        ,
    output logic         o_q_flush        ,
    output logic         o_q_tx_valid     ,
    output logic [7:0]   o_q_tx_byte      ,
    output logic [3:0]   o_q_tx_tag       ,
    input  logic         i_q_tx_ready     ,
    input  logic         i_q_rx_valid     ,
    input  logic [7:0]   i_q_rx_byte      ,
    output logic         o_q_rx_ready     ,
    input  logic         i_q_idle
);

localparam logic [3:0] TAG_DUMMY  = 4'hE ;
localparam logic [3:0] TAG_WRITE  = 4'h2 ;
localparam logic [3:0] TAG_READ   = 4'h6 ;

logic [5:0]  head_count_q  ;
logic [2:0]  dummy_count_q ;
logic [23:0] data_count_q  ;
logic        data_write_q  ;
logic [24:0] sent_q        ;
logic [24:0] head_end      ;
logic [24:0] dummy_end     ;
logic [24:0] all_end       ;

assign head_end  = {19'h0, head_count_q}                   ;
assign dummy_end = head_end + {22'h0, dummy_count_q}       ;
assign all_end   = dummy_end + {1'b0, data_count_q}        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_register
    if (!i_rstn) begin
        head_count_q  <= 6'd0       ;
        dummy_count_q <= 3'd0       ;
        data_count_q  <= 24'd0      ;
        data_write_q  <= 1'b0       ;
    end
    else if (i_start & ~o_busy) begin
        head_count_q  <= i_head_count   ;
        dummy_count_q <= i_dummy_count  ;
        data_count_q  <= i_data_count   ;
        data_write_q  <= i_data_write   ;
    end
end

typedef enum logic [2:0] {
    IDLE   ,
    PUSH   ,
    FINISH ,
    ABORT  ,
    CS_OFF
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   PUSH_st    ;
logic   FINISH_st  ;
logic   ABORT_st   ;
logic   CS_OFF_st  ;

logic        all_pushed  ;
logic        rx_complete ;
logic        start_now   ;
logic        abort_now   ;
logic        quiet_end   ;
logic        gap_end     ;
logic [1:0]  gap_q       ;
logic [1:0]  quiet_q     ;

assign IDLE_st     = (curr_state == IDLE  ) ;
assign PUSH_st     = (curr_state == PUSH  ) ;
assign FINISH_st   = (curr_state == FINISH) ;
assign ABORT_st    = (curr_state == ABORT ) ;
assign CS_OFF_st   = (curr_state == CS_OFF) ;
assign all_pushed  = (sent_q == all_end)                                                  ;
assign start_now   = (i_start) & (IDLE_st)                                                ;
assign abort_now   = (i_abort) & ((PUSH_st) | (FINISH_st))                                ;
assign quiet_end   = (ABORT_st) & (quiet_q == 2'd3)                                       ;
assign gap_end     = (CS_OFF_st) & (gap_q == 2'd0)                                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    next_state = curr_state ;
    case (curr_state)
        IDLE    : if (start_now) next_state = PUSH ;
        PUSH    : begin
            if      (abort_now ) next_state = ABORT  ;
            else if (all_pushed) next_state = FINISH ;
        end
        FINISH  : begin
            if      (abort_now                         ) next_state = ABORT  ;
            else if ((rx_complete) & (i_q_idle)        ) next_state = CS_OFF ;
        end
        ABORT   : if (quiet_end) next_state = CS_OFF ;
        CS_OFF  : if (gap_end  ) next_state = IDLE   ;
        default : next_state = IDLE ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : gap_counter
    if      (!i_rstn                                  ) gap_q <= 2'd1        ;
    else if (~CS_OFF_st                               ) gap_q <= 2'd1        ;
    else if (gap_q != 2'd0                            ) gap_q <= gap_q - 2'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : quiet_counter
    if      (!i_rstn                  ) quiet_q <= 2'd0         ;
    else if (~ABORT_st | ~i_q_idle    ) quiet_q <= 2'd0         ;
    else if (quiet_q != 2'd3          ) quiet_q <= quiet_q + 2'd1 ;
end

assign o_busy = ~(IDLE_st)   ;
assign o_done = (gap_end)    ;

logic        in_head    ;
logic        in_dummy   ;
logic        in_data    ;
logic        push_valid ;
logic        push_take  ;

assign in_head    = (sent_q < head_end)                                                  ;
assign in_dummy   = ~(in_head) & (sent_q < dummy_end)                                    ;
assign in_data    = ~(in_head) & ~(in_dummy) & ~(all_pushed)                             ;
assign push_valid = (PUSH_st) & ~(all_pushed) & ((in_head) | (in_dummy) | ((in_data) & ((~data_write_q) | (i_tx_valid)))) ;
assign push_take  = (push_valid) & (i_q_tx_ready)                                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sent_counter
    if      (!i_rstn   ) sent_q <= 25'd0           ;
    else if (start_now ) sent_q <= 25'd0           ;
    else if (push_take ) sent_q <= sent_q + 25'd1  ;
end

assign o_head_index = sent_q[5:0]                                                         ;
assign o_head_take  = (push_take) & (in_head)                                             ;
assign o_tx_ready   = (PUSH_st) & (in_data) & (data_write_q) & (i_q_tx_ready)             ;

logic [23:0] rx_count_q ;
logic        rx_open    ;
logic        rx_take    ;

assign rx_open     = (PUSH_st) | (FINISH_st)                           ;
assign o_rx_valid  = (rx_open) & (i_q_rx_valid)                        ;
assign o_q_rx_ready = (rx_open) & (i_rx_ready)                         ;
assign rx_take     = (o_rx_valid) & (i_rx_ready)                       ;
assign rx_complete = (data_write_q) | (rx_count_q == data_count_q)     ;
assign o_rx_byte   = i_q_rx_byte                                       ;
assign o_rx_index  = rx_count_q                                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rx_counter
    if      (!i_rstn  ) rx_count_q <= 24'd0               ;
    else if (start_now) rx_count_q <= 24'd0               ;
    else if (rx_take  ) rx_count_q <= rx_count_q + 24'd1  ;
end

assign o_q_cs_on    = (PUSH_st) | (FINISH_st)                                             ;
assign o_q_flush    = (ABORT_st)                                                          ;
assign o_q_tx_valid = (push_valid)                                                        ;
assign o_q_tx_byte  = (in_head) ? i_head_byte : ((in_dummy) ? 8'h00 : ((data_write_q) ? i_tx_byte : 8'h00)) ;
assign o_q_tx_tag   = (in_head) ? i_head_tag  : ((in_dummy) ? TAG_DUMMY : ((data_write_q) ? TAG_WRITE : TAG_READ)) ;

endmodule
