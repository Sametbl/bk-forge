/*
 * Filename    : spi_engine.sv
 * Module Name : spi_engine
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : SPI master shift and timing engine: SCK, MOSI, MISO, chip select, modes 0-3.
 */

module spi_engine #(
    parameter int unsigned RX_DEPTH = 64
)(

    input  logic         i_clk            ,
    input  logic         i_rstn           ,

    input  logic         i_enable         ,
    input  logic         i_cpol           ,
    input  logic         i_cpha           ,
    input  logic         i_lsb_first      ,
    input  logic         i_loopback       ,
    input  logic         i_rx_ignore      ,
    input  logic         i_cs_manual      ,
    input  logic         i_cs_manual_on   ,
    input  logic [1:0]   i_cs_select      ,
    input  logic [15:0]  i_div            ,
    input  logic [15:0]  i_setup          ,
    input  logic [15:0]  i_hold           ,
    input  logic [15:0]  i_idle           ,

    input  logic         i_tx_empty       ,
    input  logic [7:0]   i_tx_data        ,
    output logic         o_tx_pop         ,

    input  logic [$clog2(RX_DEPTH):0] i_rx_level ,
    output logic         o_rx_push        ,
    output logic [7:0]   o_rx_data        ,

    output logic         o_sck            ,
    output logic         o_mosi           ,
    input  logic         i_miso           ,
    output logic [3:0]   o_cs_n           ,

    output logic         o_busy           ,
    output logic         o_cs_active      ,
    output logic         o_done
);

typedef enum logic [1:0] {
    IDLE  ,
    SETUP ,
    FRAME ,
    HOLD
} state_t ;

localparam int unsigned SUM_W = $clog2(RX_DEPTH) + 2 ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   SETUP_st   ;
logic   FRAME_st   ;
logic   HOLD_st    ;

logic       tx_wait        ;
logic       rx_room        ;
logic       rx_pending     ;
logic       tx_ready       ;
logic [SUM_W-1:0] rx_need  ;
logic       idle_is_zero   ;
logic       cs_ready       ;
logic [3:0] cs_n_q         ;
logic       pin_low        ;
logic       cs_active_next ;
logic       setup_is_zero  ;
logic       delay_is_zero  ;
logic       half_is_zero   ;
logic       tick           ;
logic       frame_end      ;
logic       load_frame     ;
logic       start_wait     ;
logic       setup_end      ;
logic       release_cs     ;
logic       hold_end       ;

assign IDLE_st  = (curr_state == IDLE ) ;
assign SETUP_st = (curr_state == SETUP) ;
assign FRAME_st = (curr_state == FRAME) ;
assign HOLD_st  = (curr_state == HOLD ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    next_state = curr_state ;
    case (curr_state)
        IDLE    : begin
            if      (load_frame ) next_state = FRAME ;
            else if (start_wait ) next_state = SETUP ;
        end
        SETUP   : begin
            if (setup_end) next_state = (tx_ready) ? FRAME : IDLE ;
        end
        FRAME   : begin
            if (frame_end) next_state = (tx_ready) ? FRAME : ((i_cs_manual) ? IDLE : HOLD) ;
        end
        HOLD    : begin
            if (delay_is_zero) next_state = (load_frame) ? FRAME : ((tx_wait) ? HOLD : IDLE) ;
        end
        default : next_state = IDLE ;
    endcase
end

logic       start_idle ;
logic [7:0] tx_byte    ;

assign tx_wait       = (i_enable) & ~(i_tx_empty)                                                  ;
assign rx_need       = SUM_W'(i_rx_level) + SUM_W'(rx_pending) + SUM_W'(1)                         ;
assign rx_room       = (i_rx_ignore) | (rx_need <= SUM_W'(RX_DEPTH))                               ;
assign tx_ready      = (tx_wait) & (rx_room)                                                       ;
assign setup_is_zero = (i_setup == 16'd0)                                                          ;
assign hold_end      = (HOLD_st) & (delay_is_zero)                                                 ;
assign cs_ready      = ~((i_cs_manual) & (i_cs_manual_on)) | (pin_low)                             ;
assign start_idle    = ((IDLE_st & idle_is_zero & cs_ready) | hold_end) & (tx_ready)               ;
assign start_wait    = (start_idle) & ~(i_cs_manual) & ~(setup_is_zero) & ~(HOLD_st)               ;
assign setup_end     = (SETUP_st) & (delay_is_zero)                                                ;
assign load_frame    = (start_idle & ~start_wait) | (setup_end & tx_ready) | (frame_end & tx_ready) ;
assign o_tx_pop      = (load_frame)                                                                ;
assign release_cs    = (~IDLE_st) & (next_state == IDLE)                                           ;

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_byte_register
    if      (!i_rstn   ) tx_byte <= 8'h00     ;
    else if (load_frame) tx_byte <= i_tx_data ;
end

logic [15:0] delay_cnt    ;
logic [15:0] idle_cnt     ;
logic        enter_hold   ;
logic        auto_cs      ;

assign delay_is_zero = (delay_cnt == 16'd0)                                                         ;
assign idle_is_zero  = (idle_cnt  == 16'd0)                                                         ;
assign enter_hold    = (frame_end) & ~(tx_ready) & ~(i_cs_manual)                                    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : delay_counter
    if      (!i_rstn                          ) delay_cnt <= 16'd0               ;
    else if (start_wait                       ) delay_cnt <= i_setup - 16'd1     ;
    else if (enter_hold                       ) delay_cnt <= i_hold           ;
    else if ((SETUP_st | HOLD_st) & ~delay_is_zero) delay_cnt <= delay_cnt - 16'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : idle_counter
    if      (!i_rstn                  ) idle_cnt <= 16'd0               ;
    else if (pin_low & ~cs_active_next) idle_cnt <= i_idle              ;
    else if (~idle_is_zero            ) idle_cnt <= idle_cnt - 16'd1    ;
end

logic [15:0] half_cnt   ;
logic [4:0]  edge_cnt   ;
logic        sck_q      ;

assign half_is_zero = (half_cnt == 16'd0)           ;
assign tick         = (FRAME_st) & (half_is_zero)   ;
assign frame_end    = (tick) & (edge_cnt == 5'd15)  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : half_counter
    if      (!i_rstn            ) half_cnt <= 16'd0              ;
    else if (load_frame | tick  ) half_cnt <= i_div - 16'd1     ;
    else if (FRAME_st           ) half_cnt <= half_cnt - 16'd1   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : edge_counter
    if      (!i_rstn   ) edge_cnt <= 5'd0              ;
    else if (load_frame) edge_cnt <= 5'd0              ;
    else if (tick      ) edge_cnt <= edge_cnt + 5'd1   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sck_register
    if      (!i_rstn                    ) sck_q <= 1'b0   ;
    else if (tick                       ) sck_q <= ~sck_q ;
    else if (~FRAME_st & ~load_frame & (&cs_n_q)) sck_q <= i_cpol ;
end

assign o_sck = sck_q ;

logic       shift_edge    ;
logic [2:0] shift_pos     ;
logic       shift_bit     ;
logic       first_bit     ;
logic       mosi_q        ;

assign shift_edge = (tick) & (edge_cnt[0] != i_cpha) & ~(edge_cnt == 5'd15)                      ;
assign shift_pos  = (i_cpha) ? edge_cnt[3:1] : (edge_cnt[3:1] + 3'd1)                            ;
assign shift_bit  = (i_lsb_first) ? tx_byte[shift_pos] : tx_byte[~shift_pos]                     ;
assign first_bit  = (i_lsb_first) ? i_tx_data[0] : i_tx_data[7]                                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : mosi_register
    if      (!i_rstn                    ) mosi_q <= 1'b0      ;
    else if (load_frame & ~i_cpha       ) mosi_q <= first_bit ;
    else if (shift_edge                 ) mosi_q <= shift_bit ;
end

assign o_mosi = mosi_q ;

logic       sample_strobe ;
logic       last_strobe   ;
logic       sample_d1     ;
logic       sample_d2     ;
logic       last_d1       ;
logic       last_d2       ;
logic       line_in       ;
logic       miso_sync1    ;
logic       miso_sync2    ;
logic [7:0] rx_shift      ;
logic [7:0] rx_next       ;

assign sample_strobe = (tick) & (edge_cnt[0] == i_cpha)           ;
assign rx_pending    = (last_strobe) | (last_d1) | (last_d2)      ;
assign last_strobe   = (sample_strobe) & (edge_cnt[4:1] == 4'd7)  ;
assign line_in       = (i_loopback) ? mosi_q : i_miso             ;
assign rx_next       = (i_lsb_first) ? {miso_sync2, rx_shift[7:1]} : {rx_shift[6:0], miso_sync2} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_pipeline
    if (!i_rstn) begin
        sample_d1  <= 1'b0 ;
        sample_d2  <= 1'b0 ;
        last_d1    <= 1'b0 ;
        last_d2    <= 1'b0 ;
        miso_sync1 <= 1'b0 ;
        miso_sync2 <= 1'b0 ;
    end
    else begin
        sample_d1  <= sample_strobe ;
        sample_d2  <= sample_d1     ;
        last_d1    <= last_strobe   ;
        last_d2    <= last_d1       ;
        miso_sync1 <= line_in       ;
        miso_sync2 <= miso_sync1    ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rx_shift_register
    if      (!i_rstn  ) rx_shift <= 8'h00   ;
    else if (sample_d2) rx_shift <= rx_next ;
end

assign o_rx_push = (sample_d2) & (last_d2) & ~(i_rx_ignore) ;
assign o_rx_data = rx_next                 ;

logic       auto_cs_next   ;
logic       manual_cs_next ;
logic [3:0] cs_onehot      ;

assign auto_cs_next   = (start_idle & ~i_cs_manual) | (auto_cs & ~release_cs)       ;
assign pin_low        = ~(&cs_n_q)                                                  ;
assign manual_cs_next = (i_cs_manual_on) & ((pin_low) | ((sck_q == i_cpol) & (idle_is_zero))) ;
assign cs_active_next = (i_cs_manual) ? manual_cs_next : auto_cs_next               ;
assign cs_onehot      = 4'b0001 << i_cs_select                                      ;
assign o_cs_active    = (i_cs_manual) ? i_cs_manual_on : auto_cs                    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : auto_cs_register
    if (!i_rstn) auto_cs <= 1'b0         ;
    else         auto_cs <= auto_cs_next ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cs_pin_register
    if (!i_rstn) cs_n_q <= 4'b1111                                      ;
    else         cs_n_q <= ~(cs_onehot & {4{cs_active_next}})           ;
end

assign o_cs_n = cs_n_q ;

logic busy_q ;
logic ran_q  ;

assign o_busy = (~IDLE_st) | (sample_d1) | (sample_d2) | (tx_wait) ;
assign o_done = (busy_q) & ~(o_busy) & (ran_q)         ;

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_register
    if (!i_rstn) busy_q <= 1'b0   ;
    else         busy_q <= o_busy ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ran_register
    if      (!i_rstn   ) ran_q <= 1'b0 ;
    else if (load_frame) ran_q <= 1'b1 ;
    else if (o_done    ) ran_q <= 1'b0 ;
end

`ifdef SIM
assert_sck_idle : assert property (@(posedge i_clk) disable iff (!i_rstn)
    (IDLE_st & $past(IDLE_st) & $past(&cs_n_q) & (i_cpol == $past(i_cpol))) |-> (o_sck == i_cpol))
    else $error("spi_engine: SCK is not at the CPOL level in IDLE") ;

assert_cs_onehot : assert property (@(posedge i_clk) disable iff (!i_rstn) $onehot0(~o_cs_n))
    else $error("spi_engine: more than one chip select is low") ;

assert_pop_has_data : assert property (@(posedge i_clk) disable iff (!i_rstn) o_tx_pop |-> ~i_tx_empty)
    else $error("spi_engine: TX pop while the TX FIFO is empty") ;

assert_frame_div : assert property (@(posedge i_clk) disable iff (!i_rstn) FRAME_st |-> (i_div >= 16'd2))
    else $error("spi_engine: a frame runs with DIV below 2") ;

assert_rx_room : assert property (@(posedge i_clk) disable iff (!i_rstn) load_frame |-> rx_room)
    else $error("spi_engine: a frame starts with no room in the RX FIFO") ;

assert_idle_time : assert property (@(posedge i_clk) disable iff (!i_rstn) (IDLE_st & (load_frame | start_wait)) |-> idle_is_zero)
    else $error("spi_engine: a frame starts before the chip select idle time is over") ;
`endif

endmodule
