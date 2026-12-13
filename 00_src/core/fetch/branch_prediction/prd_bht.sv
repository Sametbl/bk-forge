/*
 * Filename    : prd_bht.sv
 * Module Name : prd_bht
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Branch History Table, one 2-bit saturating counter per entry.
 */

`include "global_defines.svh"

module prd_bht #(
    parameter int ENTRIES       = `PRD_BHT_ENTRIES                     ,
    parameter int INDEX_W       = (ENTRIES <= 1) ? 1 : $clog2(ENTRIES) ,
    parameter bit ENABLE_GSHARE = 1'b0                                 ,
    parameter int HISTORY_BITS  = INDEX_W
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  logic [31:0]            i_rd_pc        ,
    input  logic [INDEX_W -1:0]    i_rd_history   ,
    input  logic                   i_rd_en        ,
    output logic [1:0]             o_counter      ,

    input  logic [31:0]            i_wr_pc        ,
    input  logic [INDEX_W -1:0]    i_wr_history   ,
    input  logic [1:0]             i_wr_counter   ,
    input  logic                   i_wr_en        ,
    output logic                   o_ready
);

logic [INDEX_W -1:0] rd_index          ;
logic [INDEX_W -1:0] wr_index          ;
logic [INDEX_W -1:0] rd_pc_index       ;
logic [INDEX_W -1:0] wr_pc_index       ;
logic [INDEX_W -1:0] rd_history_masked ;
logic [INDEX_W -1:0] wr_history_masked ;
localparam logic [INDEX_W -1:0] HISTORY_MASK =
    {INDEX_W{1'b1}} >> (INDEX_W - HISTORY_BITS);

assign rd_pc_index       = i_rd_pc[INDEX_W:1]                                     ;
assign wr_pc_index       = i_wr_pc[INDEX_W:1]                                     ;
assign rd_history_masked = {INDEX_W{ENABLE_GSHARE}} & i_rd_history & HISTORY_MASK ;
assign wr_history_masked = {INDEX_W{ENABLE_GSHARE}} & i_wr_history & HISTORY_MASK ;
assign rd_index          = rd_pc_index ^ rd_history_masked                        ;
assign wr_index          = wr_pc_index ^ wr_history_masked                        ;

logic [1:0] counter_rd  ;
logic       table_ready ;

prim_sram_1r1w #(
    .WIDTH      (2       ),
    .DEPTH      (ENTRIES ),
    .CLEAR_VAL  (2'b01   )
) u_bht_table (
    .i_clk      (i_clk        ),
    .i_rstn     (i_rstn       ),
    .i_rd_addr  (rd_index     ),
    .i_rd_en    (i_rd_en      ),
    .o_rd_data  (counter_rd   ),
    .i_wr_addr  (wr_index     ),
    .i_wr_data  (i_wr_counter ),
    .i_wr_en    (i_wr_en      ),
    .o_ready    (table_ready  )
);

assign o_counter = counter_rd  ;
assign o_ready   = table_ready ;

`ifdef SIM
    initial begin : parameter_checks
        if ((ENTRIES < 2) || ((ENTRIES & (ENTRIES - 1)) != 0))
            $fatal(1, "prd_bht: ENTRIES must be a power of two and at least two");
        if ((HISTORY_BITS < 1) || (HISTORY_BITS > INDEX_W))
            $fatal(1, "prd_bht: HISTORY_BITS must be in [1, INDEX_W]");
    end
`endif

endmodule
