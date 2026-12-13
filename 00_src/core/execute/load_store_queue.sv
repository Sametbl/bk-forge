/*
 * Filename    : load_store_queue.sv
 * Module Name : load_store_queue
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Parameterized memory-operation window in front of the blocking LSU.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module load_store_queue
#(
    parameter int unsigned LSQ_DEPTH             = 4                   ,
    parameter int unsigned STORE_BUFFER_DEPTH    = 4                   ,
    parameter bit          ENABLE_LOAD_BYPASS    = 1'b1                ,
    parameter bit          ENABLE_STORE_FORWARD  = 1'b1                ,
    parameter bit          ENABLE_OOO_LOAD_ISSUE = 1'b1                ,
    parameter int unsigned LOAD_BYPASS_LIMIT     = 4                   ,
    parameter logic [31:0] CACHE_BASE_ADDR       = `SOC_DMEM_BASE_ADDR ,
    parameter logic [31:0] CACHE_ADDR_MASK       = `SOC_DMEM_ADDR_MASK
)(
    input  logic         i_clk                    ,
    input  logic         i_rstn                   ,
    input  logic         i_trap_kill              ,

    input  logic         i_xlate_req              ,
    input  logic         i_reservation_kill       ,
    input  logic         i_check_invalidate       ,
    input  logic         i_check_unrestricted     ,
    input  logic         i_probe_fault            ,
    output logic [31:0]  o_probe_vaddr            ,

    input  lsu_t         i_lsu_pkg                ,
    output logic         o_ready                  ,

    output logic         o_accept_clean           ,
    output logic         o_space_ready            ,
    output logic         o_misalign_raw           ,
    output logic         o_pre_device             ,

    output logic [31:0]  o_pre_vaddr              ,
    output logic         o_pre_valid              ,
    output logic         o_pre_store              ,
    input  logic [31:0]  i_pre_paddr              ,
    input  logic         i_pre_xlate_done         ,
    input  logic         i_pre_xlate_ready        ,
    input  logic         i_pre_page_fault         ,
    input  logic         i_pre_pmp_fault          ,

    input  logic         i_backend_ready          ,
    output lsu_t         o_backend_pkg            ,
    output logic [31:0]  o_backend_paddr          ,
    output logic [31:0]  o_backend_paddr_hi       ,
    output logic [3:0]   o_forward_mask           ,
    output logic [31:0]  o_forward_data           ,
    output logic         o_reservation_cancel     ,

    output logic         o_drained                ,
    output logic         o_device_wait            ,
    output logic [31:0]  o_int_pending            ,
    output logic [31:0]  o_float_pending          ,

    output lsu_trap_t    o_trap_pkg
);

localparam int unsigned INDEX_WIDTH        = (LSQ_DEPTH <= 1) ? 1 : $clog2(LSQ_DEPTH) ;
localparam int unsigned COUNT_WIDTH        = $clog2(LSQ_DEPTH + 1)                    ;
localparam int unsigned STORE_COUNT_WIDTH  = $clog2(STORE_BUFFER_DEPTH + 1)           ;
localparam int unsigned BYPASS_COUNT_WIDTH = $clog2(LOAD_BYPASS_LIMIT + 1)            ;

typedef struct packed {
    lsu_t        pkg               ;
    logic [31:0] effective_addr    ;
    logic [31:0] word_addr         ;
    logic [31:0] phys_addr         ;
    logic [31:0] phys_addr_hi      ;
    logic [31:0] store_wdata       ;
    logic [3:0]  store_bmsk        ;
    logic        cacheable         ;
    logic        reservation_epoch ;
} lsq_entry_t ;

logic [31:0] pre_effective_addr     ;
logic [31:0] pre_word_addr          ;
logic [1:0]  pre_addr_offset        ;
logic [4:0]  pre_shift_bits         ;
logic [31:0] pre_store_word         ;
logic [31:0] pre_store_wdata        ;
logic [3:0]  pre_store_bmsk         ;
logic        pre_size_halfword      ;
logic        pre_size_word          ;
logic        pre_misalign           ;
logic        pre_page_fault         ;
logic        pre_pmp_fault          ;
logic        pre_xlate_fault        ;
logic [31:0] pre_phys_addr          ;
logic [31:0] pre_phys_addr_hi       ;
logic [31:0] pre_effective_addr_hi  ;
logic [31:0] pre_paddr_plus4        ;
logic        pre_double_check       ;
logic        double_check_wait      ;
logic        xlate_wait             ;
logic        pre_misalign_raw       ;
logic        hi_pending_q           ;
logic        hi_pending_set         ;
logic        hi_pending_clr         ;
logic [31:0] phys_lo_q              ;
logic [31:0] hi_pending_pc_q        ;
logic [31:0] hi_pending_vaddr_q     ;
logic [31:0] hi_pending_vaddr_hi_q  ;
logic        hi_pending_use         ;
logic        hi_address_match       ;
logic        pre_cacheable          ;
logic        reservation_epoch_q    ;
logic        reservation_kill_q     ;
logic        reservation_epoch_next ;
lsq_entry_t  incoming_entry         ;
logic [31:0] checked_paddr          ;
logic        checked_done           ;
logic        checked_ready          ;
logic        checked_page_fault     ;
logic        checked_pmp_fault      ;
logic        reported_page_fault    ;
logic        reported_pmp_fault     ;
logic [31:0] pre_request_addr       ;
logic        pre_request_valid      ;
logic        pre_request_store      ;

prim_adder_32bit u_pre_effective_addr_adder (
    .i_a     (i_lsu_pkg.base_addr   ),
    .i_b     (i_lsu_pkg.offset_addr ),
    .i_sub   (1'b0                  ),
    .o_sum   (pre_effective_addr    ),
    .o_cout  (                      )
);

assign pre_word_addr     = {pre_effective_addr[31:2], 2'b00}                                                                             ;
assign pre_addr_offset   = pre_effective_addr[1:0]                                                                                       ;
assign pre_shift_bits    = {pre_addr_offset, 3'b000}                                                                                     ;
assign pre_store_word    = 32'(i_lsu_pkg.store_data)                                                                                     ;
assign pre_store_wdata   = pre_store_word << pre_shift_bits                                                                              ;
assign pre_store_bmsk    = 4'(i_lsu_pkg.lsu_bytemask << pre_addr_offset)                                                                 ;
assign pre_size_halfword = (i_lsu_pkg.lsu_bytemask == 4'b0011)                                                                           ;
assign pre_size_word     = (i_lsu_pkg.lsu_bytemask == 4'b1111)                                                                           ;
assign pre_misalign      = (i_lsu_pkg.valid) & ((pre_size_halfword & pre_addr_offset[0]) | (pre_size_word & (pre_addr_offset != 2'b00))) ;

assign pre_request_addr = (hi_pending_q) ? hi_pending_vaddr_hi_q : pre_effective_addr ;
assign o_probe_vaddr    = pre_request_addr                                            ;

assign pre_request_valid = (i_xlate_req) & ~(pre_misalign_raw) & (~hi_pending_q | hi_pending_use)    ;
assign pre_request_store = (i_lsu_pkg.store_en) | (i_lsu_pkg.amo_en)                                 ;
assign pre_page_fault    = pre_request_valid & checked_page_fault                                    ;
assign pre_pmp_fault     = pre_request_valid & checked_pmp_fault & ~checked_page_fault               ;
assign pre_xlate_fault   = pre_page_fault | pre_pmp_fault | reported_page_fault | reported_pmp_fault ;

assign pre_double_check  = (i_xlate_req) & (i_lsu_pkg.lsu_double) ;
assign double_check_wait = (pre_double_check) & ~(hi_pending_use) ;

assign pre_misalign_raw = (pre_size_halfword & pre_addr_offset[0]        ) | (pre_size_word     & (pre_addr_offset != 2'b00)) ;
assign xlate_wait       = ~(pre_misalign_raw) & (~checked_ready | (hi_pending_q & ~hi_pending_use))                           ;

prim_adder_32bit u_pre_hi_vaddr_adder (
    .i_a     (pre_effective_addr    ),
    .i_b     (32'd4                 ),
    .i_sub   (1'b0                  ),
    .o_sum   (pre_effective_addr_hi ),
    .o_cout  (                      )
);

prim_adder_32bit u_pre_hi_paddr_adder (
    .i_a     (checked_paddr   ),
    .i_b     (32'd4           ),
    .i_sub   (1'b0            ),
    .o_sum   (pre_paddr_plus4 ),
    .o_cout  (                )
);

assign pre_phys_addr    = (hi_pending_q) ? phys_lo_q    : checked_paddr                                ;
assign pre_phys_addr_hi = (hi_pending_q) ? checked_paddr : pre_paddr_plus4                             ;
assign pre_cacheable    = ((pre_phys_addr & ~CACHE_ADDR_MASK) == (CACHE_BASE_ADDR & ~CACHE_ADDR_MASK)) ;

always_comb begin : incoming_entry_assembly
    incoming_entry.pkg               = i_lsu_pkg           ;
    incoming_entry.effective_addr    = pre_effective_addr  ;
    incoming_entry.word_addr         = pre_word_addr       ;
    incoming_entry.phys_addr         = pre_phys_addr       ;
    incoming_entry.phys_addr_hi      = pre_phys_addr_hi    ;
    incoming_entry.store_wdata       = pre_store_wdata     ;
    incoming_entry.store_bmsk        = pre_store_bmsk      ;
    incoming_entry.cacheable         = pre_cacheable       ;
    incoming_entry.reservation_epoch = reservation_epoch_q ;
end

assign reservation_epoch_next = reservation_epoch_q ^ (i_reservation_kill & ~reservation_kill_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : reservation_epoch_register
    if (!i_rstn) begin
        reservation_epoch_q <= 1'b0 ;
        reservation_kill_q  <= 1'b0 ;
    end
    else begin
        reservation_epoch_q <= reservation_epoch_next ;
        reservation_kill_q  <= i_reservation_kill     ;
    end
end

lsq_entry_t                    entry_q [LSQ_DEPTH] ;
lsq_entry_t                    entry_d [LSQ_DEPTH] ;
logic [LSQ_DEPTH -1:0]         queue_valid         ;
logic [LSQ_DEPTH -1:0]         ordinary_store      ;
logic [LSQ_DEPTH -1:0]         ordinary_load       ;
logic [COUNT_WIDTH -1:0]       count_q             ;
logic [COUNT_WIDTH -1:0]       count_d             ;
logic [STORE_COUNT_WIDTH -1:0] store_count_q       ;
logic [STORE_COUNT_WIDTH -1:0] store_count_d       ;
logic [INDEX_WIDTH -1:0]       selected_index      ;
logic [INDEX_WIDTH -1:0]       append_index        ;
logic                          selected_store      ;
logic                          input_accept        ;
logic                          direct_dispatch     ;
logic                          queued_dispatch     ;
logic                          stored_enqueue      ;
logic                          queue_full          ;
logic                          store_slots_full    ;
genvar                         entry_idx           ;
generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_entry_status
        assign queue_valid[entry_idx] = (count_q > COUNT_WIDTH'(entry_idx)) ;
        assign ordinary_store[entry_idx] = queue_valid[entry_idx] &
                                           entry_q[entry_idx].pkg.store_en &
                                           ~entry_q[entry_idx].pkg.amo_en &
                                           ~entry_q[entry_idx].pkg.lr_en &
                                           ~entry_q[entry_idx].pkg.sc_en &
                                           ~entry_q[entry_idx].pkg.lsu_double &
                                           entry_q[entry_idx].cacheable;
        assign ordinary_load[entry_idx] = queue_valid[entry_idx] &
                                          entry_q[entry_idx].pkg.load_en &
                                          ~entry_q[entry_idx].pkg.amo_en &
                                          ~entry_q[entry_idx].pkg.lr_en &
                                          ~entry_q[entry_idx].pkg.sc_en &
                                          ~entry_q[entry_idx].pkg.lsu_double &
                                          entry_q[entry_idx].cacheable;
    end
endgenerate

assign queue_full       = (count_q == COUNT_WIDTH'(LSQ_DEPTH))                      ;
assign store_slots_full = (store_count_q == STORE_COUNT_WIDTH'(STORE_BUFFER_DEPTH)) ;

logic [LSQ_DEPTH:0]    older_block_chain [LSQ_DEPTH]                ;
logic [3:0]            forward_mask_chain [LSQ_DEPTH][LSQ_DEPTH +1] ;
logic [31:0]           forward_data_chain [LSQ_DEPTH][LSQ_DEPTH +1] ;
logic [LSQ_DEPTH -1:0] bypass_candidate                             ;
logic [LSQ_DEPTH -1:0] bypass_selected                              ;
logic [LSQ_DEPTH:0]    bypass_seen                                  ;
logic                  any_bypass_candidate                         ;
genvar                 load_idx                                     ;
genvar                 older_idx                                    ;
generate
    for (load_idx = 0; load_idx < LSQ_DEPTH; load_idx++) begin : g_load_candidate
        assign older_block_chain[load_idx][0]  = 1'b0          ;
        assign forward_mask_chain[load_idx][0] = 4'b0000       ;
        assign forward_data_chain[load_idx][0] = 32'h0000_0000 ;

        for (older_idx = 0; older_idx < LSQ_DEPTH; older_idx++) begin : g_older_entry
            wire older_than_load = (older_idx < load_idx);

            wire same_word = (entry_q[older_idx].phys_addr[31:2] ==
                              entry_q[load_idx].phys_addr[31:2]);
            wire forward_match = older_than_load & ordinary_store[older_idx] & same_word ;
            wire order_block = older_than_load & queue_valid[older_idx] &
                               (~ordinary_store[older_idx] |
                                (~ENABLE_STORE_FORWARD & same_word));

            assign older_block_chain[load_idx][older_idx +1]  = older_block_chain[load_idx][older_idx]  | order_block                                          ;
            assign forward_mask_chain[load_idx][older_idx +1] = forward_mask_chain[load_idx][older_idx] | ({4{forward_match}} & entry_q[older_idx].store_bmsk) ;
            assign forward_data_chain[load_idx][older_idx +1][7: 0] = (forward_match & entry_q[older_idx].store_bmsk[0])
                                                                    ? entry_q[older_idx].store_wdata[7: 0]
                                                                    : forward_data_chain[load_idx][older_idx][7: 0] ;
            assign forward_data_chain[load_idx][older_idx +1][15: 8] = (forward_match & entry_q[older_idx].store_bmsk[1])
                                                                    ? entry_q[older_idx].store_wdata[15: 8]
                                                                    : forward_data_chain[load_idx][older_idx][15: 8] ;
            assign forward_data_chain[load_idx][older_idx +1][23:16] = (forward_match & entry_q[older_idx].store_bmsk[2])
                                                                    ? entry_q[older_idx].store_wdata[23:16]
                                                                    : forward_data_chain[load_idx][older_idx][23:16] ;
            assign forward_data_chain[load_idx][older_idx +1][31:24] = (forward_match & entry_q[older_idx].store_bmsk[3])
                                                                    ? entry_q[older_idx].store_wdata[31:24]
                                                                    : forward_data_chain[load_idx][older_idx][31:24] ;
        end

        if (load_idx == 0) begin : g_head_not_bypass
            assign bypass_candidate[load_idx] = 1'b0 ;
        end
        else begin : g_younger_load
            assign bypass_candidate[load_idx] = ENABLE_LOAD_BYPASS &
                                                ((load_idx == 1) | ENABLE_OOO_LOAD_ISSUE) &
                                                ordinary_load[load_idx] &
                                                ~older_block_chain[load_idx][load_idx];
        end
    end
endgenerate

assign any_bypass_candidate = |bypass_candidate ;

assign bypass_seen[0] = 1'b0 ;
generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_bypass_priority
        assign bypass_selected[entry_idx] = bypass_candidate[entry_idx] & ~bypass_seen[entry_idx] ;
        assign bypass_seen[entry_idx +1]  = bypass_seen[entry_idx] | bypass_candidate[entry_idx]  ;
    end
endgenerate

logic [BYPASS_COUNT_WIDTH -1:0] bypass_count_q                             ;
logic [BYPASS_COUNT_WIDTH -1:0] bypass_count_d                             ;
logic                           force_head                                 ;
logic [LSQ_DEPTH -1:0]          selected_onehot                            ;
logic [INDEX_WIDTH -1:0]        index_chain [LSQ_DEPTH +1]                 ;
lsq_entry_t                     entry_chain [LSQ_DEPTH +1]                 ;
logic [3:0]                     selected_forward_mask_chain [LSQ_DEPTH +1] ;
logic [31:0]                    selected_forward_data_chain [LSQ_DEPTH +1] ;

assign force_head = queue_full | (bypass_count_q == BYPASS_COUNT_WIDTH'(LOAD_BYPASS_LIMIT)) ;

generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_selected_onehot
        if (entry_idx == 0) begin : g_head
            assign selected_onehot[entry_idx] = queue_valid[entry_idx] & (~any_bypass_candidate | force_head) ;
        end
        else begin : g_bypass
            assign selected_onehot[entry_idx] = bypass_selected[entry_idx] & ~force_head ;
        end
    end
endgenerate

assign index_chain[0]                 = {INDEX_WIDTH{1'b0}} ;
assign entry_chain[0]                 = '0                  ;
assign selected_forward_mask_chain[0] = 4'b0000             ;
assign selected_forward_data_chain[0] = 32'h0000_0000       ;

generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_selected_mux
        assign index_chain[entry_idx +1]                 = (selected_onehot[entry_idx]) ? INDEX_WIDTH'(entry_idx) : index_chain[entry_idx]                                  ;
        assign entry_chain[entry_idx +1]                 = (selected_onehot[entry_idx]) ? entry_q[entry_idx] : entry_chain[entry_idx]                                       ;
        assign selected_forward_mask_chain[entry_idx +1] = (selected_onehot[entry_idx]) ? forward_mask_chain[entry_idx][LSQ_DEPTH] : selected_forward_mask_chain[entry_idx] ;
        assign selected_forward_data_chain[entry_idx +1] = (selected_onehot[entry_idx]) ? forward_data_chain[entry_idx][LSQ_DEPTH] : selected_forward_data_chain[entry_idx] ;
    end
endgenerate

assign selected_index = index_chain[LSQ_DEPTH]              ;
assign selected_store = entry_chain[LSQ_DEPTH].pkg.store_en ;

assign queued_dispatch = (i_backend_ready) & (count_q != COUNT_WIDTH'(0)) ;

assign o_ready = (~queue_full | queued_dispatch) &
                 (~i_lsu_pkg.store_en | ~store_slots_full |
                  (queued_dispatch & selected_store)) &
                 ~(double_check_wait) & ~(xlate_wait);

assign o_accept_clean = (o_ready) & ~(pre_misalign_raw) & (checked_done) & ~(pre_xlate_fault) & ~(double_check_wait) &
                        (pre_cacheable) ;

assign o_space_ready = (~queue_full | queued_dispatch) &
                       (~i_lsu_pkg.store_en | ~store_slots_full | (queued_dispatch & selected_store)) &
                       ~(hi_pending_q) ;

assign o_misalign_raw = (pre_misalign_raw) ;

assign input_accept = (i_lsu_pkg.valid) & (o_ready) & ~(i_trap_kill) & ~(pre_misalign) & (checked_done) & ~(pre_xlate_fault) & ~(double_check_wait) ;

assign hi_pending_set = (pre_request_valid) & (double_check_wait) & ~(pre_misalign) & ~(i_trap_kill) & (checked_done) & ~(pre_xlate_fault) ;

assign hi_address_match = (pre_effective_addr == hi_pending_vaddr_q) ;

assign hi_pending_use = hi_pending_q & ~i_check_invalidate & (i_lsu_pkg.pc == hi_pending_pc_q) &
                        (hi_address_match);

assign hi_pending_clr = (hi_pending_q) & ((input_accept) | (i_trap_kill) |
                                          (i_check_invalidate) |
                                          ~(i_xlate_req) |
                                          (i_lsu_pkg.pc       != hi_pending_pc_q   ) |
                                          ~hi_address_match);

prim_register_clr #(.WIDTH(1)) u_hi_pending_reg (
    .i_clk    (i_clk          ),
    .i_rstn   (i_rstn         ),
    .i_en     (hi_pending_set ),
    .i_clear  (hi_pending_clr ),
    .i_d      (1'b1           ),
    .o_q      (hi_pending_q   )
);

prim_register #(.WIDTH(32)) u_phys_lo_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (hi_pending_set ),
    .i_d     (checked_paddr  ),
    .o_q     (phys_lo_q      )
);

prim_register #(.WIDTH(32)) u_hi_pending_vaddr_reg (
    .i_clk   (i_clk              ),
    .i_rstn  (i_rstn             ),
    .i_en    (hi_pending_set     ),
    .i_d     (pre_effective_addr ),
    .o_q     (hi_pending_vaddr_q )
);

prim_register #(.WIDTH(32)) u_hi_pending_pc_reg (
    .i_clk   (i_clk           ),
    .i_rstn  (i_rstn          ),
    .i_en    (hi_pending_set  ),
    .i_d     (i_lsu_pkg.pc    ),
    .o_q     (hi_pending_pc_q )
);

prim_register #(.WIDTH(32)) u_hi_pending_vaddr_hi_reg (
    .i_clk   (i_clk                 ),
    .i_rstn  (i_rstn                ),
    .i_en    (hi_pending_set        ),
    .i_d     (pre_effective_addr_hi ),
    .o_q     (hi_pending_vaddr_hi_q )
);

assign direct_dispatch = (input_accept) & (i_backend_ready) & (count_q == COUNT_WIDTH'(0)) ;
assign stored_enqueue  = (input_accept) & ~(direct_dispatch)                               ;

assign o_pre_vaddr = pre_request_addr  ;
assign o_pre_valid = pre_request_valid ;
assign o_pre_store = pre_request_store ;

typedef struct packed {
    logic        valid      ;
    logic [31:0] pc         ;
    logic [31:0] vaddr      ;
    logic        store      ;
    logic        page_fault ;
    logic        pmp_fault  ;
} fault_t ;
fault_t fault_q     ;
fault_t fault_d     ;
logic   fault_match ;
logic   fault_wait  ;

assign fault_match = fault_q.valid & ~i_check_invalidate &
                     (fault_q.pc == i_lsu_pkg.pc) &
                     (fault_q.vaddr == o_pre_vaddr) &
                     (fault_q.store == o_pre_store) ;
assign fault_wait          = i_pre_xlate_done & (i_pre_page_fault | i_pre_pmp_fault) & ~fault_match ;
assign reported_page_fault = o_pre_valid & fault_match & fault_q.page_fault                         ;
assign reported_pmp_fault  = o_pre_valid & fault_match & fault_q.pmp_fault & ~fault_q.page_fault    ;

always_comb begin : fault_record_next
    fault_d = fault_q ;
    if (i_trap_kill | i_reservation_kill | i_check_invalidate |
        ~o_pre_valid | input_accept | hi_pending_set) begin
        fault_d = '0 ;
    end
    else if (o_pre_valid & fault_wait) begin
        fault_d.valid      = 1'b1             ;
        fault_d.pc         = i_lsu_pkg.pc     ;
        fault_d.vaddr      = o_pre_vaddr      ;
        fault_d.store      = o_pre_store      ;
        fault_d.page_fault = i_pre_page_fault ;
        fault_d.pmp_fault  = i_pre_pmp_fault  ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : fault_record_register
    if      (!i_rstn) fault_q <= '0      ;
    else              fault_q <= fault_d ;
end

assign checked_paddr      = i_pre_paddr                     ;
assign checked_done       = i_pre_xlate_done                ;
assign checked_ready      = i_pre_xlate_ready & ~fault_wait ;
assign checked_page_fault = i_pre_page_fault                ;
assign checked_pmp_fault  = i_pre_pmp_fault                 ;

always_comb begin : backend_package_selection
    if      (count_q == COUNT_WIDTH'(0)) o_backend_pkg = i_lsu_pkg                  ;
    else                                 o_backend_pkg = entry_chain[LSQ_DEPTH].pkg ;

    o_backend_pkg.valid = direct_dispatch | queued_dispatch ;
end

always_comb begin : backend_physical_address_selection
    if      (count_q == COUNT_WIDTH'(0)) o_backend_paddr = pre_phys_addr                    ;
    else                                 o_backend_paddr = entry_chain[LSQ_DEPTH].phys_addr ;
    if      (count_q == COUNT_WIDTH'(0)) o_backend_paddr_hi = pre_phys_addr_hi                    ;
    else                                 o_backend_paddr_hi = entry_chain[LSQ_DEPTH].phys_addr_hi ;
end

always_comb begin : forwarding_selection
    if (queued_dispatch) begin
        o_forward_mask = selected_forward_mask_chain[LSQ_DEPTH] ;
        o_forward_data = selected_forward_data_chain[LSQ_DEPTH] ;
    end
    else begin
        o_forward_mask = 4'b0000       ;
        o_forward_data = 32'h0000_0000 ;
    end
end

assign o_reservation_cancel = queued_dispatch & (entry_chain[LSQ_DEPTH].reservation_epoch != reservation_epoch_next) ;

always_comb begin : count_next
    count_d = count_q ;
    if      (stored_enqueue & ~queued_dispatch ) count_d = count_q + COUNT_WIDTH'(1) ;
    else if (~stored_enqueue &  queued_dispatch) count_d = count_q - COUNT_WIDTH'(1) ;
end

always_comb begin : store_count_next
    store_count_d = store_count_q ;
    if      ( stored_enqueue & i_lsu_pkg.store_en &
             ~(queued_dispatch & selected_store))
        store_count_d = store_count_q + STORE_COUNT_WIDTH'(1) ;
    else if (~(stored_enqueue & i_lsu_pkg.store_en) &
              queued_dispatch & selected_store)
        store_count_d = store_count_q - STORE_COUNT_WIDTH'(1) ;
end

assign append_index = (queued_dispatch) ? INDEX_WIDTH'(count_q - COUNT_WIDTH'(1)) : INDEX_WIDTH'(count_q) ;

generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_queue_payload
        logic entry_move   ;
        logic entry_append ;
        logic entry_write  ;

        assign entry_append = stored_enqueue & (append_index == INDEX_WIDTH'(entry_idx)) ;

        if (entry_idx < (LSQ_DEPTH - 1)) begin : g_movable
            assign entry_move = queued_dispatch & (selected_index <= INDEX_WIDTH'(entry_idx)) & (count_q > COUNT_WIDTH'(entry_idx + 1)) ;

            always_comb begin : entry_next
                if      (entry_append) entry_d[entry_idx] = incoming_entry        ;
                else if (entry_move  ) entry_d[entry_idx] = entry_q[entry_idx +1] ;
                else                   entry_d[entry_idx] = entry_q[entry_idx]    ;
            end
        end
        else begin : g_last
            assign entry_move = 1'b0 ;

            always_comb begin : entry_next
                if      (entry_append) entry_d[entry_idx] = incoming_entry     ;
                else                   entry_d[entry_idx] = entry_q[entry_idx] ;
            end
        end

        assign entry_write = entry_append | entry_move ;

        always_ff @(posedge i_clk) begin : entry_payload_register
            if      (entry_write) entry_q[entry_idx] <= entry_d[entry_idx] ;
        end
    end
endgenerate

always_ff @(posedge i_clk, negedge i_rstn) begin : queue_count_register
    if      (!i_rstn) count_q <= {COUNT_WIDTH{1'b0}} ;
    else              count_q <= count_d             ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : store_count_register
    if      (!i_rstn) store_count_q <= {STORE_COUNT_WIDTH{1'b0}} ;
    else              store_count_q <= store_count_d             ;
end

always_comb begin : bypass_count_next
    bypass_count_d = bypass_count_q ;
    if (queued_dispatch) begin
        if (selected_index != INDEX_WIDTH'(0)) begin
            if (bypass_count_q != BYPASS_COUNT_WIDTH'(LOAD_BYPASS_LIMIT))
                bypass_count_d = bypass_count_q + BYPASS_COUNT_WIDTH'(1) ;
        end
        else begin
            bypass_count_d = {BYPASS_COUNT_WIDTH{1'b0}} ;
        end
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bypass_count_register
    if      (!i_rstn) bypass_count_q <= {BYPASS_COUNT_WIDTH{1'b0}} ;
    else              bypass_count_q <= bypass_count_d             ;
end

logic [31:0] int_pending_chain [LSQ_DEPTH +1]   ;
logic [31:0] float_pending_chain [LSQ_DEPTH +1] ;

assign int_pending_chain[0]   = 32'h0000_0000 ;
assign float_pending_chain[0] = 32'h0000_0000 ;

generate
    for (entry_idx = 0; entry_idx < LSQ_DEPTH; entry_idx++) begin : g_pending_bitmap
        wire pending_write = queue_valid[entry_idx] & entry_q[entry_idx].pkg.rd_wren;
        wire pending_integer = pending_write & ~entry_q[entry_idx].pkg.rd_is_float &
                               (entry_q[entry_idx].pkg.rd_addr != 5'b00000);
        wire pending_float = pending_write & entry_q[entry_idx].pkg.rd_is_float;
        assign int_pending_chain[entry_idx +1]   = int_pending_chain[entry_idx] | ({32{pending_integer}} & (32'h0000_0001 << entry_q[entry_idx].pkg.rd_addr)) ;
        assign float_pending_chain[entry_idx +1] = float_pending_chain[entry_idx] | ({32{pending_float}} & (32'h0000_0001 << entry_q[entry_idx].pkg.rd_addr)) ;
    end
endgenerate

assign o_int_pending   = int_pending_chain[LSQ_DEPTH]                     ;
assign o_float_pending = float_pending_chain[LSQ_DEPTH]                   ;
assign o_drained       = (count_q == COUNT_WIDTH'(0)) & (i_backend_ready) ;

logic device_accept ;
logic device_wait_d ;
logic device_wait_q ;

assign device_accept = (input_accept) & ~(pre_cacheable) ;
assign device_wait_d = (device_accept) | ((device_wait_q) & ~(o_drained))         ;

prim_register #(.WIDTH(1)) u_device_wait_reg (
    .i_clk  (i_clk), .i_rstn(i_rstn), .i_en(1'b1),
    .i_d    (device_wait_d), .o_q(device_wait_q)
);

assign o_device_wait = (device_wait_q)                                                  ;
assign o_pre_device  = (pre_request_valid) & ~(pre_cacheable) ;

assign o_trap_pkg.pc = i_lsu_pkg.pc ;

assign o_trap_pkg.addr           = pre_request_addr                                       ;
assign o_trap_pkg.load_misalign  = pre_misalign & i_lsu_pkg.load_en & ~i_lsu_pkg.amo_en   ;
assign o_trap_pkg.store_misalign = pre_misalign & (i_lsu_pkg.store_en | i_lsu_pkg.amo_en) ;

assign o_trap_pkg.load_page_fault  = reported_page_fault & i_lsu_pkg.load_en & ~i_lsu_pkg.amo_en   ;
assign o_trap_pkg.store_page_fault = reported_page_fault & (i_lsu_pkg.store_en | i_lsu_pkg.amo_en) ;
assign o_trap_pkg.load_pmp_fault   = reported_pmp_fault  & i_lsu_pkg.load_en & ~i_lsu_pkg.amo_en   ;
assign o_trap_pkg.store_pmp_fault  = reported_pmp_fault  & (i_lsu_pkg.store_en | i_lsu_pkg.amo_en) ;
assign o_trap_pkg.req_pc           = 32'h0000_0000                                                 ;
assign o_trap_pkg.req_addr         = 32'h0000_0000                                                 ;
assign o_trap_pkg.req_load         = 1'b0                                                          ;
assign o_trap_pkg.req_store        = 1'b0                                                          ;
assign o_trap_pkg.accept           = (input_accept)                                                ;
assign o_trap_pkg.accept_load      = (i_lsu_pkg.load_en) | (i_lsu_pkg.lr_en) | (i_lsu_pkg.amo_en)  ;
assign o_trap_pkg.accept_store     = (i_lsu_pkg.store_en) | (i_lsu_pkg.sc_en) | (i_lsu_pkg.amo_en) ;

`ifndef SYNTHESIS
`ifdef SIM
    a_issued_access_is_admitted_or_refused_with_cause: assert property (@(posedge i_clk) disable iff (!i_rstn)
        ((i_lsu_pkg.valid) && (o_ready)) |-> ((input_accept) || (i_trap_kill) || (pre_misalign) || (pre_xlate_fault)))
      else $error("load_store_queue: an access was issued (ready) but neither admitted nor refused with a cause, pc=%08h", i_lsu_pkg.pc);

    property queue_count_in_range ;
        @(posedge i_clk) disable iff (!i_rstn)
        count_q <= COUNT_WIDTH'(LSQ_DEPTH) ;
    endproperty
    assert property (queue_count_in_range)
        else $error("load_store_queue: occupancy exceeded LSQ_DEPTH");

    property store_count_in_range ;
        @(posedge i_clk) disable iff (!i_rstn)
        store_count_q <= STORE_COUNT_WIDTH'(STORE_BUFFER_DEPTH) ;
    endproperty
    assert property (store_count_in_range)
        else $error("load_store_queue: Store occupancy exceeded STORE_BUFFER_DEPTH");

    property misaligned_never_dispatched ;
        @(posedge i_clk) disable iff (!i_rstn)
        pre_misalign |-> !direct_dispatch;
    endproperty
    assert property (misaligned_never_dispatched)
        else $error("load_store_queue: a misaligned operation reached the LSU backend");

    property serial_operation_issues_at_head ;
        @(posedge i_clk) disable iff (!i_rstn)
        queued_dispatch & (entry_chain[LSQ_DEPTH].pkg.amo_en |
                           entry_chain[LSQ_DEPTH].pkg.lr_en |
                           entry_chain[LSQ_DEPTH].pkg.sc_en |
                           entry_chain[LSQ_DEPTH].pkg.lsu_double |
                           ~entry_chain[LSQ_DEPTH].cacheable)
        |-> (selected_index == INDEX_WIDTH'(0));
    endproperty
    assert property (serial_operation_issues_at_head)
        else $error("load_store_queue: an ordered access bypassed an older entry");

`endif
`endif

`ifdef SIM
    logic [COUNT_WIDTH -1:0]       db_lsq_count       ;
    logic [STORE_COUNT_WIDTH -1:0] db_store_count     ;
    logic [INDEX_WIDTH -1:0]       db_selected_index  ;
    logic                          db_direct_dispatch ;
    logic                          db_queued_dispatch ;

    assign db_lsq_count       = count_q         ;
    assign db_store_count     = store_count_q   ;
    assign db_selected_index  = selected_index  ;
    assign db_direct_dispatch = direct_dispatch ;
    assign db_queued_dispatch = queued_dispatch ;
`endif

endmodule
