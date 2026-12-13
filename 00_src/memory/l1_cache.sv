/*
 * Filename    : l1_cache.sv
 * Module Name : l1_cache
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Parameterized blocking L1 cache with a native TL-UH burst backend.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module l1_cache #(
    parameter int                      CACHE_SIZE_BYTE = 8192                ,
    parameter int                      LINE_SIZE_BYTE  = 16                  ,
    parameter int                      NUM_WAY         = 2                   ,
    parameter bit                      READ_ONLY       = 1'b0                ,

    parameter bit                      STORE_TURNOVER  = 1'b1                ,

    parameter bit                      DIRTY_SET_SWEEP = 1'b1                ,
    parameter logic [TL_ADDR_W -1:0]   CACHE_BASE_ADDR = {TL_ADDR_W{1'b0}}   ,
    parameter logic [TL_ADDR_W -1:0]   CACHE_ADDR_MASK = {TL_ADDR_W{1'b1}}   ,
    parameter logic [TL_SOURCE_W -1:0] SOURCE_ID       = {TL_SOURCE_W{1'b0}}
)(

    input  logic                   i_clk               ,
    input  logic                   i_rstn              ,

    input  logic [TL_ADDR_W -1:0]  i_req_addr          ,
    input  logic [TL_DATA_W -1:0]  i_req_wdata         ,
    input  logic [TL_MASK_W -1:0]  i_req_bmsk          ,
    input  logic                   i_req_wren          ,
    input  logic                   i_req_amo_en        ,
    input  logic [3:0]             i_req_amo_op        ,
    input  logic                   i_req_valid         ,
    output logic                   o_req_ready         ,

    output logic [TL_DATA_W -1:0]  o_rsp_rdata         ,
    output logic [TL_DATA_W -1:0]  o_rsp_rdata_next    ,
    output logic                   o_rsp_next_valid    ,
    output logic                   o_rsp_valid         ,
    input  logic                   i_rsp_ready         ,
    output logic                   o_rsp_err           ,
    output logic                   o_rsp_err_write     ,

    input  logic                   i_clean             ,
    input  logic                   i_invalidate        ,
    output logic                   o_maint_busy        ,
    output logic                   o_maint_done        ,

    output tl_a_chan_t             o_a                 ,
    output logic                   o_a_valid           ,
    input  logic                   i_a_ready           ,
    input  tl_d_chan_t             i_d                 ,
    input  logic                   i_d_valid           ,
    output logic                   o_d_ready
);

localparam int BEAT_SIZE_BYTE  = TL_DATA_W / 8                                        ;
localparam int LINE_BEAT_COUNT = LINE_SIZE_BYTE / BEAT_SIZE_BYTE                      ;
localparam int LINE_DATA_WIDTH = LINE_SIZE_BYTE * 8                                   ;
localparam int LINE_OFFSET_W   = $clog2(LINE_SIZE_BYTE)                               ;
localparam int WORD_OFFSET_W   = (LINE_BEAT_COUNT <= 1) ? 1 : $clog2(LINE_BEAT_COUNT) ;
localparam int SET_COUNT       = CACHE_SIZE_BYTE / (LINE_SIZE_BYTE * NUM_WAY)         ;
localparam int SET_INDEX_W     = (SET_COUNT <= 1) ? 0 : $clog2(SET_COUNT)             ;
localparam int SET_ADDR_W      = (SET_INDEX_W == 0) ? 1 : SET_INDEX_W                 ;
localparam int TAG_WIDTH       = TL_ADDR_W - LINE_OFFSET_W - SET_INDEX_W              ;
localparam int TAG_ENTRY_WIDTH = TAG_WIDTH + 2                                        ;
localparam int TAG_VALID_BIT   = TAG_WIDTH                                            ;
localparam int TAG_DIRTY_BIT   = TAG_WIDTH + 1                                        ;

logic                   req_hs               ;
logic                   req_cacheable_live   ;
logic                   req_amo_en_q         ;
logic                   req_wren_q           ;
logic [SET_ADDR_W -1:0] req_set              ;
logic                   arrays_ready         ;
logic                   cache_hit            ;
logic                   selected_dirty       ;
logic                   victim_valid         ;
logic                   victim_dirty         ;
logic [1:0]             victim_way_idx       ;
logic                   a_hs                 ;
logic                   a_last               ;
logic                   d_hs                 ;
logic                   d_last               ;
logic [TL_BCNT_W -1:0]  d_beat_idx           ;
logic                   invalidate_pending_q ;
logic                   invalidate_last      ;
logic                   clean_pending_q      ;
logic [SET_ADDR_W -1:0] clean_set_q          ;
logic [1:0]             clean_way_q          ;
logic                   clean_capture        ;
logic                   clean_entry_dirty    ;
logic                   clean_last           ;
logic                   clean_none           ;
logic                   clean_writeback      ;
logic                   lookup_rsp_hs        ;
logic                   commit_rsp_hs        ;
logic                   bypass_rsp_hs        ;
logic                   bypass_last_q        ;
logic                   fail_rsp_hs          ;
logic                   lookup_turn_ready    ;
logic                   bypass_valid_q       ;
logic [SET_ADDR_W -1:0] tag_wr_addr          ;
logic [TAG_ENTRY_WIDTH -1:0] tag_wr_data     ;
logic [1:0]             tag_wr_way           ;
logic                   tag_wr_en            ;
logic [SET_ADDR_W -1:0] data_wr_addr         ;
logic [LINE_DATA_WIDTH -1:0] data_wr_data    ;
logic [1:0]             data_wr_way          ;
logic                   data_wr_en           ;

typedef enum logic [3:0] {
    INIT          ,
    IDLE          ,
    LOOKUP        ,
    EVICT_A       ,
    EVICT_D       ,
    REFILL_A      ,
    REFILL_D      ,
    REFILL_COMMIT ,
    BYPASS_A      ,
    BYPASS_D      ,
    INVALIDATE    ,
    CLEAN_READ    ,
    CLEAN_CHECK   ,
    CLEAN_A       ,
    CLEAN_D       ,
    FAIL_RESPONSE
} state_t ;

state_t curr_state       ;
state_t next_state       ;
logic   INIT_st          ;
logic   IDLE_st          ;
logic   LOOKUP_st        ;
logic   EVICT_A_st       ;
logic   EVICT_D_st       ;
logic   REFILL_A_st      ;
logic   REFILL_D_st      ;
logic   REFILL_COMMIT_st ;
logic   BYPASS_A_st      ;
logic   BYPASS_D_st      ;
logic   INVALIDATE_st    ;
logic   CLEAN_READ_st    ;
logic   CLEAN_CHECK_st   ;
logic   CLEAN_A_st       ;
logic   CLEAN_D_st       ;
logic   FAIL_RESPONSE_st ;

assign INIT_st          = (curr_state == INIT         ) ;
assign IDLE_st          = (curr_state == IDLE         ) ;
assign LOOKUP_st        = (curr_state == LOOKUP       ) ;
assign EVICT_A_st       = (curr_state == EVICT_A      ) ;
assign EVICT_D_st       = (curr_state == EVICT_D      ) ;
assign REFILL_A_st      = (curr_state == REFILL_A     ) ;
assign REFILL_D_st      = (curr_state == REFILL_D     ) ;
assign REFILL_COMMIT_st = (curr_state == REFILL_COMMIT) ;
assign BYPASS_A_st      = (curr_state == BYPASS_A     ) ;
assign BYPASS_D_st      = (curr_state == BYPASS_D     ) ;
assign INVALIDATE_st    = (curr_state == INVALIDATE   ) ;
assign CLEAN_READ_st    = (curr_state == CLEAN_READ   ) ;
assign CLEAN_CHECK_st   = (curr_state == CLEAN_CHECK  ) ;
assign CLEAN_A_st       = (curr_state == CLEAN_A      ) ;
assign CLEAN_D_st       = (curr_state == CLEAN_D      ) ;
assign FAIL_RESPONSE_st = (curr_state == FAIL_RESPONSE) ;

logic idle_clean      ;
logic idle_invalidate ;
logic req_lookup      ;
logic lookup_evict    ;
logic a_done          ;
logic d_done          ;

assign idle_clean      = (clean_pending_q      | i_clean     )                                                    ;
assign idle_invalidate = (invalidate_pending_q | i_invalidate)                                                    ;
assign req_lookup      = (req_hs & req_cacheable_live)                                                            ;
assign lookup_evict    = (req_amo_en_q) ? (cache_hit & selected_dirty) : (~cache_hit & victim_valid & victim_dirty) ;
assign a_done          = (a_hs & a_last)                                                                          ;
assign d_done          = (d_hs & d_last)                                                                          ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= INIT       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        INIT          : if      (arrays_ready                  ) next_state = IDLE          ;
                        else                                     next_state = INIT          ;

        IDLE          : if      (idle_clean                    ) next_state = CLEAN_READ    ;
                        else if (idle_invalidate               ) next_state = INVALIDATE    ;
                        else if (req_lookup                    ) next_state = LOOKUP        ;
                        else if (req_hs                        ) next_state = BYPASS_A      ;
                        else                                     next_state = IDLE          ;

        LOOKUP        : if      (lookup_evict                  ) next_state = EVICT_A       ;
                        else if (req_amo_en_q                  ) next_state = BYPASS_A      ;
                        else if (~cache_hit                    ) next_state = REFILL_A      ;
                        else if (lookup_rsp_hs & req_lookup    ) next_state = LOOKUP        ;
                        else if (lookup_rsp_hs & req_hs        ) next_state = BYPASS_A      ;
                        else if (lookup_rsp_hs                 ) next_state = IDLE          ;
                        else                                     next_state = LOOKUP        ;

        EVICT_A       : if      (a_done                        ) next_state = EVICT_D       ;
                        else                                     next_state = EVICT_A       ;

        EVICT_D       : if      (d_done & i_d.denied           ) next_state = FAIL_RESPONSE ;
                        else if (d_done & req_amo_en_q         ) next_state = BYPASS_A      ;
                        else if (d_done                        ) next_state = REFILL_A      ;
                        else                                     next_state = EVICT_D       ;

        REFILL_A      : if      (a_done                        ) next_state = REFILL_D      ;
                        else                                     next_state = REFILL_A      ;

        REFILL_D      : if      (d_done                        ) next_state = REFILL_COMMIT ;
                        else                                     next_state = REFILL_D      ;

        REFILL_COMMIT : if      (commit_rsp_hs                 ) next_state = IDLE          ;
                        else                                     next_state = REFILL_COMMIT ;

        BYPASS_A      : if      (a_done                        ) next_state = BYPASS_D      ;
                        else                                     next_state = BYPASS_A      ;

        BYPASS_D      : if      (bypass_rsp_hs & bypass_last_q ) next_state = IDLE          ;
                        else                                     next_state = BYPASS_D      ;

        INVALIDATE    : if      (invalidate_last               ) next_state = IDLE          ;
                        else                                     next_state = INVALIDATE    ;

        CLEAN_READ    : if      (clean_none                    ) next_state = IDLE          ;
                        else                                     next_state = CLEAN_CHECK   ;

        CLEAN_CHECK   : if      (clean_entry_dirty             ) next_state = CLEAN_A       ;
                        else if (clean_last                    ) next_state = IDLE          ;
                        else                                     next_state = CLEAN_READ    ;

        CLEAN_A       : if      (a_done                        ) next_state = CLEAN_D       ;
                        else                                     next_state = CLEAN_A       ;

        CLEAN_D       : if      (d_done & clean_last           ) next_state = IDLE          ;
                        else if (d_done                        ) next_state = CLEAN_READ    ;
                        else                                     next_state = CLEAN_D       ;

        FAIL_RESPONSE : if      (fail_rsp_hs                   ) next_state = IDLE          ;
                        else                                     next_state = FAIL_RESPONSE ;

        default       :                                          next_state = INIT          ;
    endcase
end

logic [TL_ADDR_W -1:0]     req_addr_q    ;
logic [TL_DATA_W -1:0]     req_wdata_q   ;
logic [TL_MASK_W -1:0]     req_bmsk_q    ;
logic [3:0]                req_amo_op_q  ;
logic [TAG_WIDTH -1:0]     req_tag       ;
logic [WORD_OFFSET_W -1:0] req_word      ;
logic [TL_ADDR_W -1:0]     req_line_addr ;

assign req_cacheable_live = ((i_req_addr & ~CACHE_ADDR_MASK) == (CACHE_BASE_ADDR & ~CACHE_ADDR_MASK)) ;
assign req_hs             = (i_req_valid & o_req_ready)                                               ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_register
    if (!i_rstn) begin
        req_addr_q   <= {TL_ADDR_W{1'b0}} ;
        req_wdata_q  <= {TL_DATA_W{1'b0}} ;
        req_bmsk_q   <= {TL_MASK_W{1'b0}} ;
        req_wren_q   <= 1'b0              ;
        req_amo_en_q <= 1'b0              ;
        req_amo_op_q <= 4'h0              ;
    end
    else if (req_hs) begin
        req_addr_q   <= i_req_addr        ;
        req_wdata_q  <= i_req_wdata       ;
        req_bmsk_q   <= i_req_bmsk        ;
        req_wren_q   <= i_req_wren        ;
        req_amo_en_q <= i_req_amo_en      ;
        req_amo_op_q <= i_req_amo_op      ;
    end
end

assign req_tag       = req_addr_q[TL_ADDR_W -1 -: TAG_WIDTH]                           ;
assign req_line_addr = {req_addr_q[TL_ADDR_W -1:LINE_OFFSET_W], {LINE_OFFSET_W{1'b0}}} ;

generate
    if (SET_COUNT == 1) begin : g_single_set_request
        assign req_set = {SET_ADDR_W{1'b0}} ;
    end
    else begin : g_multi_set_request
        assign req_set = req_addr_q[LINE_OFFSET_W +: SET_ADDR_W] ;
    end

    if (LINE_BEAT_COUNT == 1) begin : g_single_beat_request
        assign req_word = {WORD_OFFSET_W{1'b0}} ;
    end
    else begin : g_multi_beat_request
        assign req_word = req_addr_q[$clog2(BEAT_SIZE_BYTE) +: WORD_OFFSET_W] ;
    end
endgenerate

logic [NUM_WAY -1:0][TAG_ENTRY_WIDTH -1:0] tag_rd_data         ;
logic [NUM_WAY -1:0][LINE_DATA_WIDTH -1:0] data_rd_data        ;
logic [NUM_WAY -1:0]                       tag_ready           ;
logic [NUM_WAY -1:0]                       data_ready          ;
logic                                      replacement_ready   ;
logic [3:0][TAG_ENTRY_WIDTH -1:0]          tag_way_data        ;
logic [3:0][LINE_DATA_WIDTH -1:0]          data_way_data       ;
logic [3:0]                                way_active          ;
logic [SET_ADDR_W -1:0]                    array_rd_addr       ;
logic                                      array_rd_en         ;
logic [2:0]                                replacement_rd_data ;
logic [2:0]                                replacement_wr_data ;
logic [SET_ADDR_W -1:0]                    replacement_wr_addr ;
logic                                      replacement_wr_en   ;

assign array_rd_en  = (req_hs & req_cacheable_live) | CLEAN_READ_st    ;
assign arrays_ready = (&tag_ready) & (&data_ready) & replacement_ready ;

logic [NUM_WAY -1:0][TAG_ENTRY_WIDTH -1:0] tag_rd_fwd       ;
logic [NUM_WAY -1:0][LINE_DATA_WIDTH -1:0] data_rd_fwd      ;
logic                                      fwd_tag_collide  ;
logic                                      fwd_data_collide ;
logic                                      fwd_tag_valid_q  ;
logic                                      fwd_data_valid_q ;
logic [1:0]                                fwd_tag_way_q    ;
logic [1:0]                                fwd_data_way_q   ;
logic [TAG_ENTRY_WIDTH -1:0]               fwd_tag_q        ;
logic [LINE_DATA_WIDTH -1:0]               fwd_data_q       ;

assign fwd_tag_collide  = (STORE_TURNOVER) & (tag_wr_en ) & (array_rd_en) & (tag_wr_addr  == array_rd_addr) ;
assign fwd_data_collide = (STORE_TURNOVER) & (data_wr_en) & (array_rd_en) & (data_wr_addr == array_rd_addr) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : forward_valid_register
    if (!i_rstn) begin
        fwd_tag_valid_q  <= 1'b0             ;
        fwd_data_valid_q <= 1'b0             ;
    end
    else if (array_rd_en) begin
        fwd_tag_valid_q  <= fwd_tag_collide  ;
        fwd_data_valid_q <= fwd_data_collide ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : forward_tag_register
    if (!i_rstn) begin
        fwd_tag_way_q <= 2'd0                    ;
        fwd_tag_q     <= {TAG_ENTRY_WIDTH{1'b0}} ;
    end
    else if (fwd_tag_collide) begin
        fwd_tag_way_q <= tag_wr_way              ;
        fwd_tag_q     <= tag_wr_data             ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : forward_data_register
    if (!i_rstn) begin
        fwd_data_way_q <= 2'd0                    ;
        fwd_data_q     <= {LINE_DATA_WIDTH{1'b0}} ;
    end
    else if (fwd_data_collide) begin
        fwd_data_way_q <= data_wr_way             ;
        fwd_data_q     <= data_wr_data            ;
    end
end

genvar way ;
generate
    for (way = 0; way < NUM_WAY; way++) begin : g_read_forward
        assign tag_rd_fwd[way]  = ((fwd_tag_valid_q ) & (fwd_tag_way_q  == 2'(way))) ? fwd_tag_q  : tag_rd_data[way]  ;
        assign data_rd_fwd[way] = ((fwd_data_valid_q) & (fwd_data_way_q == 2'(way))) ? fwd_data_q : data_rd_data[way] ;
    end

    if (SET_COUNT == 1) begin : g_single_set_array_address
        assign array_rd_addr = {SET_ADDR_W{1'b0}} ;
    end
    else begin : g_multi_set_array_address
        assign array_rd_addr = (CLEAN_READ_st) ? clean_set_q : i_req_addr[LINE_OFFSET_W +: SET_ADDR_W] ;
    end

    for (way = 0; way < NUM_WAY; way++) begin : g_cache_way
        l1_cache_sram #(
            .WIDTH        (TAG_ENTRY_WIDTH         ),
            .DEPTH        (SET_COUNT               ),
            .INIT_CLEAR   (1'b1                    ),
            .CLEAR_VALUE  ({TAG_ENTRY_WIDTH{1'b0}} )
        ) u_tag_sram (
            .i_clk      (i_clk                           ),
            .i_rstn     (i_rstn                          ),
            .i_rd_addr  (array_rd_addr                   ),
            .i_rd_en    (array_rd_en                     ),
            .o_rd_data  (tag_rd_data[way]                ),
            .i_wr_addr  (tag_wr_addr                     ),
            .i_wr_data  (tag_wr_data                     ),
            .i_wr_en    (tag_wr_en & (tag_wr_way == way) ),
            .o_ready    (tag_ready[way]                  )
        );

        l1_cache_sram #(
            .WIDTH        (LINE_DATA_WIDTH         ),
            .DEPTH        (SET_COUNT               ),
            .INIT_CLEAR   (1'b0                    ),
            .CLEAR_VALUE  ({LINE_DATA_WIDTH{1'b0}} )
        ) u_data_sram (
            .i_clk      (i_clk                             ),
            .i_rstn     (i_rstn                            ),
            .i_rd_addr  (array_rd_addr                     ),
            .i_rd_en    (array_rd_en                       ),
            .o_rd_data  (data_rd_data[way]                 ),
            .i_wr_addr  (data_wr_addr                      ),
            .i_wr_data  (data_wr_data                      ),
            .i_wr_en    (data_wr_en & (data_wr_way == way) ),
            .o_ready    (data_ready[way]                   )
        );
    end

    for (way = 0; way < 4; way++) begin : g_way_padding
        if (way < NUM_WAY) begin : g_active_way
            assign tag_way_data[way]  = tag_rd_fwd [way] ;
            assign data_way_data[way] = data_rd_fwd[way] ;
            assign way_active[way]    = 1'b1              ;
        end
        else begin : g_inactive_way
            assign tag_way_data[way]  = {TAG_ENTRY_WIDTH{1'b0}} ;
            assign data_way_data[way] = {LINE_DATA_WIDTH{1'b0}} ;
            assign way_active[way]    = 1'b0                    ;
        end
    end
endgenerate

l1_cache_sram #(
    .WIDTH        (3         ),
    .DEPTH        (SET_COUNT ),
    .INIT_CLEAR   (1'b1      ),
    .CLEAR_VALUE  (3'b000    )
) u_replacement_sram (
    .i_clk      (i_clk               ),
    .i_rstn     (i_rstn              ),
    .i_rd_addr  (array_rd_addr       ),
    .i_rd_en    (array_rd_en         ),
    .o_rd_data  (replacement_rd_data ),
    .i_wr_addr  (replacement_wr_addr ),
    .i_wr_data  (replacement_wr_data ),
    .i_wr_en    (replacement_wr_en   ),
    .o_ready    (replacement_ready   )
);

logic [3:0]                  tag_valid        ;
logic [3:0]                  tag_dirty        ;
logic [3:0]                  tag_match        ;
logic [3:0]                  hit_way          ;
logic [3:0]                  invalid_way      ;
logic                        invalid_found    ;
logic [1:0]                  hit_way_idx      ;
logic [1:0]                  invalid_way_idx  ;
logic [1:0]                  replace_way_idx  ;
logic [TAG_ENTRY_WIDTH -1:0] hit_tag_entry    ;
logic [LINE_DATA_WIDTH -1:0] hit_line_data    ;
logic [TAG_ENTRY_WIDTH -1:0] victim_tag_entry ;
logic [LINE_DATA_WIDTH -1:0] victim_line_data ;

generate
    for (way = 0; way < 4; way++) begin : g_tag_compare
        assign tag_valid[way]   = tag_way_data[way][TAG_VALID_BIT]                  ;
        assign tag_dirty[way]   = tag_way_data[way][TAG_DIRTY_BIT]                  ;
        assign tag_match[way]   = (tag_way_data[way][TAG_WIDTH -1:0] == req_tag)    ;
        assign hit_way[way]     = way_active[way] & tag_valid[way] & tag_match[way] ;
        assign invalid_way[way] = way_active[way] & ~tag_valid[way]                 ;
    end
endgenerate

assign cache_hit     = (|hit_way)     ;
assign invalid_found = (|invalid_way) ;

always_comb begin : hit_way_encode
    if      (hit_way[0]) hit_way_idx = 2'd0 ;
    else if (hit_way[1]) hit_way_idx = 2'd1 ;
    else if (hit_way[2]) hit_way_idx = 2'd2 ;
    else                 hit_way_idx = 2'd3 ;
end

always_comb begin : invalid_way_encode
    if      (invalid_way[0]) invalid_way_idx = 2'd0 ;
    else if (invalid_way[1]) invalid_way_idx = 2'd1 ;
    else if (invalid_way[2]) invalid_way_idx = 2'd2 ;
    else                     invalid_way_idx = 2'd3 ;
end

always_comb begin : replacement_way_decode
    if      (NUM_WAY == 1                                       ) replace_way_idx = 2'd0 ;
    else if (NUM_WAY == 2                                       ) replace_way_idx = (replacement_rd_data[0]) ? 2'd1 : 2'd0 ;
    else if (!replacement_rd_data[0] & !replacement_rd_data[1]) replace_way_idx = 2'd0 ;
    else if (!replacement_rd_data[0]                          ) replace_way_idx = 2'd1 ;
    else if (!replacement_rd_data[2]                          ) replace_way_idx = 2'd2 ;
    else                                                          replace_way_idx = 2'd3 ;
end

assign victim_way_idx   = (invalid_found) ? invalid_way_idx : replace_way_idx ;
assign hit_tag_entry    = tag_way_data [hit_way_idx]                          ;
assign hit_line_data    = data_way_data[hit_way_idx]                          ;
assign victim_tag_entry = tag_way_data [victim_way_idx]                       ;
assign victim_line_data = data_way_data[victim_way_idx]                       ;
assign selected_dirty   = hit_tag_entry[TAG_DIRTY_BIT]                        ;
assign victim_valid     = victim_tag_entry[TAG_VALID_BIT]                     ;
assign victim_dirty     = victim_tag_entry[TAG_DIRTY_BIT]                     ;

logic [1:0]                  victim_way_q      ;
logic [TL_ADDR_W -1:0]       victim_addr_q     ;
logic [LINE_DATA_WIDTH -1:0] victim_line_q     ;
logic                        victim_capture    ;
logic [TL_ADDR_W -1:0]       hit_line_addr     ;
logic [TL_ADDR_W -1:0]       replace_line_addr ;
logic [TL_ADDR_W -1:0]       clean_line_addr   ;

assign victim_capture = (LOOKUP_st & ((~cache_hit & ~req_amo_en_q) | ( cache_hit &  req_amo_en_q & selected_dirty))) | (clean_capture) ;

assign clean_line_addr   = (TL_ADDR_W'(tag_way_data[clean_way_q][TAG_WIDTH -1:0]) << (LINE_OFFSET_W + SET_INDEX_W)) | (TL_ADDR_W'(clean_set_q) << LINE_OFFSET_W) ;
assign hit_line_addr     = (TL_ADDR_W'(hit_tag_entry[TAG_WIDTH -1:0])             << (LINE_OFFSET_W + SET_INDEX_W)) | (TL_ADDR_W'(req_set)     << LINE_OFFSET_W) ;
assign replace_line_addr = (TL_ADDR_W'(victim_tag_entry[TAG_WIDTH -1:0])          << (LINE_OFFSET_W + SET_INDEX_W)) | (TL_ADDR_W'(req_set)     << LINE_OFFSET_W) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : victim_register
    if (!i_rstn) begin
        victim_way_q  <= 2'd0                       ;
        victim_addr_q <= {TL_ADDR_W{1'b0}}          ;
        victim_line_q <= {LINE_DATA_WIDTH{1'b0}}    ;
    end
    else if (victim_capture & clean_capture) begin
        victim_way_q  <= clean_way_q                ;
        victim_addr_q <= clean_line_addr            ;
        victim_line_q <= data_way_data[clean_way_q] ;
    end
    else if (victim_capture & req_amo_en_q) begin
        victim_way_q  <= hit_way_idx                ;
        victim_addr_q <= hit_line_addr              ;
        victim_line_q <= hit_line_data              ;
    end
    else if (victim_capture) begin
        victim_way_q  <= victim_way_idx             ;
        victim_addr_q <= replace_line_addr          ;
        victim_line_q <= victim_line_data           ;
    end
end

logic [LINE_DATA_WIDTH -1:0] refill_line_q       ;
logic [LINE_DATA_WIDTH -1:0] refill_line_d       ;
logic                        refill_line_clear   ;
logic                        refill_line_update  ;
logic                        refill_error_q      ;
logic                        refill_error_d      ;
logic                        refill_error_update ;

assign refill_line_clear  = (REFILL_A_st & o_a_valid & i_a_ready) ;
assign refill_line_update = (REFILL_D_st & i_d_valid & o_d_ready) ;

always_comb begin : refill_line_next
    refill_line_d = refill_line_q ;
    if (refill_line_clear ) refill_line_d = {LINE_DATA_WIDTH{1'b0}} ;
    if (refill_line_update) refill_line_d[d_beat_idx *TL_DATA_W +: TL_DATA_W] = i_d.data ;
end

assign refill_error_d      = (refill_line_clear) ? 1'b0 : (refill_error_q | i_d.denied | i_d.corrupt) ;
assign refill_error_update = (refill_line_clear | refill_line_update)                                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : refill_register
    if (!i_rstn) begin
        refill_line_q  <= {LINE_DATA_WIDTH{1'b0}} ;
        refill_error_q <= 1'b0                    ;
    end
    else if (refill_error_update) begin
        refill_line_q  <= refill_line_d           ;
        refill_error_q <= refill_error_d          ;
    end
end

logic [TL_DATA_W -1:0]       hit_word          ;
logic [TL_DATA_W -1:0]       refill_word       ;
logic [TL_DATA_W -1:0]       store_base_word   ;
logic [TL_DATA_W -1:0]       merged_store_word ;
logic [LINE_DATA_WIDTH -1:0] hit_store_line    ;
logic [LINE_DATA_WIDTH -1:0] refill_store_line ;

assign hit_word        = hit_line_data[req_word *TL_DATA_W +: TL_DATA_W] ;
assign refill_word     = refill_line_q[req_word *TL_DATA_W +: TL_DATA_W] ;
assign store_base_word = (REFILL_COMMIT_st) ? refill_word : hit_word     ;

generate
    for (way = 0; way < TL_MASK_W; way++) begin : g_store_byte_merge
        assign merged_store_word[way *8 +: 8] = (req_bmsk_q[way]) ? req_wdata_q[way *8 +: 8] : store_base_word[way *8 +: 8] ;
    end
endgenerate

always_comb begin : store_line_merge
    hit_store_line                                      = hit_line_data     ;
    hit_store_line[req_word *TL_DATA_W +: TL_DATA_W]    = merged_store_word ;
    refill_store_line                                   = refill_line_q     ;
    refill_store_line[req_word *TL_DATA_W +: TL_DATA_W] = merged_store_word ;
end

logic                  a_first    ;
logic [TL_BCNT_W -1:0] a_beat_idx ;
logic [TL_BNUM_W -1:0] a_num_beat ;
logic                  a_busy     ;
logic                  d_first    ;
logic [TL_BNUM_W -1:0] d_num_beat ;
logic                  d_busy     ;

assign a_hs = (o_a_valid & i_a_ready) ;
assign d_hs = (i_d_valid & o_d_ready) ;

tl_uh_beat_tracker #(.D_CHANNEL(1'b0)) u_a_beat_tracker (
    .i_clk       (i_clk      ),
    .i_rstn      (i_rstn     ),
    .i_clear     (1'b0       ),
    .i_opcode    (o_a.opcode ),
    .i_size      (o_a.size   ),
    .i_valid     (o_a_valid  ),
    .i_ready     (i_a_ready  ),
    .o_first     (a_first    ),
    .o_last      (a_last     ),
    .o_beat_idx  (a_beat_idx ),
    .o_num_beat  (a_num_beat ),
    .o_busy      (a_busy     )
);

tl_uh_beat_tracker #(.D_CHANNEL(1'b1)) u_d_beat_tracker (
    .i_clk       (i_clk      ),
    .i_rstn      (i_rstn     ),
    .i_clear     (1'b0       ),
    .i_opcode    (i_d.opcode ),
    .i_size      (i_d.size   ),
    .i_valid     (i_d_valid  ),
    .i_ready     (o_d_ready  ),
    .o_first     (d_first    ),
    .o_last      (d_last     ),
    .o_beat_idx  (d_beat_idx ),
    .o_num_beat  (d_num_beat ),
    .o_busy      (d_busy     )
);

logic                   invalidate_pending_d      ;
logic                   invalidate_pending_update ;
logic                   invalidate_start          ;
logic [SET_ADDR_W -1:0] invalidate_set_q          ;
logic [1:0]             invalidate_way_q          ;
logic                   invalidate_last_way       ;
logic                   invalidate_last_set       ;
logic                   invalidate_next_set       ;

assign invalidate_start          = (IDLE_st & (invalidate_pending_q | i_invalidate))                            ;
assign invalidate_pending_d      = (invalidate_start) ? 1'b0 : (i_invalidate    ) ? 1'b1 : invalidate_pending_q ;
assign invalidate_pending_update = (i_invalidate | invalidate_start)                                            ;
assign invalidate_last_way       = (invalidate_way_q == 2'(NUM_WAY - 1))                                        ;
assign invalidate_last_set       = (invalidate_set_q == SET_ADDR_W'(SET_COUNT - 1))                             ;
assign invalidate_last           = (invalidate_last_way & invalidate_last_set)                                  ;
assign invalidate_next_set       = (INVALIDATE_st & invalidate_last_way & ~invalidate_last_set)                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : invalidate_pending_register
    if      (!i_rstn                  ) invalidate_pending_q <= 1'b0                 ;
    else if (invalidate_pending_update) invalidate_pending_q <= invalidate_pending_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : invalidate_set_register
    if      (!i_rstn            ) invalidate_set_q <= {SET_ADDR_W{1'b0}}              ;
    else if (invalidate_start   ) invalidate_set_q <= {SET_ADDR_W{1'b0}}              ;
    else if (invalidate_next_set) invalidate_set_q <= invalidate_set_q + SET_ADDR_W'(1) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : invalidate_way_register
    if      (!i_rstn                            ) invalidate_way_q <= 2'd0                    ;
    else if (invalidate_start                   ) invalidate_way_q <= 2'd0                    ;
    else if (INVALIDATE_st & invalidate_last_way) invalidate_way_q <= 2'd0                    ;
    else if (INVALIDATE_st                      ) invalidate_way_q <= invalidate_way_q + 2'd1 ;
end

logic                   clean_pending_d      ;
logic                   clean_pending_update ;
logic                   clean_start          ;
logic                   clean_active         ;
logic                   clean_last_way       ;
logic                   clean_last_set       ;
logic                   clean_advance        ;
logic                   clean_next_way_set   ;
logic [TAG_WIDTH -1:0]  clean_tag_q          ;
logic [SET_ADDR_W -1:0] clean_first_set      ;
logic [SET_ADDR_W -1:0] clean_next_set       ;
logic [SET_COUNT -1:0]  set_dirty_q          ;
logic [SET_COUNT -1:0]  set_dirty_mark       ;
logic [SET_COUNT -1:0]  set_dirty_done       ;
logic [SET_COUNT -1:0]  set_dirty_rest       ;
logic [SET_COUNT -1:0]  set_scan             ;
logic                   set_scan_any         ;
logic [SET_ADDR_W -1:0] set_scan_first       ;

assign clean_active         = (CLEAN_READ_st | CLEAN_CHECK_st | CLEAN_A_st | CLEAN_D_st)   ;
assign clean_start          = (IDLE_st & (clean_pending_q | i_clean))                       ;
assign clean_pending_d      = (clean_start) ? 1'b0 : (i_clean    ) ? 1'b1 : clean_pending_q ;
assign clean_pending_update = (i_clean | clean_start)                                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : clean_pending_register
    if      (!i_rstn             ) clean_pending_q <= 1'b0            ;
    else if (clean_pending_update) clean_pending_q <= clean_pending_d ;
end

generate
    for (genvar set = 0; set < SET_COUNT; set++) begin : g_set_dirty
        assign set_dirty_mark[set] = (tag_wr_en) & (tag_wr_data[TAG_DIRTY_BIT]) & (tag_wr_data[TAG_VALID_BIT]) & (tag_wr_addr == SET_ADDR_W'(set)) ;
        assign set_dirty_done[set] = (clean_advance) & (clean_last_way) & (clean_set_q == SET_ADDR_W'(set))                                       ;
        assign set_dirty_rest[set] = (set_dirty_q[set]) & ~(clean_set_q == SET_ADDR_W'(set))                                                      ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : set_dirty_register
            if      (!i_rstn            ) set_dirty_q[set] <= 1'b0 ;
            else if (set_dirty_done[set]) set_dirty_q[set] <= 1'b0 ;
            else if (set_dirty_mark[set]) set_dirty_q[set] <= 1'b1 ;
        end
    end
endgenerate

assign set_scan = (clean_active) ? set_dirty_rest : set_dirty_q ;

generate
    if (SET_INDEX_W == 0) begin : g_single_set_scan
        assign set_scan_any   = (set_scan[0])      ;
        assign set_scan_first = {SET_ADDR_W{1'b0}} ;
    end
    else begin : g_set_scan_tree
        logic [SET_INDEX_W:0][SET_COUNT -1:0]                  node_any   ;
        logic [SET_INDEX_W:0][SET_COUNT -1:0][SET_ADDR_W -1:0] node_first ;

        for (genvar leaf = 0; leaf < SET_COUNT; leaf++) begin : g_leaf
            assign node_any[0][leaf]   = (set_scan[leaf])    ;
            assign node_first[0][leaf] = (SET_ADDR_W'(leaf)) ;
        end

        for (genvar level = 1; level <= SET_INDEX_W; level++) begin : g_level
            for (genvar node = 0; node < SET_COUNT; node++) begin : g_node
                if (node < (SET_COUNT >> level)) begin : g_used
                    assign node_any[level][node]   = (node_any[level -1][2 *node]) | (node_any[level -1][2 *node +1])                                ;
                    assign node_first[level][node] = (node_any[level -1][2 *node]) ? node_first[level -1][2 *node] : node_first[level -1][2 *node +1] ;
                end
                else begin : g_unused
                    assign node_any[level][node]   = (1'b0)             ;
                    assign node_first[level][node] = {SET_ADDR_W{1'b0}} ;
                end
            end
        end

        assign set_scan_any   = (node_any[SET_INDEX_W][0]  ) ;
        assign set_scan_first = (node_first[SET_INDEX_W][0]) ;
    end

    if (DIRTY_SET_SWEEP) begin : g_dirty_set_sweep

        assign clean_none      = (CLEAN_READ_st) & ~(set_dirty_q[clean_set_q]) & ~(set_scan_any) ;
        assign clean_first_set = (set_scan_first)                                               ;
        assign clean_next_set  = (set_scan_first)                                               ;
        assign clean_last_set  = ~(set_scan_any)                                                ;
    end
    else begin : g_full_sweep
        assign clean_none      = (1'b0)                                      ;
        assign clean_first_set = {SET_ADDR_W{1'b0}}                          ;
        assign clean_next_set  = (clean_set_q + SET_ADDR_W'(1))              ;
        assign clean_last_set  = (clean_set_q == SET_ADDR_W'(SET_COUNT - 1)) ;
    end
endgenerate

assign clean_last_way     = (clean_way_q == 2'(NUM_WAY - 1))                                                      ;
assign clean_last         = (clean_last_way & clean_last_set)                                                     ;
assign clean_entry_dirty  = (tag_way_data[clean_way_q][TAG_VALID_BIT] & tag_way_data[clean_way_q][TAG_DIRTY_BIT]) ;
assign clean_capture      = (CLEAN_CHECK_st &  clean_entry_dirty)                                                 ;
assign clean_writeback    = (CLEAN_D_st & d_hs & d_last)                                                          ;
assign clean_advance      = ((CLEAN_CHECK_st & ~clean_entry_dirty) | clean_writeback)                             ;
assign clean_next_way_set = (clean_advance & clean_last_way & ~clean_last_set)                                    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : clean_set_register
    if      (!i_rstn           ) clean_set_q <= {SET_ADDR_W{1'b0}} ;
    else if (clean_start       ) clean_set_q <= clean_first_set    ;
    else if (clean_next_way_set) clean_set_q <= clean_next_set     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : clean_way_register
    if      (!i_rstn                       ) clean_way_q <= 2'd0               ;
    else if (clean_start                   ) clean_way_q <= 2'd0               ;
    else if (clean_advance & clean_last_way) clean_way_q <= 2'd0               ;
    else if (clean_advance                 ) clean_way_q <= clean_way_q + 2'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : clean_tag_register
    if      (!i_rstn      ) clean_tag_q <= {TAG_WIDTH{1'b0}}                         ;
    else if (clean_capture) clean_tag_q <= tag_way_data[clean_way_q][TAG_WIDTH -1:0] ;
end

logic                  lookup_rsp_valid ;
logic                  commit_rsp_valid ;
logic                  bypass_rsp_valid ;
logic                  maint_request    ;
logic                  bypass_capture   ;
logic [TL_DATA_W -1:0] bypass_data_q    ;
logic                  bypass_error_q   ;

assign bypass_capture = (BYPASS_D_st & d_hs) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : bypass_valid_register
    if      (!i_rstn                     ) bypass_valid_q <= 1'b0 ;
    else if (!BYPASS_D_st | bypass_rsp_hs) bypass_valid_q <= 1'b0 ;
    else if (d_hs                        ) bypass_valid_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bypass_response_register
    if (!i_rstn) begin
        bypass_data_q  <= '0                       ;
        bypass_error_q <= 1'b0                     ;
        bypass_last_q  <= 1'b0                     ;
    end
    else if (bypass_capture) begin
        bypass_data_q  <= i_d.data                 ;
        bypass_error_q <= i_d.denied | i_d.corrupt ;
        bypass_last_q  <= d_last                   ;
    end
end

assign maint_request     = (invalidate_pending_q | i_invalidate | clean_pending_q | i_clean)                      ;
assign lookup_rsp_valid  = (LOOKUP_st & cache_hit & ~req_amo_en_q)                                                 ;
assign lookup_rsp_hs     = (lookup_rsp_valid & i_rsp_ready)                                                        ;
assign commit_rsp_valid  = (REFILL_COMMIT_st)                                                                      ;
assign commit_rsp_hs     = (commit_rsp_valid & i_rsp_ready)                                                        ;
assign bypass_rsp_valid  = (BYPASS_D_st & bypass_valid_q)                                                          ;
assign bypass_rsp_hs     = (bypass_rsp_valid & i_rsp_ready)                                                        ;
assign fail_rsp_hs       = (FAIL_RESPONSE_st & i_rsp_ready)                                                        ;
assign lookup_turn_ready = (lookup_rsp_valid & i_rsp_ready & (~req_wren_q | STORE_TURNOVER) & ~maint_request) ;

logic       replacement_hit_update  ;
logic       replacement_fill_update ;
logic [1:0] replacement_access_way  ;

assign replacement_hit_update  = (lookup_rsp_hs)                                       ;
assign replacement_fill_update = (commit_rsp_hs & ~refill_error_q)                     ;
assign replacement_access_way  = (replacement_hit_update) ? hit_way_idx : victim_way_q ;
assign replacement_wr_addr     = (req_set)                                             ;
assign replacement_wr_en       = (replacement_hit_update | replacement_fill_update)    ;

always_comb begin : replacement_state_next
    replacement_wr_data = replacement_rd_data ;
    if (NUM_WAY == 2) begin
        replacement_wr_data[0] = (replacement_access_way == 2'd0) ;
    end
    else if (NUM_WAY == 4) begin
        case (replacement_access_way)
            2'd0    : begin replacement_wr_data[0] = 1'b1 ; replacement_wr_data[1] = 1'b1 ; end
            2'd1    : begin replacement_wr_data[0] = 1'b1 ; replacement_wr_data[1] = 1'b0 ; end
            2'd2    : begin replacement_wr_data[0] = 1'b0 ; replacement_wr_data[2] = 1'b1 ; end
            default : begin replacement_wr_data[0] = 1'b0 ; replacement_wr_data[2] = 1'b0 ; end
        endcase
    end
end

logic hit_store_commit        ;
logic refill_commit           ;
logic atomic_clean_invalidate ;
logic atomic_dirty_invalidate ;
logic tag_clear               ;

assign hit_store_commit        = (lookup_rsp_hs & req_wren_q)                                 ;
assign refill_commit           = (commit_rsp_hs & ~refill_error_q)                            ;
assign atomic_clean_invalidate = (LOOKUP_st & req_amo_en_q & cache_hit & ~selected_dirty)     ;
assign atomic_dirty_invalidate = (EVICT_D_st & d_hs & d_last & ~i_d.denied & req_amo_en_q)    ;
assign tag_clear               = (INVALIDATE_st | atomic_clean_invalidate | atomic_dirty_invalidate) ;

always_comb begin : tag_write_address_select
    if      (INVALIDATE_st  ) tag_wr_addr = invalidate_set_q ;
    else if (clean_writeback) tag_wr_addr = clean_set_q      ;
    else                      tag_wr_addr = req_set          ;
end

always_comb begin : tag_write_way_select
    if      (INVALIDATE_st          ) tag_wr_way = invalidate_way_q ;
    else if (clean_writeback        ) tag_wr_way = clean_way_q      ;
    else if (hit_store_commit       ) tag_wr_way = hit_way_idx      ;
    else if (refill_commit          ) tag_wr_way = victim_way_q     ;
    else if (atomic_clean_invalidate) tag_wr_way = hit_way_idx      ;
    else                              tag_wr_way = victim_way_q     ;
end

always_comb begin : tag_write_data_select
    if      (tag_clear       ) tag_wr_data = {TAG_ENTRY_WIDTH{1'b0}}   ;
    else if (clean_writeback ) tag_wr_data = {1'b0, 1'b1, clean_tag_q} ;
    else if (hit_store_commit) tag_wr_data = {1'b1, 1'b1, req_tag}     ;
    else                       tag_wr_data = {req_wren_q, 1'b1, req_tag} ;
end

always_comb begin : data_write_data_select
    if      (hit_store_commit) data_wr_data = hit_store_line    ;
    else if (req_wren_q      ) data_wr_data = refill_store_line ;
    else                       data_wr_data = refill_line_q     ;
end

assign tag_wr_en    = (tag_clear | clean_writeback | hit_store_commit | refill_commit) ;
assign data_wr_addr = (req_set)                                                       ;
assign data_wr_way  = (hit_store_commit) ? hit_way_idx : victim_way_q                  ;
assign data_wr_en   = (hit_store_commit | refill_commit)                               ;

logic [2:0]            bypass_opcode   ;
logic [2:0]            bypass_param    ;
logic [TL_MASK_W -1:0] bypass_mask     ;
logic [TL_DATA_W -1:0] evict_beat_data ;
logic                  line_write_st   ;
logic                  line_message_st ;

assign line_write_st   = (EVICT_A_st | CLEAN_A_st)               ;
assign line_message_st = (EVICT_A_st | REFILL_A_st | CLEAN_A_st) ;

always_comb begin : bypass_opcode_select
    if      (req_amo_en_q) bypass_opcode = (req_amo_op_q[3]) ? TL_LOGICAL : TL_ARITHMETIC ;
    else if (!req_wren_q ) bypass_opcode = TL_GET                                         ;
    else if (&req_bmsk_q ) bypass_opcode = TL_PUT_FULL_DATA                               ;
    else                   bypass_opcode = TL_PUT_PART_DATA                               ;
end

assign bypass_param    = (req_amo_en_q) ? req_amo_op_q[2:0] : 3'd0                              ;
assign bypass_mask     = ((bypass_opcode == TL_PUT_PART_DATA)) ? req_bmsk_q : {TL_MASK_W{1'b1}} ;
assign evict_beat_data = victim_line_q[a_beat_idx *TL_DATA_W +: TL_DATA_W]                      ;

always_comb begin : tl_a_opcode_select
    if      (line_write_st) o_a.opcode = TL_PUT_FULL_DATA ;
    else if (REFILL_A_st  ) o_a.opcode = TL_GET           ;
    else                    o_a.opcode = bypass_opcode    ;
end

always_comb begin : tl_a_address_select
    if      (line_write_st) o_a.address = victim_addr_q                                       ;
    else if (REFILL_A_st  ) o_a.address = req_line_addr                                       ;
    else                    o_a.address = {req_addr_q[TL_ADDR_W -1:TL_BEAT_LSB], {TL_BEAT_LSB{1'b0}}} ;
end

always_comb begin : tl_a_data_select
    if      (line_write_st) o_a.data = evict_beat_data   ;
    else if (BYPASS_A_st  ) o_a.data = req_wdata_q       ;
    else                    o_a.data = {TL_DATA_W{1'b0}} ;
end

always_comb begin : tl_d_ready_select
    if      (EVICT_D_st | REFILL_D_st | CLEAN_D_st) o_d_ready = 1'b1            ;
    else if (BYPASS_D_st                          ) o_d_ready = ~bypass_valid_q ;
    else                                            o_d_ready = 1'b0            ;
end

assign o_a.param   = (BYPASS_A_st    ) ? bypass_param                         : 3'd0              ;
assign o_a.size    = (line_message_st) ? TL_SIZE_W'($clog2(LINE_SIZE_BYTE))   : TL_BEAT_SIZE      ;
assign o_a.mask    = (BYPASS_A_st    ) ? bypass_mask                          : {TL_MASK_W{1'b1}} ;
assign o_a.source  = (SOURCE_ID)                                                                  ;
assign o_a.corrupt = (1'b0)                                                                       ;
assign o_a_valid   = (EVICT_A_st | REFILL_A_st | BYPASS_A_st | CLEAN_A_st)                        ;

logic [WORD_OFFSET_W -1:0] req_word_next    ;
logic                      req_word_is_last ;
logic [TL_DATA_W -1:0]     hit_word_next    ;
logic [TL_DATA_W -1:0]     refill_word_next ;
logic                      rsp_next_source  ;

assign o_req_ready = ((IDLE_st & arrays_ready & ~maint_request) | lookup_turn_ready)     ;
assign o_rsp_valid = (lookup_rsp_valid | commit_rsp_valid | bypass_rsp_valid | FAIL_RESPONSE_st) ;

always_comb begin : response_data_select
    if      (lookup_rsp_valid) o_rsp_rdata = hit_word          ;
    else if (commit_rsp_valid) o_rsp_rdata = refill_word       ;
    else if (bypass_rsp_valid) o_rsp_rdata = bypass_data_q     ;
    else                       o_rsp_rdata = {TL_DATA_W{1'b0}} ;
end

assign req_word_next    = WORD_OFFSET_W'(req_word + WORD_OFFSET_W'(1))                                                  ;
assign req_word_is_last = (LINE_BEAT_COUNT <= 1) | (req_word == WORD_OFFSET_W'(LINE_BEAT_COUNT -1))                     ;
assign hit_word_next    = hit_line_data[req_word_next *TL_DATA_W +: TL_DATA_W]                                          ;
assign refill_word_next = refill_line_q[req_word_next *TL_DATA_W +: TL_DATA_W]                                          ;
assign rsp_next_source  = (lookup_rsp_valid) | ((commit_rsp_valid) & (~refill_error_q))                                 ;
assign o_rsp_rdata_next = (lookup_rsp_valid) ? hit_word_next : refill_word_next                                         ;
assign o_rsp_next_valid = (rsp_next_source) & (~req_word_is_last) & (~req_wren_q) & (~req_amo_en_q)                     ;
assign o_rsp_err        = ((commit_rsp_valid & refill_error_q) | (bypass_rsp_valid & bypass_error_q) | FAIL_RESPONSE_st) ;
assign o_rsp_err_write  = (req_wren_q | req_amo_en_q)                                                                    ;

assign o_maint_busy = (invalidate_pending_q | INVALIDATE_st | clean_pending_q | clean_active)             ;
assign o_maint_done = ((INVALIDATE_st & invalidate_last) | (clean_advance & clean_last) | (clean_none)) ;

`ifdef SIM
    initial begin : parameter_checks
        if ((NUM_WAY != 1) && (NUM_WAY != 2) && (NUM_WAY != 4))
            $fatal(1, "l1_cache: NUM_WAY must be 1, 2 or 4");
        if ((LINE_SIZE_BYTE < BEAT_SIZE_BYTE) || ((LINE_SIZE_BYTE & (LINE_SIZE_BYTE - 1)) != 0))
            $fatal(1, "l1_cache: LINE_SIZE_BYTE must be a power of two and at least one beat");
        if ((CACHE_SIZE_BYTE % (LINE_SIZE_BYTE * NUM_WAY)) != 0)
            $fatal(1, "l1_cache: CACHE_SIZE_BYTE must contain a whole number of sets");
        if ((SET_COUNT & (SET_COUNT - 1)) != 0)
            $fatal(1, "l1_cache: set count must be a power of two");
        if (LINE_SIZE_BYTE > (1 << TL_MAX_SIZE))
            $fatal(1, "l1_cache: line exceeds the maximum TileLink message size");
    end

    always_ff @(posedge i_clk) begin : read_only_check
        if (i_rstn && READ_ONLY && req_hs && (i_req_wren || i_req_amo_en))
            $error("l1_cache: a write or AMO reached a READ_ONLY cache");
    end

    a_tl_request_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (o_a_valid && !i_a_ready) |=> $stable(o_a) && o_a_valid)
      else $error("l1_cache: TileLink A payload changed while stalled");

    a_single_hit: assert property (@(posedge i_clk) disable iff (!i_rstn)
        LOOKUP_st |-> $onehot0(hit_way))
      else $error("l1_cache: duplicate valid tags were found in one set");

    a_clean_keeps_line_valid: assert property (@(posedge i_clk) disable iff (!i_rstn)
        clean_writeback |-> (tag_wr_data[TAG_VALID_BIT] &&
                            !tag_wr_data[TAG_DIRTY_BIT]))
      else $error("l1_cache: a cleaned line was not left valid-and-clean");

    a_clean_one_advance: assert property (@(posedge i_clk) disable iff (!i_rstn)
        clean_advance |-> (CLEAN_CHECK_st ^ CLEAN_D_st))
      else $error("l1_cache: the clean sweep advanced from an unexpected state");

    a_clean_writeback_not_denied: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (CLEAN_D_st && d_hs && d_last) |-> !i_d.denied)
      else $error("l1_cache: a clean write-back was denied and cannot be reported");

    logic [SET_COUNT -1:0][NUM_WAY -1:0] sim_line_dirty_q ;
    logic                                sim_clean_done_q ;

    generate
        for (genvar set = 0; set < SET_COUNT; set++) begin : g_sim_set
            for (genvar sim_way = 0; sim_way < NUM_WAY; sim_way++) begin : g_sim_way
                always_ff @(posedge i_clk, negedge i_rstn) begin : sim_line_dirty_register
                    if      (!i_rstn) sim_line_dirty_q[set][sim_way] <= 1'b0 ;
                    else if ((tag_wr_en) & (tag_wr_addr == SET_ADDR_W'(set)) & (tag_wr_way == sim_way))
                        sim_line_dirty_q[set][sim_way] <= (tag_wr_data[TAG_DIRTY_BIT]) & (tag_wr_data[TAG_VALID_BIT]) ;
                end
            end
        end
    endgenerate

    always_ff @(posedge i_clk, negedge i_rstn) begin : sim_clean_done_register
        if      (!i_rstn) sim_clean_done_q <= 1'b0                                         ;
        else              sim_clean_done_q <= ((clean_advance) & (clean_last)) | (clean_none) ;
    end

    a_clean_sweep_left_nothing_dirty: assert property (@(posedge i_clk) disable iff (!i_rstn)
        sim_clean_done_q |-> (sim_line_dirty_q == '0))
      else $error("l1_cache: the clean sweep finished with a dirty line left behind (dirty-set map missed a set)");

    a_no_request_during_maintenance: assert property (@(posedge i_clk) disable iff (!i_rstn)
        o_maint_busy |-> !o_req_ready)
      else $error("l1_cache: a request was accepted during cache maintenance");

    a_no_invalidate_on_writeback_cache: assert property (@(posedge i_clk) disable iff (!i_rstn)
        i_invalidate |-> READ_ONLY)
      else $error("l1_cache: invalidate asserted on a write-back cache, dirty data would be lost");
`endif

`ifdef SIM
    logic [TL_ADDR_W -1:0]  db_cache_req_addr   ;
    logic [3:0]             db_cache_hit_way    ;
    logic [1:0]             db_cache_victim_way ;
    logic                   db_cache_hit        ;
    logic                   db_cache_req_hs     ;
    logic                   db_cache_rsp_hs     ;
    logic                   db_cache_a_hs       ;
    logic                   db_cache_d_hs       ;
    logic                   db_cache_maint_busy ;
    logic [SET_ADDR_W -1:0] db_clean_set        ;
    logic [1:0]             db_clean_way        ;

    assign db_cache_req_addr   = (req_addr_q    )            ;
    assign db_cache_hit_way    = (hit_way       )            ;
    assign db_cache_victim_way = (victim_way_idx)            ;
    assign db_cache_hit        = (cache_hit     )            ;
    assign db_cache_req_hs     = (req_hs        )            ;
    assign db_cache_rsp_hs     = (o_rsp_valid & i_rsp_ready) ;
    assign db_cache_a_hs       = (a_hs          )            ;
    assign db_cache_d_hs       = (d_hs          )            ;
    assign db_cache_maint_busy = (o_maint_busy  )            ;
    assign db_clean_set        = (clean_set_q   )            ;
    assign db_clean_way        = (clean_way_q   )            ;
`endif

endmodule
