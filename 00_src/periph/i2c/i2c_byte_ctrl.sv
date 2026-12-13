/*
 * Filename    : i2c_byte_ctrl.sv
 * Module Name : i2c_byte_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : I2C byte engine: runs one command at a time on top of the bit engine.
 */

module i2c_byte_ctrl
    import i2c_pkg::* ;
(

    input  logic              i_clk          ,
    input  logic              i_rstn         ,
    input  logic              i_enable       ,
    input  logic              i_abort        ,

    input  logic              i_cmd_empty    ,
    input  logic [CMD_W -1:0] i_cmd_data      ,
    output logic              o_cmd_pop      ,

    input  logic              i_tx_empty     ,
    input  logic [7:0]        i_tx_data      ,
    output logic              o_tx_pop       ,

    input  logic              i_rx_full      ,
    output logic              o_rx_push      ,
    output logic [7:0]        o_rx_data      ,

    output logic              o_op_valid     ,
    output logic [1:0]        o_op           ,
    output logic              o_op_bit       ,
    input  logic              i_op_done      ,
    input  logic              i_rx_bit       ,
    input  logic              i_arb_lost     ,
    input  logic              i_timeout      ,
    input  logic              i_own          ,

    output logic              o_flush_queues ,
    output logic              o_done_event   ,
    output logic              o_nack_event   ,
    output logic              o_arb_event    ,
    output logic              o_timeout_event,

    output logic              o_active
);

typedef enum logic [2:0] {
    IDLE    ,
    LOAD    ,
    START   ,
    DATA    ,
    RX_PUSH ,
    ACK     ,
    STOP    ,
    FINISH
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   LOAD_st    ;
logic   START_st   ;
logic   DATA_st    ;
logic   RX_PUSH_st ;
logic   ACK_st     ;
logic   STOP_st    ;
logic   FINISH_st  ;

assign IDLE_st    = (curr_state == IDLE   ) ;
assign LOAD_st    = (curr_state == LOAD   ) ;
assign START_st   = (curr_state == START  ) ;
assign DATA_st    = (curr_state == DATA   ) ;
assign RX_PUSH_st = (curr_state == RX_PUSH) ;
assign ACK_st     = (curr_state == ACK    ) ;
assign STOP_st    = (curr_state == STOP   ) ;
assign FINISH_st  = (curr_state == FINISH ) ;

logic              head_write     ;
logic              load_ok        ;
logic [CMD_W -1:0] cmd_q          ;
logic              cmd_start      ;
logic              cmd_stop       ;
logic              cmd_write      ;
logic              cmd_read       ;
logic              cmd_has_byte   ;
logic              cmd_dropped    ;
logic              step_done      ;
logic              byte_last_bit  ;
logic              nack_answer    ;
logic              rx_push_ok     ;
logic              after_start    ;
logic              go_stop        ;
logic              drop_now       ;

assign cmd_start     = (cmd_q[CMD_START])                       ;
assign cmd_stop      = (cmd_q[CMD_STOP ])                       ;
assign cmd_write     = (cmd_q[CMD_WRITE])                       ;
assign cmd_read      = (cmd_q[CMD_READ ]) & ~(cmd_write)        ;
assign cmd_has_byte  = (cmd_write) | (cmd_read)                 ;
assign cmd_dropped   = ~(cmd_start) & ~(i_own)                  ;
assign step_done     = (i_op_done) & ~(i_arb_lost) & ~(i_timeout) ;
assign nack_answer   = (ACK_st) & (step_done) & (cmd_write) & (i_rx_bit) ;
assign rx_push_ok    = (RX_PUSH_st) & ~(i_rx_full)              ;
assign after_start   = (cmd_has_byte)                           ;
assign go_stop       = (cmd_stop)                               ;
assign drop_now      = (i_op_done) & ((i_arb_lost) | (i_timeout))  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn ) curr_state <= IDLE       ;
    else if (i_abort ) curr_state <= IDLE       ;
    else               curr_state <= next_state ;
end

always_comb begin : next_state_select
    next_state = curr_state ;
    if (drop_now) next_state = FINISH ;
    else begin
        case (curr_state)
            IDLE    : if (load_ok) next_state = LOAD ;
            LOAD    : begin
                          if      (cmd_dropped) next_state = FINISH ;
                          else if (cmd_start  ) next_state = START  ;
                          else if (cmd_has_byte) next_state = DATA  ;
                          else if (cmd_stop   ) next_state = STOP   ;
                          else                  next_state = FINISH ;
                      end
            START   : if (step_done) begin
                          if      (after_start) next_state = DATA   ;
                          else if (go_stop    ) next_state = STOP   ;
                          else                  next_state = FINISH ;
                      end
            DATA    : if (step_done & byte_last_bit) next_state = (cmd_write) ? ACK : RX_PUSH ;
            RX_PUSH : if (rx_push_ok) next_state = ACK ;
            ACK     : if (step_done) next_state = (nack_answer | go_stop) ? STOP : FINISH ;
            STOP    : if (step_done) next_state = FINISH ;
            FINISH  :                next_state = IDLE   ;
            default :                next_state = IDLE   ;
        endcase
    end
end

assign head_write = (i_cmd_data[CMD_WRITE])                                         ;
assign load_ok    = (i_enable) & ~(i_cmd_empty) & (~(head_write) | ~(i_tx_empty))   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : command_register
    if      (!i_rstn                 ) cmd_q <= '0         ;
    else if (IDLE_st & load_ok       ) cmd_q <= i_cmd_data ;
end

logic [7:0] shift_q ;

always_comb begin : bit_operation_select
    o_op_valid = 1'b0     ;
    o_op       = OP_START ;
    o_op_bit   = 1'b1     ;
    if (START_st) begin
        o_op_valid = 1'b1     ;
        o_op       = OP_START ;
    end
    else if (DATA_st) begin
        o_op_valid = 1'b1                         ;
        o_op       = (cmd_write) ? OP_WRITE : OP_READ ;
        o_op_bit   = (cmd_write) ? shift_q[7] : 1'b1  ;
    end
    else if (ACK_st) begin
        o_op_valid = 1'b1                         ;
        o_op       = (cmd_write) ? OP_READ : OP_WRITE ;
        o_op_bit   = (cmd_write) ? 1'b1 : cmd_q[CMD_NACK] ;
    end
    else if (STOP_st) begin
        o_op_valid = 1'b1    ;
        o_op       = OP_STOP ;
    end
end

logic [2:0] bit_count_q ;
logic       data_shift  ;

assign data_shift    = (DATA_st) & (step_done)       ;
assign byte_last_bit = (bit_count_q == 3'd7)         ;

always_ff @(posedge i_clk, negedge i_rstn) begin : shift_register
    if      (!i_rstn                      ) shift_q <= 8'h0                       ;
    else if (IDLE_st & load_ok            ) shift_q <= i_tx_data                  ;
    else if (data_shift & cmd_write       ) shift_q <= {shift_q[6:0], 1'b0}       ;
    else if (data_shift                   ) shift_q <= {shift_q[6:0], i_rx_bit}   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bit_count_register
    if      (!i_rstn   ) bit_count_q <= 3'd0                ;
    else if (LOAD_st   ) bit_count_q <= 3'd0                ;
    else if (data_shift) bit_count_q <= bit_count_q + 3'd1  ;
end

logic arb_now ;

assign arb_now         = (i_arb_lost) & (i_op_done)                ;
assign o_nack_event    = (nack_answer)                             ;
assign o_arb_event     = (arb_now)                                 ;
assign o_timeout_event = (i_timeout) & (i_op_done)                 ;
assign o_flush_queues  = (nack_answer) | (drop_now)                ;
assign o_done_event    = (FINISH_st) & (i_cmd_empty)               ;

assign o_cmd_pop = (IDLE_st) & (load_ok)                           ;
assign o_tx_pop  = (IDLE_st) & (load_ok) & (head_write)            ;
assign o_rx_push = (rx_push_ok)                                    ;
assign o_rx_data = (shift_q)                                       ;
assign o_active  = ~(IDLE_st)                                      ;

endmodule
