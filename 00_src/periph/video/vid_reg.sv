/*
 * Filename    : vid_reg.sv
 * Module Name : vid_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register file, interrupt and counters of the video transport block VID-01, on the simple memory bus.
 */

module vid_reg
    import vid_pkg::*;
#(
    parameter logic [31:0] BASE_ADDR = 32'h4001_3000 ,
    parameter logic [31:0] ADDR_MASK = 32'h0000_0FFF ,
    parameter int unsigned N_BOX     = 4              ,
    parameter int unsigned FIFO_BITS = 11
)(

    input  logic         i_clk            ,
    input  logic         i_rstn           ,

    input  logic [31:0]  i_bus_addr       ,
    input  logic [31:0]  i_bus_wdata      ,
    input  logic [3:0]   i_bus_bmask      ,
    input  logic         i_bus_wren       ,
    input  logic         i_bus_valid      ,
    output logic [31:0]  o_bus_rdata      ,

    output logic         o_enable         ,
    output logic         o_abort          ,
    output logic         o_start          ,
    output logic         o_tx_start       ,
    output logic         o_auto           ,
    output logic         o_tx_id_from_rx  ,
    output logic [2:0]   o_retry_max      ,
    output logic [31:0]  o_expect_len     ,
    output logic [31:0]  o_timeout        ,
    output logic [31:0]  o_req_id         ,
    output logic [15:0]  o_req_x          ,
    output logic [15:0]  o_req_y          ,
    output logic [15:0]  o_req_w          ,
    output logic [15:0]  o_req_h          ,
    output logic [7:0]   o_req_format     ,
    output logic [1:0]   o_req_mode       ,
    output logic [15:0]  o_req_tag        ,
    output logic         o_te_wait        ,
    output logic         o_swap           ,
    output logic [31:0]  o_tx_frame_id    ,
    output logic [15:0]  o_tx_w           ,
    output logic [15:0]  o_tx_h           ,
    output logic [15:0]  o_tx_org_x       ,
    output logic [15:0]  o_tx_org_y       ,

    output logic [N_BOX-1:0]          o_box_on    ,
    output logic [N_BOX-1:0][15:0]    o_box_x     ,
    output logic [N_BOX-1:0][15:0]    o_box_y     ,
    output logic [N_BOX-1:0][15:0]    o_box_w     ,
    output logic [N_BOX-1:0][15:0]    o_box_h     ,
    output logic [N_BOX-1:0][3:0]     o_box_thick ,
    output logic [N_BOX-1:0][15:0]    o_box_color ,
    output logic [N_BOX-1:0][31:0]    o_box_id    ,
    input  logic                      i_bbox_valid ,
    input  logic [1:0]                i_bbox_slot  ,
    input  logic [15:0]               i_bbox_x     ,
    input  logic [15:0]               i_bbox_y     ,
    input  logic [15:0]               i_bbox_w     ,
    input  logic [15:0]               i_bbox_h     ,
    input  logic [31:0]               i_bbox_id    ,

    input  logic         i_rx_busy        ,
    input  logic         i_tx_busy        ,
    input  logic [3:0]   i_rx_state       ,
    input  logic [3:0]   i_tx_state       ,
    input  logic         i_data_ready     ,
    input  logic         i_te             ,
    input  logic         i_fifo_empty     ,
    input  logic [FIFO_BITS:0] i_fifo_level ,
    input  logic [31:0]  i_frame_id       ,
    input  logic [15:0]  i_hdr_x          ,
    input  logic [15:0]  i_hdr_y          ,
    input  logic [15:0]  i_hdr_w          ,
    input  logic [15:0]  i_hdr_h          ,
    input  logic         i_pay_crc_ok     ,
    input  logic         i_hdr_ok         ,
    input  logic         i_len_ok         ,
    input  logic         i_id_ok          ,
    input  logic [3:0]   i_result         ,
    input  logic [7:0]   i_retries        ,
    input  logic [31:0]  i_drawn_count    ,

    input  logic         i_rx_end         ,
    input  logic [3:0]   i_rx_cause       ,
    input  logic         i_tx_done        ,
    input  logic         i_tx_aborted     ,
    input  logic         i_tx_bad_size    ,
    input  logic         i_te_late        ,
    input  logic         i_bbox_stale     ,

    output logic         o_intr
);

localparam logic [11:0] OFF_CTRL     = 12'h000 ;
localparam logic [11:0] OFF_FRAME_ID = 12'h004 ;
localparam logic [11:0] OFF_GEOMETRY = 12'h008 ;
localparam logic [11:0] OFF_PAY_LEN  = 12'h00C ;
localparam logic [11:0] OFF_CRC_STAT = 12'h010 ;
localparam logic [11:0] OFF_LCD_CTRL = 12'h020 ;
localparam logic [11:0] OFF_STATUS   = 12'h024 ;
localparam logic [11:0] OFF_IRQ_EN   = 12'h028 ;
localparam logic [11:0] OFF_IRQ_STAT = 12'h02C ;
localparam logic [11:0] OFF_IRQ_CLR  = 12'h030 ;
localparam logic [11:0] OFF_DROPS    = 12'h034 ;
localparam logic [11:0] OFF_REQ_ID   = 12'h038 ;
localparam logic [11:0] OFF_REQ_CTRL = 12'h03C ;
localparam logic [11:0] OFF_REQ_XY   = 12'h040 ;
localparam logic [11:0] OFF_TIMEOUT  = 12'h044 ;
localparam logic [11:0] OFF_TX_ID    = 12'h04C ;
localparam logic [11:0] OFF_TX_SIZE  = 12'h050 ;
localparam logic [11:0] OFF_TX_ORG   = 12'h054 ;
localparam logic [11:0] OFF_RX_XY    = 12'h058 ;
localparam logic [11:0] OFF_RX_SIZE  = 12'h05C ;
localparam logic [11:0] OFF_RX_CYC   = 12'h0A0 ;
localparam logic [11:0] OFF_TX_CYC   = 12'h0A4 ;
localparam logic [11:0] OFF_ID       = 12'h0A8 ;
localparam logic [11:0] OFF_DRAWN    = 12'h0AC ;

localparam logic [31:0] ID_VALUE     = 32'h5649_4401 ;
localparam logic [31:0] TIMEOUT_RST  = 32'd10_000_000 ;
localparam logic [13:0] IRQ_MASK     = 14'h3FFF ;

localparam logic [11:0] BOX_XY  [4] = '{12'h014, 12'h060, 12'h070, 12'h080} ;
localparam logic [11:0] BOX_WH  [4] = '{12'h018, 12'h064, 12'h074, 12'h084} ;
localparam logic [11:0] BOX_CFG [4] = '{12'h01C, 12'h068, 12'h078, 12'h088} ;
localparam logic [11:0] BOX_ID  [4] = '{12'h048, 12'h06C, 12'h07C, 12'h08C} ;

logic        region_hit ;
logic        aligned    ;
logic [11:0] offset     ;
logic [31:0] bus_wmask  ;
logic [31:0] wdata_lane ;
logic        bus_write  ;
logic        bus_read   ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                                  ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                               ;
assign offset     = {i_bus_addr[11:2], 2'b00}                                                                ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}}    ;
assign wdata_lane = (i_bus_wdata) & (bus_wmask)                                                              ;
assign bus_write  = (i_bus_valid) &  (i_bus_wren) & (region_hit) & (aligned)                                 ;
assign bus_read   = (i_bus_valid) & ~(i_bus_wren) & (region_hit) & (aligned)                                 ;

logic        wr_ctrl     ;
logic        wr_geometry ;
logic        wr_pay_len  ;
logic        wr_lcd_ctrl ;
logic        wr_irq_en   ;
logic        wr_irq_clr  ;
logic        wr_req_id   ;
logic        wr_req_ctrl ;
logic        wr_req_xy   ;
logic        wr_timeout  ;
logic        wr_tx_id    ;
logic        wr_tx_size  ;
logic        wr_tx_org   ;
logic [31:0] ctrl_q      ;
logic [31:0] geometry_q  ;
logic [31:0] pay_len_q   ;
logic [31:0] lcd_ctrl_q  ;
logic [31:0] req_id_q    ;
logic [31:0] req_ctrl_q  ;
logic [31:0] req_xy_q    ;
logic [31:0] timeout_q   ;
logic [31:0] tx_id_q     ;
logic [31:0] tx_size_q   ;
logic [31:0] tx_org_q    ;

assign wr_ctrl     = (bus_write) & (offset == OFF_CTRL    ) ;
assign wr_geometry = (bus_write) & (offset == OFF_GEOMETRY) ;
assign wr_pay_len  = (bus_write) & (offset == OFF_PAY_LEN ) ;
assign wr_lcd_ctrl = (bus_write) & (offset == OFF_LCD_CTRL) ;
assign wr_irq_en   = (bus_write) & (offset == OFF_IRQ_EN  ) ;
assign wr_irq_clr  = (bus_write) & (offset == OFF_IRQ_CLR ) ;
assign wr_req_id   = (bus_write) & (offset == OFF_REQ_ID  ) ;
assign wr_req_ctrl = (bus_write) & (offset == OFF_REQ_CTRL) ;
assign wr_req_xy   = (bus_write) & (offset == OFF_REQ_XY  ) ;
assign wr_timeout  = (bus_write) & (offset == OFF_TIMEOUT ) ;
assign wr_tx_id    = (bus_write) & (offset == OFF_TX_ID   ) ;
assign wr_tx_size  = (bus_write) & (offset == OFF_TX_SIZE ) ;
assign wr_tx_org   = (bus_write) & (offset == OFF_TX_ORG  ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if      (!i_rstn  ) ctrl_q <= 32'h0000_0300                                                      ;
    else if (wr_ctrl  ) ctrl_q <= (((ctrl_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_0731)           ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : write_one_pulses
    if (!i_rstn) begin
        o_abort    <= 1'b0 ;
        o_start    <= 1'b0 ;
        o_tx_start <= 1'b0 ;
    end
    else begin
        o_abort    <= (wr_ctrl) & (i_bus_bmask[0]) & (i_bus_wdata[1]) ;
        o_start    <= (wr_ctrl) & (i_bus_bmask[0]) & (i_bus_wdata[2]) ;
        o_tx_start <= (wr_ctrl) & (i_bus_bmask[0]) & (i_bus_wdata[3]) ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : plain_registers
    if (!i_rstn) begin
        geometry_q <= 32'h0                 ;
        pay_len_q  <= 32'h0                 ;
        lcd_ctrl_q <= 32'h0000_0002         ;
        req_id_q   <= 32'h0                 ;
        req_ctrl_q <= 32'h0000_0100         ;
        req_xy_q   <= 32'h0                 ;
        timeout_q  <= TIMEOUT_RST           ;
        tx_id_q    <= 32'h0                 ;
        tx_size_q  <= 32'h0                 ;
        tx_org_q   <= 32'h0                 ;
    end
    else begin
        if (wr_geometry) geometry_q <= (geometry_q & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_pay_len ) pay_len_q  <= (pay_len_q  & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_lcd_ctrl) lcd_ctrl_q <= ((lcd_ctrl_q & ~bus_wmask) | (wdata_lane)) & 32'h0000_0003      ;
        if (wr_req_id  ) req_id_q   <= (req_id_q   & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_req_ctrl) req_ctrl_q <= ((req_ctrl_q & ~bus_wmask) | (wdata_lane)) & 32'hFFFF_FF03      ;
        if (wr_req_xy  ) req_xy_q   <= (req_xy_q   & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_timeout ) timeout_q  <= (timeout_q  & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_tx_id   ) tx_id_q    <= (tx_id_q    & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_tx_size ) tx_size_q  <= (tx_size_q  & ~bus_wmask) | (wdata_lane)                        ;
        if (wr_tx_org  ) tx_org_q   <= (tx_org_q   & ~bus_wmask) | (wdata_lane)                        ;
    end
end

assign o_enable        = ctrl_q[0]            ;
assign o_auto          = ctrl_q[4]            ;
assign o_tx_id_from_rx = ctrl_q[5]            ;
assign o_retry_max     = ctrl_q[10:8]         ;
assign o_expect_len    = pay_len_q            ;
assign o_timeout       = timeout_q            ;
assign o_req_id        = req_id_q             ;
assign o_req_x         = req_xy_q[15:0]       ;
assign o_req_y         = req_xy_q[31:16]      ;
assign o_req_w         = geometry_q[15:0]     ;
assign o_req_h         = geometry_q[31:16]    ;
assign o_req_format    = req_ctrl_q[15:8]     ;
assign o_req_mode      = req_ctrl_q[1:0]      ;
assign o_req_tag       = req_ctrl_q[31:16]    ;
assign o_te_wait       = lcd_ctrl_q[0]        ;
assign o_swap          = lcd_ctrl_q[1]        ;
assign o_tx_frame_id   = tx_id_q              ;
assign o_tx_w          = tx_size_q[15:0]      ;
assign o_tx_h          = tx_size_q[31:16]     ;
assign o_tx_org_x      = tx_org_q[15:0]       ;
assign o_tx_org_y      = tx_org_q[31:16]      ;

logic [3:0]          box_rd_hit  ;
logic [3:0][31:0]    box_rd_data ;
logic [3:0][31:0]    box_xy_q    ;
logic [3:0][31:0]    box_wh_q    ;
logic [3:0][31:0]    box_cfg_q   ;
logic [3:0][31:0]    box_id_q    ;

generate
    for (genvar box = 0; box < 4; box = box + 1) begin : g_box
        logic wr_xy   ;
        logic wr_wh   ;
        logic wr_cfg  ;
        logic wr_id   ;
        logic hw_move ;

        assign wr_xy   = (bus_write) & (offset == BOX_XY [box]) ;
        assign wr_wh   = (bus_write) & (offset == BOX_WH [box]) ;
        assign wr_cfg  = (bus_write) & (offset == BOX_CFG[box]) ;
        assign wr_id   = (bus_write) & (offset == BOX_ID [box]) ;
        assign hw_move = (i_bbox_valid) & (i_bbox_slot == 2'(box)) ;

        logic [31:0] xy_q  ;
        logic [31:0] wh_q  ;
        logic [31:0] cfg_q ;
        logic [31:0] id_q  ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : box_registers
            if (!i_rstn) begin
                xy_q  <= 32'h0 ;
                wh_q  <= 32'h0 ;
                cfg_q <= 32'h0 ;
                id_q  <= 32'h0 ;
            end
            else begin
                if      (hw_move) xy_q  <= {i_bbox_y, i_bbox_x}                                                   ;
                else if (wr_xy  ) xy_q  <= (xy_q  & ~bus_wmask) | (wdata_lane)                                   ;
                if      (hw_move) wh_q  <= {i_bbox_h, i_bbox_w}                                                   ;
                else if (wr_wh  ) wh_q  <= (wh_q  & ~bus_wmask) | (wdata_lane)                                   ;
                if      (hw_move) id_q  <= i_bbox_id                                                              ;
                else if (wr_id  ) id_q  <= (id_q  & ~bus_wmask) | (wdata_lane)                                   ;
                if      (wr_cfg ) cfg_q <= ((cfg_q & ~bus_wmask) | (wdata_lane)) & 32'h800F_FFFF                 ;
            end
        end

        assign box_xy_q [box] = xy_q  ;
        assign box_wh_q [box] = wh_q  ;
        assign box_cfg_q[box] = cfg_q ;
        assign box_id_q [box] = id_q  ;

        assign box_rd_hit [box] = (offset == BOX_XY[box]) | (offset == BOX_WH[box]) | (offset == BOX_CFG[box]) | (offset == BOX_ID[box]) ;
        assign box_rd_data[box] = (offset == BOX_XY[box]) ? box_xy_q[box] : ((offset == BOX_WH[box]) ? box_wh_q[box]
                                : ((offset == BOX_CFG[box]) ? box_cfg_q[box] : box_id_q[box])) ;
    end

    for (genvar box = 0; box < N_BOX; box = box + 1) begin : g_out
        assign o_box_on   [box] = box_cfg_q[box][31]       ;
        assign o_box_x    [box] = box_xy_q [box][15:0]     ;
        assign o_box_y    [box] = box_xy_q [box][31:16]    ;
        assign o_box_w    [box] = box_wh_q [box][15:0]     ;
        assign o_box_h    [box] = box_wh_q [box][31:16]    ;
        assign o_box_thick[box] = box_cfg_q[box][19:16]    ;
        assign o_box_color[box] = box_cfg_q[box][15:0]     ;
        assign o_box_id   [box] = box_id_q [box]           ;
    end
endgenerate

logic [13:0] irq_q        ;
logic [13:0] irq_set      ;
logic [13:0] irq_clear    ;
logic [31:0] irq_en_q     ;
logic [31:0] drops_q      ;
logic [31:0] rx_cycles_q  ;
logic [31:0] tx_cycles_q  ;
logic        rx_busy_q    ;
logic        tx_busy_q    ;
logic        clear_counts ;
logic        access_err   ;
logic        wr_offset_ok ;
logic        rd_offset_ok ;
logic        rx_error     ;

assign rx_error     = (i_rx_end) & (i_rx_cause != C_GOOD) & (i_rx_cause != C_ABORTED)                        ;
assign clear_counts = (wr_ctrl) & (i_bus_bmask[0]) & (i_bus_wdata[6])                                        ;
assign irq_set      = {access_err,
                       i_rx_end & (i_rx_cause == C_ABORTED) | i_tx_aborted,
                       i_te_late, i_bbox_stale, i_tx_bad_size, i_tx_done,
                       i_rx_end & (i_rx_cause == C_FPGA), i_rx_end & (i_rx_cause == C_TIMEOUT), i_rx_end & (i_rx_cause == C_ID),
                       i_rx_end & (i_rx_cause == C_STALE), i_rx_end & (i_rx_cause == C_LEN), i_rx_end & (i_rx_cause == C_HDR),
                       i_rx_end & (i_rx_cause == C_CRC), i_rx_end & (i_rx_cause == C_GOOD)}                  ;
assign irq_clear    = (wr_irq_clr) ? wdata_lane[13:0] : 14'h0                                                ;

assign wr_offset_ok = (offset == OFF_CTRL) | (offset == OFF_GEOMETRY) | (offset == OFF_PAY_LEN) | (offset == OFF_LCD_CTRL) | (offset == OFF_IRQ_EN)
                    | (offset == OFF_IRQ_CLR) | (offset == OFF_REQ_ID) | (offset == OFF_REQ_CTRL) | (offset == OFF_REQ_XY) | (offset == OFF_TIMEOUT)
                    | (offset == OFF_TX_ID) | (offset == OFF_TX_SIZE) | (offset == OFF_TX_ORG) | (|box_rd_hit)    ;
assign rd_offset_ok = wr_offset_ok | (offset == OFF_FRAME_ID) | (offset == OFF_CRC_STAT) | (offset == OFF_STATUS) | (offset == OFF_IRQ_STAT)
                    | (offset == OFF_DROPS) | (offset == OFF_RX_XY) | (offset == OFF_RX_SIZE) | (offset == OFF_RX_CYC) | (offset == OFF_TX_CYC)
                    | (offset == OFF_ID) | (offset == OFF_DRAWN)                                              ;
assign access_err   = (i_bus_valid) & (region_hit) & (~(aligned)
                    | ((i_bus_wren) & ~(wr_offset_ok)) | (~(i_bus_wren) & ~(rd_offset_ok)))                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : irq_registers
    if (!i_rstn) begin
        irq_q    <= 14'h0 ;
        irq_en_q <= 32'h0 ;
    end
    else begin
        irq_q <= (irq_q & ~irq_clear) | (irq_set) ;
        if (wr_irq_en) irq_en_q <= ((irq_en_q & ~bus_wmask) | (wdata_lane)) & {18'h0, IRQ_MASK} ;
    end
end

assign o_intr = |(irq_q & irq_en_q[13:0]) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : drop_counter
    if      (!i_rstn      ) drops_q <= 32'h0               ;
    else if (clear_counts ) drops_q <= 32'h0               ;
    else if (rx_error     ) drops_q <= drops_q + 32'h1     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cycle_counters
    if (!i_rstn) begin
        rx_busy_q    <= 1'b0 ;
        tx_busy_q    <= 1'b0 ;
        rx_cycles_q  <= 32'h0 ;
        tx_cycles_q  <= 32'h0 ;
    end
    else begin
        rx_busy_q <= i_rx_busy ;
        tx_busy_q <= i_tx_busy ;
        if      (clear_counts                     ) rx_cycles_q <= 32'h0                 ;
        else if ((i_rx_busy) & ~(rx_busy_q)       ) rx_cycles_q <= 32'h1                 ;
        else if (i_rx_busy                        ) rx_cycles_q <= rx_cycles_q + 32'h1   ;
        if      (clear_counts                     ) tx_cycles_q <= 32'h0                 ;
        else if ((i_tx_busy) & ~(tx_busy_q)       ) tx_cycles_q <= 32'h1                 ;
        else if (i_tx_busy                        ) tx_cycles_q <= tx_cycles_q + 32'h1   ;
    end
end

logic [31:0] crc_status ;
logic [31:0] status     ;

assign crc_status = {8'h0, i_retries, 4'h0, i_result, 4'h0, i_id_ok, i_len_ok, i_hdr_ok, i_pay_crc_ok} ;
assign status     = {{(16 - (FIFO_BITS + 1)){1'b0}}, i_fifo_level, i_tx_state, i_rx_state, 3'b000, i_te, i_fifo_empty, i_data_ready, i_tx_busy, i_rx_busy} ;

always_comb begin : read_mux
    o_bus_rdata = 32'h0 ;
    if (bus_read) begin
        case (offset)
            OFF_CTRL     : o_bus_rdata = ctrl_q & 32'h0000_0731 ;
            OFF_FRAME_ID : o_bus_rdata = i_frame_id             ;
            OFF_GEOMETRY : o_bus_rdata = geometry_q             ;
            OFF_PAY_LEN  : o_bus_rdata = pay_len_q              ;
            OFF_CRC_STAT : o_bus_rdata = crc_status             ;
            OFF_LCD_CTRL : o_bus_rdata = lcd_ctrl_q             ;
            OFF_STATUS   : o_bus_rdata = status                 ;
            OFF_IRQ_EN   : o_bus_rdata = irq_en_q               ;
            OFF_IRQ_STAT : o_bus_rdata = {18'h0, irq_q}         ;
            OFF_DROPS    : o_bus_rdata = drops_q                ;
            OFF_REQ_ID   : o_bus_rdata = req_id_q               ;
            OFF_REQ_CTRL : o_bus_rdata = req_ctrl_q             ;
            OFF_REQ_XY   : o_bus_rdata = req_xy_q               ;
            OFF_TIMEOUT  : o_bus_rdata = timeout_q              ;
            OFF_TX_ID    : o_bus_rdata = tx_id_q                ;
            OFF_TX_SIZE  : o_bus_rdata = tx_size_q              ;
            OFF_TX_ORG   : o_bus_rdata = tx_org_q               ;
            OFF_RX_XY    : o_bus_rdata = {i_hdr_y, i_hdr_x}     ;
            OFF_RX_SIZE  : o_bus_rdata = {i_hdr_h, i_hdr_w}     ;
            OFF_RX_CYC   : o_bus_rdata = rx_cycles_q            ;
            OFF_TX_CYC   : o_bus_rdata = tx_cycles_q            ;
            OFF_ID       : o_bus_rdata = ID_VALUE               ;
            OFF_DRAWN    : o_bus_rdata = i_drawn_count          ;
            default      : begin
                if      (box_rd_hit[0]) o_bus_rdata = box_rd_data[0] ;
                else if (box_rd_hit[1]) o_bus_rdata = box_rd_data[1] ;
                else if (box_rd_hit[2]) o_bus_rdata = box_rd_data[2] ;
                else if (box_rd_hit[3]) o_bus_rdata = box_rd_data[3] ;
            end
        endcase
    end
end

endmodule
