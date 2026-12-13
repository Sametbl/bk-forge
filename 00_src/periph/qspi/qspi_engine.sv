/*
 * Filename    : qspi_engine.sv
 * Module Name : qspi_engine
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : QSPI master shift and timing engine: SCK, 1/2/4 data lines, chip select, modes 0-3.
 */

module qspi_engine #(
    parameter int unsigned RX_DEPTH = 32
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
    input  logic         i_wp_hold_high   ,
    input  logic [2:0]   i_sample_dly     ,
    input  logic [15:0]  i_div            ,
    input  logic [15:0]  i_setup          ,
    input  logic [15:0]  i_hold           ,
    input  logic [15:0]  i_idle           ,

    input  logic         i_tx_empty       ,
    input  logic [11:0]  i_tx_data        ,
    output logic         o_tx_pop         ,

    input  logic [5:0]   i_rx_level       ,
    output logic         o_rx_push        ,
    output logic [7:0]   o_rx_data        ,

    output logic         o_sck            ,
    output logic [3:0]   o_io             ,
    output logic [3:0]   o_io_oe          ,
    input  logic [3:0]   i_io             ,
    output logic [3:0]   o_cs_n           ,

    output logic         o_busy           ,
    output logic         o_cs_active      ,
    output logic         o_done
);

localparam int unsigned PIPE_STAGES = 9 ;

typedef enum logic [1:0] {
    IDLE  ,
    SETUP ,
    FRAME ,
    HOLD
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   SETUP_st   ;
logic   FRAME_st   ;
logic   HOLD_st    ;

logic       tx_wait        ;
logic       rx_room        ;
logic [3:0] rx_pending     ;
logic       tx_ready       ;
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

logic [3:0] head_tag      ;
logic [1:0] head_width    ;
logic       head_rx_only  ;
logic       head_stores   ;
logic       start_idle    ;
logic [7:0] head_byte_rev ;
logic [7:0] head_ordered  ;
logic [7:0] tx_byte       ;
logic [1:0] byte_width_q  ;
logic       byte_stores_q ;

assign head_tag      = i_tx_data[11:8]                                                                     ;
assign head_width    = (head_tag[1:0] == 2'd3) ? 2'd2 : head_tag[1:0]                                      ;
assign head_rx_only  = (head_width != 2'd0) & (head_tag[2])                                                ;
assign head_stores   = ~(head_tag[3]) & ((head_width == 2'd0) | (head_tag[2]))                             ;
assign tx_wait       = (i_enable) & ~(i_tx_empty)                                                          ;
assign rx_room       = (i_rx_ignore) | ~(head_stores) | ((8'(i_rx_level) + 8'(rx_pending) + 8'd1) <= 8'(RX_DEPTH)) ;
assign tx_ready      = (tx_wait) & (rx_room)                                                               ;
assign setup_is_zero = (i_setup == 16'd0)                                                                  ;
assign hold_end      = (HOLD_st) & (delay_is_zero)                                                         ;
assign cs_ready      = ~((i_cs_manual) & (i_cs_manual_on)) | (pin_low)                                     ;
assign start_idle    = ((IDLE_st & idle_is_zero & cs_ready) | hold_end) & (tx_ready)                       ;
assign start_wait    = (start_idle) & ~(i_cs_manual) & ~(setup_is_zero) & ~(HOLD_st)                       ;
assign setup_end     = (SETUP_st) & (delay_is_zero)                                                        ;
assign load_frame    = (start_idle & ~start_wait) | (setup_end & tx_ready) | (frame_end & tx_ready)         ;
assign o_tx_pop      = (load_frame)                                                                        ;
assign release_cs    = (~IDLE_st) & (next_state == IDLE)                                                   ;

generate
    for (genvar bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin : g_head_reverse
        assign head_byte_rev[7 - bit_index] = i_tx_data[bit_index] ;
    end
endgenerate

assign head_ordered = (i_lsb_first) ? head_byte_rev : i_tx_data[7:0] ;

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_byte_register
    if      (!i_rstn   ) tx_byte <= 8'h00        ;
    else if (load_frame) tx_byte <= head_ordered ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : byte_format_register
    if (!i_rstn) begin
        byte_width_q  <= 2'd0        ;
        byte_stores_q <= 1'b0        ;
    end
    else if (load_frame) begin
        byte_width_q  <= head_width  ;
        byte_stores_q <= head_stores ;
    end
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
    else if (enter_hold                       ) delay_cnt <= i_hold              ;
    else if ((SETUP_st | HOLD_st) & ~delay_is_zero) delay_cnt <= delay_cnt - 16'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : idle_counter
    if      (!i_rstn                  ) idle_cnt <= 16'd0               ;
    else if (pin_low & ~cs_active_next) idle_cnt <= i_idle              ;
    else if (~idle_is_zero            ) idle_cnt <= idle_cnt - 16'd1    ;
end

logic [15:0] half_cnt   ;
logic [4:0]  edge_cnt   ;
logic [4:0]  edge_last  ;
logic        sck_q      ;

assign edge_last    = (byte_width_q == 2'd0) ? 5'd15 : ((byte_width_q == 2'd1) ? 5'd7 : 5'd3) ;
assign half_is_zero = (half_cnt == 16'd0)                                                   ;
assign tick         = (FRAME_st) & (half_is_zero)                                           ;
assign frame_end    = (tick) & (edge_cnt == edge_last)                                      ;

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
logic [2:0] symbol_index  ;
logic [7:0] next_moved    ;
logic [3:0] first_symbol  ;
logic [3:0] next_symbol   ;
logic       idle_lines    ;
logic [3:0] symbol_source ;
logic [1:0] symbol_width  ;
logic [3:0] io_next       ;
logic       io_update     ;
logic [3:0] head_enable   ;
logic [3:0] idle_enable   ;
logic [3:0] io_q          ;
logic [3:0] io_oe_q       ;

assign shift_edge    = (tick) & (edge_cnt[0] != i_cpha) & ~(edge_cnt == edge_last)                     ;
assign symbol_index  = (i_cpha) ? edge_cnt[3:1] : (edge_cnt[3:1] + 3'd1)                               ;
assign next_moved    = tx_byte << ({2'b00, symbol_index} << byte_width_q)                               ;
assign idle_lines    = (IDLE_st) & ~(pin_low) & ~(load_frame)                                          ;
assign head_enable   = (head_width == 2'd0) ? {i_wp_hold_high, i_wp_hold_high, 1'b0, 1'b1}
                     : (head_width == 2'd1) ? {i_wp_hold_high, i_wp_hold_high, {2{~head_rx_only}}}
                     :                        {4{~head_rx_only}}                                       ;
assign idle_enable   = {i_wp_hold_high, i_wp_hold_high, 1'b0, 1'b1}                                    ;

always_comb begin : first_symbol_select
    case (head_width)
        2'd0    : first_symbol = {3'b000, head_ordered[7]}   ;
        2'd1    : first_symbol = {2'b00 , head_ordered[7:6]} ;
        default : first_symbol = head_ordered[7:4]           ;
    endcase
end

always_comb begin : next_symbol_select
    case (byte_width_q)
        2'd0    : next_symbol = {3'b000, next_moved[7]}   ;
        2'd1    : next_symbol = {2'b00 , next_moved[7:6]} ;
        default : next_symbol = next_moved[7:4]           ;
    endcase
end

assign io_update     = (load_frame) | (shift_edge) | (idle_lines)                                      ;
assign symbol_source = (load_frame) ? ((i_cpha) ? io_q : first_symbol) : ((shift_edge) ? next_symbol : io_q) ;
assign symbol_width  = (load_frame) ? head_width : ((shift_edge) ? byte_width_q : 2'd0)                ;

always_comb begin : io_next_logic
    case (symbol_width)
        2'd0    : io_next = {i_wp_hold_high, i_wp_hold_high, 1'b0, symbol_source[0]}   ;
        2'd1    : io_next = {i_wp_hold_high, i_wp_hold_high, symbol_source[1:0]}       ;
        default : io_next = symbol_source                                              ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : io_register
    if      (!i_rstn  ) io_q <= 4'b0000 ;
    else if (io_update) io_q <= io_next ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : io_enable_register
    if      (!i_rstn   ) io_oe_q <= 4'b0000     ;
    else if (load_frame) io_oe_q <= head_enable ;
    else if (idle_lines) io_oe_q <= idle_enable ;
end

assign o_io    = io_q    ;
assign o_io_oe = io_oe_q ;

logic                                sample_strobe ;
logic                                last_strobe   ;
logic [PIPE_STAGES -1:0]             pipe_valid    ;
logic [PIPE_STAGES -1:0]             pipe_last     ;
logic [PIPE_STAGES -1:0]             pipe_stores   ;
logic [PIPE_STAGES -1:0][1:0]        pipe_width    ;
logic [PIPE_STAGES -1:0]             pipe_mask     ;
logic [PIPE_STAGES -1:0]             pipe_push     ;
logic [PIPE_STAGES:0][3:0]           pending_sum   ;
logic [3:0]                          tap_index     ;
logic                                tap_valid     ;
logic                                tap_last      ;
logic                                tap_stores    ;
logic [1:0]                          tap_width     ;
logic                                pipe_busy     ;
logic [3:0]                          loop_lines    ;
logic [3:0]                          line_in       ;
logic [3:0]                          line_sync1    ;
logic [3:0]                          line_sync2    ;
logic [7:0]                          rx_shift      ;
logic [7:0]                          rx_next       ;
logic [7:0]                          rx_next_rev   ;

assign sample_strobe = (tick) & (edge_cnt[0] == i_cpha)                       ;
assign last_strobe   = (sample_strobe) & (edge_cnt[4:1] == edge_last[4:1])    ;
assign tap_index     = 4'd1 + {1'b0, i_sample_dly}                            ;
assign tap_valid     = pipe_valid [tap_index]                                 ;
assign tap_last      = pipe_last  [tap_index]                                 ;
assign tap_stores    = pipe_stores[tap_index]                                 ;
assign tap_width     = pipe_width [tap_index]                                 ;
assign loop_lines    = (byte_width_q == 2'd0) ? {2'b00, io_q[0], 1'b0} : io_q ;
assign line_in       = (i_loopback) ? loop_lines : i_io                       ;

assign pipe_mask      = (PIPE_STAGES'(2) << tap_index) - PIPE_STAGES'(1)                         ;
assign pipe_push      = (pipe_valid) & (pipe_last) & (pipe_stores) & (pipe_mask)                 ;
assign pipe_busy      = |((pipe_valid) & (pipe_mask))                                            ;
assign pending_sum[0] = {3'b000, (last_strobe) & (byte_stores_q)}                                ;
assign rx_pending     = pending_sum[PIPE_STAGES]                                                 ;

generate
    for (genvar stage = 0; stage < PIPE_STAGES; stage = stage + 1) begin : g_pending
        assign pending_sum[stage + 1] = pending_sum[stage] + {3'b000, pipe_push[stage]} ;
    end

    for (genvar bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin : g_rx_reverse
        assign rx_next_rev[7 - bit_index] = rx_next[bit_index] ;
    end
endgenerate

always_comb begin : rx_symbol_shift
    case (tap_width)
        2'd0    : rx_next = {rx_shift[6:0], line_sync2[1]}   ;
        2'd1    : rx_next = {rx_shift[5:0], line_sync2[1:0]} ;
        default : rx_next = {rx_shift[3:0], line_sync2[3:0]} ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_pipeline
    if (!i_rstn) begin
        pipe_valid  <= '0 ;
        pipe_last   <= '0 ;
        pipe_stores <= '0 ;
        pipe_width  <= '0 ;
        line_sync1  <= '0 ;
        line_sync2  <= '0 ;
    end
    else begin
        pipe_valid  <= {pipe_valid [PIPE_STAGES -2:0], sample_strobe} ;
        pipe_last   <= {pipe_last  [PIPE_STAGES -2:0], last_strobe  } ;
        pipe_stores <= {pipe_stores[PIPE_STAGES -2:0], byte_stores_q} ;
        pipe_width  <= {pipe_width [PIPE_STAGES -2:0], byte_width_q } ;
        line_sync1  <= line_in                                         ;
        line_sync2  <= line_sync1                                      ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rx_shift_register
    if      (!i_rstn  ) rx_shift <= 8'h00   ;
    else if (tap_valid) rx_shift <= rx_next ;
end

assign o_rx_push = (tap_valid) & (tap_last) & (tap_stores) & ~(i_rx_ignore)       ;
assign o_rx_data = (i_lsb_first) ? rx_next_rev : rx_next                           ;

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

assign o_busy = (~IDLE_st) | (pipe_busy) | (tx_wait)   ;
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
    else $error("qspi_engine: SCK is not at the CPOL level in IDLE") ;

assert_cs_onehot : assert property (@(posedge i_clk) disable iff (!i_rstn) $onehot0(~o_cs_n))
    else $error("qspi_engine: more than one chip select is low") ;

assert_pop_has_data : assert property (@(posedge i_clk) disable iff (!i_rstn) o_tx_pop |-> ~i_tx_empty)
    else $error("qspi_engine: TX pop while the TX FIFO is empty") ;

assert_frame_div : assert property (@(posedge i_clk) disable iff (!i_rstn) FRAME_st |-> (i_div >= 16'd1))
    else $error("qspi_engine: a frame runs with DIV 0") ;

assert_rx_room : assert property (@(posedge i_clk) disable iff (!i_rstn) load_frame |-> rx_room)
    else $error("qspi_engine: a frame starts with no room in the RX FIFO") ;

assert_idle_time : assert property (@(posedge i_clk) disable iff (!i_rstn) (IDLE_st & (load_frame | start_wait)) |-> idle_is_zero)
    else $error("qspi_engine: a frame starts before the chip select idle time is over") ;
`endif

endmodule
