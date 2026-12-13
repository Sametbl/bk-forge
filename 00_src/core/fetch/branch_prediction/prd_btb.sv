/*
 * Filename    : prd_btb.sv
 * Module Name : prd_btb
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Branch Target Buffer, direct mapped and tagged, with the branch class.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module prd_btb #(
    parameter int ENTRIES = `PRD_BTB_ENTRIES                     ,
    parameter int INDEX_W = (ENTRIES <= 1) ? 1 : $clog2(ENTRIES) ,
    parameter int TAG_W   = 31 - INDEX_W
)(

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_rd_pc        ,
    input  logic         i_rd_en        ,
    output logic         o_hit          ,
    output logic [31:0]  o_target       ,
    output br_class_e    o_class        ,

    input  logic [31:0]  i_wr_pc        ,
    input  logic [31:0]  i_wr_target    ,
    input  br_class_e    i_wr_class     ,
    input  logic         i_wr_en        ,
    input  logic         i_wr_invalid   ,
    output logic         o_ready
);

localparam int EntryWidth = 1 + TAG_W + 2 + 32 ;

logic [INDEX_W -1:0] rd_index ;
logic [INDEX_W -1:0] wr_index ;
logic [TAG_W -1:0]   rd_tag   ;
logic [TAG_W -1:0]   wr_tag   ;

assign rd_index = i_rd_pc[INDEX_W:1]     ;
assign wr_index = i_wr_pc[INDEX_W:1]     ;
assign rd_tag   = i_rd_pc[31:INDEX_W +1] ;
assign wr_tag   = i_wr_pc[31:INDEX_W +1] ;

logic [EntryWidth -1:0] entry_wr ;
logic [EntryWidth -1:0] entry_rd ;

assign entry_wr = {~i_wr_invalid, wr_tag, i_wr_class, i_wr_target} ;

logic table_ready ;

prim_sram_1r1w #(
    .WIDTH  (EntryWidth ),
    .DEPTH  (ENTRIES    )
) u_btb_table (
    .i_clk      (i_clk       ),
    .i_rstn     (i_rstn      ),
    .i_rd_addr  (rd_index    ),
    .i_rd_en    (i_rd_en     ),
    .o_rd_data  (entry_rd    ),
    .i_wr_addr  (wr_index    ),
    .i_wr_data  (entry_wr    ),
    .i_wr_en    (i_wr_en     ),
    .o_ready    (table_ready )
);

logic [TAG_W -1:0] rd_tag_q ;

prim_register #(.WIDTH(TAG_W)) u_lookup_tag_reg (
    .i_clk   (i_clk    ),
    .i_rstn  (i_rstn   ),
    .i_en    (i_rd_en  ),
    .i_d     (rd_tag   ),
    .o_q     (rd_tag_q )
);

logic              entry_valid  ;
logic [TAG_W -1:0] entry_tag    ;
logic [31:0]       entry_target ;
br_class_e         entry_class  ;
logic              tag_matched  ;

assign entry_valid  = entry_rd[EntryWidth -1]          ;
assign entry_tag    = entry_rd[EntryWidth -2 -: TAG_W] ;
assign entry_class  = br_class_e'(entry_rd[33:32])     ;
assign entry_target = entry_rd[31:0]                   ;
assign tag_matched  = (entry_tag == rd_tag_q)          ;

assign o_hit    = (entry_valid) & (tag_matched) & (table_ready) ;
assign o_target = entry_target                                  ;
assign o_class  = entry_class                                   ;
assign o_ready  = table_ready                                   ;

endmodule
