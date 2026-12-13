/*
 * Filename    : uart.sv
 * Module Name : uart
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : PL011 compatible UART: register file plus serial datapath, on the simple memory bus.
 */

`include "global_defines.svh"
import uart_pkg::*;

module uart #(
    parameter logic [31:0] BASE_ADDR  = `UART0_BASE_ADDR ,
    parameter logic [31:0] ADDR_MASK  = `UART_ADDR_MASK  ,
    parameter int unsigned FIFO_DEPTH = `UART_FIFO_DEPTH ,
    parameter logic [31:0] PERIPH_ID  = `UART_PERIPH_ID  ,
    parameter logic [31:0] PCELL_ID   = `UART_PCELL_ID   ,
    parameter logic [15:0] IBRD_RESET = `UART_IBRD_RESET ,
    parameter logic [5:0]  FBRD_RESET = `UART_FBRD_RESET ,
    parameter logic [31:0] LCRH_RESET = `UART_LCRH_RESET ,
    parameter logic [31:0] CR_RESET   = `UART_CR_RESET   ,
    parameter logic [31:0] IFLS_RESET = `UART_IFLS_RESET ,
    parameter logic [31:0] RTOR_RESET = `UART_RTOR_RESET ,
    parameter string       LOG_NAME   = ""
)(

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_bus_addr     ,
    input  logic [31:0]  i_bus_wdata    ,
    input  logic [3:0]   i_bus_bmask    ,
    input  logic         i_bus_wren     ,
    input  logic         i_bus_valid    ,
    output logic [31:0]  o_bus_rdata    ,
    output logic         o_bus_hit      ,

    output logic         o_tx           ,
    input  logic         i_rx           ,
    output logic         o_rts_n        ,
    input  logic         i_cts_n        ,

    output logic         o_intr
);

localparam int unsigned LvlW = $clog2(FIFO_DEPTH) + 1 ;

uart_cfg_t               cfg        ;
logic [LvlW -1:0]        rx_trigger ;
logic                    tx_push    ;
logic [UART_DATA_W -1:0] tx_wdata   ;
logic                    tx_flush   ;
logic                    rx_pop     ;
uart_rx_entry_t          rx_entry   ;
logic                    rx_flush   ;

logic             tx_empty    ;
logic             tx_full     ;
logic             rx_empty    ;
logic             rx_full     ;
logic [LvlW -1:0] tx_level    ;
logic [LvlW -1:0] rx_level    ;
logic             busy        ;
logic             line_busy   ;
logic             rx_busy     ;
logic             cts_level   ;
logic             rts_level   ;
logic             evt_rx_char ;
logic             evt_ferr    ;
logic             evt_perr    ;
logic             evt_brk     ;
logic             evt_noise   ;
logic             evt_overrun ;
logic             evt_rt      ;
logic             evt_idle    ;
logic             evt_txc     ;
logic             evt_cts     ;

uart_reg #(
    .BASE_ADDR   (BASE_ADDR  ),
    .ADDR_MASK   (ADDR_MASK  ),
    .FIFO_DEPTH  (FIFO_DEPTH ),
    .PERIPH_ID   (PERIPH_ID  ),
    .PCELL_ID    (PCELL_ID   ),
    .IBRD_RESET  (IBRD_RESET ),
    .FBRD_RESET  (FBRD_RESET ),
    .LCRH_RESET  (LCRH_RESET ),
    .CR_RESET    (CR_RESET   ),
    .IFLS_RESET  (IFLS_RESET ),
    .RTOR_RESET  (RTOR_RESET )
) u_reg (
    .i_clk          (i_clk       ),
    .i_rstn         (i_rstn      ),
    .i_bus_addr     (i_bus_addr  ),
    .i_bus_wdata    (i_bus_wdata ),
    .i_bus_bmask    (i_bus_bmask ),
    .i_bus_wren     (i_bus_wren  ),
    .i_bus_valid    (i_bus_valid ),
    .o_bus_rdata    (o_bus_rdata ),
    .o_bus_hit      (o_bus_hit   ),
    .o_cfg          (cfg         ),
    .o_rx_trigger   (rx_trigger  ),
    .o_tx_push      (tx_push     ),
    .o_tx_wdata     (tx_wdata    ),
    .o_tx_flush     (tx_flush    ),
    .o_rx_pop       (rx_pop      ),
    .i_rx_entry     (rx_entry    ),
    .o_rx_flush     (rx_flush    ),
    .i_tx_empty     (tx_empty    ),
    .i_tx_full      (tx_full     ),
    .i_rx_empty     (rx_empty    ),
    .i_rx_full      (rx_full     ),
    .i_tx_level     (tx_level    ),
    .i_rx_level     (rx_level    ),
    .i_busy         (busy        ),
    .i_line_busy    (line_busy   ),
    .i_rx_busy      (rx_busy     ),
    .i_cts_level    (cts_level   ),
    .i_rts_level    (rts_level   ),
    .i_evt_ferr     (evt_ferr    ),
    .i_evt_perr     (evt_perr    ),
    .i_evt_brk      (evt_brk     ),
    .i_evt_noise    (evt_noise   ),
    .i_evt_overrun  (evt_overrun ),
    .i_evt_rt       (evt_rt      ),
    .i_evt_idle     (evt_idle    ),
    .i_evt_txc      (evt_txc     ),
    .i_evt_cts      (evt_cts     ),
    .o_intr         (o_intr      )
);

uart_core #(
    .FIFO_DEPTH  (FIFO_DEPTH ),
    .LOG_NAME    (LOG_NAME   )
) u_core (
    .i_clk          (i_clk       ),
    .i_rstn         (i_rstn      ),
    .i_cfg          (cfg         ),
    .i_rx_trigger   (rx_trigger  ),
    .i_tx_push      (tx_push     ),
    .i_tx_wdata     (tx_wdata    ),
    .i_tx_flush     (tx_flush    ),
    .i_rx_pop       (rx_pop      ),
    .o_rx_entry     (rx_entry    ),
    .i_rx_flush     (rx_flush    ),
    .o_tx_empty     (tx_empty    ),
    .o_tx_full      (tx_full     ),
    .o_rx_empty     (rx_empty    ),
    .o_rx_full      (rx_full     ),
    .o_tx_level     (tx_level    ),
    .o_rx_level     (rx_level    ),
    .o_busy         (busy        ),
    .o_line_busy    (line_busy   ),
    .o_rx_busy      (rx_busy     ),
    .o_evt_rx_char  (evt_rx_char ),
    .o_evt_ferr     (evt_ferr    ),
    .o_evt_perr     (evt_perr    ),
    .o_evt_brk      (evt_brk     ),
    .o_evt_noise    (evt_noise   ),
    .o_evt_overrun  (evt_overrun ),
    .o_evt_rt       (evt_rt      ),
    .o_evt_idle     (evt_idle    ),
    .o_evt_txc      (evt_txc     ),
    .o_evt_cts      (evt_cts     ),
    .o_tx           (o_tx        ),
    .i_rx           (i_rx        ),
    .o_rts_n        (o_rts_n     ),
    .i_cts_n        (i_cts_n     ),
    .o_cts_level    (cts_level   ),
    .o_rts_level    (rts_level   )
);

a_outputs_known: assert property (@(posedge i_clk) disable iff (i_rstn !== 1'b1)
    !$isunknown({o_tx, o_rts_n, o_intr})
) else $error("uart: o_tx, o_rts_n or o_intr is X or Z");

a_dr_read_gap : assert property (@(posedge i_clk) disable iff (!i_rstn) u_reg.rd_dr |=> ~u_reg.rd_dr) else $error("uart: two DR reads in consecutive clocks would merge");
a_dr_write_gap: assert property (@(posedge i_clk) disable iff (!i_rstn) u_reg.wr_dr |=> ~u_reg.wr_dr) else $error("uart: two DR writes in consecutive clocks would merge");
endmodule
