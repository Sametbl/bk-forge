/*
 * Filename    : spi_reg.sv
 * Module Name : spi_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register file and interrupt logic of the SPI master, on the simple memory bus.
 */

module spi_reg #(
    parameter logic [31:0] BASE_ADDR   = 32'h1920_0000 ,
    parameter logic [31:0] ADDR_MASK   = 32'h0000_FFFF ,
    parameter logic [15:0] DIV_RESET   = 16'd4         ,
    parameter logic [15:0] IDLE_RESET  = 16'd16        ,
    parameter logic [31:0] ID_VALUE    = 32'h5350_4901 ,
    parameter int unsigned FIFO_DEPTH  = 64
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

    output logic         o_enable       ,
    output logic         o_cpol         ,
    output logic         o_cpha         ,
    output logic         o_lsb_first    ,
    output logic         o_loopback     ,
    output logic         o_rx_ignore    ,
    output logic         o_cs_manual    ,
    output logic         o_cs_manual_on ,
    output logic [1:0]   o_cs_select    ,
    output logic [15:0]  o_div          ,
    output logic [15:0]  o_setup        ,
    output logic [15:0]  o_hold         ,
    output logic [15:0]  o_idle         ,

    output logic         o_tx_push      ,
    output logic [7:0]   o_tx_wdata     ,
    output logic         o_tx_flush     ,
    output logic         o_rx_pop       ,
    input  logic [7:0]   i_rx_rdata     ,
    output logic         o_rx_flush     ,

    input  logic         i_tx_empty     ,
    input  logic         i_tx_full      ,
    input  logic         i_rx_empty     ,
    input  logic         i_rx_full      ,
    input  logic [$clog2(FIFO_DEPTH):0] i_tx_level ,
    input  logic [$clog2(FIFO_DEPTH):0] i_rx_level ,
    input  logic         i_busy         ,
    input  logic         i_cs_active    ,
    input  logic         i_done         ,
    input  logic         i_rx_overrun   ,

    output logic         o_intr
);

localparam logic [7:0] OFF_CTRL     = 8'h00 ;
localparam logic [7:0] OFF_STATUS   = 8'h04 ;
localparam logic [7:0] OFF_DIV      = 8'h08 ;
localparam logic [7:0] OFF_CS_TIME  = 8'h0C ;
localparam logic [7:0] OFF_TXDATA   = 8'h10 ;
localparam logic [7:0] OFF_RXDATA   = 8'h14 ;
localparam logic [7:0] OFF_INT_EN   = 8'h18 ;
localparam logic [7:0] OFF_INT_STAT = 8'h1C ;
localparam logic [7:0] OFF_CS_IDLE  = 8'h20 ;
localparam logic [7:0] OFF_FIFO_THR = 8'h24 ;
localparam logic [7:0] OFF_FIFO_CMD = 8'h28 ;
localparam logic [7:0] OFF_ID       = 8'h2C ;

localparam int unsigned LEVEL_FIELD = 7 ;

`ifdef SIM
generate
    if ((FIFO_DEPTH < 2) || (FIFO_DEPTH > 64)) begin : g_depth_check
        $error("spi_reg: FIFO_DEPTH = %0d, the 7-bit level fields hold 2 to 64", FIFO_DEPTH);
    end
endgenerate
`endif

localparam logic [31:0] MSK_CTRL     = 32'h0000_03FF ;
localparam logic [31:0] MSK_INT      = 32'h0000_03FF ;
localparam logic [31:0] LCK_RUN      = 32'h0000_032E ;
localparam logic [31:0] LCK_CS       = 32'h0000_0302 ;
localparam logic [31:0] MSK_THR      = 32'h0000_7F7F ;

logic        region_hit ;
logic        page_hit   ;
logic        aligned    ;
logic [7:0]  offset     ;
logic [31:0] bus_wmask  ;
logic [31:0] wdata_lane ;
logic        bus_write  ;
logic        bus_read   ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                                  ;
assign page_hit   = (region_hit) & (((i_bus_addr & ADDR_MASK) & ~32'h0000_00FF) == 32'h0)                    ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                               ;
assign offset     = (i_bus_addr[7:0]) & (8'hFC)                                                              ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}}    ;
assign wdata_lane = (i_bus_wdata) & (bus_wmask)                                                              ;
assign bus_write  = (i_bus_valid) &  (i_bus_wren) & (page_hit) & (aligned)                                   ;
assign bus_read   = (i_bus_valid) & ~(i_bus_wren) & (page_hit) & (aligned)                                   ;
assign o_bus_hit  = (region_hit)                                                                             ;

logic wr_ctrl     ;
logic wr_div      ;
logic wr_cs_time  ;
logic wr_cs_idle  ;
logic wr_txdata   ;
logic wr_int_en   ;
logic wr_int_stat ;
logic wr_fifo_thr ;
logic wr_fifo_cmd ;
logic rd_rxdata   ;
logic wr_txdata_q ;
logic rd_rxdata_q ;

assign wr_ctrl     = (bus_write) & (offset == OFF_CTRL    ) ;
assign wr_div      = (bus_write) & (offset == OFF_DIV     ) ;
assign wr_cs_time  = (bus_write) & (offset == OFF_CS_TIME ) ;
assign wr_cs_idle  = (bus_write) & (offset == OFF_CS_IDLE ) ;
assign wr_txdata   = (bus_write) & (offset == OFF_TXDATA  ) ;
assign wr_int_en   = (bus_write) & (offset == OFF_INT_EN  ) ;
assign wr_int_stat = (bus_write) & (offset == OFF_INT_STAT) ;
assign wr_fifo_thr = (bus_write) & (offset == OFF_FIFO_THR) ;
assign wr_fifo_cmd = (bus_write) & (offset == OFF_FIFO_CMD) ;
assign rd_rxdata   = (bus_read ) & (offset == OFF_RXDATA  ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : data_request_edge_register
    if (!i_rstn) begin
        wr_txdata_q <= 1'b0      ;
        rd_rxdata_q <= 1'b0      ;
    end
    else begin
        wr_txdata_q <= wr_txdata ;
        rd_rxdata_q <= rd_rxdata ;
    end
end

assign o_tx_push  = (wr_txdata) & ~(wr_txdata_q) & (i_bus_bmask[0]) & ~(i_tx_full) ;
assign o_tx_wdata = i_bus_wdata[7:0]                                                 ;
assign o_rx_pop   = (rd_rxdata) & ~(rd_rxdata_q) & ~(i_rx_empty)                     ;
assign o_tx_flush = (wr_fifo_cmd) & (i_bus_bmask[0]) & (i_bus_wdata[0])              ;
assign o_rx_flush = (wr_fifo_cmd) & (i_bus_bmask[0]) & (i_bus_wdata[1])              ;

logic [31:0] ctrl_q     ;
logic [31:0] div_q      ;
logic [31:0] cs_time_q  ;
logic [31:0] cs_idle_q  ;
logic [31:0] int_en_q   ;
logic [31:0] fifo_thr_q ;

logic        cfg_lock   ;
logic [31:0] ctrl_new   ;
logic [31:0] ctrl_lock  ;
logic        cs_stays_low ;
logic [31:0] div_new    ;
logic [31:0] cs_time_new;
logic [31:0] cs_idle_new;
logic        cfg_denied ;

assign cfg_lock    = (i_busy)                                                                                   ;
assign ctrl_new    = ((ctrl_q & ~bus_wmask) | (wdata_lane)) & MSK_CTRL                                          ;
assign cs_stays_low = (i_cs_active) & (ctrl_new[5]) & (ctrl_new[6])                                             ;
assign ctrl_lock   = ((cfg_lock) ? LCK_RUN : 32'h0) | ((cs_stays_low) ? LCK_CS : 32'h0)                         ;
assign div_new     = ((div_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_FFFF                                      ;
assign cs_time_new = ((cs_time_q & ~bus_wmask) | (wdata_lane))                                                  ;
assign cs_idle_new = ((cs_idle_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_FFFF                                  ;
assign cfg_denied  = ((wr_ctrl    ) & (|((ctrl_new ^ ctrl_q) & ctrl_lock)))
                   | ((wr_div     ) & (cfg_lock) & (div_new     != div_q    ))
                   | ((wr_cs_time ) & (cfg_lock) & (cs_time_new != cs_time_q))
                   | ((wr_cs_idle ) & (cfg_lock) & (cs_idle_new != cs_idle_q))                                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if      (!i_rstn ) ctrl_q <= 32'h0                                                  ;
    else if (wr_ctrl ) ctrl_q <= (ctrl_new & ~ctrl_lock) | (ctrl_q & ctrl_lock)         ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : div_register
    if      (!i_rstn                ) div_q <= 32'(DIV_RESET)                           ;
    else if (wr_div & ~cfg_lock     ) div_q <= div_new                                  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cs_time_register
    if      (!i_rstn                ) cs_time_q <= 32'h0                                ;
    else if (wr_cs_time & ~cfg_lock ) cs_time_q <= cs_time_new                          ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cs_idle_register
    if      (!i_rstn                ) cs_idle_q <= 32'(IDLE_RESET)                      ;
    else if (wr_cs_idle & ~cfg_lock ) cs_idle_q <= cs_idle_new                          ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : int_en_register
    if      (!i_rstn    ) int_en_q <= 32'h0                                             ;
    else if (wr_int_en  ) int_en_q <= ((int_en_q & ~bus_wmask) | (wdata_lane)) & MSK_INT ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : fifo_thr_register
    if      (!i_rstn    ) fifo_thr_q <= 32'h0000_0100                                   ;
    else if (wr_fifo_thr) fifo_thr_q <= ((fifo_thr_q & ~bus_wmask) | (wdata_lane)) & MSK_THR ;
end

logic [31:0] int_raw     ;
logic        clear_done  ;
logic        clear_overrun ;
logic        clear_overflow ;
logic        clear_underflow ;
logic        clear_access ;
logic        clear_cfg    ;
logic        done_q      ;
logic        overrun_q   ;
logic        overflow_q  ;
logic        underflow_q ;
logic        access_q    ;
logic        cfg_q       ;
logic        tx_overflow ;
logic        rx_underflow;
logic        access_err  ;
logic        wr_offset_ok ;
logic        tx_thr_hit  ;
logic        rx_thr_hit  ;
logic        error_stop  ;

assign clear_done      = (wr_int_stat) & (wdata_lane[4])                                          ;
assign clear_overrun   = (wr_int_stat) & (wdata_lane[5])                                          ;
assign clear_overflow  = (wr_int_stat) & (wdata_lane[6])                                          ;
assign clear_underflow = (wr_int_stat) & (wdata_lane[7])                                          ;
assign clear_access    = (wr_int_stat) & (wdata_lane[8])                                          ;
assign clear_cfg       = (wr_int_stat) & (wdata_lane[9])                                          ;
assign tx_overflow  = (wr_txdata) & ~(wr_txdata_q) & (i_bus_bmask[0]) & (i_tx_full)               ;
assign rx_underflow = (rd_rxdata) & ~(rd_rxdata_q) & (i_rx_empty)                                 ;
assign wr_offset_ok = (offset == OFF_CTRL    ) | (offset == OFF_DIV     ) | (offset == OFF_CS_TIME ) | (offset == OFF_TXDATA  )
                    | (offset == OFF_INT_EN  ) | (offset == OFF_INT_STAT) | (offset == OFF_CS_IDLE ) | (offset == OFF_FIFO_THR)
                    | (offset == OFF_FIFO_CMD)                                                    ;
assign access_err   = (i_bus_valid) & (region_hit) & (~(aligned) | ((i_bus_wren) & (~(page_hit) | ~(wr_offset_ok)))) ;
assign tx_thr_hit   = (LEVEL_FIELD'(i_tx_level) <= fifo_thr_q[6:0])                               ;
assign rx_thr_hit   = (LEVEL_FIELD'(i_rx_level) >= fifo_thr_q[14:8]) & ~(i_rx_empty)              ;
assign error_stop   = (overflow_q) | (overrun_q)                                                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sticky_register
    if (!i_rstn) begin
        done_q      <= 1'b0 ;
        overrun_q   <= 1'b0 ;
        overflow_q  <= 1'b0 ;
        underflow_q <= 1'b0 ;
        access_q    <= 1'b0 ;
        cfg_q       <= 1'b0 ;
    end
    else begin
        done_q      <= (done_q      & ~clear_done     ) | (i_done      ) ;
        overrun_q   <= (overrun_q   & ~clear_overrun  ) | (i_rx_overrun) ;
        overflow_q  <= (overflow_q  & ~clear_overflow ) | (tx_overflow ) ;
        underflow_q <= (underflow_q & ~clear_underflow) | (rx_underflow) ;
        access_q    <= (access_q    & ~clear_access   ) | (access_err  ) ;
        cfg_q       <= (cfg_q       & ~clear_cfg      ) | (cfg_denied  ) ;
    end
end

assign int_raw = {22'h0, cfg_q, access_q, underflow_q, overflow_q, overrun_q, done_q, ~i_rx_empty, i_tx_empty, rx_thr_hit, tx_thr_hit} ;
assign o_intr  = |(int_raw & int_en_q)                                                                    ;

assign o_enable       = (ctrl_q[0]) & ~(error_stop)                     ;
assign o_cpol         = ctrl_q[1]                                       ;
assign o_cpha         = ctrl_q[2]                                       ;
assign o_lsb_first    = ctrl_q[3]                                       ;
assign o_loopback     = ctrl_q[4]                                       ;
assign o_rx_ignore    = ctrl_q[7]                                       ;
assign o_cs_manual    = ctrl_q[5]                                       ;
assign o_cs_manual_on = ctrl_q[6]                                       ;
assign o_cs_select    = ctrl_q[9:8]                                     ;
assign o_div          = (div_q[15:0] < 16'd2) ? 16'd2 : div_q[15:0]     ;
assign o_setup        = cs_time_q[15:0]                                 ;
assign o_hold         = cs_time_q[31:16]                                ;
assign o_idle         = cs_idle_q[15:0]                                 ;

logic [31:0] status_word ;

assign status_word = {9'h0, LEVEL_FIELD'(i_rx_level), 1'h0, LEVEL_FIELD'(i_tx_level), 2'h0, i_cs_active, i_rx_full, i_rx_empty, i_tx_full, i_tx_empty, i_busy} ;

always_comb begin : read_mux
    o_bus_rdata = 32'h0 ;
    if (bus_read) begin
        case (offset)
            OFF_CTRL     : o_bus_rdata = ctrl_q                  ;
            OFF_STATUS   : o_bus_rdata = status_word            ;
            OFF_DIV      : o_bus_rdata = div_q                  ;
            OFF_CS_TIME  : o_bus_rdata = cs_time_q              ;
            OFF_RXDATA   : o_bus_rdata = {24'h0, (i_rx_empty) ? 8'h00 : i_rx_rdata} ;
            OFF_INT_EN   : o_bus_rdata = int_en_q               ;
            OFF_INT_STAT : o_bus_rdata = int_raw                ;
            OFF_CS_IDLE  : o_bus_rdata = cs_idle_q              ;
            OFF_FIFO_THR : o_bus_rdata = fifo_thr_q             ;
            OFF_ID       : o_bus_rdata = ID_VALUE               ;
            default      : o_bus_rdata = 32'h0                  ;
        endcase
    end
end

`ifdef SIM
assert_enable_stops : assert property (@(posedge i_clk) disable iff (!i_rstn) (overflow_q | overrun_q) |-> ~o_enable)
    else $error("spi_reg: the engine runs while TX_OVERFLOW or RX_OVERRUN is set") ;

assert_cfg_frozen : assert property (@(posedge i_clk) disable iff (!i_rstn)
    (cfg_lock & $past(cfg_lock)) |-> ((div_q == $past(div_q)) & (cs_time_q == $past(cs_time_q)) & (cs_idle_q == $past(cs_idle_q))))
    else $error("spi_reg: DIV, CS_TIMING or CS_IDLE changed while the engine runs") ;

assert_cpol_cs : assert property (@(posedge i_clk) disable iff (!i_rstn) (i_cs_active & $past(i_cs_active) & ctrl_q[5] & ctrl_q[6] & $past(ctrl_q[5] & ctrl_q[6])) |-> (ctrl_q[1] == $past(ctrl_q[1])))
    else $error("spi_reg: CPOL changed while the chip select is low") ;
`endif

endmodule
