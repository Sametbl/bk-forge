/*
 * Filename    : core_fetch.sv
 * Module Name : core_fetch
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Instruction Fetch stage.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module core_fetch #(
    parameter logic [31:0] BOOT_ADDR           = `PROG_START_ADDR ,
    parameter bit          ENABLE_GSHARE       = 1'b0             ,
    parameter int          GSHARE_HISTORY_BITS = 4
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic         i_stall             ,
    input  logic         i_branch_miss       ,

    input  logic         i_debug_stop        ,
    input  logic         i_debug_redirect    ,
    input  logic [31:0]  i_debug_pc          ,
    input  logic         i_debug_exec_done   ,

    input  branch_t      i_bru_prd_pkg       ,

    input  logic [31:0]  i_imem_data         ,
    input  logic         i_imem_valid        ,
    input  logic         i_imem_ready        ,
    input  logic         i_imem_issued       ,
    input  logic         i_imem_fault_pre    ,

    output logic [31:0]  o_fetch_imem_addr   ,
    output logic [3:0]   o_fetch_imem_bmsk   ,
    output logic         o_fetch_imem_valid  ,
    output logic         o_fetch_imem_ready  ,

    input  logic [31:0]  i_trap_vector       ,
    input  logic [31:0]  i_trap_return_pc    ,
    input  logic         i_trap_taken        ,
    input  logic         i_return_from_trap  ,

    input  logic         i_refetch_taken     ,
    input  logic         i_cache_maint_busy  ,
    input  logic [31:0]  i_refetch_pc        ,
    input  logic         i_prd_clear_valid   ,
    input  logic [31:0]  i_prd_clear_pc      ,

    input  logic         i_imem_access_fault ,
    output logic         o_imem_fault_pend   ,
    output logic [31:0]  o_imem_fault_pc     ,
    output logic [31:0]  o_imem_fault_epc    ,

    output logic         o_fecth_misalign    ,

    input  logic [1:0]   i_decode_req        ,
    output logic [31:0]  o_instr             ,
    output fetch_t [1:0] o_fetch_pkg         ,
    output logic [1:0]   o_fetch_valid       ,

    output logic [3:0]   o_fetch_queue_cnt   ,
    output logic         o_fetch_queue_full  ,
    output logic         o_fetch_queue_empty ,

    output logic [31:0]  o_next_pc           ,
    output logic         o_next_pc_valid     ,
    output logic         o_fetch_idle
);

localparam int unsigned FetchQueueDepth = 8  ;
localparam int unsigned FetchParcelW    = 16 ;

logic [31:0] bru_update_pc      ;
logic [31:0] bru_update_target  ;
logic [31:0] bru_redirection_pc ;
logic [1:0]  bru_update_counter ;
logic [11:0] bru_update_ghr     ;
logic        bru_update_taken   ;
logic        bru_update_valid   ;
logic        bru_update_is_jalr ;
logic [31:0] bru_link_addr      ;
logic        bru_update_cond    ;
logic        bru_update_call    ;
logic        bru_update_ret     ;
logic        bru_update_own     ;

logic [31:0] prd_target       ;
logic [1:0]  prd_counter      ;
logic        prd_taken        ;
logic [31:0] prd_high_target  ;
logic [1:0]  prd_high_counter ;
logic        prd_high_taken   ;
logic [11:0] prd_ghr          ;
logic        btb_ready        ;
logic        bht_ready        ;

logic [31:0] prd_pc            ;
logic [31:0] prd_high_pc       ;
logic [31:0] curr_pc           ;
logic        prd_pc_valid      ;
logic        curr_pc_valid     ;
logic        fetch_flush       ;
logic        fetch_request_stale ;

logic        split_prd_detect     ;
logic        split_prd_word       ;
logic        split_prd_pending_q  ;
logic [31:0] split_prd_target_q   ;
logic        fetch_prd_taken      ;
logic [31:0] fetch_prd_target     ;
logic [31:0] high_prd_target_sel  ;
logic [1:0]  high_prd_counter_sel ;
logic        high_prd_taken_sel   ;
logic        low_prd_taken        ;
logic        high_prd_taken       ;
logic        word_prd_taken       ;
logic [31:0] word_prd_target      ;
logic        fetch_event_valid    ;
logic        fetch_event_copy     ;

logic fecth_misalign ;

always_comb begin : branch_prediction_interface_signals
    bru_update_pc      = i_bru_prd_pkg.bru_update_pc      ;
    bru_redirection_pc = i_bru_prd_pkg.bru_redirection_pc ;
    bru_update_target  = i_bru_prd_pkg.bru_target         ;
    bru_update_counter = i_bru_prd_pkg.bru_update_cnt     ;
    bru_update_ghr     = i_bru_prd_pkg.bru_update_ghr     ;
    bru_update_taken   = i_bru_prd_pkg.bru_update_taken   ;
    bru_update_valid   = i_bru_prd_pkg.bru_valid          ;
    bru_update_is_jalr = i_bru_prd_pkg.is_jalr            ;
    bru_link_addr      = i_bru_prd_pkg.bru_link_addr      ;
    bru_update_cond    = i_bru_prd_pkg.is_cond            ;
    bru_update_call    = i_bru_prd_pkg.is_call            ;
    bru_update_ret     = i_bru_prd_pkg.is_ret             ;
    bru_update_own     = i_bru_prd_pkg.bru_update_own     ;
end

branch_prediction #(
    .BTB_ENTRIES          (`PRD_BTB_ENTRIES    ),
    .BHT_ENTRIES          (`PRD_BHT_ENTRIES    ),
    .RAS_ENTRIES          (`PRD_RAS_ENTRIES    ),
    .ENABLE_GSHARE        (ENABLE_GSHARE       ),
    .GSHARE_HISTORY_BITS  (GSHARE_HISTORY_BITS )
) u_branch_prediction (
    .i_clk                (i_clk              ),
    .i_rstn               (i_rstn             ),
    .i_pc_fetch           (prd_pc             ),
    .i_pc_fetch_valid     (prd_pc_valid       ),
    .i_pc_fetch_high      (prd_high_pc        ),
    .i_bru_update_pc      (bru_update_pc      ),
    .i_bru_update_target  (bru_update_target  ),
    .i_bru_link_addr      (bru_link_addr      ),
    .i_bru_update_bht     (bru_update_counter ),
    .i_bru_update_ghr     (bru_update_ghr     ),
    .i_bru_update_taken   (bru_update_taken   ),
    .i_bru_update_cond    (bru_update_cond    ),
    .i_bru_update_call    (bru_update_call    ),
    .i_bru_update_ret     (bru_update_ret     ),
    .i_bru_update_valid   (bru_update_valid   ),
    .i_bru_update_own     (bru_update_own     ),
    .i_clear_valid        (i_prd_clear_valid  ),
    .i_clear_pc           (i_prd_clear_pc     ),
    .i_fetch_event_valid  (fetch_event_valid  ),
    .i_fetch_event_copy   (fetch_event_copy   ),
    .i_fetch_event_high   (high_prd_taken     ),
    .i_fetch_word_pc      (curr_pc            ),
    .i_fetch_word         (i_imem_data        ),
    .i_flush              (fetch_flush        ),
    .o_prd_target         (prd_target         ),
    .o_prd_counter        (prd_counter        ),
    .o_prd_taken          (prd_taken          ),
    .o_prd_high_target    (prd_high_target    ),
    .o_prd_high_counter   (prd_high_counter   ),
    .o_prd_high_taken     (prd_high_taken     ),
    .o_prd_ghr            (prd_ghr            ),
    .o_btb_ready          (btb_ready          ),
    .o_bht_ready          (bht_ready          )
);

assign prd_high_pc = {prd_pc[31:2], 2'b10} ;

logic        fetch_queue_ready      ;
logic        fetch_queue_turn_ready ;
logic [4:0]  fetch_queue_space      ;
logic [31:0] fetch_ctrl_next_pc     ;
logic        fetch_ctrl_idle        ;

logic        turn_req           ;
logic [31:0] turn_pc            ;
logic        turn_sequential    ;
logic        turn_continuation  ;
logic        imem_fault_on_turn ;
logic [31:0] imem_fault_pc_d    ;

fetch_ctrl #(.BOOT_ADDR(BOOT_ADDR)) u_fetch (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),

    .i_bru_redirect_pc  (bru_redirection_pc ),
    .i_branch_miss      (i_branch_miss      ),
    .i_debug_stop       (i_debug_stop       ),
    .i_debug_redirect   (i_debug_redirect   ),
    .i_debug_pc         (i_debug_pc         ),

    .i_queue_ready        (fetch_queue_ready      ),
    .i_queue_turn_ready   (fetch_queue_turn_ready ),

    .i_imem_valid        (i_imem_valid       ),
    .i_imem_ready        (i_imem_ready       ),
    .i_imem_issued       (i_imem_issued      ),
    .i_cache_maint_busy  (i_cache_maint_busy ),
    .i_trap_vector       (i_trap_vector      ),
    .i_trap_return_pc    (i_trap_return_pc   ),
    .i_return_from_trap  (i_return_from_trap ),
    .i_trap_taken        (i_trap_taken       ),
    .i_refetch_taken     (i_refetch_taken    ),
    .i_refetch_pc        (i_refetch_pc       ),
    .o_fetch_imem_addr   (o_fetch_imem_addr  ),
    .o_fetch_imem_bmsk   (o_fetch_imem_bmsk  ),
    .o_fetch_imem_valid  (o_fetch_imem_valid ),
    .o_fetch_imem_ready  (o_fetch_imem_ready ),

    .i_prd_ready     (btb_ready & bht_ready ),
    .i_prd_target    (fetch_prd_target      ),
    .i_prd_taken     (fetch_prd_taken       ),
    .o_prd_pc        (prd_pc                ),
    .o_prd_pc_valid  (prd_pc_valid          ),

    .o_fecth_misalign     (fecth_misalign     ),
    .o_curr_pc            (curr_pc            ),
    .o_curr_pc_valid      (curr_pc_valid      ),
    .o_turn_req           (turn_req           ),
    .o_turn_pc            (turn_pc            ),
    .o_turn_sequential    (turn_sequential    ),
    .o_next_pc            (fetch_ctrl_next_pc ),
    .o_fetch_idle         (fetch_ctrl_idle    ),
    .o_flush              (fetch_flush        ),
    .o_request_stale      (fetch_request_stale)
);

logic [15:0] fetch_low_instr_q  ;
logic [15:0] fetch_high_instr_q ;
fetch_t         fetch_low_pkg_d ,   fetch_low_pkg_q    ;
fetch_t         fetch_high_pkg_d,   fetch_high_pkg_q   ;
logic           fetch_instr_valid0, fetch_pkg_valid0   ;
logic           fetch_instr_valid1, fetch_pkg_valid1   ;

logic   [3:0]   fetch_instr_queue_count, fetch_pc_queue_count ;
logic           fetch_instr_queue_full , fetch_pc_queue_full  ;
logic           fetch_instr_queue_empty, fetch_pc_queue_empty ;

logic fetch_buff_en         ;
logic fetch_buff_clr        ;
logic fetch_wr_en_low       ;
logic fetch_wr_en_high      ;
logic prd_own_low           ;
logic prd_own_high          ;
logic low_parcel_full       ;
logic drop_high_parcel      ;
logic low_continuation_q    ;
logic next_low_continuation ;

assign fetch_queue_space      = 5'(FetchQueueDepth) - 5'(fetch_instr_queue_count) ;
assign fetch_queue_ready      = (fetch_queue_space >= 5'd2)                       ;
assign fetch_queue_turn_ready = (fetch_queue_space >= 5'd4)                       ;

assign fetch_buff_en = (curr_pc_valid) & ~(i_imem_access_fault) ;

assign fetch_buff_clr     = (fetch_flush  )                                                                                    ;

assign split_prd_word   = high_prd_taken & (i_imem_data[17:16] == 2'b11) ;
assign split_prd_detect = curr_pc_valid & split_prd_word                 ;

assign fetch_prd_taken  = (split_prd_pending_q) ? 1'b1 : (word_prd_taken & ~split_prd_word) ;
assign fetch_prd_target = (split_prd_pending_q) ? split_prd_target_q : word_prd_target      ;

always_ff @(posedge i_clk, negedge i_rstn) begin : proc_split_prediction
    if (!i_rstn) begin
        split_prd_pending_q <= 1'b0  ;
        split_prd_target_q  <= 32'h0 ;
    end
    else if (fetch_flush) begin
        split_prd_pending_q <= 1'b0 ;
    end
    else if (split_prd_pending_q && curr_pc_valid) begin
        split_prd_pending_q <= 1'b0 ;
    end
    else if (split_prd_detect) begin
        split_prd_pending_q <= 1'b1            ;
        split_prd_target_q  <= word_prd_target ;
    end
end

logic        imem_fault_pend_d  ;
logic        imem_fault_pend_q  ;
logic        imem_fault_set     ;
logic        imem_fault_capture ;
logic        imem_fault_clr     ;
logic        imem_fault_update  ;
logic [31:0] imem_fault_pc_q    ;
logic [31:0] imem_fault_epc_q   ;
logic [31:0] imem_fault_epc_d   ;

assign imem_fault_set = ((i_imem_access_fault) & (curr_pc_valid)) | ((i_imem_fault_pre   ) & ~(fetch_flush ) & ~(fetch_request_stale)) ;

assign imem_fault_capture = (imem_fault_set) & ~(imem_fault_pend_q) ;

assign imem_fault_clr    = (i_trap_taken   ) | (i_return_from_trap) | (i_branch_miss  ) | (i_refetch_taken   ) | (i_debug_redirect) | (i_debug_exec_done) ;
assign imem_fault_update = (imem_fault_set) | (imem_fault_clr  )                                                                    ;

always_comb begin : imem_fault_pending_next
    if      (imem_fault_set) imem_fault_pend_d = 1'b1 ;
    else                     imem_fault_pend_d = 1'b0 ;
end

prim_register #(.WIDTH(1)) u_imem_fault_pend_reg (
    .i_clk   (i_clk             ),
    .i_rstn  (i_rstn            ),
    .i_en    (imem_fault_update ),
    .i_d     (imem_fault_pend_d ),
    .o_q     (imem_fault_pend_q )
);

prim_register #(.WIDTH(32)) u_imem_fault_pc_reg (
    .i_clk   (i_clk              ),
    .i_rstn  (i_rstn             ),
    .i_en    (imem_fault_capture ),
    .i_d     (imem_fault_pc_d    ),
    .o_q     (imem_fault_pc_q    )
);

prim_register #(.WIDTH(32)) u_imem_fault_epc_reg (
    .i_clk   (i_clk              ),
    .i_rstn  (i_rstn             ),
    .i_en    (imem_fault_capture ),
    .i_d     (imem_fault_epc_d   ),
    .o_q     (imem_fault_epc_q   )
);

assign o_imem_fault_pend = (imem_fault_pend_q) ;

assign imem_fault_on_turn = (i_imem_fault_pre) & (turn_req) ;

assign imem_fault_pc_d   = (imem_fault_on_turn) ? (turn_pc) : (curr_pc) ;
assign imem_fault_epc_d  = (imem_fault_on_turn) ? (((turn_sequential) & (turn_continuation)) ? (turn_pc - 32'd2) : (turn_pc)) :
                           ((((low_continuation_q) | (split_prd_pending_q)) & ~(curr_pc[1])) ? (curr_pc - 32'd2) : (curr_pc)) ;
assign o_imem_fault_pc   = (imem_fault_pc_q  )                                                                              ;
assign o_imem_fault_epc  = (imem_fault_epc_q )                                                                              ;

assign low_parcel_full = (i_imem_data[1:0] == 2'b11)                                                                                               ;
assign prd_own_low     = ~(curr_pc[1]) & ~(low_continuation_q) & ~(split_prd_pending_q)                                                            ;
assign prd_own_high    = ((curr_pc[1]) | (low_continuation_q) | (~(curr_pc[1]) & ~low_continuation_q & ~low_parcel_full)) & ~(split_prd_pending_q) ;

assign next_low_continuation = (fetch_wr_en_high) & (prd_own_high) & (i_imem_data[17:16] == 2'b11) & ~(split_prd_detect) ;
assign turn_continuation     = (next_low_continuation) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : low_continuation_register
    if      (!i_rstn      ) low_continuation_q <= 1'b0                  ;
    else if (fetch_flush  ) low_continuation_q <= 1'b0                  ;
    else if (fetch_buff_en) low_continuation_q <= next_low_continuation ;
end

assign high_prd_target_sel  = (curr_pc[1]) ? prd_target  : prd_high_target  ;
assign high_prd_counter_sel = (curr_pc[1]) ? prd_counter : prd_high_counter ;
assign high_prd_taken_sel   = (curr_pc[1]) ? prd_taken   : prd_high_taken   ;

assign low_prd_taken   = (prd_own_low ) & (prd_taken         )                    ;
assign high_prd_taken  = (prd_own_high) & (high_prd_taken_sel) & ~(low_prd_taken) ;
assign word_prd_taken  = (low_prd_taken) | (high_prd_taken)                       ;
assign word_prd_target = (low_prd_taken) ? prd_target : high_prd_target_sel       ;

assign fetch_event_valid = (curr_pc_valid) & ~(i_imem_access_fault) & (word_prd_taken) ;
assign fetch_event_copy  = (high_prd_taken) & ~(curr_pc[1])           ;

assign drop_high_parcel = (split_prd_pending_q) | ((low_prd_taken) & ~(low_parcel_full)) ;

assign fetch_wr_en_low  = (fetch_buff_en) & ~(curr_pc[1]     )  ;
assign fetch_wr_en_high = (fetch_buff_en) & ~(drop_high_parcel) ;

always_comb begin : fetch_low_package_assignment
    fetch_low_pkg_d.pc               = {curr_pc[31:2], 2'b00}              ;
    fetch_low_pkg_d.predicted_valid  = (low_prd_taken)                     ;
    fetch_low_pkg_d.predicted_own    = (prd_own_low)                       ;
    fetch_low_pkg_d.predicted_count  = (prd_own_low) ? prd_counter : 2'b00 ;
    fetch_low_pkg_d.predicted_ghr    = (prd_own_low) ? prd_ghr : 12'h000   ;
    fetch_low_pkg_d.predicted_target = (prd_own_low) ? prd_target  : 32'h0 ;
end

always_comb begin : fetch_high_package_assignment
    fetch_high_pkg_d.pc               = {curr_pc[31:2], 2'b10}                        ;
    fetch_high_pkg_d.predicted_valid  = (high_prd_taken)                              ;
    fetch_high_pkg_d.predicted_own    = (prd_own_high)                                ;
    fetch_high_pkg_d.predicted_count  = (prd_own_high) ? high_prd_counter_sel : 2'b00 ;
    fetch_high_pkg_d.predicted_ghr    = (prd_own_high) ? prd_ghr : 12'h000            ;
    fetch_high_pkg_d.predicted_target = (prd_own_high) ? high_prd_target_sel  : 32'h0 ;
end

multi_port_fifo #(
    .DATA_W                 (FetchParcelW                   ),
    .DEPTH                  (FetchQueueDepth                )
) u_fetch_queue_instr (
    .i_clk    (i_clk          ),
    .i_rstn   (i_rstn         ),
    .i_clear  (fetch_buff_clr ),

    .i_wr_en0         (fetch_wr_en_low    ),
    .i_wr_en1         (fetch_wr_en_high   ),
    .i_wr_data0       (i_imem_data[15:0]  ),
    .i_wr_data1       (i_imem_data[31:16] ),

    .i_rd_en0     (i_decode_req[0]    ),
    .i_rd_en1     (i_decode_req[1]    ),
    .o_rd_data0   (fetch_low_instr_q  ),
    .o_rd_data1   (fetch_high_instr_q ),
    .o_rd_valid0  (fetch_instr_valid0 ),
    .o_rd_valid1  (fetch_instr_valid1 ),

    .o_count    (fetch_instr_queue_count ),
    .o_full     (fetch_instr_queue_full  ),
    .o_empty    (fetch_instr_queue_empty ),
    .o_error    (                        ),
    .o_err_ovf  (                        )
);

multi_port_fifo #(
    .DATA_W                 ($bits(fetch_low_pkg_q)         ),
    .DEPTH                  (FetchQueueDepth                )
) u_fetch_queue_pc (
    .i_clk    (i_clk          ),
    .i_rstn   (i_rstn         ),
    .i_clear  (fetch_buff_clr ),

    .i_wr_en0         (fetch_wr_en_low  ),
    .i_wr_en1         (fetch_wr_en_high ),
    .i_wr_data0       (fetch_low_pkg_d  ),
    .i_wr_data1       (fetch_high_pkg_d ),

    .i_rd_en0     (i_decode_req[0]  ),
    .i_rd_en1     (i_decode_req[1]  ),
    .o_rd_data0   (fetch_low_pkg_q  ),
    .o_rd_data1   (fetch_high_pkg_q ),
    .o_rd_valid0  (fetch_pkg_valid0 ),
    .o_rd_valid1  (fetch_pkg_valid1 ),

    .o_count    (fetch_pc_queue_count ),
    .o_full     (fetch_pc_queue_full  ),
    .o_empty    (fetch_pc_queue_empty ),
    .o_error    (                     ),
    .o_err_ovf  (                     )
);

assign o_instr             = {fetch_high_instr_q, fetch_low_instr_q}         ;
assign o_fetch_pkg[0]      = (fetch_low_pkg_q    )                           ;
assign o_fetch_pkg[1]      = (fetch_high_pkg_q   )                           ;
assign o_fetch_valid[0]    = (fetch_instr_valid0      ) & (fetch_pkg_valid0) ;
assign o_fetch_valid[1]    = (fetch_instr_valid1      ) & (fetch_pkg_valid1) ;
assign o_fetch_queue_cnt   = (fetch_instr_queue_count )                      ;
assign o_fetch_queue_full  = (fetch_instr_queue_full  )                      ;
assign o_fetch_queue_empty = (fetch_instr_queue_empty )                      ;

assign o_next_pc        = (o_fetch_valid[0]) ? fetch_low_pkg_q.pc : fetch_ctrl_next_pc     ;
assign o_next_pc_valid  = (o_fetch_valid[0]) | (fetch_instr_queue_empty & fetch_ctrl_idle) ;
assign o_fetch_idle     = (fetch_ctrl_idle)                                                ;
assign o_fecth_misalign = fecth_misalign                                                   ;

`ifdef SIM
    a_returned_word_known: assert property (@(posedge i_clk) disable iff (!i_rstn)
        fetch_buff_en |-> !$isunknown(i_imem_data))
      else $error("core_fetch: IMEM returned X data for PC=0x%08h data=0x%08h",
                  curr_pc, i_imem_data);

    a_queue_lockstep: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (fetch_instr_queue_count == fetch_pc_queue_count))
      else $error("core_fetch: instruction queue count=%0d, PC queue count=%0d",
                  fetch_instr_queue_count, fetch_pc_queue_count);

    a_no_parcel_drop: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (fetch_buff_en && !fetch_buff_clr) |-> (fetch_queue_space >= 5'd2))
      else $error("core_fetch: a returned instruction word was dropped by the fetch queue");

    a_high_parcel_drop_reason: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (fetch_buff_en && !fetch_wr_en_high) |-> (split_prd_pending_q
                                                || (prd_taken && prd_own_low && !low_parcel_full)))
      else $error("core_fetch: the HIGH parcel was dropped without a Taken prediction on the LOW parcel");

    a_split_prediction_deferred: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (split_prd_detect) |-> (!fetch_prd_taken && fetch_wr_en_high))
      else $error("core_fetch: a split 32-bit instruction redirected before its second half");

    a_split_continuation_only: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (split_prd_pending_q && fetch_buff_en) |-> (fetch_wr_en_low && !fetch_wr_en_high))
      else $error("core_fetch: split-instruction continuation did not retain exactly the LOW parcel");

    a_sequential_continuation_ownership: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (low_continuation_q && fetch_buff_en && !split_prd_pending_q)
        |-> (!prd_own_low && prd_own_high))
      else $error("core_fetch: sequential split continuation assigned prediction ownership incorrectly");

    a_single_prediction_owner: assert property (@(posedge i_clk) disable iff (!i_rstn)
        !(fetch_low_pkg_d.predicted_valid && fetch_high_pkg_d.predicted_valid))
      else $error("core_fetch: both parcels of one word claim the same prediction");
`endif

endmodule
