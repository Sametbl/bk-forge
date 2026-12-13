/*
 * Filename    : uart_reg.sv
 * Module Name : uart_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The programmer-visible model of the UART, on the simple memory interface.
 */

`include "global_defines.svh"
import uart_pkg::*;

module uart_reg #(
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
    parameter logic [31:0] RTOR_RESET = `UART_RTOR_RESET
)(

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,

    input  logic [31:0]                 i_bus_addr     ,
    input  logic [31:0]                 i_bus_wdata    ,
    input  logic [3:0]                  i_bus_bmask    ,
    input  logic                        i_bus_wren     ,
    input  logic                        i_bus_valid    ,
    output logic [31:0]                 o_bus_rdata    ,
    output logic                        o_bus_hit      ,

    output uart_cfg_t                   o_cfg          ,
    output logic [$clog2(FIFO_DEPTH):0] o_rx_trigger   ,
    output logic                        o_tx_push      ,
    output logic [UART_DATA_W -1:0]     o_tx_wdata     ,
    output logic                        o_tx_flush     ,
    output logic                        o_rx_pop       ,
    input  uart_rx_entry_t              i_rx_entry     ,
    output logic                        o_rx_flush     ,

    input  logic                        i_tx_empty     ,
    input  logic                        i_tx_full      ,
    input  logic                        i_rx_empty     ,
    input  logic                        i_rx_full      ,
    input  logic [$clog2(FIFO_DEPTH):0] i_tx_level     ,
    input  logic [$clog2(FIFO_DEPTH):0] i_rx_level     ,
    input  logic                        i_busy         ,
    input  logic                        i_line_busy    ,
    input  logic                        i_rx_busy      ,
    input  logic                        i_cts_level    ,
    input  logic                        i_rts_level    ,
    input  logic                        i_evt_ferr     ,
    input  logic                        i_evt_perr     ,
    input  logic                        i_evt_brk      ,
    input  logic                        i_evt_noise    ,
    input  logic                        i_evt_overrun  ,
    input  logic                        i_evt_rt       ,
    input  logic                        i_evt_idle     ,
    input  logic                        i_evt_txc      ,
    input  logic                        i_evt_cts      ,

    output logic                        o_intr
);

localparam int unsigned LvlW     = $clog2(FIFO_DEPTH) + 1                                     ;
localparam int unsigned IntW     = `UART_INT_WIDTH                                            ;
localparam int unsigned TRIG_1_8 = ((FIFO_DEPTH / 8      ) == 0) ? 1 : (FIFO_DEPTH / 8      ) ;
localparam int unsigned TRIG_1_4 = ((FIFO_DEPTH / 4      ) == 0) ? 1 : (FIFO_DEPTH / 4      ) ;
localparam int unsigned TRIG_1_2 = ((FIFO_DEPTH / 2      ) == 0) ? 1 : (FIFO_DEPTH / 2      ) ;
localparam int unsigned TRIG_3_4 = (((FIFO_DEPTH * 3) / 4) == 0) ? 1 : ((FIFO_DEPTH * 3) / 4) ;
localparam int unsigned TRIG_7_8 = (((FIFO_DEPTH * 7) / 8) == 0) ? 1 : ((FIFO_DEPTH * 7) / 8) ;

localparam logic [11:0] OFF_DR        = 12'(`UART_DR_OFFSET       ) ;
localparam logic [11:0] OFF_RSR       = 12'(`UART_RSR_OFFSET      ) ;
localparam logic [11:0] OFF_FR        = 12'(`UART_FR_OFFSET       ) ;
localparam logic [11:0] OFF_IBRD      = 12'(`UART_IBRD_OFFSET     ) ;
localparam logic [11:0] OFF_FBRD      = 12'(`UART_FBRD_OFFSET     ) ;
localparam logic [11:0] OFF_LCRH      = 12'(`UART_LCRH_OFFSET     ) ;
localparam logic [11:0] OFF_CR        = 12'(`UART_CR_OFFSET       ) ;
localparam logic [11:0] OFF_IFLS      = 12'(`UART_IFLS_OFFSET     ) ;
localparam logic [11:0] OFF_IMSC      = 12'(`UART_IMSC_OFFSET     ) ;
localparam logic [11:0] OFF_RIS       = 12'(`UART_RIS_OFFSET      ) ;
localparam logic [11:0] OFF_MIS       = 12'(`UART_MIS_OFFSET      ) ;
localparam logic [11:0] OFF_ICR       = 12'(`UART_ICR_OFFSET      ) ;
localparam logic [11:0] OFF_RTOR      = 12'(`UART_RTOR_OFFSET     ) ;
localparam logic [11:0] OFF_CFG       = 12'(`UART_CFG_OFFSET      ) ;
localparam logic [11:0] OFF_RQR       = 12'(`UART_RQR_OFFSET      ) ;
localparam logic [11:0] OFF_VERSION   = 12'(`UART_VERSION_OFFSET  ) ;
localparam logic [11:0] OFF_PERIPHID0 = 12'(`UART_PERIPHID0_OFFSET) ;
localparam logic [11:0] OFF_PERIPHID1 = 12'(`UART_PERIPHID1_OFFSET) ;
localparam logic [11:0] OFF_PERIPHID2 = 12'(`UART_PERIPHID2_OFFSET) ;
localparam logic [11:0] OFF_PERIPHID3 = 12'(`UART_PERIPHID3_OFFSET) ;
localparam logic [11:0] OFF_PCELLID0  = 12'(`UART_PCELLID0_OFFSET ) ;
localparam logic [11:0] OFF_PCELLID1  = 12'(`UART_PCELLID1_OFFSET ) ;
localparam logic [11:0] OFF_PCELLID2  = 12'(`UART_PCELLID2_OFFSET ) ;
localparam logic [11:0] OFF_PCELLID3  = 12'(`UART_PCELLID3_OFFSET ) ;

localparam logic [31:0]      MSK_IBRD = 32'h0000_FFFF                ;
localparam logic [31:0]      MSK_FBRD = 32'h0000_003F                ;
localparam logic [31:0]      MSK_LCRH = 32'h0000_01FF                ;
localparam logic [31:0]      MSK_CR   = 32'h0000_CB81                ;
localparam logic [31:0]      MSK_IFLS = 32'h0000_003F                ;
localparam logic [31:0]      MSK_CFG  = 32'h0000_0003                ;
localparam logic [31:0]      MSK_RTOR = 32'h0000_FFFF                ;
localparam logic [IntW -1:0] MSK_INT  = IntW'(32'h0000_3FF2)         ;

logic        region_hit ;
logic        page_hit   ;
logic        aligned    ;
logic [11:0] offset     ;
logic        bus_write  ;
logic        bus_read   ;
logic [31:0] bus_wmask  ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                              ;
assign page_hit   = (region_hit) & (((i_bus_addr & ADDR_MASK) & ~`UART_REG_PAGE_MASK) == 32'h0)          ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                           ;
assign offset     = (i_bus_addr[11:0]) & (12'hFFC)                                                       ;
assign bus_write  = (i_bus_valid) &  (i_bus_wren) & (page_hit) & (aligned)                               ;
assign bus_read   = (i_bus_valid) & ~(i_bus_wren) & (page_hit) & (aligned)                               ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}} ;

assign o_bus_hit  = (region_hit) ;

logic wr_dr   ;
logic wr_rsr  ;
logic wr_ibrd ;
logic wr_fbrd ;
logic wr_lcrh ;
logic wr_cr   ;
logic wr_ifls ;
logic wr_imsc ;
logic wr_icr  ;
logic wr_rtor ;
logic wr_cfg  ;
logic wr_rqr  ;
logic rd_dr   ;
logic rd_dr_q ;
logic wr_dr_q ;

assign wr_dr   = (bus_write) & (offset == OFF_DR  ) ;
assign wr_rsr  = (bus_write) & (offset == OFF_RSR ) ;
assign wr_ibrd = (bus_write) & (offset == OFF_IBRD) ;
assign wr_fbrd = (bus_write) & (offset == OFF_FBRD) ;
assign wr_lcrh = (bus_write) & (offset == OFF_LCRH) ;
assign wr_cr   = (bus_write) & (offset == OFF_CR  ) ;
assign wr_ifls = (bus_write) & (offset == OFF_IFLS) ;
assign wr_imsc = (bus_write) & (offset == OFF_IMSC) ;
assign wr_icr  = (bus_write) & (offset == OFF_ICR ) ;
assign wr_rtor = (bus_write) & (offset == OFF_RTOR) ;
assign wr_cfg  = (bus_write) & (offset == OFF_CFG ) ;
assign wr_rqr  = (bus_write) & (offset == OFF_RQR ) ;
assign rd_dr   = (bus_read ) & (offset == OFF_DR  ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : dr_request_edge_register
    if (!i_rstn) begin
        rd_dr_q <= 1'b0  ;
        wr_dr_q <= 1'b0  ;
    end
    else begin
        rd_dr_q <= rd_dr ;
        wr_dr_q <= wr_dr ;
    end
end

assign o_rx_pop   = (rd_dr) & ~(rd_dr_q) & ~(i_rx_empty)                 ;
assign o_tx_push  = (wr_dr) & ~(wr_dr_q) & (i_bus_bmask[0])                ;
assign o_tx_wdata = {(i_bus_bmask[1] & i_bus_wdata[8]), i_bus_wdata[7:0]}  ;

logic [31:0] lcrh_q     ;
logic        rqr_write  ;
logic        soft_rst   ;
logic        fen_change ;

assign rqr_write  = (wr_rqr) & (i_bus_bmask[0])                                    ;
assign soft_rst   = (rqr_write) & (i_bus_wdata[2])                                 ;
assign fen_change = (wr_lcrh) & (i_bus_bmask[0]) & (i_bus_wdata[4] != lcrh_q[4])   ;
assign o_tx_flush = (soft_rst) | (fen_change) | (rqr_write & i_bus_wdata[0])       ;
assign o_rx_flush = (soft_rst) | (fen_change) | (rqr_write & i_bus_wdata[1])       ;

logic [31:0]      ibrd_q     ;
logic [31:0]      fbrd_q     ;
logic [31:0]      cr_q       ;
logic [31:0]      ifls_q     ;
logic [31:0]      rtor_q     ;
logic [31:0]      cfg_q      ;
logic [IntW -1:0] imsc_q     ;
logic [31:0]      wdata_lane ;
logic [31:0]      imsc_wide  ;

assign wdata_lane = (i_bus_wdata) & (bus_wmask)          ;
assign imsc_wide  = {{(32-IntW){1'b0}}, imsc_q}          ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ibrd_register
    if      (!i_rstn ) ibrd_q <= {16'h0, IBRD_RESET}                                ;
    else if (soft_rst) ibrd_q <= {16'h0, IBRD_RESET}                                ;
    else if (wr_ibrd ) ibrd_q <= ((ibrd_q & ~bus_wmask) | (wdata_lane)) & MSK_IBRD  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : fbrd_register
    if      (!i_rstn ) fbrd_q <= {26'h0, FBRD_RESET}                                ;
    else if (soft_rst) fbrd_q <= {26'h0, FBRD_RESET}                                ;
    else if (wr_fbrd ) fbrd_q <= ((fbrd_q & ~bus_wmask) | (wdata_lane)) & MSK_FBRD  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : lcrh_register
    if      (!i_rstn ) lcrh_q <= LCRH_RESET & MSK_LCRH                              ;
    else if (soft_rst) lcrh_q <= LCRH_RESET & MSK_LCRH                              ;
    else if (wr_lcrh ) lcrh_q <= ((lcrh_q & ~bus_wmask) | (wdata_lane)) & MSK_LCRH  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cr_register
    if      (!i_rstn ) cr_q <= CR_RESET & MSK_CR                                    ;
    else if (soft_rst) cr_q <= CR_RESET & MSK_CR                                    ;
    else if (wr_cr   ) cr_q <= ((cr_q & ~bus_wmask) | (wdata_lane)) & MSK_CR        ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ifls_register
    if      (!i_rstn ) ifls_q <= IFLS_RESET & MSK_IFLS                              ;
    else if (soft_rst) ifls_q <= IFLS_RESET & MSK_IFLS                              ;
    else if (wr_ifls ) ifls_q <= ((ifls_q & ~bus_wmask) | (wdata_lane)) & MSK_IFLS  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rtor_register
    if      (!i_rstn ) rtor_q <= RTOR_RESET & MSK_RTOR                              ;
    else if (soft_rst) rtor_q <= RTOR_RESET & MSK_RTOR                              ;
    else if (wr_rtor ) rtor_q <= ((rtor_q & ~bus_wmask) | (wdata_lane)) & MSK_RTOR  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cfg_register
    if      (!i_rstn ) cfg_q <= 32'h0                                               ;
    else if (soft_rst) cfg_q <= 32'h0                                               ;
    else if (wr_cfg  ) cfg_q <= ((cfg_q & ~bus_wmask) | (wdata_lane)) & MSK_CFG     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : imsc_register
    if      (!i_rstn ) imsc_q <= '0                                                           ;
    else if (soft_rst) imsc_q <= '0                                                           ;
    else if (wr_imsc ) imsc_q <= IntW'((imsc_wide & ~bus_wmask) | (wdata_lane)) & MSK_INT     ;
end

logic [15:0] ibrd_act ;
logic [5:0]  fbrd_act ;

always_ff @(posedge i_clk, negedge i_rstn) begin : baud_shadow_register
    if (!i_rstn) begin
        ibrd_act <= IBRD_RESET   ;
        fbrd_act <= FBRD_RESET   ;
    end
    else if (!i_line_busy) begin
        ibrd_act <= ibrd_q[15:0] ;
        fbrd_act <= fbrd_q[5:0]  ;
    end
end

logic [4:0] rsr_q     ;
logic       oe_sticky ;
logic       tx_ovf    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rsr_register
    if      (!i_rstn          ) rsr_q <= 5'h0 ;
    else if (soft_rst | wr_rsr) rsr_q <= 5'h0 ;
    else if (o_rx_pop         ) begin
        rsr_q[0] <= i_rx_entry.ferr  ;
        rsr_q[1] <= i_rx_entry.perr  ;
        rsr_q[2] <= i_rx_entry.brk   ;
        rsr_q[4] <= i_rx_entry.noise ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : overrun_sticky_register
    if      (!i_rstn          ) oe_sticky <= 1'b0 ;
    else if (soft_rst | wr_rsr) oe_sticky <= 1'b0 ;
    else if (i_evt_overrun    ) oe_sticky <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : tx_overflow_sticky_register
    if      (!i_rstn                  ) tx_ovf <= 1'b0 ;
    else if (soft_rst | wr_rsr        ) tx_ovf <= 1'b0 ;
    else if (o_tx_push & i_tx_full    ) tx_ovf <= 1'b1 ;
end

logic [LvlW -1:0] tx_trigger ;
logic             rx_cond    ;
logic             tx_cond    ;
logic             rx_cond_q  ;
logic             tx_cond_q  ;
logic [IntW -1:0] imsc_prev  ;
logic [IntW -1:0] imsc_rise  ;
logic [IntW -1:0] ris_set    ;
logic [IntW -1:0] ris_clr    ;
logic [IntW -1:0] ris_q      ;
logic [IntW -1:0] mis        ;

assign rx_cond = (o_cfg.fen) ? (i_rx_level >= o_rx_trigger) : ~(i_rx_empty) ;
assign tx_cond = (o_cfg.fen) ? (i_tx_level <= tx_trigger  ) :  (i_tx_empty) ;

always_comb begin : rx_trigger_select
    case (ifls_q[5:3])
        3'b000  : o_rx_trigger = LvlW'(TRIG_1_8) ;
        3'b001  : o_rx_trigger = LvlW'(TRIG_1_4) ;
        3'b010  : o_rx_trigger = LvlW'(TRIG_1_2) ;
        3'b011  : o_rx_trigger = LvlW'(TRIG_3_4) ;
        3'b100  : o_rx_trigger = LvlW'(TRIG_7_8) ;
        default : o_rx_trigger = LvlW'(TRIG_1_2) ;
    endcase
end

always_comb begin : tx_trigger_select
    case (ifls_q[2:0])
        3'b000  : tx_trigger = LvlW'(TRIG_1_8) ;
        3'b001  : tx_trigger = LvlW'(TRIG_1_4) ;
        3'b010  : tx_trigger = LvlW'(TRIG_1_2) ;
        3'b011  : tx_trigger = LvlW'(TRIG_3_4) ;
        3'b100  : tx_trigger = LvlW'(TRIG_7_8) ;
        default : tx_trigger = LvlW'(TRIG_1_2) ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : watermark_edge_register
    if (!i_rstn) begin
        rx_cond_q <= 1'b0    ;
        tx_cond_q <= 1'b1    ;
        imsc_prev <= '0      ;
    end
    else begin
        rx_cond_q <= rx_cond ;
        tx_cond_q <= tx_cond ;
        imsc_prev <= imsc_q  ;
    end
end

assign imsc_rise = (imsc_q) & ~(imsc_prev) ;

always_comb begin : ris_set_sources
    ris_set                 = '0                                                 ;
    ris_set[`UART_INT_CTSM] = (i_evt_cts)                                        ;
    ris_set[`UART_INT_RX]   = (rx_cond) & (~rx_cond_q | imsc_rise[`UART_INT_RX]) ;
    ris_set[`UART_INT_TX]   = (tx_cond) & (~tx_cond_q | imsc_rise[`UART_INT_TX]) ;
    ris_set[`UART_INT_RT]   = (i_evt_rt)                                         ;
    ris_set[`UART_INT_FE]   = (i_evt_ferr)                                       ;
    ris_set[`UART_INT_PE]   = (i_evt_perr)                                       ;
    ris_set[`UART_INT_BE]   = (i_evt_brk)                                        ;
    ris_set[`UART_INT_OE]   = (i_evt_overrun)                                    ;
    ris_set[`UART_INT_TXC]  = (i_evt_txc)                                        ;
    ris_set[`UART_INT_IDLE] = (i_evt_idle)                                       ;
    ris_set[`UART_INT_NE]   = (i_evt_noise)                                      ;
end

always_comb begin : ris_clear_sources
    ris_clr               = IntW'(wdata_lane) & {IntW{wr_icr}}     ;
    ris_clr[`UART_INT_RX] = ris_clr[`UART_INT_RX] | (~rx_cond)     ;
    ris_clr[`UART_INT_TX] = ris_clr[`UART_INT_TX] | (~tx_cond)     ;
    ris_clr[`UART_INT_RT] = ris_clr[`UART_INT_RT] | (i_rx_empty)   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ris_register
    if      (!i_rstn ) ris_q <= IntW'(32'h20)                            ;
    else if (soft_rst) ris_q <= IntW'(32'h20)                            ;
    else               ris_q <= ((ris_q & ~ris_clr) | ris_set) & MSK_INT ;
end

assign mis    = (ris_q) & (imsc_q) ;
assign o_intr = |(mis)             ;

always_comb begin : cfg_fields
    o_cfg        = '0                                            ;
    o_cfg.uarten = cr_q[0]                                       ;
    o_cfg.txe    = cr_q[8]                                       ;
    o_cfg.rxe    = cr_q[9]                                       ;
    o_cfg.lbe    = cr_q[7]                                       ;
    o_cfg.ctsen  = cr_q[15]                                      ;
    o_cfg.rtsen  = cr_q[14]                                      ;
    o_cfg.rts    = cr_q[11]                                      ;
    o_cfg.brk    = lcrh_q[0]                                     ;
    o_cfg.pen    = lcrh_q[1]                                     ;
    o_cfg.eps    = lcrh_q[2]                                     ;
    o_cfg.stp2   = lcrh_q[3]                                     ;
    o_cfg.fen    = lcrh_q[4]                                     ;
    o_cfg.sps    = lcrh_q[7]                                     ;
    o_cfg.wlen   = (lcrh_q[8]) ? 4'd9 : (4'd5 + 4'(lcrh_q[6:5])) ;
    o_cfg.ibrd   = ibrd_act                                      ;
    o_cfg.fbrd   = fbrd_act                                      ;
    o_cfg.over8  = cfg_q[0]                                      ;
    o_cfg.onebit = cfg_q[1]                                      ;
    o_cfg.rtor   = rtor_q[15:0]                                  ;
end

logic [31:0] dr_rdata ;
logic [31:0] fr_rdata ;
logic [31:0] rsr_rdata ;

assign dr_rdata = (i_rx_empty) ? 32'h0
                               : { 14'h0                 ,
                                   i_rx_entry.noise      ,
                                   i_rx_entry.data[8]    ,
                                   4'h0                  ,
                                   oe_sticky             ,
                                   i_rx_entry.brk        ,
                                   i_rx_entry.perr       ,
                                   i_rx_entry.ferr       ,
                                   i_rx_entry.data[7:0]  };

assign rsr_rdata = {26'h0, tx_ovf, rsr_q[4], oe_sticky, rsr_q[2:0]} ;
assign fr_rdata = { 14'h0        ,
                    i_rx_busy    ,
                    i_rts_level  ,
                    8'h0         ,
                    i_tx_empty   ,
                    i_rx_full    ,
                    i_tx_full    ,
                    i_rx_empty   ,
                    i_busy       ,
                    2'h0         ,
                    i_cts_level  };

always_comb begin : read_mux
    if (!bus_read) o_bus_rdata = 32'h0 ;
    else begin
        case (offset)
            OFF_DR        : o_bus_rdata = dr_rdata                                 ;
            OFF_RSR       : o_bus_rdata = rsr_rdata                                ;
            OFF_FR        : o_bus_rdata = fr_rdata                                 ;
            OFF_IBRD      : o_bus_rdata = ibrd_q                                   ;
            OFF_FBRD      : o_bus_rdata = fbrd_q                                   ;
            OFF_LCRH      : o_bus_rdata = lcrh_q                                   ;
            OFF_CR        : o_bus_rdata = cr_q                                     ;
            OFF_IFLS      : o_bus_rdata = ifls_q                                   ;
            OFF_IMSC      : o_bus_rdata = imsc_wide                                ;
            OFF_RIS       : o_bus_rdata = {{(32-IntW){1'b0}}, ris_q}               ;
            OFF_MIS       : o_bus_rdata = {{(32-IntW){1'b0}}, mis  }               ;
            OFF_RTOR      : o_bus_rdata = rtor_q                                   ;
            OFF_CFG       : o_bus_rdata = cfg_q                                    ;
            OFF_VERSION   : o_bus_rdata = {8'($clog2(FIFO_DEPTH)), `UART_VERSION_MAJOR, `UART_VERSION_MINOR, `UART_VERSION_PATCH} ;
            OFF_PERIPHID0 : o_bus_rdata = {24'h0, PERIPH_ID[ 7: 0]}                ;
            OFF_PERIPHID1 : o_bus_rdata = {24'h0, PERIPH_ID[15: 8]}                ;
            OFF_PERIPHID2 : o_bus_rdata = {24'h0, PERIPH_ID[23:16]}                ;
            OFF_PERIPHID3 : o_bus_rdata = {24'h0, PERIPH_ID[31:24]}                ;
            OFF_PCELLID0  : o_bus_rdata = {24'h0, PCELL_ID [ 7: 0]}                ;
            OFF_PCELLID1  : o_bus_rdata = {24'h0, PCELL_ID [15: 8]}                ;
            OFF_PCELLID2  : o_bus_rdata = {24'h0, PCELL_ID [23:16]}                ;
            OFF_PCELLID3  : o_bus_rdata = {24'h0, PCELL_ID [31:24]}                ;
            default       : o_bus_rdata = 32'h0                                    ;
        endcase
    end
end

endmodule
