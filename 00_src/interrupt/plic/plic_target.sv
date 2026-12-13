/*
 * Filename    : plic_target.sv
 * Module Name : plic_target
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Everything the RISC-V PLIC keeps PER CONTEXT: the interrupt enable.
 */

`include "global_defines.svh"
module plic_target #(
    parameter int NUM_SOURCE = 31                 ,
    parameter int PRIO_WIDTH = 4                  ,

    parameter int NUM_ID     = NUM_SOURCE + 1     ,
    parameter int NUM_WORD   = (NUM_ID + 31) / 32 ,
    parameter int IE_WIDTH   = NUM_WORD * 32
)(

    input  logic                             i_clk               ,
    input  logic                             i_rstn              ,

    input  logic [IE_WIDTH -1:0]             i_ip                ,
    input  logic [NUM_ID *PRIO_WIDTH -1:0]   i_priority          ,

    input  logic [31:0]                      i_bus_wdata         ,
    input  logic [3:0]                       i_bus_bmask         ,
    input  logic [NUM_WORD -1:0]             i_enable_wren       ,
    input  logic                             i_threshold_wren    ,
    input  logic                             i_claim_read        ,
    input  logic                             i_complete_write    ,

    output logic [IE_WIDTH -1:0]             o_enable            ,
    output logic [PRIO_WIDTH -1:0]           o_threshold         ,
    output logic [31:0]                      o_claim_id          ,

    output logic [IE_WIDTH -1:0]             o_claim             ,
    output logic [IE_WIDTH -1:0]             o_complete          ,
    output logic                             o_eip
);

localparam int                   INDEX_W       = (NUM_ID <= 1) ? 1 : $clog2(NUM_ID)       ;
localparam logic [IE_WIDTH -1:0] IE_ONE        = IE_WIDTH'(1)                             ;

localparam logic [IE_WIDTH -1:0] IE_VALID_MASK = (((IE_ONE << NUM_SOURCE) - IE_ONE) << 1) ;

logic [IE_WIDTH -1:0] enable_q ;
logic [IE_WIDTH -1:0] enable_d ;

generate
for (genvar w = 0; w < NUM_WORD; w++) begin : gen_enable_word
    logic [3:0] word_byte_en ;

    assign word_byte_en          = {(4){i_enable_wren[w]}} & i_bus_bmask      ;
    assign enable_d[w *32 +: 32] = (i_bus_wdata & IE_VALID_MASK[w *32 +: 32]) ;

    prim_register_byte_en #(.NUM_BYTE(4)) u_enable_reg (
        .i_clk      (i_clk                 ),
        .i_rstn     (i_rstn                ),
        .i_byte_en  (word_byte_en          ),
        .i_d        (enable_d[w *32 +: 32] ),
        .o_q        (enable_q[w *32 +: 32] )
    );
end
endgenerate

logic                   threshold_wren ;
logic [PRIO_WIDTH -1:0] threshold_q    ;

assign threshold_wren = (i_threshold_wren & i_bus_bmask[0]) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : threshold_register
    if      (!i_rstn       ) threshold_q <= {(PRIO_WIDTH){1'b0}}          ;
    else if (threshold_wren) threshold_q <= i_bus_wdata[PRIO_WIDTH -1:0] ;
end

logic [NUM_ID -1:0]             candidate       ;
logic [NUM_ID *PRIO_WIDTH -1:0] eff_priority    ;
logic [PRIO_WIDTH -1:0]         best_priority   ;
logic [INDEX_W -1:0]            best_id         ;
logic                           best_valid      ;
logic                           above_threshold ;

generate
for (genvar i = 0; i < NUM_ID; i++) begin : gen_candidate
    assign candidate[i] = (i_ip[i] & enable_q[i]) ;
    assign eff_priority[i *PRIO_WIDTH +: PRIO_WIDTH] = candidate[i] ? i_priority[i *PRIO_WIDTH +: PRIO_WIDTH] : {(PRIO_WIDTH){1'b0}} ;
end
endgenerate

plic_max_tree #(
    .NUM_ENTRY    (NUM_ID     ),
    .DATA_WIDTH   (PRIO_WIDTH ),
    .INDEX_WIDTH  (INDEX_W    )
) u_max_tree (
    .i_data       (eff_priority  ),
    .o_max_data   (best_priority ),
    .o_max_index  (best_id       )
);

assign best_valid      = (|best_priority)              ;
assign above_threshold = (threshold_q < best_priority) ;

logic [31:0] claim_id       ;
logic        complete_valid ;

assign claim_id       = best_valid ? 32'(best_id) : 32'h0000_0000        ;
assign complete_valid = (i_complete_write & (i_bus_bmask == 4'b1111)) ;

generate
for (genvar i = 0; i < NUM_ID; i++) begin : gen_claim_complete
    assign o_claim[i]    = (i_claim_read   & best_valid & (best_id == INDEX_W'(i)))  ;
    assign o_complete[i] = (complete_valid & enable_q[i] & (i_bus_wdata == 32'(i)) ) ;
end

if (IE_WIDTH > NUM_ID) begin : gen_claim_complete_pad
    assign o_claim[IE_WIDTH -1:NUM_ID]    = {(IE_WIDTH-NUM_ID){1'b0}} ;
    assign o_complete[IE_WIDTH -1:NUM_ID] = {(IE_WIDTH-NUM_ID){1'b0}} ;
end
endgenerate

assign o_enable    = (enable_q                    ) ;
assign o_threshold = (threshold_q                 ) ;
assign o_claim_id  = (claim_id                    ) ;
assign o_eip       = (best_valid & above_threshold) ;

`ifdef SIM
logic [PRIO_WIDTH -1:0] db_tgt_threshold       ;
logic [PRIO_WIDTH -1:0] db_tgt_best_priority   ;
logic [INDEX_W -1:0]    db_tgt_best_id         ;
logic                   db_tgt_best_valid      ;
logic                   db_tgt_above_threshold ;
logic [31:0]            db_tgt_claim_id        ;

assign db_tgt_threshold       = (threshold_q    ) ;
assign db_tgt_best_priority   = (best_priority  ) ;
assign db_tgt_best_id         = (best_id        ) ;
assign db_tgt_best_valid      = (best_valid     ) ;
assign db_tgt_above_threshold = (above_threshold) ;
assign db_tgt_claim_id        = (claim_id       ) ;
`endif

endmodule
