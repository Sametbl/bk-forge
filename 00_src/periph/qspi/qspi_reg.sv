/*
 * Filename    : qspi_reg.sv
 * Module Name : qspi_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register file and interrupt logic of the QSPI master, on the simple memory bus.
 */

module qspi_reg #(
    parameter logic [31:0] BASE_ADDR   = 32'h1920_0000 ,
    parameter logic [31:0] ADDR_MASK   = 32'h0000_FFFF ,
    parameter logic [15:0] DIV_RESET   = 16'd4         ,
    parameter logic [15:0] IDLE_RESET  = 16'd16        ,
    parameter logic [31:0] ID_VALUE    = 32'h5153_5001 ,
    parameter int unsigned FIFO_DEPTH  = 32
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
    output logic         o_wp_hold_high ,
    output logic [2:0]   o_sample_dly   ,
    output logic [15:0]  o_div          ,
    output logic [15:0]  o_setup        ,
    output logic [15:0]  o_hold         ,
    output logic [15:0]  o_idle         ,

    output logic [2:0]   o_tx_push_count ,
    output logic [3:0][11:0] o_tx_wdata ,
    output logic         o_tx_flush     ,
    output logic [2:0]   o_rx_pop_count ,
    input  logic [3:0][7:0] i_rx_rdata  ,
    output logic         o_rx_flush     ,

    input  logic         i_tx_empty     ,
    input  logic         i_tx_full      ,
    input  logic         i_rx_empty     ,
    input  logic         i_rx_full      ,
    input  logic [5:0]   i_tx_level     ,
    input  logic [5:0]   i_rx_level     ,
    input  logic         i_busy         ,
    input  logic         i_cs_active    ,
    input  logic         i_done         ,
    input  logic         i_rx_overrun   ,
    input  logic         i_data_ready   ,
    output logic         o_data_ready_sync ,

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
localparam logic [7:0] OFF_FMT      = 8'h30 ;
localparam logic [7:0] OFF_TXDATA4  = 8'h34 ;
localparam logic [7:0] OFF_RXDATA4  = 8'h38 ;

localparam logic [31:0] MSK_CTRL     = 32'h0000_77FF ;
localparam logic [31:0] MSK_INT      = 32'h0000_07FF ;
localparam logic [31:0] LCK_RUN      = 32'h0000_772E ;
localparam logic [31:0] LCK_CS       = 32'h0000_0302 ;
localparam logic [31:0] MSK_THR      = 32'h0000_3F3F ;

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

logic        wr_ctrl      ;
logic        wr_div       ;
logic        wr_cs_time   ;
logic        wr_cs_idle   ;
logic        wr_txdata    ;
logic        wr_txdata4   ;
logic        wr_int_en    ;
logic        wr_int_stat  ;
logic        wr_fifo_thr  ;
logic        wr_fifo_cmd  ;
logic        wr_fmt       ;
logic        rd_rxdata    ;
logic        rd_rxdata4   ;
logic        wr_txdata_q  ;
logic        wr_txdata4_q ;
logic        rd_rxdata_q  ;
logic        rd_rxdata4_q ;
logic [3:0]  fmt_q        ;
logic [3:0]  single_tag   ;
logic        tx_free_four ;
logic        lanes_all    ;
logic        push_single  ;
logic        push_four    ;
logic        pop_single   ;
logic        pop_four     ;

assign wr_ctrl     = (bus_write) & (offset == OFF_CTRL    ) ;
assign wr_div      = (bus_write) & (offset == OFF_DIV     ) ;
assign wr_cs_time  = (bus_write) & (offset == OFF_CS_TIME ) ;
assign wr_cs_idle  = (bus_write) & (offset == OFF_CS_IDLE ) ;
assign wr_txdata   = (bus_write) & (offset == OFF_TXDATA  ) ;
assign wr_txdata4  = (bus_write) & (offset == OFF_TXDATA4 ) ;
assign wr_int_en   = (bus_write) & (offset == OFF_INT_EN  ) ;
assign wr_int_stat = (bus_write) & (offset == OFF_INT_STAT) ;
assign wr_fifo_thr = (bus_write) & (offset == OFF_FIFO_THR) ;
assign wr_fifo_cmd = (bus_write) & (offset == OFF_FIFO_CMD) ;
assign wr_fmt      = (bus_write) & (offset == OFF_FMT     ) ;
assign rd_rxdata   = (bus_read ) & (offset == OFF_RXDATA  ) ;
assign rd_rxdata4  = (bus_read ) & (offset == OFF_RXDATA4 ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : data_request_edge_register
    if (!i_rstn) begin
        wr_txdata_q  <= 1'b0       ;
        wr_txdata4_q <= 1'b0       ;
        rd_rxdata_q  <= 1'b0       ;
        rd_rxdata4_q <= 1'b0       ;
    end
    else begin
        wr_txdata_q  <= wr_txdata  ;
        wr_txdata4_q <= wr_txdata4 ;
        rd_rxdata_q  <= rd_rxdata  ;
        rd_rxdata4_q <= rd_rxdata4 ;
    end
end

assign single_tag     = (i_bus_bmask[1]) ? i_bus_wdata[11:8] : 4'h0                                              ;
assign tx_free_four   = ((7'(i_tx_level) + 7'd4) <= 7'(FIFO_DEPTH))                                               ;
assign lanes_all      = (&i_bus_bmask)                                                                            ;
assign push_single    = (wr_txdata ) & ~(wr_txdata_q ) & (i_bus_bmask[0]) & ~(i_tx_full)                          ;
assign push_four      = (wr_txdata4) & ~(wr_txdata4_q) & (lanes_all) & (tx_free_four)                             ;
assign pop_single     = (rd_rxdata ) & ~(rd_rxdata_q ) & ~(i_rx_empty)                                            ;
assign pop_four       = (rd_rxdata4) & ~(rd_rxdata4_q) & (i_rx_level >= 6'd4)                                     ;
assign o_tx_push_count = (push_four) ? 3'd4 : ((push_single) ? 3'd1 : 3'd0)                                       ;
assign o_tx_wdata[0]  = (wr_txdata4) ? {fmt_q, i_bus_wdata[7:0]}   : {single_tag, i_bus_wdata[7:0]}               ;
assign o_tx_wdata[1]  = {fmt_q, i_bus_wdata[15:8]}                                                                ;
assign o_tx_wdata[2]  = {fmt_q, i_bus_wdata[23:16]}                                                               ;
assign o_tx_wdata[3]  = {fmt_q, i_bus_wdata[31:24]}                                                               ;
assign o_rx_pop_count = (pop_four) ? 3'd4 : ((pop_single) ? 3'd1 : 3'd0)                                          ;
assign o_tx_flush     = (wr_fifo_cmd) & (i_bus_bmask[0]) & (i_bus_wdata[0])                                       ;
assign o_rx_flush     = (wr_fifo_cmd) & (i_bus_bmask[0]) & (i_bus_wdata[1])                                       ;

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
logic [31:0] fmt_new    ;

assign cfg_lock    = (i_busy)                                                                                   ;
assign ctrl_new    = ((ctrl_q & ~bus_wmask) | (wdata_lane)) & MSK_CTRL                                          ;
assign cs_stays_low = (i_cs_active) & (ctrl_new[5]) & (ctrl_new[6])                                             ;
assign ctrl_lock   = ((cfg_lock) ? LCK_RUN : 32'h0) | ((cs_stays_low) ? LCK_CS : 32'h0)                         ;
assign div_new     = ((div_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_FFFF                                      ;
assign cs_time_new = ((cs_time_q & ~bus_wmask) | (wdata_lane))                                                  ;
assign cs_idle_new = ((cs_idle_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_FFFF                                  ;
assign fmt_new     = ((32'(fmt_q) & ~bus_wmask) | (wdata_lane)) & 32'h0000_000F                                 ;
assign cfg_denied  = ((wr_ctrl    ) & (|((ctrl_new ^ ctrl_q) & ctrl_lock)))
                   | ((wr_div     ) & (cfg_lock) & (div_new     != div_q    ))
                   | ((wr_cs_time ) & (cfg_lock) & (cs_time_new != cs_time_q))
                   | ((wr_cs_idle ) & (cfg_lock) & (cs_idle_new != cs_idle_q))                                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if      (!i_rstn ) ctrl_q <= 32'h0000_0400                                          ;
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

always_ff @(posedge i_clk, negedge i_rstn) begin : fmt_register
    if      (!i_rstn    ) fmt_q <= 4'h0                                                 ;
    else if (wr_fmt     ) fmt_q <= fmt_new[3:0]                                         ;
end

logic        ready_sync1  ;
logic        ready_sync2  ;
logic        ready_sync3  ;
logic        ready_rise   ;
logic [31:0] int_raw      ;
logic        clear_done   ;
logic        clear_overrun ;
logic        clear_overflow ;
logic        clear_underflow ;
logic        clear_access ;
logic        clear_cfg    ;
logic        clear_ready  ;
logic        done_q       ;
logic        overrun_q    ;
logic        overflow_q   ;
logic        underflow_q  ;
logic        access_q     ;
logic        cfg_q        ;
logic        ready_q      ;
logic        tx_overflow  ;
logic        rx_underflow ;
logic        access_err   ;
logic        wr_offset_ok ;
logic        tx_thr_hit   ;
logic        rx_thr_hit   ;
logic        error_stop   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : data_ready_synchronizer
    if (!i_rstn) begin
        ready_sync1 <= 1'b0        ;
        ready_sync2 <= 1'b0        ;
        ready_sync3 <= 1'b0        ;
    end
    else begin
        ready_sync1 <= i_data_ready ;
        ready_sync2 <= ready_sync1  ;
        ready_sync3 <= ready_sync2  ;
    end
end

assign ready_rise      = (ready_sync2) & ~(ready_sync3)                                           ;
assign clear_done      = (wr_int_stat) & (wdata_lane[4])                                          ;
assign clear_overrun   = (wr_int_stat) & (wdata_lane[5])                                          ;
assign clear_overflow  = (wr_int_stat) & (wdata_lane[6])                                          ;
assign clear_underflow = (wr_int_stat) & (wdata_lane[7])                                          ;
assign clear_access    = (wr_int_stat) & (wdata_lane[8])                                          ;
assign clear_cfg       = (wr_int_stat) & (wdata_lane[9])                                          ;
assign clear_ready     = (wr_int_stat) & (wdata_lane[10])                                         ;
assign tx_overflow  = ((wr_txdata) & ~(wr_txdata_q) & (i_bus_bmask[0]) & (i_tx_full))
                    | ((wr_txdata4) & ~(wr_txdata4_q) & (lanes_all) & ~(tx_free_four))            ;
assign rx_underflow = ((rd_rxdata) & ~(rd_rxdata_q) & (i_rx_empty))
                    | ((rd_rxdata4) & ~(rd_rxdata4_q) & ~(i_rx_level >= 6'd4))                    ;
assign wr_offset_ok = (offset == OFF_CTRL    ) | (offset == OFF_DIV     ) | (offset == OFF_CS_TIME ) | (offset == OFF_TXDATA  )
                    | (offset == OFF_INT_EN  ) | (offset == OFF_INT_STAT) | (offset == OFF_CS_IDLE ) | (offset == OFF_FIFO_THR)
                    | (offset == OFF_FIFO_CMD) | (offset == OFF_FMT     ) | (offset == OFF_TXDATA4 )  ;
assign access_err   = (i_bus_valid) & (region_hit) & (~(aligned) | ((i_bus_wren) & (~(page_hit) | ~(wr_offset_ok)))
                    | ((wr_txdata4) & ~(lanes_all)))                                              ;
assign tx_thr_hit   = ({26'h0, i_tx_level} <= {26'h0, fifo_thr_q[5:0]})                           ;
assign rx_thr_hit   = ({26'h0, i_rx_level} >= {26'h0, fifo_thr_q[13:8]}) & ~(i_rx_empty)          ;
assign error_stop   = (overflow_q) | (overrun_q)                                                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sticky_register
    if (!i_rstn) begin
        done_q      <= 1'b0 ;
        overrun_q   <= 1'b0 ;
        overflow_q  <= 1'b0 ;
        underflow_q <= 1'b0 ;
        access_q    <= 1'b0 ;
        cfg_q       <= 1'b0 ;
        ready_q     <= 1'b0 ;
    end
    else begin
        done_q      <= (done_q      & ~clear_done     ) | (i_done      ) ;
        overrun_q   <= (overrun_q   & ~clear_overrun  ) | (i_rx_overrun) ;
        overflow_q  <= (overflow_q  & ~clear_overflow ) | (tx_overflow ) ;
        underflow_q <= (underflow_q & ~clear_underflow) | (rx_underflow) ;
        access_q    <= (access_q    & ~clear_access   ) | (access_err  ) ;
        cfg_q       <= (cfg_q       & ~clear_cfg      ) | (cfg_denied  ) ;
        ready_q     <= (ready_q     & ~clear_ready    ) | (ready_rise  ) ;
    end
end

assign int_raw = {21'h0, ready_q, cfg_q, access_q, underflow_q, overflow_q, overrun_q, done_q, ~i_rx_empty, i_tx_empty, rx_thr_hit, tx_thr_hit} ;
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
assign o_wp_hold_high = ctrl_q[10]                                      ;
assign o_sample_dly   = ctrl_q[14:12]                                   ;
assign o_data_ready_sync = ready_sync2                                  ;
assign o_div          = (div_q[15:0] < 16'd1) ? 16'd1 : div_q[15:0]     ;
assign o_setup        = cs_time_q[15:0]                                 ;
assign o_hold         = cs_time_q[31:16]                                ;
assign o_idle         = cs_idle_q[15:0]                                 ;

logic [31:0] status_word ;

assign status_word = {10'h0, i_rx_level, 2'h0, i_tx_level, 1'b0, ready_sync2, i_cs_active, i_rx_full, i_rx_empty, i_tx_full, i_tx_empty, i_busy} ;

always_comb begin : read_mux
    o_bus_rdata = 32'h0 ;
    if (bus_read) begin
        case (offset)
            OFF_CTRL     : o_bus_rdata = ctrl_q                  ;
            OFF_STATUS   : o_bus_rdata = status_word            ;
            OFF_DIV      : o_bus_rdata = div_q                  ;
            OFF_CS_TIME  : o_bus_rdata = cs_time_q              ;
            OFF_RXDATA   : o_bus_rdata = {24'h0, (i_rx_empty) ? 8'h00 : i_rx_rdata[0]} ;
            OFF_INT_EN   : o_bus_rdata = int_en_q               ;
            OFF_INT_STAT : o_bus_rdata = int_raw                ;
            OFF_CS_IDLE  : o_bus_rdata = cs_idle_q              ;
            OFF_FIFO_THR : o_bus_rdata = fifo_thr_q             ;
            OFF_ID       : o_bus_rdata = ID_VALUE               ;
            OFF_FMT      : o_bus_rdata = {28'h0, fmt_q}         ;
            OFF_RXDATA4  : o_bus_rdata = (i_rx_level >= 6'd4) ? i_rx_rdata : 32'h0 ;
            default      : o_bus_rdata = 32'h0                  ;
        endcase
    end
end

`ifdef SIM
generate
    if (FIFO_DEPTH > 32) begin : g_depth_check
        $error("qspi_reg: FIFO_DEPTH = %0d, the 6-bit level fields allow 32 at most", FIFO_DEPTH);
    end
endgenerate

assert_enable_stops : assert property (@(posedge i_clk) disable iff (!i_rstn) (overflow_q | overrun_q) |-> ~o_enable)
    else $error("qspi_reg: the engine runs while TX_OVERFLOW or RX_OVERRUN is set") ;

assert_cfg_frozen : assert property (@(posedge i_clk) disable iff (!i_rstn)
    (cfg_lock & $past(cfg_lock)) |-> ((div_q == $past(div_q)) & (cs_time_q == $past(cs_time_q)) & (cs_idle_q == $past(cs_idle_q))))
    else $error("qspi_reg: DIV, CS_TIMING or CS_IDLE changed while the engine runs") ;

assert_cpol_cs : assert property (@(posedge i_clk) disable iff (!i_rstn) (i_cs_active & $past(i_cs_active) & ctrl_q[5] & ctrl_q[6] & $past(ctrl_q[5] & ctrl_q[6])) |-> (ctrl_q[1] == $past(ctrl_q[1])))
    else $error("qspi_reg: CPOL changed while the chip select is low") ;

assert_push_room : assert property (@(posedge i_clk) disable iff (!i_rstn) (o_tx_push_count != 3'd0) |-> (7'(i_tx_level) + 7'(o_tx_push_count) <= 7'(FIFO_DEPTH)))
    else $error("qspi_reg: a push is asked with no room in the TX FIFO") ;
`endif

endmodule
