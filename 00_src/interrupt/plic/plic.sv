/*
 * Filename    : plic.sv
 * Module Name : plic
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : RISC-V Platform-Level Interrupt Controller, version 1.0.0_rc5.
 */

`include "global_defines.svh"
module plic #(
    parameter int          NUM_SOURCE  = 31              ,
    parameter int          NUM_CONTEXT = 1               ,
    parameter int          PRIO_WIDTH  = 4               ,
    parameter logic [31:0] BASE_ADDR   = `PLIC_BASE_ADDR
)(

    input  logic                        i_clk               ,
    input  logic                        i_rstn              ,

    input  logic [NUM_SOURCE -1:0]      i_irq               ,
    input  logic [NUM_SOURCE -1:0]      i_cfg_edge          ,
    input  logic [NUM_SOURCE -1:0]      i_cfg_active_low    ,

    input  logic [31:0]                 i_bus_addr          ,
    input  logic [31:0]                 i_bus_wdata         ,
    input  logic [3:0]                  i_bus_bmask         ,
    input  logic                        i_bus_wren          ,
    input  logic                        i_bus_valid         ,

    output logic [31:0]                 o_bus_rdata         ,
    output logic                        o_bus_hit           ,
    output logic [NUM_CONTEXT -1:0]     o_eip
);

localparam int          NUM_ID         = NUM_SOURCE + 1              ;
localparam int          NUM_WORD       = (NUM_ID + 31) / 32          ;
localparam int          IE_WIDTH       = NUM_WORD * 32               ;

localparam logic [31:0] PRIORITY_BASE  = `PLIC_PRIORITY_BASE_OFFSET  ;
localparam logic [31:0] PENDING_BASE   = `PLIC_PENDING_BASE_OFFSET   ;
localparam logic [31:0] TEST_BASE      = `PLIC_TEST_BASE_OFFSET      ;
localparam logic [31:0] ENABLE_BASE    = `PLIC_ENABLE_BASE_OFFSET    ;
localparam logic [31:0] ENABLE_STRIDE  = `PLIC_ENABLE_CTX_STRIDE     ;
localparam logic [31:0] CONTEXT_BASE   = `PLIC_CONTEXT_BASE_OFFSET   ;
localparam logic [31:0] CONTEXT_STRIDE = `PLIC_CONTEXT_STRIDE        ;
localparam logic [31:0] THRESHOLD_OFFS = `PLIC_THRESHOLD_OFFSET      ;
localparam logic [31:0] CLAIM_OFFS     = `PLIC_CLAIM_COMPLETE_OFFSET ;

logic [IE_WIDTH -1:0] src_claim    ;
logic [IE_WIDTH -1:0] src_complete ;
logic [IE_WIDTH -1:0] src_test     ;

logic [31:0] bus_offset  ;
logic        bus_aligned ;
logic        bus_write   ;
logic        bus_read    ;

assign bus_offset  = (i_bus_addr - BASE_ADDR   )               ;
assign bus_aligned = (i_bus_addr[1:0] == 2'b00 )               ;
assign bus_write   = (i_bus_valid &  i_bus_wren) & bus_aligned ;
assign bus_read    = (i_bus_valid & ~i_bus_wren) & bus_aligned ;

logic                           priority_region_hit ;
logic [9:0]                     priority_index      ;
logic [NUM_ID -1:0]             priority_hit        ;
logic [NUM_ID *PRIO_WIDTH -1:0] priority_flat       ;
logic [31:0]                    priority_chain [NUM_ID+1] ;

assign priority_region_hit = bus_aligned & (bus_offset[31:12] == PRIORITY_BASE[31:12]) ;
assign priority_index      = bus_offset[11:2]                                          ;
assign priority_chain[0]   = 32'h0000_0000                                             ;

generate
for (genvar s = 0; s < NUM_ID; s++) begin : gen_priority
    assign priority_hit[s]     = priority_region_hit & (priority_index == 10'(s)) ;
    assign priority_chain[s+1] = priority_chain[s] | ({(32){priority_hit[s]}} & 32'(priority_flat[s *PRIO_WIDTH +: PRIO_WIDTH])) ;

    if (s == 0) begin : gen_priority_reserved

        assign priority_flat[s *PRIO_WIDTH +: PRIO_WIDTH] = {(PRIO_WIDTH){1'b0}} ;
    end
    else begin : gen_priority_reg
        logic                   priority_wren ;
        logic [PRIO_WIDTH -1:0] priority_q    ;

        assign priority_wren = priority_hit[s] & bus_write & i_bus_bmask[0] ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : priority_register
            if      (!i_rstn      ) priority_q <= {(PRIO_WIDTH){1'b0}}          ;
            else if (priority_wren) priority_q <= i_bus_wdata[PRIO_WIDTH -1:0] ;
        end

        assign priority_flat[s *PRIO_WIDTH +: PRIO_WIDTH] = priority_q ;
    end
end
endgenerate

logic [IE_WIDTH -1:0] ip            ;
logic [IE_WIDTH -1:0] in_service    ;
logic [IE_WIDTH -1:0] gateway_ready ;

assign ip[0]            = 1'b0 ;
assign in_service[0]    = 1'b0 ;
assign gateway_ready[0] = 1'b0 ;

generate
for (genvar s = 1; s < NUM_ID; s++) begin : gen_gateway
    plic_interrupt_gateway u_gateway (
        .i_clk             (i_clk                  ),
        .i_rstn            (i_rstn                 ),
        .i_irq             (i_irq           [s -1] ),
        .i_cfg_edge        (i_cfg_edge      [s -1] ),
        .i_cfg_active_low  (i_cfg_active_low[s -1] ),
        .i_claim           (src_claim       [s]    ),
        .i_complete        (src_complete    [s]    ),
        .i_test            (src_test        [s]    ),
        .o_ip              (ip              [s]    ),
        .o_in_service      (in_service      [s]    ),
        .o_ready           (gateway_ready   [s]    )
    );
end

if (IE_WIDTH > NUM_ID) begin : gen_ip_pad
    assign ip[IE_WIDTH -1:NUM_ID]            = {(IE_WIDTH-NUM_ID){1'b0}} ;
    assign in_service[IE_WIDTH -1:NUM_ID]    = {(IE_WIDTH-NUM_ID){1'b0}} ;
    assign gateway_ready[IE_WIDTH -1:NUM_ID] = {(IE_WIDTH-NUM_ID){1'b0}} ;
end
endgenerate

logic                 pending_region_hit ;
logic [9:0]           pending_index      ;
logic [NUM_WORD -1:0] pending_word_hit   ;
logic [31:0]          pending_chain [NUM_WORD+1] ;

assign pending_region_hit = bus_aligned & (bus_offset[31:12] == PENDING_BASE[31:12]) ;
assign pending_index      = bus_offset[11:2]                                         ;
assign pending_chain[0]   = 32'h0000_0000                                            ;

logic [NUM_WORD -1:0] test_word_hit ;

generate
for (genvar w = 0; w < NUM_WORD; w++) begin : gen_pending_hit
    assign pending_word_hit[w] = pending_region_hit & (pending_index == 10'(w))          ;
    assign pending_chain[w+1]  = pending_chain[w] | ({(32){pending_word_hit[w]}} & ip[w *32 +: 32]) ;

    assign test_word_hit[w]    = bus_aligned & (bus_offset == (TEST_BASE + 32'(4*w))) ;

    for (genvar b = 0; b < 32; b++) begin : gen_test_bit
        assign src_test[w *32 + b] = (test_word_hit[w] & bus_write) & (i_bus_bmask[b/8] & i_bus_wdata[b]) ;
    end
end
endgenerate

logic [NUM_WORD -1:0]   enable_word_hit  [NUM_CONTEXT] ;
logic                   threshold_hit    [NUM_CONTEXT] ;
logic                   claim_hit        [NUM_CONTEXT] ;
logic [NUM_WORD -1:0]   ctx_enable_wren  [NUM_CONTEXT] ;
logic                   ctx_threshold_wr [NUM_CONTEXT] ;
logic                   ctx_claim_read   [NUM_CONTEXT] ;
logic                   ctx_complete_wr  [NUM_CONTEXT] ;
logic [IE_WIDTH -1:0]   ctx_enable       [NUM_CONTEXT] ;
logic [PRIO_WIDTH -1:0] ctx_threshold    [NUM_CONTEXT] ;
logic [31:0]            ctx_claim_id     [NUM_CONTEXT] ;
logic [IE_WIDTH -1:0]   ctx_claim        [NUM_CONTEXT] ;
logic [IE_WIDTH -1:0]   ctx_complete     [NUM_CONTEXT] ;

generate
for (genvar c = 0; c < NUM_CONTEXT; c++) begin : gen_context
    localparam logic[31:0] CTX_ENABLE_BASE = ENABLE_BASE  + ENABLE_STRIDE  * 32'(c) ;
    localparam logic[31:0] CTX_BLOCK_BASE  = CONTEXT_BASE + CONTEXT_STRIDE * 32'(c) ;

    for (genvar w = 0; w < NUM_WORD; w++) begin : gen_enable_hit
        localparam logic[31:0] ENABLE_WORD_ADDR = CTX_ENABLE_BASE + 32'(4*w) ;

        assign enable_word_hit[c][w] = bus_aligned & (bus_offset == ENABLE_WORD_ADDR) ;
        assign ctx_enable_wren[c][w] = enable_word_hit[c][w] & bus_write              ;
    end

    assign threshold_hit[c]    = bus_aligned & (bus_offset == (CTX_BLOCK_BASE + THRESHOLD_OFFS)) ;
    assign claim_hit[c]        = bus_aligned & (bus_offset == (CTX_BLOCK_BASE + CLAIM_OFFS    )) ;
    assign ctx_threshold_wr[c] = threshold_hit[c] & bus_write                                    ;
    assign ctx_claim_read[c]   = claim_hit    [c] & bus_read                                     ;
    assign ctx_complete_wr[c]  = claim_hit    [c] & bus_write                                    ;

    plic_target #(
        .NUM_SOURCE  (NUM_SOURCE ),
        .PRIO_WIDTH  (PRIO_WIDTH )
    ) u_target (
        .i_clk             (i_clk                  ),
        .i_rstn            (i_rstn                 ),
        .i_ip              (ip                     ),
        .i_priority        (priority_flat          ),
        .i_bus_wdata       (i_bus_wdata            ),
        .i_bus_bmask       (i_bus_bmask            ),
        .i_enable_wren     (ctx_enable_wren    [c] ),
        .i_threshold_wren  (ctx_threshold_wr   [c] ),
        .i_claim_read      (ctx_claim_read     [c] ),
        .i_complete_write  (ctx_complete_wr    [c] ),
        .o_enable          (ctx_enable         [c] ),
        .o_threshold       (ctx_threshold      [c] ),
        .o_claim_id        (ctx_claim_id       [c] ),
        .o_claim           (ctx_claim          [c] ),
        .o_complete        (ctx_complete       [c] ),
        .o_eip             (o_eip              [c] )
    );
end
endgenerate

logic [IE_WIDTH -1:0] claim_chain    [NUM_CONTEXT+1] ;
logic [IE_WIDTH -1:0] complete_chain [NUM_CONTEXT+1] ;

assign claim_chain[0]    = {(IE_WIDTH){1'b0}} ;
assign complete_chain[0] = {(IE_WIDTH){1'b0}} ;

generate
for (genvar c = 0; c < NUM_CONTEXT; c++) begin : gen_source_reduce
    assign claim_chain[c+1]    = claim_chain[c]    | ctx_claim[c]    ;
    assign complete_chain[c+1] = complete_chain[c] | ctx_complete[c] ;
end
endgenerate

assign src_claim    = claim_chain   [NUM_CONTEXT] ;
assign src_complete = complete_chain[NUM_CONTEXT] ;

logic [31:0] enable_chain    [NUM_CONTEXT+1] ;
logic [31:0] threshold_chain [NUM_CONTEXT+1] ;
logic [31:0] claim_id_chain  [NUM_CONTEXT+1] ;
logic        context_hits    [NUM_CONTEXT+1] ;
logic [31:0] priority_rdata  ;
logic [31:0] pending_rdata   ;
logic [31:0] enable_rdata    ;
logic [31:0] threshold_rdata ;
logic [31:0] claim_rdata     ;
logic        any_context_hit ;

assign enable_chain[0]    = 32'h0000_0000 ;
assign threshold_chain[0] = 32'h0000_0000 ;
assign claim_id_chain[0]  = 32'h0000_0000 ;
assign context_hits[0]    = 1'b0          ;

generate
for (genvar c = 0; c < NUM_CONTEXT; c++) begin : gen_context_read
    logic [31:0] word_chain [NUM_WORD+1] ;

    assign word_chain[0] = 32'h0000_0000 ;

    for (genvar w = 0; w < NUM_WORD; w++) begin : gen_enable_read
        assign word_chain[w+1] = word_chain[w] | ({(32){enable_word_hit[c][w]}} & ctx_enable[c][w *32 +: 32]) ;
    end

    assign enable_chain[c+1]    = enable_chain[c]    | word_chain[NUM_WORD]                                    ;
    assign threshold_chain[c+1] = threshold_chain[c] | ({(32){threshold_hit[c]}} & 32'(ctx_threshold[c]))      ;
    assign claim_id_chain[c+1]  = claim_id_chain[c]  | ({(32){claim_hit[c]}}     & ctx_claim_id[c])            ;
    assign context_hits[c+1]    = context_hits[c]    | (|enable_word_hit[c]) | threshold_hit[c] | claim_hit[c] ;
end
endgenerate

assign priority_rdata  = priority_chain [NUM_ID     ] ;
assign pending_rdata   = pending_chain  [NUM_WORD   ] ;
assign enable_rdata    = enable_chain   [NUM_CONTEXT] ;
assign threshold_rdata = threshold_chain[NUM_CONTEXT] ;
assign claim_rdata     = claim_id_chain [NUM_CONTEXT] ;
assign any_context_hit = context_hits   [NUM_CONTEXT] ;

assign o_bus_rdata = (priority_rdata) | (pending_rdata) | (enable_rdata) | (threshold_rdata) | (claim_rdata) ;
assign o_bus_hit   = (priority_region_hit) | (pending_region_hit) | (any_context_hit)                      ;

`ifdef SIM
logic [31:0]          db_plic_offset     ;
logic [IE_WIDTH -1:0] db_plic_ip         ;
logic [IE_WIDTH -1:0] db_plic_in_service ;
logic [IE_WIDTH -1:0] db_plic_claim      ;
logic [IE_WIDTH -1:0] db_plic_complete   ;
logic [IE_WIDTH -1:0] db_plic_enable_c0  ;

assign db_plic_offset     = (bus_offset   ) ;
assign db_plic_ip         = (ip           ) ;
assign db_plic_in_service = (in_service   ) ;
assign db_plic_claim      = (src_claim    ) ;
assign db_plic_complete   = (src_complete ) ;
assign db_plic_enable_c0  = (ctx_enable[0]) ;

generate
for (genvar gdbs = 1; gdbs < NUM_ID; gdbs++) begin : gen_db_source
    logic [PRIO_WIDTH -1:0] db_priority   ;
    logic                   db_ip         ;
    logic                   db_in_service ;
    logic                   db_ready      ;

    assign db_priority   = (priority_flat[gdbs *PRIO_WIDTH +: PRIO_WIDTH]) ;
    assign db_ip         = (ip           [gdbs]                          ) ;
    assign db_in_service = (in_service   [gdbs]                          ) ;
    assign db_ready      = (gateway_ready[gdbs]                          ) ;
end
endgenerate

logic [4:0] db_plic_sva_fail = 5'b00000 ;

a_claim_onehot0: assert property (@(posedge i_clk) disable iff (!i_rstn) $onehot0(src_claim))
    else begin db_plic_sva_fail[0] <= 1'b1 ; $error("plic: more than one source claimed in one cycle, claim=0x%h", src_claim) ; end

a_complete_onehot0: assert property (@(posedge i_clk) disable iff (!i_rstn) $onehot0(src_complete))
    else begin db_plic_sva_fail[1] <= 1'b1 ; $error("plic: more than one source completed in one cycle, complete=0x%h", src_complete) ; end

a_eip_known: assert property (@(posedge i_clk) disable iff (!i_rstn) !$isunknown(o_eip))
    else begin db_plic_sva_fail[2] <= 1'b1 ; $error("plic: o_eip is X, eip=%b", o_eip) ; end

generate
for (genvar sva_source = 1; sva_source < NUM_ID; sva_source++) begin : gen_sva_source

    for (genvar sva_context = 0; sva_context < NUM_CONTEXT; sva_context++) begin : gen_sva_context
        a_claim_valid: assert property (@(posedge i_clk) disable iff (!i_rstn)
            ctx_claim[sva_context][sva_source] |-> (ip[sva_source] & ctx_enable[sva_context][sva_source] & (|priority_flat[sva_source *PRIO_WIDTH +: PRIO_WIDTH])))
            else begin db_plic_sva_fail[3] <= 1'b1 ; $error("plic: context %0d claimed ID %0d, which is not pending, enabled and above priority 0", sva_context, sva_source) ; end
    end

    a_complete_unclaimed: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (src_complete[sva_source] & ~in_service[sva_source]) |=> (~in_service[sva_source] & (ip[sva_source] | ~$past(ip[sva_source]))))
        else begin db_plic_sva_fail[4] <= 1'b1 ; $error("plic: completion of ID %0d, which is not in service, changed its state", sva_source) ; end
end
endgenerate
`endif

endmodule
