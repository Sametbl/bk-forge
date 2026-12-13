/*
 * Filename    : uart_rx.sv
 * Module Name : uart_rx
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : UART receiver, one clock domain, 16x or 8x oversampling with a three-sample vote.
 */

import uart_pkg::*;

module uart_rx (

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  logic              i_sample_tick  ,
    input  uart_cfg_t         i_cfg          ,
    input  logic              i_rx           ,

    input  logic              i_fifo_full    ,
    output logic              o_push         ,
    output uart_rx_entry_t    o_entry        ,

    output logic              o_overrun      ,
    output logic              o_idle         ,
    output logic              o_active
);

logic rx_meta ;
logic rx_sync ;
logic rx_q    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rx_synchroniser
    if (!i_rstn) begin
        rx_meta <= 1'b1    ;
        rx_sync <= 1'b1    ;
        rx_q    <= 1'b1    ;
    end
    else begin
        rx_meta <= i_rx    ;
        rx_sync <= rx_meta ;
        rx_q    <= rx_sync ;
    end
end

typedef enum logic [2:0] {
    IDLE   = 3'd0 ,
    START  = 3'd1 ,
    DATA   = 3'd2 ,
    PARITY = 3'd3 ,
    STOP   = 3'd4 ,
    STOP2  = 3'd5
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   START_st   ;
logic   DATA_st    ;
logic   PARITY_st  ;
logic   STOP_st    ;
logic   STOP2_st   ;

logic rx_en      ;
logic start_edge ;
logic bit_ready  ;
logic bit_val    ;
logic last_data  ;
logic pen_q      ;
logic stop2_next ;

assign IDLE_st    = (curr_state == IDLE  ) ;
assign START_st   = (curr_state == START ) ;
assign DATA_st    = (curr_state == DATA  ) ;
assign PARITY_st  = (curr_state == PARITY) ;
assign STOP_st    = (curr_state == STOP  ) ;
assign STOP2_st   = (curr_state == STOP2 ) ;

assign rx_en      = (i_cfg.uarten) & (i_cfg.rxe)                 ;
assign start_edge = (rx_en) & (IDLE_st) & (rx_q) & ~(rx_sync)    ;
assign o_active   = ~(IDLE_st)                                   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if (!i_rstn) curr_state <= IDLE       ;
    else         curr_state <= next_state ;
end

always_comb begin : next_state_logic
    if (!i_cfg.uarten) next_state = IDLE ;
    else begin
        case (curr_state)
            IDLE    : if      (start_edge            ) next_state = START  ;
                      else                             next_state = IDLE   ;

            START   : if      (bit_ready &  bit_val  ) next_state = IDLE   ;
                      else if (bit_ready             ) next_state = DATA   ;
                      else                             next_state = START  ;

            DATA    : if      (bit_ready & last_data ) next_state = (pen_q) ? PARITY : STOP ;
                      else                             next_state = DATA   ;

            PARITY  : if      (bit_ready             ) next_state = STOP   ;
                      else                             next_state = PARITY ;

            STOP    : if      (bit_ready & stop2_next) next_state = STOP2  ;
                      else if (bit_ready             ) next_state = IDLE   ;
                      else                             next_state = STOP   ;

            STOP2   : if      (bit_ready             ) next_state = IDLE   ;
                      else                             next_state = STOP2  ;

            default :                                  next_state = IDLE   ;
        endcase
    end
end

logic [4:0] os_cnt   ;
logic [4:0] os_max   ;
logic [4:0] os_mid   ;
logic       os_wrap  ;
logic       over8_q  ;
logic       onebit_q ;
logic       rx_step  ;

assign os_max    = (over8_q) ? 5'd7 : 5'd15                                                   ;
assign os_mid    = (over8_q) ? 5'd4 : 5'd8                                                    ;
assign os_wrap   = (os_cnt == os_max)                                                         ;
assign bit_ready = (i_sample_tick) & ((onebit_q) ? (os_cnt == os_mid) : (os_cnt == (os_mid + 5'd1))) ;
assign rx_step   = (i_cfg.uarten) & (bit_ready)                                               ;

always_ff @(posedge i_clk, negedge i_rstn) begin : os_cnt_register
    if      (!i_rstn                 ) os_cnt <= 5'd0                                ;
    else if (!i_cfg.uarten           ) os_cnt <= 5'd0                                ;
    else if (start_edge              ) os_cnt <= 5'd0                                ;
    else if (i_sample_tick & ~IDLE_st) os_cnt <= (os_wrap) ? 5'd0 : (os_cnt + 5'd1) ;
end

logic smp_lo    ;
logic smp_mid   ;
logic bit_noise ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_lo_register
    if      (!i_rstn                                    ) smp_lo <= 1'b1    ;
    else if (i_sample_tick & (os_cnt == (os_mid - 5'd1))) smp_lo <= rx_sync ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_mid_register
    if      (!i_rstn                          ) smp_mid <= 1'b1    ;
    else if (i_sample_tick & (os_cnt == os_mid)) smp_mid <= rx_sync ;
end

assign bit_val   = (onebit_q) ? rx_sync : ((smp_lo & smp_mid) | (smp_mid & rx_sync) | (smp_lo & rx_sync)) ;
assign bit_noise = (onebit_q) ? 1'b0    : ~((smp_lo == smp_mid) & (smp_mid == rx_sync))                     ;

logic [3:0]              wlen_q        ;
logic                    eps_q         ;
logic                    sps_q         ;
logic                    stp2_q        ;
logic [3:0]              bit_cnt       ;
logic [UART_DATA_W -1:0] sr            ;
logic                    noise_q       ;
logic                    perr_q        ;
logic                    parity_rx     ;
logic [UART_DATA_W -1:0] data_masked   ;
logic                    parity_expect ;
logic                    stop_ferr     ;
logic                    stop_break    ;
logic                    start_good    ;
logic                    data_step     ;
logic                    parity_step   ;
logic                    stop_step     ;
logic                    stop2_step    ;
logic                    char_step     ;

assign last_data   = (bit_cnt == (wlen_q - 4'd1))                ;
assign start_good  = (rx_step) & (START_st) & ~(bit_val)        ;
assign data_step   = (rx_step) & (DATA_st)                      ;
assign parity_step = (rx_step) & (PARITY_st)                    ;
assign stop_step   = (rx_step) & (STOP_st)                      ;
assign stop2_step  = (rx_step) & (STOP2_st)                     ;
assign stop2_next  = (stp2_q) & (bit_val)                       ;
assign char_step   = (stop_step & ~stop2_next) | (stop2_step)   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : framing_register
    if (!i_rstn) begin
        wlen_q   <= 4'd8         ;
        pen_q    <= 1'b0         ;
        eps_q    <= 1'b0         ;
        sps_q    <= 1'b0         ;
        stp2_q   <= 1'b0         ;
        over8_q  <= 1'b0         ;
        onebit_q <= 1'b0         ;
    end
    else if (start_edge) begin
        wlen_q   <= i_cfg.wlen   ;
        pen_q    <= i_cfg.pen    ;
        eps_q    <= i_cfg.eps    ;
        sps_q    <= i_cfg.sps    ;
        stp2_q   <= i_cfg.stp2   ;
        over8_q  <= i_cfg.over8  ;
        onebit_q <= i_cfg.onebit ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bit_cnt_register
    if      (!i_rstn                ) bit_cnt <= 4'd0           ;
    else if (start_edge | start_good) bit_cnt <= 4'd0           ;
    else if (data_step & ~last_data ) bit_cnt <= bit_cnt + 4'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : shift_register
    if      (!i_rstn   ) sr          <= '0      ;
    else if (start_edge) sr          <= '0      ;
    else if (data_step ) sr[bit_cnt] <= bit_val ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : noise_register
    if      (!i_rstn                  ) noise_q <= 1'b0                ;
    else if (start_edge               ) noise_q <= 1'b0                ;
    else if (start_good               ) noise_q <= bit_noise           ;
    else if (data_step | parity_step | (stop_step & stop2_next)) noise_q <= noise_q | bit_noise ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : parity_register
    if (!i_rstn) begin
        perr_q    <= 1'b0                     ;
        parity_rx <= 1'b0                     ;
    end
    else if (start_edge) begin
        perr_q    <= 1'b0                     ;
        parity_rx <= 1'b0                     ;
    end
    else if (parity_step) begin
        perr_q    <= (bit_val != parity_expect) ;
        parity_rx <= bit_val                    ;
    end
end

assign data_masked   = (sr) & (9'h1FF >> (4'd9 - wlen_q))                                    ;
assign parity_expect = (sps_q) ? ~(eps_q) : ((eps_q) ? ^(data_masked) : ~(^(data_masked)))   ;
assign stop_ferr     = ~(bit_val)                                                            ;
assign stop_break    = (STOP_st) & (stop_ferr) & (data_masked == '0) & (~pen_q | ~parity_rx) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : push_register
    if (!i_rstn) o_push <= 1'b0      ;
    else         o_push <= char_step ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : entry_register
    if (!i_rstn) begin
        o_entry       <= '0                      ;
    end
    else if (char_step) begin
        o_entry.data  <= data_masked             ;
        o_entry.ferr  <= stop_ferr & ~stop_break ;
        o_entry.perr  <= perr_q                  ;
        o_entry.brk   <= stop_break              ;
        o_entry.noise <= noise_q | bit_noise     ;
    end
end

assign o_overrun = (o_push) & (i_fifo_full) ;

logic [8:0] idle_cnt    ;
logic [8:0] idle_target ;
logic       idle_armed  ;
logic       idle_count  ;
logic       idle_reach  ;

assign idle_target = (9'd1 + 9'(wlen_q) + ((pen_q) ? 9'd1 : 9'd0) + ((stp2_q) ? 9'd2 : 9'd1)) << ((over8_q) ? 3 : 4) ;
assign idle_count  = (IDLE_st) & (rx_sync) & (i_sample_tick) & (idle_armed) ;
assign idle_reach  = (idle_count) & (idle_cnt >= idle_target)               ;

always_ff @(posedge i_clk, negedge i_rstn) begin : idle_cnt_register
    if      (!i_rstn               ) idle_cnt <= 9'd0            ;
    else if (!rx_en                ) idle_cnt <= 9'd0            ;
    else if (~IDLE_st | ~rx_sync   ) idle_cnt <= 9'd0            ;
    else if (idle_count & ~idle_reach) idle_cnt <= idle_cnt + 9'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : idle_armed_register
    if      (!i_rstn   ) idle_armed <= 1'b0 ;
    else if (!rx_en    ) idle_armed <= 1'b0 ;
    else if (~IDLE_st  ) idle_armed <= 1'b1 ;
    else if (idle_reach) idle_armed <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : idle_event_register
    if      (!i_rstn) o_idle <= 1'b0       ;
    else if (!rx_en ) o_idle <= 1'b0       ;
    else              o_idle <= idle_reach ;
end

endmodule
