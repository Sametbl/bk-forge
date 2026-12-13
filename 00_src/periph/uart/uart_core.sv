/*
 * Filename    : uart_core.sv
 * Module Name : uart_core
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The serial half of the UART: baud generator, FIFOs, transmitter, receiver.
 */

import uart_pkg::*;

module uart_core #(
    parameter int unsigned FIFO_DEPTH = 32 ,
    parameter string       LOG_NAME   = ""
)(

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,
    input  uart_cfg_t                   i_cfg          ,

    input  logic [$clog2(FIFO_DEPTH):0] i_rx_trigger   ,

    input  logic                        i_tx_push      ,
    input  logic [UART_DATA_W -1:0]     i_tx_wdata     ,
    input  logic                        i_tx_flush     ,

    input  logic                        i_rx_pop       ,
    output uart_rx_entry_t              o_rx_entry     ,
    input  logic                        i_rx_flush     ,

    output logic                        o_tx_empty     ,
    output logic                        o_tx_full      ,
    output logic                        o_rx_empty     ,
    output logic                        o_rx_full      ,
    output logic [$clog2(FIFO_DEPTH):0] o_tx_level     ,
    output logic [$clog2(FIFO_DEPTH):0] o_rx_level     ,
    output logic                        o_busy         ,
    output logic                        o_line_busy    ,
    output logic                        o_rx_busy      ,

    output logic                        o_evt_rx_char  ,
    output logic                        o_evt_ferr     ,
    output logic                        o_evt_perr     ,
    output logic                        o_evt_brk      ,
    output logic                        o_evt_noise    ,
    output logic                        o_evt_overrun  ,
    output logic                        o_evt_rt       ,
    output logic                        o_evt_idle     ,
    output logic                        o_evt_txc      ,
    output logic                        o_evt_cts      ,

    output logic                        o_tx           ,
    input  logic                        i_rx           ,
    output logic                        o_rts_n        ,
    input  logic                        i_cts_n        ,
    output logic                        o_cts_level    ,
    output logic                        o_rts_level
);

localparam int unsigned LvlW = $clog2(FIFO_DEPTH) + 1 ;

logic       sample_tick ;
logic [4:0] bit_div     ;
logic       bit_tick    ;

uart_baud_gen u_baud_gen (
    .i_clk          (i_clk        ),
    .i_rstn         (i_rstn       ),
    .i_enable       (i_cfg.uarten ),
    .i_ibrd         (i_cfg.ibrd   ),
    .i_fbrd         (i_cfg.fbrd   ),
    .i_over8        (i_cfg.over8  ),
    .o_sample_tick  (sample_tick  )
);

assign bit_tick = (sample_tick) & (bit_div == ((i_cfg.over8) ? 5'd7 : 5'd15)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : bit_div_register
    if      (!i_rstn      ) bit_div <= 5'd0                                 ;
    else if (!i_cfg.uarten) bit_div <= 5'd0                                 ;
    else if (sample_tick  ) bit_div <= (bit_tick) ? 5'd0 : (bit_div + 5'd1) ;
end

logic cts_meta ;
logic cts_sync ;
logic cts_q    ;
logic cts_in   ;
logic rts_int  ;
logic tx_line  ;
logic rx_line  ;

logic tx_pin_q  ;
logic rts_pin_q ;

logic [LvlW -1:0] rts_trigger ;

always_ff @(posedge i_clk, negedge i_rstn) begin : cts_synchroniser
    if (!i_rstn) begin
        cts_meta <= 1'b1     ;
        cts_sync <= 1'b1     ;
    end
    else begin
        cts_meta <= i_cts_n  ;
        cts_sync <= cts_meta ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cts_edge_register
    if (!i_rstn) cts_q <= 1'b1   ;
    else         cts_q <= cts_in ;
end

assign rts_trigger = (i_cfg.fen) ? i_rx_trigger : LvlW'(1)                    ;
assign rts_int     = (i_cfg.rtsen) ? (o_rx_level < rts_trigger) : (i_cfg.rts) ;

assign cts_in      = (i_cfg.lbe) ? rts_int : ~(cts_sync)  ;
assign rx_line     = (i_cfg.lbe) ? tx_line : i_rx         ;
assign o_cts_level = (cts_in)                             ;
assign o_rts_level = (rts_int)                            ;
assign o_evt_cts   = (cts_in != cts_q) & (i_cfg.uarten)   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : pin_register
    if (!i_rstn) begin
        tx_pin_q  <= 1'b1                          ;
        rts_pin_q <= 1'b1                          ;
    end
    else begin
        tx_pin_q  <= tx_line                       ;
        rts_pin_q <= ~(i_cfg.uarten & rts_int)     ;
    end
end

assign o_tx        = (tx_pin_q)                   ;
assign o_rts_n     = (rts_pin_q)                  ;

logic           [LvlW -1:0]        fifo_limit ;
logic                              tx_pop     ;
logic           [UART_DATA_W -1:0] tx_rdata   ;
logic                              rx_push    ;
uart_rx_entry_t                    rx_entry   ;

assign fifo_limit = (i_cfg.fen) ? LvlW'(FIFO_DEPTH) : LvlW'(1) ;

uart_fifo #(
    .WIDTH  (UART_DATA_W ),
    .DEPTH  (FIFO_DEPTH  )
) u_tx_fifo (
    .i_clk      (i_clk      ),
    .i_rstn     (i_rstn     ),
    .i_flush    (i_tx_flush ),
    .i_limit    (fifo_limit ),
    .i_push     (i_tx_push  ),
    .i_wr_data  (i_tx_wdata ),
    .i_pop      (tx_pop     ),
    .o_rd_data  (tx_rdata   ),
    .o_full     (o_tx_full  ),
    .o_empty    (o_tx_empty ),
    .o_count    (o_tx_level )
);

uart_fifo #(
    .WIDTH  (UART_RX_ENTRY_W ),
    .DEPTH  (FIFO_DEPTH      )
) u_rx_fifo (
    .i_clk      (i_clk      ),
    .i_rstn     (i_rstn     ),
    .i_flush    (i_rx_flush ),
    .i_limit    (fifo_limit ),
    .i_push     (rx_push    ),
    .i_wr_data  (rx_entry   ),
    .i_pop      (i_rx_pop   ),
    .o_rd_data  (o_rx_entry ),
    .o_full     (o_rx_full  ),
    .o_empty    (o_rx_empty ),
    .o_count    (o_rx_level )
);

logic tx_busy ;
logic tx_done ;
logic tx_end  ;

uart_tx #(
    .LOG_NAME  (LOG_NAME  )
) u_tx (
    .i_clk          (i_clk       ),
    .i_rstn         (i_rstn      ),
    .i_sample_tick  (sample_tick ),
    .i_cfg          (i_cfg       ),
    .i_cts          (cts_in      ),
    .i_tx_valid     (~o_tx_empty ),
    .i_tx_data      (tx_rdata    ),
    .o_tx_pop       (tx_pop      ),
    .o_tx           (tx_line     ),
    .o_busy         (tx_busy     ),
    .o_char_end     (tx_end      ),
    .o_tx_done      (tx_done     )
);

assign o_busy    = (tx_busy) | ~(o_tx_empty) ;

assign o_evt_txc = (tx_done) & (o_tx_empty)  ;

logic rx_overrun ;
logic rx_idle    ;
logic rx_accept  ;
logic rx_active  ;

uart_rx u_rx (
    .i_clk          (i_clk       ),
    .i_rstn         (i_rstn      ),
    .i_sample_tick  (sample_tick ),
    .i_cfg          (i_cfg       ),
    .i_rx           (rx_line     ),
    .i_fifo_full    (o_rx_full   ),
    .o_push         (rx_push     ),
    .o_entry        (rx_entry    ),
    .o_overrun      (rx_overrun  ),
    .o_idle         (rx_idle     ),
    .o_active       (rx_active   )
);

assign o_line_busy   = ((tx_busy) & ~(tx_end)) | (rx_active) ;
assign o_rx_busy     = (rx_active)                           ;

assign rx_accept     = (rx_push) & ~(o_rx_full) & ~(i_rx_flush) ;
assign o_evt_rx_char = (rx_accept)                    ;
assign o_evt_ferr    = (rx_accept) & (rx_entry.ferr ) ;
assign o_evt_perr    = (rx_accept) & (rx_entry.perr ) ;
assign o_evt_brk     = (rx_accept) & (rx_entry.brk  ) ;
assign o_evt_noise   = (rx_accept) & (rx_entry.noise) ;
assign o_evt_overrun = (rx_overrun) & ~(i_rx_flush)   ;
assign o_evt_idle    = (rx_idle)                      ;

logic [15:0] rt_cnt   ;
logic        rt_fired ;
logic        rt_hold  ;
logic        rt_clear ;
logic        rt_count ;
logic        rt_reach ;

assign rt_hold  = (o_rx_empty) | (i_cfg.rtor == 16'd0)                     ;
assign rt_clear = (rt_hold) | (rx_accept) | (i_rx_pop) | (i_rx_flush)      ;
assign rt_count = ~(rt_clear) & (bit_tick) & ~(rt_fired)                   ;
assign rt_reach = (rt_count) & ((rt_cnt + 16'd1) >= i_cfg.rtor)            ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rt_cnt_register
    if      (!i_rstn             ) rt_cnt <= 16'd0          ;
    else if (!i_cfg.uarten       ) rt_cnt <= 16'd0          ;
    else if (rt_clear            ) rt_cnt <= 16'd0          ;
    else if (rt_count & ~rt_reach) rt_cnt <= rt_cnt + 16'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rt_fired_register
    if      (!i_rstn      ) rt_fired <= 1'b0 ;
    else if (!i_cfg.uarten) rt_fired <= 1'b0 ;
    else if (rt_clear     ) rt_fired <= 1'b0 ;
    else if (rt_reach     ) rt_fired <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rt_event_register
    if      (!i_rstn      ) o_evt_rt <= 1'b0     ;
    else if (!i_cfg.uarten) o_evt_rt <= 1'b0     ;
    else                    o_evt_rt <= rt_reach ;
end

initial begin : check_fifo_depth
    if ((FIFO_DEPTH < 4) || ((FIFO_DEPTH & (FIFO_DEPTH - 1)) != 0)) $error("uart_core: FIFO_DEPTH must be a power of two, at least 4");
end

a_tx_pin_is_registered: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_tx == $past(tx_line))
) else $error("uart_core: o_tx is not the registered transmitter output");

a_rts_pin_is_registered: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_rts_n == $past(~(i_cfg.uarten & rts_int)))
) else $error("uart_core: o_rts_n is not the registered RTS level");

a_flush_drops_events: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (rx_push & i_rx_flush) |-> ~o_evt_rx_char & ~o_evt_ferr & ~o_evt_perr & ~o_evt_brk & ~o_evt_noise & ~o_evt_overrun
) else $error("uart_core: an RX flush in the push clock still raised an event");

a_overrun_reported: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (rx_push & o_rx_full & ~i_rx_flush) |-> (o_evt_overrun & ~o_evt_rx_char)
) else $error("uart_core: a character was lost without an overrun event");

a_received_has_room: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_evt_rx_char |-> ~o_rx_full
) else $error("uart_core: a character was accepted into a full FIFO");

a_rx_level_in_limit: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_rx_level <= fifo_limit)
) else $error("uart_core: RX occupancy above the FIFO limit");

a_tx_level_in_limit: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_tx_level <= fifo_limit)
) else $error("uart_core: TX occupancy above the FIFO limit");
endmodule
