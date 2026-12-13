/*
 * Filename    : spi.sv
 * Module Name : spi
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : SPI master: register file, two FIFOs and the shift engine, on the simple memory bus.
 */

module spi #(
    parameter logic [31:0] BASE_ADDR = 32'h1920_0000 ,
    parameter logic [31:0] ADDR_MASK = 32'h0000_FFFF ,
    parameter logic [15:0] DIV_RESET = 16'd4         ,
    parameter logic [15:0] IDLE_RESET= 16'd16        ,
    parameter logic [31:0] ID_VALUE  = 32'h5350_4901 ,
    parameter int unsigned FIFO_DEPTH= 64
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
    output logic         o_mosi         ,
    input  logic         i_miso         ,
    output logic [3:0]   o_cs_n         ,

    output logic         o_intr
);

localparam int unsigned LEVEL_W = $clog2(FIFO_DEPTH) + 1 ;

logic        enable       ;
logic        cpol         ;
logic        cpha         ;
logic        lsb_first    ;
logic        loopback     ;
logic        rx_ignore    ;
logic        cs_manual    ;
logic        cs_manual_on ;
logic [1:0]  cs_select    ;
logic [15:0] div          ;
logic [15:0] setup        ;
logic [15:0] hold         ;
logic [15:0] idle         ;

logic        tx_push      ;
logic [7:0]  tx_wdata     ;
logic        tx_flush     ;
logic        rx_pop       ;
logic        rx_flush     ;
logic        tx_pop       ;
logic [7:0]  tx_rdata     ;
logic        rx_push      ;
logic [7:0]  rx_wdata     ;
logic [7:0]  rx_rdata     ;
logic        tx_empty     ;
logic        tx_full      ;
logic        rx_empty     ;
logic        rx_full      ;
logic [LEVEL_W-1:0] tx_level ;
logic [LEVEL_W-1:0] rx_level ;
logic        busy         ;
logic        cs_active    ;
logic        done         ;
logic        rx_overrun   ;

assign rx_overrun = (rx_push) & (rx_full) ;

spi_reg #(
    .BASE_ADDR  (BASE_ADDR ),
    .ADDR_MASK  (ADDR_MASK ),
    .DIV_RESET  (DIV_RESET ),
    .IDLE_RESET (IDLE_RESET),
    .ID_VALUE   (ID_VALUE  ),
    .FIFO_DEPTH (FIFO_DEPTH)
) u_spi_reg (
    .i_clk           (i_clk         ),
    .i_rstn          (i_rstn        ),
    .i_bus_addr      (i_bus_addr    ),
    .i_bus_wdata     (i_bus_wdata   ),
    .i_bus_bmask     (i_bus_bmask   ),
    .i_bus_wren      (i_bus_wren    ),
    .i_bus_valid     (i_bus_valid   ),
    .o_bus_rdata     (o_bus_rdata   ),
    .o_bus_hit       (o_bus_hit     ),
    .o_enable        (enable        ),
    .o_cpol          (cpol          ),
    .o_cpha          (cpha          ),
    .o_lsb_first     (lsb_first     ),
    .o_loopback      (loopback      ),
    .o_rx_ignore     (rx_ignore     ),
    .o_cs_manual     (cs_manual     ),
    .o_cs_manual_on  (cs_manual_on  ),
    .o_cs_select     (cs_select     ),
    .o_div           (div           ),
    .o_setup         (setup         ),
    .o_hold          (hold          ),
    .o_idle          (idle          ),
    .o_tx_push       (tx_push       ),
    .o_tx_wdata      (tx_wdata      ),
    .o_tx_flush      (tx_flush      ),
    .o_rx_pop        (rx_pop        ),
    .i_rx_rdata      (rx_rdata      ),
    .o_rx_flush      (rx_flush      ),
    .i_tx_empty      (tx_empty      ),
    .i_tx_full       (tx_full       ),
    .i_rx_empty      (rx_empty      ),
    .i_rx_full       (rx_full       ),
    .i_tx_level      (tx_level      ),
    .i_rx_level      (rx_level      ),
    .i_busy          (busy          ),
    .i_cs_active     (cs_active     ),
    .i_done          (done          ),
    .i_rx_overrun    (rx_overrun    ),
    .o_intr          (o_intr        )
);

spi_fifo #(
    .WIDTH  (8  ),
    .DEPTH  (FIFO_DEPTH )
) u_tx_fifo (
    .i_clk      (i_clk     ),
    .i_rstn     (i_rstn    ),
    .i_flush    (tx_flush  ),
    .i_push     (tx_push   ),
    .i_wr_data  (tx_wdata  ),
    .i_pop      (tx_pop    ),
    .o_rd_data  (tx_rdata  ),
    .o_full     (tx_full   ),
    .o_empty    (tx_empty  ),
    .o_count    (tx_level  )
);

spi_fifo #(
    .WIDTH  (8  ),
    .DEPTH  (FIFO_DEPTH )
) u_rx_fifo (
    .i_clk      (i_clk     ),
    .i_rstn     (i_rstn    ),
    .i_flush    (rx_flush  ),
    .i_push     (rx_push   ),
    .i_wr_data  (rx_wdata  ),
    .i_pop      (rx_pop    ),
    .o_rd_data  (rx_rdata  ),
    .o_full     (rx_full   ),
    .o_empty    (rx_empty  ),
    .o_count    (rx_level  )
);

spi_engine #(
    .RX_DEPTH  (FIFO_DEPTH )
) u_spi_engine (
    .i_clk           (i_clk         ),
    .i_rstn          (i_rstn        ),
    .i_enable        (enable        ),
    .i_cpol          (cpol          ),
    .i_cpha          (cpha          ),
    .i_lsb_first     (lsb_first     ),
    .i_loopback      (loopback      ),
    .i_rx_ignore     (rx_ignore     ),
    .i_cs_manual     (cs_manual     ),
    .i_cs_manual_on  (cs_manual_on  ),
    .i_cs_select     (cs_select     ),
    .i_div           (div           ),
    .i_setup         (setup         ),
    .i_hold          (hold          ),
    .i_idle          (idle          ),
    .i_tx_empty      (tx_empty      ),
    .i_tx_data       (tx_rdata      ),
    .o_tx_pop        (tx_pop        ),
    .i_rx_level      (rx_level      ),
    .o_rx_push       (rx_push       ),
    .o_rx_data       (rx_wdata      ),
    .o_sck           (o_sck         ),
    .o_mosi          (o_mosi        ),
    .i_miso          (i_miso        ),
    .o_cs_n          (o_cs_n        ),
    .o_busy          (busy          ),
    .o_cs_active     (cs_active     ),
    .o_done          (done          )
);

endmodule
