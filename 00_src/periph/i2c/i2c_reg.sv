/*
 * Filename    : i2c_reg.sv
 * Module Name : i2c_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register block of the I2C master on the simple memory bus.
 */

module i2c_reg
    import i2c_pkg::* ;
#(
    parameter logic [31:0] BASE_ADDR       = 32'h1930_0000 ,
    parameter logic [31:0] ADDR_MASK       = 32'h0000_FFFF ,
    parameter logic [15:0] SCL_LOW_RESET   = 16'd250       ,
    parameter logic [15:0] SCL_HIGH_RESET  = 16'd240       ,
    parameter logic [4:0]  FILTER_RESET    = 5'd3          ,
    parameter logic [31:0] VERSION         = 32'h0001_0200
)(

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  logic [31:0]       i_bus_addr     ,
    input  logic [31:0]       i_bus_wdata    ,
    input  logic [3:0]        i_bus_bmask    ,
    input  logic              i_bus_wren     ,
    input  logic              i_bus_valid    ,
    output logic [31:0]       o_bus_rdata    ,
    output logic              o_bus_hit      ,

    output logic              o_enable       ,
    output logic              o_clear        ,
    output logic [15:0]       o_scl_low      ,
    output logic [15:0]       o_scl_high     ,
    output logic [4:0]        o_filter_stages ,
    output logic [15:0]       o_timeout_ticks ,

    output logic              o_cmd_push     ,
    output logic [CMD_W -1:0] o_cmd_data     ,
    output logic              o_tx_push      ,
    output logic [7:0]        o_tx_data      ,
    output logic              o_rx_pop       ,
    input  logic [7:0]        i_rx_data      ,
    input  logic              i_cmd_full     ,
    input  logic              i_cmd_empty    ,
    input  logic              i_tx_full      ,
    input  logic              i_tx_empty     ,
    input  logic              i_rx_full      ,
    input  logic              i_rx_empty     ,
    input  logic [7:0]        i_cmd_count    ,
    input  logic [7:0]        i_tx_count     ,
    input  logic [7:0]        i_rx_count     ,

    input  logic              i_bus_busy     ,
    input  logic              i_own          ,
    input  logic              i_active       ,
    input  logic              i_scl_level    ,
    input  logic              i_sda_level    ,
    input  logic              i_done_event   ,
    input  logic              i_nack_event   ,
    input  logic              i_arb_event    ,
    input  logic              i_timeout      ,
    input  logic              i_bus_error    ,

    output logic              o_tgt_en       ,
    output logic              o_tgt_clear    ,
    output logic [6:0]        o_tgt_addr     ,
    output logic              o_tgt_tx_push  ,
    output logic [7:0]        o_tgt_tx_data  ,
    output logic              o_tgt_rx_pop   ,
    input  logic [7:0]        i_tgt_rx_data  ,
    input  logic              i_tgt_tx_full  ,
    input  logic              i_tgt_tx_empty ,
    input  logic              i_tgt_rx_full  ,
    input  logic              i_tgt_rx_empty ,
    input  logic [7:0]        i_tgt_tx_count ,
    input  logic [7:0]        i_tgt_rx_count ,
    input  logic              i_tgt_addressed ,
    input  logic              i_tgt_host_read ,
    input  logic              i_tgt_stretching ,
    input  logic              i_tgt_tx_need  ,
    input  logic              i_tgt_start    ,
    input  logic              i_tgt_stop     ,
    input  logic              i_tgt_rx_ovf   ,

    output logic              o_intr
);

localparam logic [31:0] MASK_CTRL = 32'h0000_0001 ;
localparam logic [31:0] MASK_INT  = 32'h0000_FFFF ;

logic        region_hit ;
logic        page_hit   ;
logic [11:0] offset     ;
logic        aligned    ;
logic        bus_write  ;
logic        bus_read   ;
logic [31:0] bus_wmask  ;
logic        wr_ctrl    ;
logic        wr_cmd     ;
logic        wr_txdata  ;
logic        rd_rxdata  ;
logic        wr_low     ;
logic        wr_high    ;
logic        wr_filter  ;
logic        wr_timeout ;
logic        wr_fifo_wm ;
logic        wr_int_clr ;
logic        wr_int_en  ;
logic        wr_tgt_ctrl ;
logic        wr_tgt_addr ;
logic        wr_tgt_tx   ;
logic        rd_tgt_rx   ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                             ;
assign page_hit   = (region_hit) & (((i_bus_addr & ADDR_MASK) & ~32'h0000_0FFF) == 32'h0)                    ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                          ;
assign offset     = (i_bus_addr[11:0]) & (12'hFFC)                                                      ;
assign bus_write  = (i_bus_valid) &  (i_bus_wren) & (page_hit) & (aligned)                            ;
assign bus_read   = (i_bus_valid) & ~(i_bus_wren) & (page_hit) & (aligned)                            ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}} ;
assign o_bus_hit  = (region_hit)                                                                        ;

assign wr_ctrl    = (bus_write) & (offset == OFF_CTRL    ) ;
assign wr_cmd     = (bus_write) & (offset == OFF_CMD     ) ;
assign wr_txdata  = (bus_write) & (offset == OFF_TXDATA  ) ;
assign rd_rxdata  = (bus_read ) & (offset == OFF_RXDATA  ) ;
assign wr_low     = (bus_write) & (offset == OFF_SCL_LOW ) ;
assign wr_high    = (bus_write) & (offset == OFF_SCL_HIGH) ;
assign wr_filter  = (bus_write) & (offset == OFF_FILTER  ) ;
assign wr_timeout = (bus_write) & (offset == OFF_TIMEOUT ) ;
assign wr_fifo_wm = (bus_write) & (offset == OFF_FIFO_WM ) ;
assign wr_int_clr = (bus_write) & (offset == OFF_INT_STAT) ;
assign wr_int_en  = (bus_write) & (offset == OFF_INT_EN  ) ;
assign wr_tgt_ctrl = (bus_write) & (offset == OFF_TGT_CTRL) ;
assign wr_tgt_addr = (bus_write) & (offset == OFF_TGT_ADDR) ;
assign wr_tgt_tx   = (bus_write) & (offset == OFF_TGT_TX  ) ;
assign rd_tgt_rx   = (bus_read ) & (offset == OFF_TGT_RX  ) ;

logic [31:0] ctrl_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if      (!i_rstn) ctrl_q <= 32'h0                                                    ;
    else if (wr_ctrl) ctrl_q <= ((ctrl_q & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MASK_CTRL ;
end

assign o_enable = (ctrl_q[0])                                    ;
assign o_clear  = (wr_ctrl) & (i_bus_wdata[1]) & (i_bus_bmask[0]) ;

logic [15:0] scl_low_q  ;
logic [15:0] scl_high_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : scl_low_register
    if      (!i_rstn) scl_low_q <= SCL_LOW_RESET                                                 ;
    else if (wr_low ) scl_low_q <= ((scl_low_q  & ~bus_wmask[15:0]) | (i_bus_wdata[15:0] & bus_wmask[15:0])) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : scl_high_register
    if      (!i_rstn) scl_high_q <= SCL_HIGH_RESET                                               ;
    else if (wr_high) scl_high_q <= ((scl_high_q & ~bus_wmask[15:0]) | (i_bus_wdata[15:0] & bus_wmask[15:0])) ;
end

assign o_scl_low  = (scl_low_q)  ;
assign o_scl_high = (scl_high_q) ;

logic [4:0]  filter_q   ;
logic [15:0] timeout_ticks_q ;
logic [4:0]  rx_wm_q    ;
logic [4:0]  tx_wm_q    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : filter_register
    if      (!i_rstn                       ) filter_q <= FILTER_RESET          ;
    else if ((wr_filter) & (i_bus_bmask[0])) filter_q <= i_bus_wdata[4:0]      ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timeout_ticks_register
    if      (!i_rstn   ) timeout_ticks_q <= 16'h0                                                                           ;
    else if (wr_timeout) timeout_ticks_q <= ((timeout_ticks_q & ~bus_wmask[15:0]) | (i_bus_wdata[15:0] & bus_wmask[15:0])) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : fifo_watermark_register
    if (!i_rstn) begin
        rx_wm_q <= 5'h0 ;
        tx_wm_q <= 5'h0 ;
    end
    else if (wr_fifo_wm) begin
        if (i_bus_bmask[0]) rx_wm_q <= i_bus_wdata[4:0]  ;
        if (i_bus_bmask[1]) tx_wm_q <= i_bus_wdata[12:8] ;
    end
end

assign o_filter_stages = (filter_q)       ;
assign o_timeout_ticks = (timeout_ticks_q) ;

assign o_cmd_push = (wr_cmd   ) & (i_bus_bmask[0]) ;
assign o_cmd_data = (i_bus_wdata[CMD_W -1:0])      ;
assign o_tx_push  = (wr_txdata) & (i_bus_bmask[0]) ;
assign o_tx_data  = (i_bus_wdata[7:0])             ;
assign o_rx_pop   = (rd_rxdata) & ~(i_rx_empty)    ;

logic        tgt_en_q   ;
logic [6:0]  tgt_addr_q ;
logic [31:0] tgt_status ;

always_ff @(posedge i_clk, negedge i_rstn) begin : tgt_ctrl_register
    if      (!i_rstn                                ) tgt_en_q <= 1'b0                ;
    else if ((wr_tgt_ctrl) & (i_bus_bmask[0])       ) tgt_en_q <= i_bus_wdata[0]      ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tgt_addr_register
    if      (!i_rstn                                ) tgt_addr_q <= 7'h0              ;
    else if ((wr_tgt_addr) & (i_bus_bmask[0])       ) tgt_addr_q <= i_bus_wdata[6:0]  ;
end

assign o_tgt_en      = (tgt_en_q)                                              ;
assign o_tgt_clear   = (wr_tgt_ctrl) & (i_bus_wdata[1]) & (i_bus_bmask[0])     ;
assign o_tgt_addr    = (tgt_addr_q)                                            ;
assign o_tgt_tx_push = (wr_tgt_tx) & (i_bus_bmask[0])                          ;
assign o_tgt_tx_data = (i_bus_wdata[7:0])                                      ;
assign o_tgt_rx_pop  = (rd_tgt_rx) & ~(i_tgt_rx_empty)                         ;
assign tgt_status    = {8'h0, i_tgt_rx_count, i_tgt_tx_count, 1'b0, i_tgt_rx_full, i_tgt_rx_empty, i_tgt_tx_full,
                        i_tgt_tx_empty, i_tgt_stretching, i_tgt_host_read, i_tgt_addressed}  ;

logic        done_q         ;
logic        nack_q         ;
logic        arb_q          ;
logic        timeout_q      ;
logic        cmd_ovf_q      ;
logic        tx_ovf_q       ;
logic        bus_err_q      ;
logic        clear_bus_err  ;
logic        rx_thresh      ;
logic        tx_thresh      ;
logic        rx_under_q     ;
logic        tgt_start_q    ;
logic        tgt_stop_q     ;
logic        tgt_ovf_q      ;
logic        clear_tgt_start ;
logic        clear_tgt_stop ;
logic        clear_tgt_ovf  ;
logic [31:0] int_en_q       ;
logic [31:0] int_raw        ;
logic [31:0] int_masked     ;
logic        clear_done     ;
logic        clear_nack     ;
logic        clear_arb      ;
logic        clear_timeout  ;
logic        clear_cmd_ovf  ;
logic        clear_tx_ovf   ;
logic        clear_rx_under ;
logic        cmd_ovf_event  ;
logic        tx_ovf_event   ;
logic        rx_under_event ;

assign clear_done     = (wr_int_clr) & (i_bus_wdata[0]) & (i_bus_bmask[0]) ;
assign clear_nack     = (wr_int_clr) & (i_bus_wdata[2]) & (i_bus_bmask[0]) ;
assign clear_arb      = (wr_int_clr) & (i_bus_wdata[3]) & (i_bus_bmask[0]) ;
assign clear_timeout  = (wr_int_clr) & (i_bus_wdata[4]) & (i_bus_bmask[0]) ;
assign clear_cmd_ovf  = (wr_int_clr) & (i_bus_wdata[5]) & (i_bus_bmask[0]) ;
assign clear_tx_ovf   = (wr_int_clr) & (i_bus_wdata[6]) & (i_bus_bmask[0]) ;
assign clear_rx_under = (wr_int_clr) & (i_bus_wdata[7]) & (i_bus_bmask[0]) ;
assign clear_tgt_start = (wr_int_clr) & (i_bus_wdata[8] ) & (i_bus_bmask[1]) ;
assign clear_tgt_stop  = (wr_int_clr) & (i_bus_wdata[11]) & (i_bus_bmask[1]) ;
assign clear_tgt_ovf   = (wr_int_clr) & (i_bus_wdata[12]) & (i_bus_bmask[1]) ;
assign clear_bus_err   = (wr_int_clr) & (i_bus_wdata[15]) & (i_bus_bmask[1]) ;
assign rx_thresh       = (rx_wm_q != 5'd0) & (i_rx_count >= 8'(rx_wm_q)) ;
assign tx_thresh       = (tx_wm_q != 5'd0) & (i_tx_count <  8'(tx_wm_q)) ;
assign cmd_ovf_event  = (o_cmd_push) & (i_cmd_full)                        ;
assign tx_ovf_event   = (o_tx_push ) & (i_tx_full )                        ;
assign rx_under_event = (rd_rxdata ) & (i_rx_empty)                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn     ) done_q <= 1'b0 ;
    else if (i_done_event) done_q <= 1'b1 ;
    else if (clear_done  ) done_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : nack_register
    if      (!i_rstn     ) nack_q <= 1'b0 ;
    else if (i_nack_event) nack_q <= 1'b1 ;
    else if (clear_nack  ) nack_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : arb_register
    if      (!i_rstn    ) arb_q <= 1'b0 ;
    else if (i_arb_event) arb_q <= 1'b1 ;
    else if (clear_arb  ) arb_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timeout_register
    if      (!i_rstn      ) timeout_q <= 1'b0 ;
    else if (i_timeout    ) timeout_q <= 1'b1 ;
    else if (clear_timeout) timeout_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cmd_overflow_register
    if      (!i_rstn      ) cmd_ovf_q <= 1'b0 ;
    else if (cmd_ovf_event) cmd_ovf_q <= 1'b1 ;
    else if (clear_cmd_ovf) cmd_ovf_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_overflow_register
    if      (!i_rstn     ) tx_ovf_q <= 1'b0 ;
    else if (tx_ovf_event) tx_ovf_q <= 1'b1 ;
    else if (clear_tx_ovf) tx_ovf_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rx_underflow_register
    if      (!i_rstn       ) rx_under_q <= 1'b0 ;
    else if (rx_under_event) rx_under_q <= 1'b1 ;
    else if (clear_rx_under) rx_under_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bus_error_register
    if      (!i_rstn      ) bus_err_q <= 1'b0 ;
    else if (i_bus_error  ) bus_err_q <= 1'b1 ;
    else if (clear_bus_err) bus_err_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tgt_start_register
    if      (!i_rstn         ) tgt_start_q <= 1'b0 ;
    else if (i_tgt_start     ) tgt_start_q <= 1'b1 ;
    else if (clear_tgt_start ) tgt_start_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tgt_stop_register
    if      (!i_rstn         ) tgt_stop_q <= 1'b0 ;
    else if (i_tgt_stop      ) tgt_stop_q <= 1'b1 ;
    else if (clear_tgt_stop  ) tgt_stop_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tgt_overflow_register
    if      (!i_rstn         ) tgt_ovf_q <= 1'b0 ;
    else if (i_tgt_rx_ovf    ) tgt_ovf_q <= 1'b1 ;
    else if (clear_tgt_ovf   ) tgt_ovf_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : int_enable_register
    if      (!i_rstn   ) int_en_q <= 32'h0 ;
    else if (wr_int_en ) int_en_q <= ((int_en_q & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MASK_INT ;
end

assign int_raw    = {16'h0, bus_err_q, tx_thresh, rx_thresh, tgt_ovf_q, tgt_stop_q, i_tgt_tx_need, ~i_tgt_rx_empty, tgt_start_q, rx_under_q, tx_ovf_q, cmd_ovf_q, timeout_q, arb_q, nack_q, ~i_rx_empty, done_q} ;
assign int_masked = (int_raw) & (int_en_q)                      ;
assign o_intr     = (|int_masked)                               ;

logic [31:0] status ;

assign status = {21'h0, i_sda_level, i_scl_level, i_own, i_cmd_empty, i_cmd_full, i_rx_empty, i_rx_full,
                 i_tx_empty, i_tx_full, i_active, i_bus_busy} ;

always_comb begin : read_data_select
    o_bus_rdata = 32'h0 ;
    if (bus_read) begin
        case (offset)
            OFF_CTRL     : o_bus_rdata = ctrl_q                                       ;
            OFF_STATUS   : o_bus_rdata = status                                       ;
            OFF_RXDATA   : o_bus_rdata = {24'h0, i_rx_data}                           ;
            OFF_SCL_LOW  : o_bus_rdata = {16'h0, scl_low_q}                           ;
            OFF_SCL_HIGH : o_bus_rdata = {16'h0, scl_high_q}                          ;
            OFF_INT_STAT : o_bus_rdata = int_raw                                      ;
            OFF_INT_EN   : o_bus_rdata = int_en_q                                     ;
            OFF_INT_MASK : o_bus_rdata = int_masked                                   ;
            OFF_LEVEL    : o_bus_rdata = {8'h0, i_cmd_count, i_rx_count, i_tx_count}  ;
            OFF_VERSION  : o_bus_rdata = VERSION                                      ;
            OFF_FILTER   : o_bus_rdata = {27'h0, filter_q}                            ;
            OFF_TIMEOUT  : o_bus_rdata = {16'h0, timeout_ticks_q}                     ;
            OFF_FIFO_WM  : o_bus_rdata = {19'h0, tx_wm_q, 3'h0, rx_wm_q}              ;
            OFF_TGT_CTRL : o_bus_rdata = {31'h0, tgt_en_q}                            ;
            OFF_TGT_ADDR : o_bus_rdata = {25'h0, tgt_addr_q}                          ;
            OFF_TGT_RX   : o_bus_rdata = {24'h0, i_tgt_rx_data}                       ;
            OFF_TGT_STAT : o_bus_rdata = tgt_status                                   ;
            default      : o_bus_rdata = 32'h0                                        ;
        endcase
    end
end

endmodule
