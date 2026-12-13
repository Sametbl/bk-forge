/*
 * Filename    : i2c.sv
 * Module Name : i2c
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : I2C master and target: register block, five FIFOs, byte engine, bit engine and target engine.
 */

module i2c
    import i2c_pkg::* ;
#(
    parameter logic [31:0] BASE_ADDR       = 32'h1930_0000 ,
    parameter logic [31:0] ADDR_MASK       = 32'h0000_FFFF ,
    parameter int unsigned FIFO_DEPTH      = 16            ,
    parameter int unsigned CMD_DEPTH       = 8             ,
    parameter int unsigned FILTER_STAGES   = 3             ,
    parameter bit          MULTI_MASTER    = 1'b0          ,
    parameter int unsigned BUSY_LIMIT      = 16000000      ,
    parameter int unsigned STRETCH_LIMIT   = 16000000      ,
    parameter logic [15:0] SCL_LOW_RESET   = 16'd250       ,
    parameter logic [15:0] SCL_HIGH_RESET  = 16'd240       ,
    parameter logic [31:0] VERSION         = 32'h0001_0200 ,
    parameter int unsigned TGT_SETUP_CLKS  = 16
)(

    input  logic         i_clk         ,
    input  logic         i_rstn        ,

    input  logic [31:0]  i_bus_addr    ,
    input  logic [31:0]  i_bus_wdata   ,
    input  logic [3:0]   i_bus_bmask   ,
    input  logic         i_bus_wren    ,
    input  logic         i_bus_valid   ,
    output logic [31:0]  o_bus_rdata   ,
    output logic         o_bus_hit     ,

    output logic         o_scl_oe      ,
    output logic         o_sda_oe      ,
    input  logic         i_scl         ,
    input  logic         i_sda         ,

    output logic         o_intr
);

localparam int unsigned CMD_COUNT_W = $clog2(CMD_DEPTH)  + 1 ;
localparam int unsigned DATA_COUNT_W = $clog2(FIFO_DEPTH) + 1 ;

logic              enable       ;
logic              clear        ;
logic [15:0]       scl_low      ;
logic [15:0]       scl_high     ;
logic [4:0]        filter_stages ;
logic [15:0]       timeout_ticks ;
logic              cmd_push     ;
logic [CMD_W -1:0] cmd_wr_data  ;
logic              tx_push      ;
logic [7:0]        tx_wr_data   ;
logic              rx_pop       ;
logic [7:0]        rx_rd_data   ;
logic              bus_busy     ;
logic              own          ;
logic              active       ;
logic              scl_level    ;
logic              sda_level    ;
logic              done_event   ;
logic              nack_event   ;
logic              arb_event    ;
logic              timeout_event ;
logic              stuck_event   ;
logic              bus_error     ;

logic              tgt_en        ;
logic              tgt_clear     ;
logic [6:0]        tgt_addr      ;
logic              tgt_tx_push   ;
logic [7:0]        tgt_tx_wr_data ;
logic              tgt_rx_pop    ;
logic [7:0]        tgt_rx_rd_data ;
logic              tgt_tx_full   ;
logic              tgt_tx_empty  ;
logic              tgt_rx_full   ;
logic              tgt_rx_empty  ;
logic [DATA_COUNT_W -1:0] tgt_tx_count ;
logic [DATA_COUNT_W -1:0] tgt_rx_count ;
logic              tgt_addressed ;
logic              tgt_host_read ;
logic              tgt_stretching ;
logic              tgt_tx_need   ;
logic              tgt_start     ;
logic              tgt_stop      ;
logic              tgt_rx_ovf    ;

logic              cmd_full     ;
logic              cmd_empty    ;
logic              tx_full      ;
logic              tx_empty     ;
logic              rx_full      ;
logic              rx_empty     ;
logic [CMD_COUNT_W -1:0]  cmd_count ;
logic [DATA_COUNT_W -1:0] tx_count  ;
logic [DATA_COUNT_W -1:0] rx_count  ;

i2c_reg #(
    .BASE_ADDR       (BASE_ADDR       ),
    .ADDR_MASK       (ADDR_MASK       ),
    .SCL_LOW_RESET   (SCL_LOW_RESET   ),
    .SCL_HIGH_RESET  (SCL_HIGH_RESET  ),
    .FILTER_RESET    (5'(FILTER_STAGES)),
    .VERSION         (VERSION         )
) u_i2c_reg (
    .i_clk         (i_clk                   ),
    .i_rstn        (i_rstn                  ),
    .i_bus_addr    (i_bus_addr              ),
    .i_bus_wdata   (i_bus_wdata             ),
    .i_bus_bmask   (i_bus_bmask             ),
    .i_bus_wren    (i_bus_wren              ),
    .i_bus_valid   (i_bus_valid             ),
    .o_bus_rdata   (o_bus_rdata             ),
    .o_bus_hit     (o_bus_hit               ),
    .o_enable      (enable                  ),
    .o_clear       (clear                   ),
    .o_scl_low     (scl_low                 ),
    .o_scl_high    (scl_high                ),
    .o_filter_stages (filter_stages         ),
    .o_timeout_ticks (timeout_ticks         ),
    .o_cmd_push    (cmd_push                ),
    .o_cmd_data    (cmd_wr_data             ),
    .o_tx_push     (tx_push                 ),
    .o_tx_data     (tx_wr_data              ),
    .o_rx_pop      (rx_pop                  ),
    .i_rx_data     (rx_rd_data              ),
    .i_cmd_full    (cmd_full                ),
    .i_cmd_empty   (cmd_empty               ),
    .i_tx_full     (tx_full                 ),
    .i_tx_empty    (tx_empty                ),
    .i_rx_full     (rx_full                 ),
    .i_rx_empty    (rx_empty                ),
    .i_cmd_count   (8'(cmd_count)           ),
    .i_tx_count    (8'(tx_count)            ),
    .i_rx_count    (8'(rx_count)            ),
    .i_bus_busy    (bus_busy                ),
    .i_own         (own                     ),
    .i_active      (active                  ),
    .i_scl_level   (scl_level               ),
    .i_sda_level   (sda_level               ),
    .i_done_event  (done_event              ),
    .i_nack_event  (nack_event              ),
    .i_arb_event   (arb_event               ),
    .i_timeout     (timeout_event | stuck_event ),
    .i_bus_error   (bus_error               ),
    .o_tgt_en        (tgt_en          ),
    .o_tgt_clear     (tgt_clear       ),
    .o_tgt_addr      (tgt_addr        ),
    .o_tgt_tx_push   (tgt_tx_push     ),
    .o_tgt_tx_data   (tgt_tx_wr_data  ),
    .o_tgt_rx_pop    (tgt_rx_pop      ),
    .i_tgt_rx_data   (tgt_rx_rd_data  ),
    .i_tgt_tx_full   (tgt_tx_full     ),
    .i_tgt_tx_empty  (tgt_tx_empty    ),
    .i_tgt_rx_full   (tgt_rx_full     ),
    .i_tgt_rx_empty  (tgt_rx_empty    ),
    .i_tgt_tx_count  (8'(tgt_tx_count)),
    .i_tgt_rx_count  (8'(tgt_rx_count)),
    .i_tgt_addressed (tgt_addressed   ),
    .i_tgt_host_read (tgt_host_read   ),
    .i_tgt_stretching (tgt_stretching ),
    .i_tgt_tx_need   (tgt_tx_need     ),
    .i_tgt_start     (tgt_start       ),
    .i_tgt_stop      (tgt_stop        ),
    .i_tgt_rx_ovf    (tgt_rx_ovf      ),
    .o_intr        (o_intr                  )
);

logic              flush_queues ;
logic              cmd_pop      ;
logic [CMD_W -1:0] cmd_rd_data  ;
logic              tx_pop       ;
logic [7:0]        tx_rd_data   ;
logic              rx_push      ;
logic [7:0]        rx_wr_data   ;

i2c_fifo #(
    .WIDTH  (CMD_W     ),
    .DEPTH  (CMD_DEPTH )
) u_cmd_fifo (
    .i_clk      (i_clk                  ),
    .i_rstn     (i_rstn                 ),
    .i_clear    (clear | flush_queues   ),
    .i_push     (cmd_push               ),
    .i_wr_data  (cmd_wr_data            ),
    .i_pop      (cmd_pop                ),
    .o_rd_data  (cmd_rd_data            ),
    .o_full     (cmd_full               ),
    .o_empty    (cmd_empty              ),
    .o_count    (cmd_count              )
);

i2c_fifo #(
    .WIDTH  (8          ),
    .DEPTH  (FIFO_DEPTH )
) u_tx_fifo (
    .i_clk      (i_clk                  ),
    .i_rstn     (i_rstn                 ),
    .i_clear    (clear | flush_queues   ),
    .i_push     (tx_push                ),
    .i_wr_data  (tx_wr_data             ),
    .i_pop      (tx_pop                 ),
    .o_rd_data  (tx_rd_data             ),
    .o_full     (tx_full                ),
    .o_empty    (tx_empty               ),
    .o_count    (tx_count               )
);

i2c_fifo #(
    .WIDTH  (8          ),
    .DEPTH  (FIFO_DEPTH )
) u_rx_fifo (
    .i_clk      (i_clk                  ),
    .i_rstn     (i_rstn                 ),
    .i_clear    (clear                  ),
    .i_push     (rx_push                ),
    .i_wr_data  (rx_wr_data             ),
    .i_pop      (rx_pop                 ),
    .o_rd_data  (rx_rd_data             ),
    .o_full     (rx_full                ),
    .o_empty    (rx_empty               ),
    .o_count    (rx_count               )
);

logic       engine_abort ;
logic       op_valid     ;
logic [1:0] op           ;
logic       op_bit       ;
logic       op_done      ;
logic       rx_bit       ;
logic       arb_lost     ;
logic       timeout      ;

assign engine_abort = (clear) | ~(enable) ;

i2c_byte_ctrl u_byte_ctrl (
    .i_clk           (i_clk         ),
    .i_rstn          (i_rstn        ),
    .i_enable        (enable        ),
    .i_abort         (engine_abort  ),
    .i_cmd_empty     (cmd_empty     ),
    .i_cmd_data      (cmd_rd_data   ),
    .o_cmd_pop       (cmd_pop       ),
    .i_tx_empty      (tx_empty      ),
    .i_tx_data       (tx_rd_data    ),
    .o_tx_pop        (tx_pop        ),
    .i_rx_full       (rx_full       ),
    .o_rx_push       (rx_push       ),
    .o_rx_data       (rx_wr_data    ),
    .o_op_valid      (op_valid      ),
    .o_op            (op            ),
    .o_op_bit        (op_bit        ),
    .i_op_done       (op_done       ),
    .i_rx_bit        (rx_bit        ),
    .i_arb_lost      (arb_lost      ),
    .i_timeout       (timeout       ),
    .i_own           (own           ),
    .o_flush_queues  (flush_queues  ),
    .o_done_event    (done_event    ),
    .o_nack_event    (nack_event    ),
    .o_arb_event     (arb_event     ),
    .o_timeout_event (timeout_event ),
    .o_active        (active        )
);

logic mst_scl_oe ;
logic mst_sda_oe ;

i2c_bit_ctrl #(
    .MULTI_MASTER  (MULTI_MASTER  ),
    .BUSY_LIMIT    (BUSY_LIMIT    ),
    .STRETCH_LIMIT (STRETCH_LIMIT )
) u_bit_ctrl (
    .i_clk        (i_clk         ),
    .i_rstn       (i_rstn        ),
    .i_abort      (engine_abort  ),
    .i_scl_low    (scl_low       ),
    .i_scl_high   (scl_high      ),
    .i_filter_stages (filter_stages ),
    .i_timeout_ticks (timeout_ticks ),
    .i_op_valid   (op_valid & ~tgt_addressed ),
    .i_op         (op            ),
    .i_op_bit     (op_bit        ),
    .o_op_done    (op_done       ),
    .o_rx_bit     (rx_bit        ),
    .o_arb_lost   (arb_lost      ),
    .o_timeout    (timeout       ),
    .o_stuck_event (stuck_event  ),
    .o_bus_error  (bus_error     ),
    .o_bus_busy   (bus_busy      ),
    .o_own        (own           ),
    .o_scl_oe     (mst_scl_oe    ),
    .o_sda_oe     (mst_sda_oe    ),
    .i_scl        (i_scl         ),
    .i_sda        (i_sda         ),
    .o_scl_level  (scl_level     ),
    .o_sda_level  (sda_level     )
);

logic       tgt_tx_pop     ;
logic [7:0] tgt_tx_rd_data ;
logic       tgt_rx_push    ;
logic [7:0] tgt_rx_wr_data ;
logic       tgt_scl_oe     ;
logic       tgt_sda_oe     ;

i2c_fifo #(
    .WIDTH  (8          ),
    .DEPTH  (FIFO_DEPTH )
) u_tgt_tx_fifo (
    .i_clk      (i_clk                  ),
    .i_rstn     (i_rstn                 ),
    .i_clear    (tgt_clear              ),
    .i_push     (tgt_tx_push            ),
    .i_wr_data  (tgt_tx_wr_data         ),
    .i_pop      (tgt_tx_pop             ),
    .o_rd_data  (tgt_tx_rd_data         ),
    .o_full     (tgt_tx_full            ),
    .o_empty    (tgt_tx_empty           ),
    .o_count    (tgt_tx_count           )
);

i2c_fifo #(
    .WIDTH  (8          ),
    .DEPTH  (FIFO_DEPTH )
) u_tgt_rx_fifo (
    .i_clk      (i_clk                  ),
    .i_rstn     (i_rstn                 ),
    .i_clear    (tgt_clear              ),
    .i_push     (tgt_rx_push            ),
    .i_wr_data  (tgt_rx_wr_data         ),
    .i_pop      (tgt_rx_pop             ),
    .o_rd_data  (tgt_rx_rd_data         ),
    .o_full     (tgt_rx_full            ),
    .o_empty    (tgt_rx_empty           ),
    .o_count    (tgt_rx_count           )
);

i2c_target #(
    .SETUP_CLKS (TGT_SETUP_CLKS )
) u_target (
    .i_clk          (i_clk          ),
    .i_rstn         (i_rstn         ),
    .i_en           (tgt_en         ),
    .i_clear        (tgt_clear      ),
    .i_addr         (tgt_addr       ),
    .i_own          (own            ),
    .i_scl          (scl_level      ),
    .i_sda          (sda_level      ),
    .o_rx_push      (tgt_rx_push    ),
    .o_rx_data      (tgt_rx_wr_data ),
    .i_rx_full      (tgt_rx_full    ),
    .o_tx_pop       (tgt_tx_pop     ),
    .i_tx_data      (tgt_tx_rd_data ),
    .i_tx_empty     (tgt_tx_empty   ),
    .o_addressed    (tgt_addressed  ),
    .o_host_read    (tgt_host_read  ),
    .o_stretching   (tgt_stretching ),
    .o_tx_need      (tgt_tx_need    ),
    .o_start_event  (tgt_start      ),
    .o_stop_event   (tgt_stop       ),
    .o_rx_ovf_event (tgt_rx_ovf     ),
    .o_scl_oe       (tgt_scl_oe     ),
    .o_sda_oe       (tgt_sda_oe     )
);

assign o_scl_oe = (mst_scl_oe) | (tgt_scl_oe) ;
assign o_sda_oe = (mst_sda_oe) | (tgt_sda_oe) ;

endmodule
