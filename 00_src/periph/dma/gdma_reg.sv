/*
 * Filename    : gdma_reg.sv
 * Module Name : gdma_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register file of the general DMA on the simple memory bus: access rules, global registers, interrupts, the channels.
 */

module gdma_reg #(
    parameter int unsigned                          NUM_CH        = 4        ,
    parameter int unsigned                          NUM_REQ       = 13       ,
    parameter logic [NUM_REQ-1:0]                   REQ_TX_MASK   = 13'h0555 ,
    parameter logic [NUM_REQ-1:0][1:0]              REQ_MAX_WIDTH = {2'd1, {6{2'd2}}, {6{2'd1}}} ,
    parameter int unsigned                          NUM_WIN       = 1        ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_BASE      = '0       ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_LAST      = '1       ,
    parameter logic [31:0]                          BASE_ADDR     = 32'h1960_0000 ,
    parameter logic [31:0]                          ADDR_MASK     = 32'h0000_0FFF ,
    parameter logic [31:0]                          ID_VALUE      = 32'h4744_4D01
)(

    input  logic                       i_clk          ,
    input  logic                       i_rstn         ,

    input  logic [31:0]                i_bus_addr     ,
    input  logic [31:0]                i_bus_wdata    ,
    input  logic [3:0]                 i_bus_bmask    ,
    input  logic                       i_bus_wren     ,
    input  logic                       i_bus_valid    ,
    output logic [31:0]                o_bus_rdata    ,
    output logic                       o_bus_err      ,

    output logic                       o_global_en    ,
    output logic [NUM_CH -1:0]         o_want         ,
    output logic [NUM_CH -1:0][1:0]    o_width        ,
    output logic [NUM_CH -1:0]         o_periph       ,
    output logic [NUM_CH -1:0][4:0]    o_req_id       ,
    output logic [NUM_CH -1:0]         o_fifo_on_read ,
    output logic [NUM_CH -1:0][31:0]   o_src_addr     ,
    output logic [NUM_CH -1:0][31:0]   o_dst_addr     ,

    input  logic [NUM_CH -1:0]         i_active       ,
    input  logic [NUM_CH -1:0]         i_elem_ok      ,
    input  logic [NUM_CH -1:0]         i_elem_err     ,
    input  logic                       i_elem_err_wr  ,

    output logic [NUM_REQ -1:0]        o_req_owned    ,
    output logic [NUM_CH -1:0]         o_irq_ch       ,
    output logic                       o_irq
);

localparam logic [11:0] OFF_GLOBAL_CTRL = 12'h000 ;
localparam logic [11:0] OFF_IRQ_STATUS  = 12'h004 ;
localparam logic [11:0] OFF_IRQ_ENABLE  = 12'h008 ;
localparam logic [11:0] OFF_ID          = 12'h00C ;
localparam logic [11:0] OFF_CONFIG      = 12'h010 ;
localparam logic [11:0] OFF_OWNERSHIP   = 12'h014 ;
localparam logic [11:0] OFF_CHANNEL     = 12'h100 ;

localparam logic [3:0]  CH_CTRL     = 4'd0 ;
localparam logic [3:0]  CH_SRC      = 4'd1 ;
localparam logic [3:0]  CH_DST      = 4'd2 ;
localparam logic [3:0]  CH_COUNT    = 4'd3 ;
localparam logic [3:0]  CH_RESIDUAL = 4'd4 ;
localparam logic [3:0]  CH_STATUS   = 4'd5 ;
localparam logic [3:0]  CH_COMMAND  = 4'd6 ;

localparam logic [31:0] MSK_CHANNELS = {4{{(8 - NUM_CH){1'b0}}, {NUM_CH{1'b1}}}} ;
localparam logic [31:0] MSK_CTRL     = 32'h0000_03FF ;
localparam logic [31:0] MSK_COUNT    = 32'h0000_FFFF ;
localparam logic [31:0] MSK_STATUS   = 32'h0000_003E ;
localparam logic [31:0] MSK_COMMAND  = 32'h0000_0003 ;

logic        page_hit   ;
logic [11:0] offset     ;
logic [11:0] ch_offset  ;
logic [2:0]  ch_num     ;
logic [3:0]  ch_reg     ;
logic        ch_in_area ;
logic [31:0] lane_mask  ;
logic [31:0] wdata_lane ;

assign page_hit   = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                                    ;
assign offset     = {i_bus_addr[11:2], 2'b00}                                                                  ;
assign ch_offset  = offset - OFF_CHANNEL                                                                       ;
assign ch_num     = ch_offset[8:6]                                                                             ;
assign ch_reg     = ch_offset[5:2]                                                                             ;
assign ch_in_area = (offset >= OFF_CHANNEL) & (ch_offset[11:9] == 3'b000) & (32'(ch_num) < NUM_CH)            ;
assign lane_mask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}}       ;
assign wdata_lane = (i_bus_wdata) & (lane_mask)                                                                ;

logic tgt_global_ctrl ;
logic tgt_irq_status  ;
logic tgt_irq_enable  ;
logic tgt_id          ;
logic tgt_config      ;
logic tgt_ownership   ;
logic tgt_ctrl        ;
logic tgt_src         ;
logic tgt_dst         ;
logic tgt_count       ;
logic tgt_residual    ;
logic tgt_status      ;
logic tgt_command     ;

assign tgt_global_ctrl = (page_hit) & (offset == OFF_GLOBAL_CTRL)                    ;
assign tgt_irq_status  = (page_hit) & (offset == OFF_IRQ_STATUS )                    ;
assign tgt_irq_enable  = (page_hit) & (offset == OFF_IRQ_ENABLE )                    ;
assign tgt_id          = (page_hit) & (offset == OFF_ID         )                    ;
assign tgt_config      = (page_hit) & (offset == OFF_CONFIG     )                    ;
assign tgt_ownership   = (page_hit) & (offset == OFF_OWNERSHIP  )                    ;
assign tgt_ctrl        = (page_hit) & (ch_in_area) & (ch_reg == CH_CTRL    )         ;
assign tgt_src         = (page_hit) & (ch_in_area) & (ch_reg == CH_SRC     )         ;
assign tgt_dst         = (page_hit) & (ch_in_area) & (ch_reg == CH_DST     )         ;
assign tgt_count       = (page_hit) & (ch_in_area) & (ch_reg == CH_COUNT   )         ;
assign tgt_residual    = (page_hit) & (ch_in_area) & (ch_reg == CH_RESIDUAL)         ;
assign tgt_status      = (page_hit) & (ch_in_area) & (ch_reg == CH_STATUS  )         ;
assign tgt_command     = (page_hit) & (ch_in_area) & (ch_reg == CH_COMMAND )         ;

logic [NUM_CH -1:0][9:0]  ch_ctrl_value  ;
logic [NUM_CH -1:0][31:0] ch_src_value   ;
logic [NUM_CH -1:0][31:0] ch_dst_value   ;
logic [NUM_CH -1:0][15:0] ch_count_value ;
logic [31:0]              old_value      ;
logic [31:0]              merged_value   ;
logic [31:0]              irq_enable_q   ;
logic                     global_en_q    ;
logic                     write_legal    ;
logic                     read_legal     ;
logic                     bus_write      ;
logic                     bus_read       ;

always_comb begin : old_value_select
    old_value = 32'h0 ;
    if      (tgt_global_ctrl) old_value = {31'h0, global_en_q}                        ;
    else if (tgt_irq_enable ) old_value = irq_enable_q                                ;
    else if (tgt_ctrl       ) old_value = {22'h0, ch_ctrl_value [ch_num]}             ;
    else if (tgt_src        ) old_value = ch_src_value  [ch_num]                      ;
    else if (tgt_dst        ) old_value = ch_dst_value  [ch_num]                      ;
    else if (tgt_count      ) old_value = {16'h0, ch_count_value[ch_num]}             ;
end

assign merged_value = (old_value & ~lane_mask) | wdata_lane ;

always_comb begin : write_legal_select
    write_legal = 1'b0 ;
    if      (tgt_global_ctrl) write_legal = ((merged_value & ~32'h1       ) == 32'h0) ;
    else if (tgt_irq_status ) write_legal = ((wdata_lane   & ~MSK_CHANNELS) == 32'h0) ;
    else if (tgt_irq_enable ) write_legal = ((merged_value & ~MSK_CHANNELS) == 32'h0) ;
    else if (tgt_ctrl       ) write_legal = ((merged_value & ~MSK_CTRL    ) == 32'h0) ;
    else if (tgt_src        ) write_legal = 1'b1                                      ;
    else if (tgt_dst        ) write_legal = 1'b1                                      ;
    else if (tgt_count      ) write_legal = ((merged_value & ~MSK_COUNT   ) == 32'h0) ;
    else if (tgt_status     ) write_legal = ((wdata_lane   & ~MSK_STATUS  ) == 32'h0) ;
    else if (tgt_command    ) write_legal = ((wdata_lane   & ~MSK_COMMAND ) == 32'h0) ;
end

assign read_legal = (tgt_global_ctrl) | (tgt_irq_status) | (tgt_irq_enable) | (tgt_id) | (tgt_config) | (tgt_ownership) |
                    (tgt_ctrl) | (tgt_src) | (tgt_dst) | (tgt_count) | (tgt_residual) | (tgt_status) | (tgt_command) ;
assign bus_write  = (i_bus_valid) & ( i_bus_wren)                                                 ;
assign bus_read   = (i_bus_valid) & (~i_bus_wren)                                                 ;
assign o_bus_err  = ((bus_write) & (~write_legal)) | ((bus_read) & (~read_legal)) ;

logic        write_fire    ;
logic [NUM_CH -1:0] wr_ctrl     ;
logic [NUM_CH -1:0] wr_src      ;
logic [NUM_CH -1:0] wr_dst      ;
logic [NUM_CH -1:0] wr_count    ;
logic [NUM_CH -1:0] cmd_start   ;
logic [NUM_CH -1:0] cmd_abort   ;
logic [NUM_CH -1:0][4:0] clear_flags ;

assign write_fire = (bus_write) & (write_legal) ;

generate
    for (genvar channel = 0; channel < NUM_CH; channel = channel + 1) begin : g_strobe
        logic ch_select      ;
        logic [4:0] clear_status ;
        logic [4:0] clear_irq    ;

        assign ch_select    = (ch_num == 3'(channel)) ;
        assign wr_ctrl [channel]  = (write_fire) & (tgt_ctrl ) & (ch_select)                         ;
        assign wr_src  [channel]  = (write_fire) & (tgt_src  ) & (ch_select)                         ;
        assign wr_dst  [channel]  = (write_fire) & (tgt_dst  ) & (ch_select)                         ;
        assign wr_count[channel]  = (write_fire) & (tgt_count) & (ch_select)                         ;
        assign cmd_start[channel] = (write_fire) & (tgt_command) & (ch_select) & (wdata_lane[0])     ;
        assign cmd_abort[channel] = (write_fire) & (tgt_command) & (ch_select) & (wdata_lane[1])     ;
        assign clear_status       = ((write_fire) & (tgt_status) & (ch_select)) ? wdata_lane[5:1] : 5'b0 ;
        assign clear_irq          = (write_fire) & (tgt_irq_status) ? {1'b0, wdata_lane[24 + channel], wdata_lane[16 + channel],
                                                                       wdata_lane[8 + channel], wdata_lane[channel]} : 5'b0 ;
        assign clear_flags[channel] = clear_status | clear_irq ;
    end
endgenerate

always_ff @(posedge i_clk, negedge i_rstn) begin : global_enable_register
    if      (!i_rstn                       ) global_en_q <= 1'b0                ;
    else if (write_fire & tgt_global_ctrl  ) global_en_q <= merged_value[0]     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : irq_enable_register
    if      (!i_rstn                       ) irq_enable_q <= 32'h0              ;
    else if (write_fire & tgt_irq_enable   ) irq_enable_q <= merged_value       ;
end

assign o_global_en = global_en_q ;

logic [NUM_CH -1:0]                busy         ;
logic [NUM_CH -1:0][4:0]           flags        ;
logic [NUM_CH -1:0][3:0]           cause        ;
logic [NUM_CH -1:0][15:0]          residual     ;
logic [NUM_CH -1:0][NUM_REQ -1:0]  owned        ;
logic [NUM_CH   :0][NUM_REQ -1:0]  owned_chain  ;
logic [NUM_REQ -1:0]               owned_all    ;

assign owned_chain[0] = '0 ;

generate
    for (genvar channel = 0; channel < NUM_CH; channel = channel + 1) begin : g_channel
        assign owned_chain[channel + 1] = owned_chain[channel] | owned[channel] ;

        gdma_channel #(
            .NUM_REQ        (NUM_REQ        ),
            .REQ_TX_MASK    (REQ_TX_MASK    ),
            .REQ_MAX_WIDTH  (REQ_MAX_WIDTH  ),
            .NUM_WIN        (NUM_WIN        ),
            .MEM_BASE       (MEM_BASE       ),
            .MEM_LAST       (MEM_LAST       )
        ) u_channel (
            .i_clk           (i_clk                                    ),
            .i_rstn          (i_rstn                                   ),
            .i_wr_ctrl       (wr_ctrl[channel]                         ),
            .i_wr_src        (wr_src[channel]                          ),
            .i_wr_dst        (wr_dst[channel]                          ),
            .i_wr_count      (wr_count[channel]                        ),
            .i_wdata         (merged_value                             ),
            .i_cmd_start     (cmd_start[channel]                       ),
            .i_cmd_abort     (cmd_abort[channel]                       ),
            .i_clear_flags   (clear_flags[channel]                     ),
            .i_owned_others  (owned_all & ~owned[channel]              ),
            .i_active        (i_active[channel]                        ),
            .i_elem_ok       (i_elem_ok[channel]                       ),
            .i_elem_err      (i_elem_err[channel]                      ),
            .i_elem_err_wr   (i_elem_err_wr                            ),
            .o_want          (o_want[channel]                          ),
            .o_width         (o_width[channel]                         ),
            .o_periph        (o_periph[channel]                        ),
            .o_req_id        (o_req_id[channel]                        ),
            .o_src_addr      (o_src_addr[channel]                      ),
            .o_dst_addr      (o_dst_addr[channel]                      ),
            .o_fifo_on_read  (o_fifo_on_read[channel]                  ),
            .o_busy          (busy[channel]                            ),
            .o_owned         (owned[channel]                           ),
            .o_flags         (flags[channel]                           ),
            .o_cause         (cause[channel]                           ),
            .o_residual      (residual[channel]                        ),
            .o_ctrl          (ch_ctrl_value[channel]                   ),
            .o_src           (ch_src_value[channel]                    ),
            .o_dst           (ch_dst_value[channel]                    ),
            .o_count         (ch_count_value[channel]                  )
        );
    end
endgenerate

assign owned_all   = owned_chain[NUM_CH] ;
assign o_req_owned = owned_all           ;

logic [31:0] irq_status ;

generate
    for (genvar channel = 0; channel < 8; channel = channel + 1) begin : g_irq_status
        if (channel < NUM_CH) begin : g_present
            assign irq_status[channel     ] = flags[channel][0] ;
            assign irq_status[8  + channel] = flags[channel][1] ;
            assign irq_status[16 + channel] = flags[channel][2] ;
            assign irq_status[24 + channel] = flags[channel][3] ;
        end
        else begin : g_absent
            assign irq_status[channel     ] = 1'b0 ;
            assign irq_status[8  + channel] = 1'b0 ;
            assign irq_status[16 + channel] = 1'b0 ;
            assign irq_status[24 + channel] = 1'b0 ;
        end
    end
endgenerate

generate
    for (genvar channel = 0; channel < NUM_CH; channel = channel + 1) begin : g_irq_out
        assign o_irq_ch[channel] = (irq_status[channel     ] & irq_enable_q[channel     ]) |
                                   (irq_status[8  + channel] & irq_enable_q[8  + channel]) |
                                   (irq_status[16 + channel] & irq_enable_q[16 + channel]) |
                                   (irq_status[24 + channel] & irq_enable_q[24 + channel]) ;
    end
endgenerate

assign o_irq = |o_irq_ch ;

logic [31:0] channel_status ;

assign channel_status = {16'h0, 4'h0, cause[ch_num], 2'b00, flags[ch_num][4:0], busy[ch_num]} ;

always_comb begin : read_select
    o_bus_rdata = 32'h0 ;
    if      (tgt_global_ctrl) o_bus_rdata = {31'h0, global_en_q}                                              ;
    else if (tgt_irq_status ) o_bus_rdata = irq_status                                                        ;
    else if (tgt_irq_enable ) o_bus_rdata = irq_enable_q                                                      ;
    else if (tgt_id         ) o_bus_rdata = ID_VALUE                                                          ;
    else if (tgt_config     ) o_bus_rdata = {8'h0, 8'd16, 8'(NUM_REQ), 8'(NUM_CH)}                            ;
    else if (tgt_ownership  ) o_bus_rdata = 32'(owned_all)                                                    ;
    else if (tgt_ctrl       ) o_bus_rdata = {22'h0, ch_ctrl_value[ch_num]}                                    ;
    else if (tgt_src        ) o_bus_rdata = ch_src_value[ch_num]                                              ;
    else if (tgt_dst        ) o_bus_rdata = ch_dst_value[ch_num]                                              ;
    else if (tgt_count      ) o_bus_rdata = {16'h0, ch_count_value[ch_num]}                                   ;
    else if (tgt_residual   ) o_bus_rdata = {16'h0, residual[ch_num]}                                         ;
    else if (tgt_status     ) o_bus_rdata = channel_status                                                    ;
end

endmodule
