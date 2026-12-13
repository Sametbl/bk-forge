/*
 * Filename    : uart_tx.sv
 * Module Name : uart_tx
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : UART transmitter, one clock domain, paced by the oversample tick.
 */

`include "global_defines.svh"
import uart_pkg::*;

module uart_tx #(
    parameter string LOG_NAME = ""
)(

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,

    input  logic                        i_sample_tick  ,
    input  uart_cfg_t                   i_cfg          ,
    input  logic                        i_cts          ,

    input  logic                        i_tx_valid     ,
    input  logic [UART_DATA_W -1:0]     i_tx_data      ,
    output logic                        o_tx_pop       ,

    output logic                        o_tx           ,
    output logic                        o_busy         ,
    output logic                        o_char_end     ,
    output logic                        o_tx_done
);

typedef enum logic [2:0] {
    IDLE   = 3'd0 ,
    START  = 3'd1 ,
    DATA   = 3'd2 ,
    PARITY = 3'd3 ,
    STOP1  = 3'd4 ,
    STOP2  = 3'd5
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   START_st   ;
logic   DATA_st    ;
logic   PARITY_st  ;
logic   STOP1_st   ;
logic   STOP2_st   ;

logic bit_edge  ;
logic last_data ;
logic start_ok  ;
logic pen_q     ;
logic stp2_q    ;

assign IDLE_st   = (curr_state == IDLE  ) ;
assign START_st  = (curr_state == START ) ;
assign DATA_st   = (curr_state == DATA  ) ;
assign PARITY_st = (curr_state == PARITY) ;
assign STOP1_st  = (curr_state == STOP1 ) ;
assign STOP2_st  = (curr_state == STOP2 ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if (!i_rstn) curr_state <= IDLE       ;
    else         curr_state <= next_state ;
end

always_comb begin : next_state_logic
    if      (!i_cfg.uarten ) next_state = IDLE       ;
    else if (!i_sample_tick) next_state = curr_state ;
    else begin
        case (curr_state)
            IDLE    : if      (start_ok            ) next_state = START      ;
                      else                           next_state = IDLE       ;

            START   : if      (bit_edge            ) next_state = DATA       ;
                      else                           next_state = START      ;

            DATA    : if      (bit_edge & last_data) next_state = (pen_q) ? PARITY : STOP1 ;
                      else                           next_state = DATA       ;

            PARITY  : if      (bit_edge            ) next_state = STOP1      ;
                      else                           next_state = PARITY     ;

            STOP1   : if      (bit_edge & stp2_q   ) next_state = STOP2      ;
                      else if (bit_edge & start_ok ) next_state = START      ;
                      else if (bit_edge            ) next_state = IDLE       ;
                      else                           next_state = STOP1      ;

            STOP2   : if      (bit_edge & start_ok ) next_state = START      ;
                      else if (bit_edge            ) next_state = IDLE       ;
                      else                           next_state = STOP2      ;

            default :                                next_state = IDLE       ;
        endcase
    end
end

logic [4:0] os_cnt    ;
logic [4:0] os_max    ;
logic [3:0] bit_cnt   ;
logic [3:0] wlen_q    ;
logic       over8_q   ;
logic       load_char ;
logic       shift_bit ;

assign os_max    = (over8_q) ? 5'd7 : 5'd15                       ;
assign bit_edge  = (i_sample_tick) & (os_cnt == os_max)           ;
assign last_data = (bit_cnt == (wlen_q - 4'd1))                   ;
assign shift_bit = (bit_edge) & (DATA_st) & ~(last_data)          ;

always_ff @(posedge i_clk, negedge i_rstn) begin : os_cnt_register
    if      (!i_rstn                ) os_cnt <= 5'd0          ;
    else if (!i_cfg.uarten          ) os_cnt <= 5'd0          ;
    else if (!i_sample_tick         ) os_cnt <= os_cnt        ;
    else if (load_char | IDLE_st    ) os_cnt <= 5'd0          ;
    else if (bit_edge               ) os_cnt <= 5'd0          ;
    else                              os_cnt <= os_cnt + 5'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bit_cnt_register
    if      (!i_rstn                ) bit_cnt <= 4'd0           ;
    else if (!i_cfg.uarten          ) bit_cnt <= 4'd0           ;
    else if (load_char              ) bit_cnt <= 4'd0           ;
    else if (START_st & bit_edge    ) bit_cnt <= 4'd0           ;
    else if (shift_bit              ) bit_cnt <= bit_cnt + 4'd1 ;
end

logic                    at_last_stop ;
logic [UART_DATA_W -1:0] load_data    ;
logic                    cts_allow    ;

assign cts_allow    = ~(i_cfg.ctsen) | (i_cts)                                                           ;
assign start_ok     = (i_cfg.uarten) & (i_cfg.txe) & (i_tx_valid) & ~(i_cfg.brk) & (cts_allow)           ;
assign at_last_stop = (bit_edge) & ((STOP1_st & ~stp2_q) | (STOP2_st))                                   ;
assign load_char    = (start_ok) & ((i_sample_tick & IDLE_st) | (at_last_stop))                          ;
assign load_data    = (i_tx_data) & (9'h1FF >> (4'd9 - i_cfg.wlen))                                      ;

logic [UART_DATA_W -1:0] shift      ;
logic                    parity_q   ;
logic                    parity_bit ;

assign parity_bit = (i_cfg.sps) ? ~(i_cfg.eps) : ((i_cfg.eps) ? ^(load_data) : ~(^(load_data))) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : shift_register
    if      (!i_rstn  ) shift <= '0                                ;
    else if (load_char) shift <= load_data                         ;
    else if (shift_bit) shift <= {1'b0, shift[UART_DATA_W -1:1]}   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : framing_register
    if (!i_rstn) begin
        wlen_q   <= 4'd8        ;
        pen_q    <= 1'b0        ;
        stp2_q   <= 1'b0        ;
        over8_q  <= 1'b0        ;
        parity_q <= 1'b0        ;
    end
    else if (load_char) begin
        wlen_q   <= i_cfg.wlen  ;
        pen_q    <= i_cfg.pen   ;
        stp2_q   <= i_cfg.stp2  ;
        over8_q  <= i_cfg.over8 ;
        parity_q <= parity_bit  ;
    end
end

logic idle_line ;

assign idle_line = ~(i_cfg.uarten & i_cfg.brk) ;
assign o_busy    = ~(IDLE_st)                  ;
assign o_char_end = (at_last_stop)             ;

always_comb begin : line_mux
    case (curr_state)
        START   : o_tx = 1'b0      ;
        DATA    : o_tx = shift[0]  ;
        PARITY  : o_tx = parity_q  ;
        STOP1   ,
        STOP2   : o_tx = 1'b1      ;
        default : o_tx = idle_line ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_pop_register
    if      (!i_rstn      ) o_tx_pop <= 1'b0      ;
    else if (!i_cfg.uarten) o_tx_pop <= 1'b0      ;
    else                    o_tx_pop <= load_char ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_done_register
    if      (!i_rstn      ) o_tx_done <= 1'b0                        ;
    else if (!i_cfg.uarten) o_tx_done <= 1'b0                        ;
    else                    o_tx_done <= (at_last_stop) & ~(start_ok) ;
end

`ifdef SIM
int uart_sim_log_fd ;

initial begin : sim_log_open
    uart_sim_log_fd = 0 ;
    if (LOG_NAME != "") begin
        uart_sim_log_fd = $fopen(LOG_NAME, "w") ;
        if (uart_sim_log_fd == 0) $display("[UART] cannot open %s for writing - terminal echo only", LOG_NAME) ;
    end
end

always @(posedge i_clk) begin : sim_log_write
    if (i_rstn && load_char && (LOG_NAME != "")) begin
        $write("%c", load_data[7:0]) ;
        if (uart_sim_log_fd != 0) begin
            $fwrite(uart_sim_log_fd, "%c", load_data[7:0]) ;
            $fflush(uart_sim_log_fd) ;
        end
    end
end

final begin : sim_log_close
    if (uart_sim_log_fd != 0) begin
        $fflush(uart_sim_log_fd) ;
        $fclose(uart_sim_log_fd) ;
    end
end
`endif

a_start_low: assert property (@(posedge i_clk) disable iff (!i_rstn)
    START_st |-> ~o_tx
) else $error("uart_tx: the start bit is not low");

a_stop_high: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (STOP1_st | STOP2_st) |-> o_tx
) else $error("uart_tx: a stop bit is not high");

a_bit_length: assert property (@(posedge i_clk) disable iff (!i_rstn | !i_cfg.uarten)
    ~IDLE_st |-> (os_cnt <= os_max)
) else $error("uart_tx: a bit lasts more than one bit period");

a_disabled_is_idle: assert property (@(posedge i_clk) disable iff (!i_rstn)
    ~i_cfg.uarten |=> IDLE_st
) else $error("uart_tx: UARTEN = 0 did not stop the shifter");

a_line_moves_on_tick: assert property (@(posedge i_clk) disable iff (!i_rstn)
    $changed(o_tx) |-> ($past(bit_edge | (IDLE_st & i_sample_tick)) | $past(~i_cfg.uarten) | $changed(i_cfg.uarten) | $changed(i_cfg.brk))
) else $error("uart_tx: the line moved away from a bit-time edge");

a_start_follows_stop: assert property (@(posedge i_clk) disable iff (!i_rstn | !i_cfg.uarten)
    (START_st & ~$past(START_st)) |-> $past(IDLE_st | STOP1_st | STOP2_st)
) else $error("uart_tx: a start bit began outside IDLE or a stop bit");
endmodule
