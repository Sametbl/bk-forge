/*
 * Filename    : qspi.sv
 * Module Name : qspi
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : QSPI master: register file, two FIFOs and the shift engine, on the simple memory bus.
 */

module qspi #(
    parameter logic [31:0] BASE_ADDR  = 32'h1920_0000 ,
    parameter logic [31:0] ADDR_MASK  = 32'h0000_FFFF ,
    parameter logic [15:0] DIV_RESET  = 16'd4         ,
    parameter logic [15:0] IDLE_RESET = 16'd16        ,
    parameter logic [31:0] ID_VALUE   = 32'h5153_5001 ,
    parameter int unsigned FIFO_DEPTH = 32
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

    output logic         o_sck          ,
    output logic [3:0]   o_io           ,
    output logic [3:0]   o_io_oe        ,
    input  logic [3:0]   i_io           ,
    output logic [3:0]   o_cs_n         ,
    input  logic         i_data_ready   ,
    output logic         o_data_ready_sync ,

    input  logic         i_stream_en       ,
    input  logic         i_stream_tx_valid ,
    input  logic [7:0]   i_stream_tx_byte  ,
    input  logic [3:0]   i_stream_tx_tag   ,
    output logic         o_stream_tx_ready ,
    output logic         o_stream_rx_valid ,
    output logic [7:0]   o_stream_rx_byte  ,
    input  logic         i_stream_rx_ready ,
    input  logic         i_stream_cs_on    ,
    input  logic         i_stream_flush    ,
    output logic         o_stream_idle     ,

    output logic         o_intr
);

localparam int unsigned COUNT_W = $clog2(FIFO_DEPTH) + 1 ;

logic               enable          ;
logic               cpol            ;
logic               cpha            ;
logic               lsb_first       ;
logic               loopback        ;
logic               rx_ignore       ;
logic               cs_manual       ;
logic               cs_manual_on    ;
logic [1:0]         cs_select       ;
logic               wp_hold_high    ;
logic [2:0]         sample_dly      ;
logic [15:0]        div             ;
logic [15:0]        setup           ;
logic [15:0]        hold            ;
logic [15:0]        idle            ;

logic [2:0]         tx_push_count   ;
logic [3:0][11:0]   tx_wdata        ;
logic               tx_flush        ;
logic [2:0]         rx_pop_count    ;
logic               rx_flush        ;
logic               tx_pop          ;
logic [3:0][11:0]   tx_rdata        ;
logic               rx_push         ;
logic [7:0]         rx_wdata        ;
logic [3:0][7:0]    rx_rdata        ;
logic [3:0][7:0]    rx_wdata4       ;
logic               tx_empty        ;
logic               tx_full         ;
logic               rx_empty        ;
logic               rx_full         ;
logic [COUNT_W-1:0] tx_count        ;
logic [COUNT_W-1:0] rx_count        ;
logic [5:0]         tx_level        ;
logic [5:0]         rx_level        ;
logic               busy            ;
logic               cs_active       ;
logic               done            ;
logic               rx_overrun      ;
logic               stream          ;
logic [2:0]         reg_push_count  ;
logic [3:0][11:0]   reg_tx_wdata    ;
logic [2:0]         reg_pop_count   ;
logic               reg_tx_flush    ;
logic               reg_rx_flush    ;
logic               reg_cs_manual   ;
logic               reg_cs_on       ;
logic               reg_rx_ignore   ;

assign rx_overrun = (rx_push) & (rx_full) ;
assign rx_wdata4  = {24'h0, rx_wdata}     ;
assign tx_level   = 6'(tx_count)          ;
assign rx_level   = 6'(rx_count)          ;

qspi_reg #(
    .BASE_ADDR   (BASE_ADDR ),
    .ADDR_MASK   (ADDR_MASK ),
    .DIV_RESET   (DIV_RESET ),
    .IDLE_RESET  (IDLE_RESET),
    .ID_VALUE    (ID_VALUE  ),
    .FIFO_DEPTH  (FIFO_DEPTH)
) u_qspi_reg (
    .i_clk            (i_clk          ),
    .i_rstn           (i_rstn         ),
    .i_bus_addr       (i_bus_addr     ),
    .i_bus_wdata      (i_bus_wdata    ),
    .i_bus_bmask      (i_bus_bmask    ),
    .i_bus_wren       (i_bus_wren     ),
    .i_bus_valid      (i_bus_valid    ),
    .o_bus_rdata      (o_bus_rdata    ),
    .o_bus_hit        (o_bus_hit      ),
    .o_enable         (enable         ),
    .o_cpol           (cpol           ),
    .o_cpha           (cpha           ),
    .o_lsb_first      (lsb_first      ),
    .o_loopback       (loopback       ),
    .o_rx_ignore      (reg_rx_ignore  ),
    .o_cs_manual      (reg_cs_manual  ),
    .o_cs_manual_on   (reg_cs_on      ),
    .o_cs_select      (cs_select      ),
    .o_wp_hold_high   (wp_hold_high   ),
    .o_sample_dly     (sample_dly     ),
    .o_div            (div            ),
    .o_setup          (setup          ),
    .o_hold           (hold           ),
    .o_idle           (idle           ),
    .o_tx_push_count  (reg_push_count ),
    .o_tx_wdata       (reg_tx_wdata   ),
    .o_tx_flush       (reg_tx_flush   ),
    .o_rx_pop_count   (reg_pop_count  ),
    .i_rx_rdata       (rx_rdata       ),
    .o_rx_flush       (reg_rx_flush   ),
    .i_tx_empty       (tx_empty       ),
    .i_tx_full        (tx_full        ),
    .i_rx_empty       (rx_empty       ),
    .i_rx_full        (rx_full        ),
    .i_tx_level       (tx_level       ),
    .i_rx_level       (rx_level       ),
    .i_busy           (busy           ),
    .i_cs_active      (cs_active      ),
    .i_done           (done           ),
    .i_rx_overrun     (rx_overrun     ),
    .i_data_ready     (i_data_ready   ),
    .o_data_ready_sync(o_data_ready_sync),
    .o_intr           (o_intr         )
);

qspi_fifo #(
    .WIDTH  (12         ),
    .DEPTH  (FIFO_DEPTH )
) u_tx_fifo (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_flush       (tx_flush      ),
    .i_push_count  (tx_push_count ),
    .i_wr_data     (tx_wdata      ),
    .i_pop_count   ({2'b00, tx_pop}),
    .o_rd_data     (tx_rdata      ),
    .o_full        (tx_full       ),
    .o_empty       (tx_empty      ),
    .o_count       (tx_count      )
);

qspi_fifo #(
    .WIDTH  (8          ),
    .DEPTH  (FIFO_DEPTH )
) u_rx_fifo (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_flush       (rx_flush      ),
    .i_push_count  ({2'b00, rx_push}),
    .i_wr_data     (rx_wdata4     ),
    .i_pop_count   (rx_pop_count  ),
    .o_rd_data     (rx_rdata      ),
    .o_full        (rx_full       ),
    .o_empty       (rx_empty      ),
    .o_count       (rx_count      )
);

qspi_engine #(
    .RX_DEPTH  (FIFO_DEPTH )
) u_qspi_engine (
    .i_clk            (i_clk          ),
    .i_rstn           (i_rstn         ),
    .i_enable         (enable         ),
    .i_cpol           (cpol           ),
    .i_cpha           (cpha           ),
    .i_lsb_first      (lsb_first      ),
    .i_loopback       (loopback       ),
    .i_rx_ignore      (rx_ignore      ),
    .i_cs_manual      (cs_manual      ),
    .i_cs_manual_on   (cs_manual_on   ),
    .i_cs_select      (cs_select      ),
    .i_wp_hold_high   (wp_hold_high   ),
    .i_sample_dly     (sample_dly     ),
    .i_div            (div            ),
    .i_setup          (setup          ),
    .i_hold           (hold           ),
    .i_idle           (idle           ),
    .i_tx_empty       (tx_empty       ),
    .i_tx_data        (tx_rdata[0]    ),
    .o_tx_pop         (tx_pop         ),
    .i_rx_level       (rx_level       ),
    .o_rx_push        (rx_push        ),
    .o_rx_data        (rx_wdata       ),
    .o_sck            (o_sck          ),
    .o_io             (o_io           ),
    .o_io_oe          (o_io_oe        ),
    .i_io             (i_io           ),
    .o_cs_n           (o_cs_n         ),
    .o_busy           (busy           ),
    .o_cs_active      (cs_active      ),
    .o_done           (done           )
);

logic stream_push ;
logic stream_pop  ;

assign stream            = (i_stream_en)                                           ;
assign o_stream_tx_ready = (stream) & ~(tx_full)                                       ;
assign stream_push       = (o_stream_tx_ready) & (i_stream_tx_valid)                   ;
assign o_stream_rx_valid = (stream) & ~(rx_empty)                                      ;
assign o_stream_rx_byte  = rx_rdata[0][7:0]                                            ;
assign stream_pop        = (o_stream_rx_valid) & (i_stream_rx_ready)                   ;
assign o_stream_idle     = (tx_empty) & ~(busy)                                        ;

assign tx_push_count = (stream) ? {2'b00, stream_push} : reg_push_count                ;
assign tx_wdata      = (stream) ? {36'h0, i_stream_tx_tag, i_stream_tx_byte} : reg_tx_wdata ;
assign rx_pop_count  = (stream) ? {2'b00, stream_pop} : reg_pop_count                  ;
assign tx_flush      = (stream) ? (i_stream_flush) : reg_tx_flush                      ;
assign rx_flush      = (stream) ? (i_stream_flush) : reg_rx_flush                      ;
assign cs_manual     = (stream) | (reg_cs_manual)                                      ;
assign cs_manual_on  = (stream) ? (i_stream_cs_on) : reg_cs_on                         ;
assign rx_ignore     = (reg_rx_ignore) & ~(stream)                                     ;

endmodule
