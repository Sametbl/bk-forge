/*
 * Filename    : uart_tl_wrapper.sv
 * Module Name : uart_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The UART behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module uart_tl_wrapper #(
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

    input  logic         i_clk     ,
    input  logic         i_rstn    ,

    input  tl_a_chan_t   i_a       ,
    input  logic         i_a_valid ,
    output logic         o_a_ready ,

    output tl_d_chan_t   o_d       ,
    output logic         o_d_valid ,
    input  logic         i_d_ready ,

    output logic         o_tx      ,
    input  logic         i_rx      ,
    output logic         o_rts_n   ,
    input  logic         i_cts_n   ,

    output logic         o_intr
);

logic [TL_ADDR_W -1:0] mem_addr  ;
logic [TL_DATA_W -1:0] mem_wdata ;
logic [TL_MASK_W -1:0] mem_bmsk  ;
logic                  mem_wren  ;
logic                  mem_valid ;
logic [31:0]           mem_rdata ;
logic                  mem_hit   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_uart_dev (
    .i_clk         (i_clk     ),
    .i_rstn        (i_rstn    ),
    .i_a           (i_a       ),
    .i_a_valid     (i_a_valid ),
    .o_a_ready     (o_a_ready ),
    .o_d           (o_d       ),
    .o_d_valid     (o_d_valid ),
    .i_d_ready     (i_d_ready ),
    .o_mem_addr    (mem_addr  ),
    .o_mem_wdata   (mem_wdata ),
    .o_mem_bmsk    (mem_bmsk  ),
    .o_mem_wren    (mem_wren  ),
    .o_mem_amo_en  (          ),
    .o_mem_amo_op  (          ),
    .o_mem_valid   (mem_valid ),
    .i_mem_ready   (1'b1      ),
    .i_mem_rdata   (mem_rdata ),
    .i_mem_valid   (mem_valid ),
    .i_mem_err     (1'b0      ),
    .o_mem_ready   (          )
);

uart #(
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
    .RTOR_RESET  (RTOR_RESET ),
    .LOG_NAME    (LOG_NAME   )
) u_uart (
    .i_clk        (i_clk     ),
    .i_rstn       (i_rstn    ),
    .i_bus_addr   (mem_addr  ),
    .i_bus_wdata  (mem_wdata ),
    .i_bus_bmask  (mem_bmsk  ),
    .i_bus_wren   (mem_wren  ),
    .i_bus_valid  (mem_valid ),
    .o_bus_rdata  (mem_rdata ),
    .o_bus_hit    (mem_hit   ),
    .o_tx         (o_tx      ),
    .i_rx         (i_rx      ),
    .o_rts_n      (o_rts_n   ),
    .i_cts_n      (i_cts_n   ),
    .o_intr       (o_intr       )
);

endmodule
