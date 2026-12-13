/*
 * Filename    : branch_prediction.sv
 * Module Name : branch_prediction
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Hybrid branch prediction: a tagged BTB, configurable BHT and a RAS.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module branch_prediction #(
    parameter int BTB_ENTRIES         = `PRD_BTB_ENTRIES ,
    parameter int BHT_ENTRIES         = `PRD_BHT_ENTRIES ,
    parameter int RAS_ENTRIES         = `PRD_RAS_ENTRIES ,
    parameter bit ENABLE_GSHARE       = 1'b0             ,
    parameter int GSHARE_HISTORY_BITS = 4
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic [31:0]  i_pc_fetch          ,
    input  logic         i_pc_fetch_valid    ,
    input  logic [31:0]  i_pc_fetch_high     ,

    input  logic [31:0]  i_bru_update_pc     ,
    input  logic [31:0]  i_bru_update_target ,
    input  logic [31:0]  i_bru_link_addr     ,
    input  logic [1:0]   i_bru_update_bht    ,
    input  logic [11:0]  i_bru_update_ghr    ,
    input  logic         i_bru_update_taken  ,
    input  logic         i_bru_update_cond   ,
    input  logic         i_bru_update_call   ,
    input  logic         i_bru_update_ret    ,
    input  logic         i_bru_update_valid  ,

    input  logic         i_bru_update_own    ,

    input  logic         i_clear_valid       ,
    input  logic [31:0]  i_clear_pc          ,

    input  logic         i_fetch_event_valid ,
    input  logic         i_fetch_event_copy  ,
    input  logic         i_fetch_event_high  ,
    input  logic [31:0]  i_fetch_word_pc     ,
    input  logic [31:0]  i_fetch_word        ,
    input  logic         i_flush             ,

    output logic [31:0]  o_prd_target        ,
    output logic [1:0]   o_prd_counter       ,
    output logic         o_prd_taken         ,
    output logic [31:0]  o_prd_high_target   ,
    output logic [1:0]   o_prd_high_counter  ,
    output logic         o_prd_high_taken    ,
    output logic [11:0]  o_prd_ghr           ,
    output logic         o_btb_ready         ,
    output logic         o_bht_ready
);

logic btb_ready      ;
logic bht_ready      ;
logic btb_high_ready ;
logic bht_high_ready ;
logic prd_ready      ;
logic lookup_en      ;

assign prd_ready = (btb_ready) & (bht_ready) & (btb_high_ready) & (bht_high_ready) ;

assign lookup_en = (i_pc_fetch_valid) & (prd_ready) ;

br_class_e update_class ;

always_comb begin : update_class_select
    if      (i_bru_update_ret ) update_class = BR_RET  ;
    else if (i_bru_update_call) update_class = BR_CALL ;
    else if (i_bru_update_cond) update_class = BR_COND ;
    else                        update_class = BR_JUMP ;
end

logic        btb_hit         ;
logic [31:0] btb_target      ;
br_class_e   btb_class       ;
logic        btb_high_hit    ;
logic [31:0] btb_high_target ;
br_class_e   btb_high_class  ;
logic        btb_wr_en       ;

assign btb_wr_en = (i_bru_update_valid) & (i_bru_update_taken) ;

logic        btb_clear_en   ;
logic        btb_table_wren ;
logic [31:0] btb_table_pc   ;

assign btb_clear_en   = (i_clear_valid) & (~btb_wr_en)                 ;
assign btb_table_wren = (btb_wr_en) | (btb_clear_en)                   ;
assign btb_table_pc   = (btb_wr_en) ? i_bru_update_pc : i_clear_pc     ;

prd_btb #(.ENTRIES(BTB_ENTRIES)) u_prd_btb (
    .i_clk        (i_clk               ),
    .i_rstn       (i_rstn              ),
    .i_rd_pc      (i_pc_fetch          ),
    .i_rd_en      (lookup_en           ),
    .o_hit        (btb_hit             ),
    .o_target     (btb_target          ),
    .o_class      (btb_class           ),
    .i_wr_pc      (btb_table_pc        ),
    .i_wr_target  (i_bru_update_target ),
    .i_wr_class   (update_class        ),
    .i_wr_en      (btb_table_wren      ),
    .i_wr_invalid (btb_clear_en        ),
    .o_ready      (btb_ready           )
);

prd_btb #(.ENTRIES(BTB_ENTRIES)) u_prd_btb_high (
    .i_clk        (i_clk               ),
    .i_rstn       (i_rstn              ),
    .i_rd_pc      (i_pc_fetch_high     ),
    .i_rd_en      (lookup_en           ),
    .o_hit        (btb_high_hit        ),
    .o_target     (btb_high_target     ),
    .o_class      (btb_high_class      ),
    .i_wr_pc      (btb_table_pc        ),
    .i_wr_target  (i_bru_update_target ),
    .i_wr_class   (update_class        ),
    .i_wr_en      (btb_table_wren      ),
    .i_wr_invalid (btb_clear_en        ),
    .o_ready      (btb_high_ready      )
);

logic [1:0] bht_counter      ;
logic [1:0] bht_high_counter ;
logic       bht_wr_en        ;
localparam int BHT_INDEX_W = (BHT_ENTRIES <= 1) ? 1 : $clog2(BHT_ENTRIES) ;

logic [11:0] ghr_q        ;
logic [11:0] ghr_d        ;
logic [11:0] lookup_ghr_q ;
logic        ghr_update   ;

assign bht_wr_en  = (i_bru_update_valid) & (i_bru_update_cond) & (i_bru_update_own) ;
assign ghr_update = (i_bru_update_valid) & (i_bru_update_cond)                      ;
assign ghr_d      = {ghr_q[10:0], i_bru_update_taken}                               ;

always_ff @(posedge i_clk, negedge i_rstn) begin : global_history_register
    if      (!i_rstn   ) ghr_q <= 12'h000 ;
    else if (ghr_update) ghr_q <= ghr_d   ;
end

prim_register #(.WIDTH(12)) u_lookup_history_reg (
    .i_clk   (i_clk        ),
    .i_rstn  (i_rstn       ),
    .i_en    (lookup_en    ),
    .i_d     (ghr_q        ),
    .o_q     (lookup_ghr_q )
);

prd_bht #(
    .ENTRIES        (BHT_ENTRIES         ),
    .ENABLE_GSHARE  (ENABLE_GSHARE       ),
    .HISTORY_BITS   (GSHARE_HISTORY_BITS )
) u_prd_bht (
    .i_clk         (i_clk                              ),
    .i_rstn        (i_rstn                             ),
    .i_rd_pc       (i_pc_fetch                         ),
    .i_rd_history  (ghr_q[BHT_INDEX_W -1:0]            ),
    .i_rd_en       (lookup_en                          ),
    .o_counter     (bht_counter                        ),
    .i_wr_pc       (i_bru_update_pc                    ),
    .i_wr_history  (i_bru_update_ghr[BHT_INDEX_W -1:0] ),
    .i_wr_counter  (i_bru_update_bht                   ),
    .i_wr_en       (bht_wr_en                          ),
    .o_ready       (bht_ready                          )
);

prd_bht #(
    .ENTRIES        (BHT_ENTRIES         ),
    .ENABLE_GSHARE  (ENABLE_GSHARE       ),
    .HISTORY_BITS   (GSHARE_HISTORY_BITS )
) u_prd_bht_high (
    .i_clk         (i_clk                              ),
    .i_rstn        (i_rstn                             ),
    .i_rd_pc       (i_pc_fetch_high                    ),
    .i_rd_history  (ghr_q[BHT_INDEX_W -1:0]            ),
    .i_rd_en       (lookup_en                          ),
    .o_counter     (bht_high_counter                   ),
    .i_wr_pc       (i_bru_update_pc                    ),
    .i_wr_history  (i_bru_update_ghr[BHT_INDEX_W -1:0] ),
    .i_wr_counter  (i_bru_update_bht                   ),
    .i_wr_en       (bht_wr_en                          ),
    .o_ready       (bht_high_ready                     )
);

logic [31:0] ras_top   ;
logic        ras_valid ;
logic        ras_push  ;
logic        ras_pop   ;

assign ras_push = (i_bru_update_valid) & (i_bru_update_call) ;
assign ras_pop  = (i_bru_update_valid) & (i_bru_update_ret ) ;

br_class_e   fetch_event_class ;
logic        spec_push         ;
logic [31:0] spec_push_addr    ;
logic        spec_pop          ;

assign fetch_event_class = (i_fetch_event_copy) ? btb_high_class : btb_class ;

fetch_ras_event u_fetch_ras_event (
    .i_event_valid  (i_fetch_event_valid ),
    .i_event_class  (fetch_event_class   ),
    .i_word_pc      (i_fetch_word_pc     ),
    .i_word         (i_fetch_word        ),
    .i_event_high   (i_fetch_event_high  ),
    .o_spec_push    (spec_push           ),
    .o_spec_link    (spec_push_addr      ),
    .o_spec_pop     (spec_pop            )
);

prd_ras_pair #(.ENTRIES(RAS_ENTRIES)) u_prd_ras (
    .i_clk             (i_clk           ),
    .i_rstn            (i_rstn          ),
    .i_push            (ras_push        ),
    .i_push_addr       (i_bru_link_addr ),
    .i_pop             (ras_pop         ),
    .i_spec_push       (spec_push       ),
    .i_spec_push_addr  (spec_push_addr  ),
    .i_spec_pop        (spec_pop        ),
    .i_flush           (i_flush         ),
    .o_top             (ras_top         ),
    .o_valid           (ras_valid       )
);

logic hit_is_cond        ;
logic hit_is_ret         ;
logic counter_taken      ;
logic take_cond          ;
logic take_uncond        ;
logic use_ras            ;
logic high_hit_is_cond   ;
logic high_hit_is_ret    ;
logic high_counter_taken ;
logic high_take_cond     ;
logic high_take_uncond   ;
logic high_use_ras       ;

assign hit_is_cond   = (btb_class == BR_COND)           ;
assign hit_is_ret    = (btb_class == BR_RET )           ;
assign counter_taken = (bht_counter[1])                 ;
assign take_cond     = ( hit_is_cond) & (counter_taken) ;
assign take_uncond   = (~hit_is_cond)                   ;

assign use_ras            = (hit_is_ret) & (ras_valid)                 ;
assign high_hit_is_cond   = (btb_high_class == BR_COND)                ;
assign high_hit_is_ret    = (btb_high_class == BR_RET )                ;
assign high_counter_taken = (bht_high_counter[1])                      ;
assign high_take_cond     = ( high_hit_is_cond) & (high_counter_taken) ;
assign high_take_uncond   = (~high_hit_is_cond)                        ;
assign high_use_ras       = (high_hit_is_ret) & (ras_valid)            ;

logic [31:0] prd_target_sel      ;
logic [31:0] prd_high_target_sel ;

prim_mux_2x1 #(.WIDTH(32)) u_target_mux (
    .i_sel  (use_ras        ),
    .i_0    (btb_target     ),
    .i_1    (ras_top        ),
    .o_mux  (prd_target_sel )
);

prim_mux_2x1 #(.WIDTH(32)) u_high_target_mux (
    .i_sel  (high_use_ras        ),
    .i_0    (btb_high_target     ),
    .i_1    (ras_top             ),
    .o_mux  (prd_high_target_sel )
);

assign o_prd_target      = (prd_target_sel)                                                   ;
assign o_prd_taken       = (btb_hit) & (take_cond | take_uncond) & (prd_ready)                ;
assign o_prd_high_target = (prd_high_target_sel)                                              ;
assign o_prd_high_taken  = (btb_high_hit) & (high_take_cond | high_take_uncond) & (prd_ready) ;

assign o_prd_counter      = (bht_counter     )             ;
assign o_prd_high_counter = (bht_high_counter)             ;
assign o_prd_ghr          = (lookup_ghr_q    )             ;
assign o_btb_ready        = (btb_ready) & (btb_high_ready) ;
assign o_bht_ready        = (bht_ready) & (bht_high_ready) ;

endmodule
