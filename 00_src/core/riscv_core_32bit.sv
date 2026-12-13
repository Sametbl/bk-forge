/*
 * Filename    : riscv_core_32bit.sv
 * Module Name : riscv_core_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : RV32IMAFC_Zicsr_Zifencei core, Machine mode only.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import riscv_csr_pkg::*;

module riscv_core_32bit
#(
    parameter logic [31:0] HART_ID               = 32'h0000_0000       ,
    parameter logic [31:0] BOOT_ADDR             = `SOC_RESET_VECTOR   ,
    parameter int unsigned LSQ_DEPTH             = 4                   ,
    parameter int unsigned STORE_BUFFER_DEPTH    = 4                   ,
    parameter bit          ENABLE_LOAD_BYPASS    = 1'b1                ,
    parameter bit          ENABLE_STORE_FORWARD  = 1'b1                ,
    parameter bit          ENABLE_OOO_LOAD_ISSUE = 1'b1                ,
    parameter int unsigned LOAD_BYPASS_LIMIT     = 4                   ,
    parameter bit          ENABLE_LSU_REQ_BYPASS = 1'b1                ,
    parameter int unsigned WB_MAX_SHORT_BYPASS   = 8                   ,
    parameter bit          ENABLE_GSHARE         = 1'b0                ,
    parameter int unsigned GSHARE_HISTORY_BITS   = 4                   ,
    parameter logic [31:0] LSU_CACHE_BASE_ADDR   = `SOC_DMEM_BASE_ADDR ,
    parameter logic [31:0] LSU_CACHE_ADDR_MASK   = `SOC_DMEM_ADDR_MASK
)(

    input  logic                        i_clk                    ,
    input  logic                        i_rstn                   ,

    input  logic                        i_mtip                   ,
    input  logic                        i_msip                   ,
    input  logic                        i_meip                   ,
    input  logic [63:0]                 i_mtime                  ,

    input  logic                        i_imem_access_fault      ,
    input  logic                        i_load_access_fault      ,
    input  logic                        i_store_access_fault     ,

    input  logic                        i_debug_haltreq          ,
    input  logic                        i_debug_resethaltreq     ,
    input  logic                        i_debug_resumereq        ,
    input  logic                        i_debug_clear_resumeack  ,
    input  logic                        i_debug_exec_req         ,
    input  debug_pkg::debug_progbuf_t   i_debug_program_buffer   ,

    output logic                        o_debug_exec_done        ,
    output logic                        o_debug_exec_error       ,

    output logic                        o_debug_halted           ,
    output logic                        o_debug_running          ,
    output logic                        o_debug_resumeack        ,
    output logic [31:0]                 o_debug_dpc              ,
    output logic [2:0]                  o_debug_cause            ,
    output logic [1:0]                  o_debug_prv              ,

    input  logic [4:0]                  i_debug_gpr_addr         ,
    input  logic                        i_debug_gpr_wren         ,
    input  logic [31:0]                 i_debug_gpr_wdata        ,
    output logic [31:0]                 o_debug_gpr_rdata        ,

    input  logic [11:0]                 i_debug_csr_addr         ,
    input  logic                        i_debug_csr_wren         ,
    input  logic [31:0]                 i_debug_csr_wdata        ,
    output logic                        o_debug_csr_valid        ,
    output logic [31:0]                 o_debug_csr_rdata        ,

    input  logic [4:0]                  i_debug_fpr_addr         ,
    input  logic                        i_debug_fpr_wren         ,
    input  logic [63:0]                 i_debug_fpr_wdata        ,
    output logic [63:0]                 o_debug_fpr_rdata        ,

    output logic                        o_fence_i_taken          ,

    output logic                        o_sfence_vma_taken       ,

    output logic [31:0]                 o_lsu_probe_addr         ,
    input  logic                        i_lsu_probe_denied       ,
    input  logic                        i_imem_probe_denied      ,
    input  logic                        i_cache_maint_busy       ,

    output logic [31:0]                 o_imem_addr              ,
    output logic [3:0]                  o_imem_bmsk              ,
    output logic                        o_imem_valid             ,
    output logic                        o_imem_ready             ,

    input  logic [31:0]                 i_imem_data              ,
    input  logic                        i_imem_valid             ,
    input  logic                        i_imem_ready             ,

    output logic [31:0]                 o_lsu_addr               ,
    output logic [31:0]                 o_lsu_wdata              ,
    output logic [3:0]                  o_lsu_bmsk               ,
    output logic                        o_lsu_wren               ,
    output logic                        o_lsu_amo_en             ,
    output logic [3:0]                  o_lsu_amo_op             ,
    output logic                        o_lsu_valid              ,
    output logic                        o_lsu_ready              ,

    input  logic [31:0]                 i_dmem_rdata             ,
    input  logic                        i_dmem_valid             ,
    input  logic                        i_dmem_ready             ,

    input  logic [PMU_SOC_EVT_NUM -1:0] i_pmu_soc_events
);

logic fet_stage_stall ;
logic dcd_stage_stall ;
logic stall_by_hazard ;

logic    dcd_stage_flush ;
logic    branch_miss     ;
branch_t bru_prd_pkg     ;
alu_t    dcd_alu_pkg     ;
bru_t    dcd_bru_pkg     ;
lsu_t    dcd_lsu_pkg     ;
mul_t    dcd_mul_pkg     ;
div_t    dcd_div_pkg     ;
fpu_t    dcd_fpu_pkg     ;
zicsr_t  dcd_csr_pkg     ;
hazard_t dcd_hazard_pkg  ;

pipe_t alu_wb_pkg_d            ;
pipe_t bru_wb_pkg_d            ;
pipe_t lsu_wb_pkg_d            ;
pipe_t mul_wb_pkg_d            ;
pipe_t div_wb_pkg_d            ;
pipe_t fpu_wb_pkg_d            ;
pipe_t csr_wb_pkg_d            ;
pipe_t alu_wb_pkg_q ;
pipe_t bru_wb_pkg_q ;
pipe_t lsu_wb_pkg_q ;
pipe_t mul_wb_pkg_q ;
pipe_t div_wb_pkg_q ;
pipe_t fpu_wb_pkg_q ;
pipe_t csr_wb_pkg_q ;
pipe_t wb_rf_pkg    ;
logic  wb_fpu_ack   ;
logic  wb_starve    ;
logic  wb_lsu_ready ;
logic  wb_mul_ready ;
logic  wb_div_ready ;

logic        lsu_idle          ;
logic        lsu_drained       ;
logic        lsu_device_wait   ;
logic [31:0] lsu_int_pending   ;
logic [31:0] lsu_float_pending ;
logic        mul_idle          ;
logic        mul_empty         ;
logic [31:0] mul_int_pending   ;
logic        div_idle          ;

amo_op_e lsu_amo_op ;

logic        fence_i_taken ;
logic        refetch_taken ;
logic        pmp_csr_addr_hit   ;
logic        pmp_csr_writes     ;
logic        pmp_csr_issue      ;
logic        pmp_csr_hold_q     ;
logic        fetch_hold_request ;
logic        predict_fix_taken ;
logic [31:0] refetch_step      ;
logic [31:0] refetch_pc    ;

dcd_trap_t   dcd_trap_pkg        ;
lsu_trap_t   lsu_trap_pkg        ;
lsu_trap_t   scalar_lsu_trap_pkg ;
logic        imem_fault_pend     ;
logic        imem_fault_take_pend;
logic [31:0] imem_fault_pc       ;
logic [31:0] imem_fault_epc      ;
logic        trap_taken          ;
logic [31:0] trap_cause          ;
logic [31:0] trap_value          ;
logic [31:0] trap_epc            ;
logic        trap_interrupt      ;
logic [4:0]  trap_code           ;
logic [31:0] trap_vector         ;
logic [31:0] trap_pc             ;
logic        mret_taken          ;
logic [31:0] mret_pc             ;
logic        sret_taken          ;
logic [31:0] sret_pc             ;
logic        xret_taken          ;
logic [31:0] xret_pc             ;
logic        trap_kill           ;
logic        trap_flush          ;

priviledge_t curr_priv     ;
logic [31:0] mstatus       ;
logic        mstatus_mie   ;
logic [1:0]  mstatus_fs    ;
csr_mcounteren_t mcounteren      ;
logic            csr_wren_active ;

logic        debug_decode_stop        ;
logic        debug_fetch_stop         ;
logic        debug_reservation_kill   ;
logic        debug_resume_redirect    ;
logic [31:0] debug_resume_pc          ;
logic        debug_core_quiescent     ;
logic [31:0] debug_next_pc            ;
logic        debug_next_pc_valid      ;
logic        debug_fetch_idle         ;
logic        debug_control_csr_select ;
logic [11:0] debug_hdc_csr_addr       ;
logic        debug_hdc_csr_wren       ;
logic [31:0] debug_hdc_csr_wdata      ;
logic [11:0] exec_csr_addr            ;
logic [31:0] exec_csr_wdata           ;
logic [31:0] debug_control_csr_rdata  ;
logic        debug_arch_csr_valid     ;
logic [31:0] debug_arch_csr_rdata     ;
logic        debug_ebreak_enabled     ;
logic        debug_ebreak_request     ;
logic        debug_ebreak_taken       ;
logic        debug_exec_active        ;
logic        debug_exec_ebreak        ;
logic        debug_exec_exception     ;
logic        debug_dret_taken         ;
logic        debug_trigger_hit        ;
logic        trap_async_take          ;
logic        debug_step_enabled       ;
logic        debug_issue_kill         ;
logic        debug_progbuf_select     ;
logic        debug_progbuf_req_ready  ;
logic [31:0] debug_progbuf_rsp_data   ;
logic        debug_progbuf_rsp_valid  ;
logic        debug_progbuf_rsp_ready  ;
logic [31:0] fetch_imem_data          ;
logic        fetch_imem_valid         ;
logic        fetch_imem_ready         ;
logic        fetch_imem_issued        ;

logic [riscv_csr_pkg::PMP_NUM_ENTRY -1:0][7:0]  pmpcfg        ;
logic [riscv_csr_pkg::PMP_NUM_ENTRY -1:0][31:0] pmpaddr       ;
csr_mstatus_t                                   mstatus_bits  ;
csr_mie_t                                       mie           ;
csr_mip_t                                       mip           ;
logic [31:0]                                    mepc          ;
logic [2:0]                                     frm           ;

assign mstatus_bits = csr_mstatus_t'(mstatus) ;

assign debug_control_csr_select = (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DCSR     ) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DPC      ) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DSCRATCH0) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DSCRATCH1) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_TSELECT  ) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_TDATA1   ) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_TDATA2   ) |
                                  (i_debug_csr_addr == debug_pkg::DEBUG_CSR_TINFO    ) ;
assign debug_hdc_csr_addr  = (debug_exec_active) ? exec_csr_addr   : i_debug_csr_addr                                   ;
assign debug_hdc_csr_wren  = (debug_exec_active) ? csr_wren_active : (i_debug_csr_wren & debug_control_csr_select)     ;
assign debug_hdc_csr_wdata = (debug_exec_active) ? exec_csr_wdata  : i_debug_csr_wdata                                  ;
assign o_debug_csr_valid = (debug_control_csr_select) | (debug_arch_csr_valid)                         ;
assign o_debug_csr_rdata = (debug_control_csr_select) ? debug_control_csr_rdata : debug_arch_csr_rdata ;

csr_access_check u_debug_csr_address_check (
    .i_csr_addr    (i_debug_csr_addr ),
    .i_csr_op      (6'b000000        ),
    .i_rs1_addr    (5'b00000         ),
    .i_uimm        (5'b00000         ),
    .i_zicsr_en    (1'b0             ),
    .i_debug_mode  (1'b0             ),
    .i_curr_priv   (MACHINE          ),
    .i_mstatus_fs  (mstatus_fs       ),
    .i_mcounteren      ('1                   ),
    .o_addr_valid      (debug_arch_csr_valid ),
    .o_illegal_access  (                     )
);

assign xret_taken = (mret_taken) | (sret_taken) ;

always_comb begin : xret_return_pc_selection
    if      (sret_taken) xret_pc = sret_pc ;
    else                 xret_pc = mret_pc ;
end

logic dcd_instr_retired ;
logic instr_retired     ;

logic [4:0]       flt_rs1_addr ;
logic [4:0]       flt_rs2_addr ;
logic [4:0]       flt_rs3_addr ;
logic [FLEN -1:0] frs1_data    ;
logic [FLEN -1:0] frs2_data    ;
logic [FLEN -1:0] frs3_data    ;
logic [FLEN -1:0] debug_fpr_rdata ;
assign o_debug_fpr_rdata = 64'(debug_fpr_rdata) ;
logic             fpu_stall    ;
logic             fpu_busy     ;
logic             fpu_inflight ;
logic             flw_inflight ;
logic             csr_inflight ;

logic       fs_dirty     ;
logic       fpu_fs_dirty ;
logic       fflags_valid ;
logic [4:0] fflags_set   ;

logic       int_fflags_valid ;
logic [4:0] int_fflags_set   ;
logic       fpu_fflags_valid ;
logic [4:0] fpu_fflags_set   ;

assign int_fflags_valid = (wb_rf_pkg.valid) & (wb_rf_pkg.rd_wren) & (wb_rf_pkg.is_fp)                         ;
assign int_fflags_set   = (wb_rf_pkg.fflags)                                                                  ;
assign fflags_valid     = (fpu_fflags_valid) | (int_fflags_valid)                                             ;
assign fflags_set       = ({5{fpu_fflags_valid}} & fpu_fflags_set) | ({5{int_fflags_valid}} & int_fflags_set) ;
assign fs_dirty         = (fpu_fs_dirty) | (i_debug_fpr_wren & o_debug_halted & (~debug_exec_active))
                          ;

assign flw_inflight = (|lsu_float_pending) |
                      (lsu_wb_pkg_d.valid & lsu_wb_pkg_d.rd_wren & lsu_wb_pkg_d.rd_is_float) |
                      (lsu_wb_pkg_q.valid & lsu_wb_pkg_q.rd_wren & lsu_wb_pkg_q.rd_is_float) |
                      (wb_rf_pkg.valid    & wb_rf_pkg.rd_wren    & wb_rf_pkg.rd_is_float   ) ;

assign fpu_inflight = (fpu_busy) | (fpu_wb_pkg_q.rd_wren & fpu_wb_pkg_q.valid) | (flw_inflight) ;

assign csr_inflight = (csr_wb_pkg_d.valid) ;

logic [1:0]   dcd_fetch_req     ;
logic [31:0]  instr             ;
fetch_t [1:0] fetch_dcd_pkg     ;
logic [1:0]   fetch_dcd_valid   ;
logic [3:0]   fetch_queue_cnt   ;
logic         fetch_queue_full  ;
logic         fetch_queue_empty ;

assign fet_stage_stall = (stall_by_hazard)                       ;
assign dcd_stage_stall = (stall_by_hazard) | (debug_decode_stop) ;

assign dcd_stage_flush = (branch_miss) ;

logic                         pmu_commit_ok ;
logic                         pmu_freeze    ;
logic                         pmu_lsu_amo   ;
logic [PMU_EVT_NUM -1:0][1:0] pmu_events    ;

assign debug_exec_ebreak    = (dcd_trap_pkg.issue) & (dcd_trap_pkg.ebreak) & (debug_exec_active)                             ;
assign debug_ebreak_request = (dcd_trap_pkg.issue  ) & (dcd_trap_pkg.ebreak) & (debug_ebreak_enabled) & (~debug_exec_active) ;
assign debug_ebreak_taken   = (debug_ebreak_request) & (~trap_taken)                                                         ;
assign debug_dret_taken     = (dcd_trap_pkg.issue  ) & (dcd_trap_pkg.dret) & (debug_exec_active   ) & (~trap_kill)           ;
assign debug_issue_kill     = (trap_kill) | (debug_trigger_hit) | (debug_exec_ebreak  ) | (debug_dret_taken)                 ;
assign instr_retired        = ((dcd_instr_retired) & (~trap_kill) & (~debug_ebreak_taken) &
                               (~debug_trigger_hit) & (~debug_exec_active))
                              ;

assign pmu_commit_ok = (~trap_kill) & (~debug_ebreak_taken) & (~debug_trigger_hit) & (~debug_exec_active) ;
assign pmu_lsu_amo   = (dcd_lsu_pkg.amo_en) | (dcd_lsu_pkg.lr_en) | (dcd_lsu_pkg.sc_en)                   ;

always_comb begin : pmu_event_assignment
    pmu_events                        = '0                                                                                       ;
    pmu_events[PMU_EVT_CYCLE        ] = 2'd1                                                                                     ;
    pmu_events[PMU_EVT_INSTRET      ] = {1'b0, instr_retired}                                                                    ;
    pmu_events[PMU_EVT_ALU          ] = {1'b0, (dcd_alu_pkg.valid) & (pmu_commit_ok)}                                            ;
    pmu_events[PMU_EVT_LOAD         ] = {1'b0, (dcd_lsu_pkg.valid) & (dcd_lsu_pkg.load_en ) & (~pmu_lsu_amo) & (pmu_commit_ok)}  ;
    pmu_events[PMU_EVT_STORE        ] = {1'b0, (dcd_lsu_pkg.valid) & (dcd_lsu_pkg.store_en) & (~pmu_lsu_amo) & (pmu_commit_ok)}  ;
    pmu_events[PMU_EVT_ATOMIC       ] = {1'b0, (dcd_lsu_pkg.valid) & (pmu_lsu_amo) & (pmu_commit_ok)}                            ;
    pmu_events[PMU_EVT_BRANCH       ] = {1'b0, (dcd_bru_pkg.valid) & ( dcd_bru_pkg.is_cond) & (pmu_commit_ok)}                   ;
    pmu_events[PMU_EVT_JUMP         ] = {1'b0, (dcd_bru_pkg.valid) & (~dcd_bru_pkg.is_cond) & (pmu_commit_ok)}                   ;
    pmu_events[PMU_EVT_MISPREDICT   ] = {1'b0, branch_miss}                                                                      ;
    pmu_events[PMU_EVT_MUL          ] = {1'b0, (dcd_mul_pkg.valid) & (pmu_commit_ok)}                                            ;
    pmu_events[PMU_EVT_DIV          ] = {1'b0, (dcd_div_pkg.valid) & (pmu_commit_ok)}                                            ;
    pmu_events[PMU_EVT_FPU          ] = {1'b0, (dcd_fpu_pkg.valid) & (pmu_commit_ok)}                                            ;
    pmu_events[PMU_EVT_CSR          ] = {1'b0, (dcd_csr_pkg.valid) & (|dcd_csr_pkg.csr_op) & (pmu_commit_ok)}                    ;
    pmu_events[PMU_EVT_EXCEPTION    ] = {1'b0, (trap_taken) & (~trap_interrupt)}                                                 ;
    pmu_events[PMU_EVT_INTERRUPT    ] = {1'b0, (trap_taken) & ( trap_interrupt)}                                                 ;
    pmu_events[PMU_EVT_FETCH_EMPTY  ] = {1'b0, (~dcd_trap_pkg.instr_avail) & (o_debug_running)}                                  ;
    pmu_events[PMU_EVT_ISSUE_STALL  ] = {1'b0, (dcd_trap_pkg.instr_avail) & (~dcd_trap_pkg.issue) & (~dcd_stage_flush) &
                                               (o_debug_running)}                                                                ;
    pmu_events[PMU_EVT_ICACHE_MISS  ] = {1'b0, i_pmu_soc_events[0]}                                                              ;
    pmu_events[PMU_EVT_DCACHE_MISS  ] = {1'b0, i_pmu_soc_events[1]}                                                              ;
    pmu_events[PMU_EVT_DCACHE_WB    ] = {1'b0, i_pmu_soc_events[2]}                                                              ;
    pmu_events[PMU_EVT_DMEM_UNCACHED] = {1'b0, i_pmu_soc_events[3]}                                                              ;
    pmu_events[PMU_EVT_IMEM_REQ     ] = {1'b0, (o_imem_valid) & (i_imem_ready)}                                                  ;
    pmu_events[PMU_EVT_DMEM_REQ     ] = {1'b0, (o_lsu_valid ) & (i_dmem_ready)}                                                  ;
end

assign fence_i_taken = (dcd_trap_pkg.issue) & (dcd_trap_pkg.fence_i) & (~trap_taken) ;

assign predict_fix_taken = (dcd_trap_pkg.issue) & (dcd_trap_pkg.predict_wrong) & (~trap_taken) & (~debug_issue_kill) ;
assign refetch_step      = (dcd_trap_pkg.compressed) ? 32'd2 : 32'd4                                                  ;

prim_adder_32bit u_refetch_pc_adder (
    .i_a     (dcd_trap_pkg.pc ),
    .i_b     (refetch_step    ),
    .i_sub   (1'b0            ),
    .o_sum   (refetch_pc      ),
    .o_cout  (                )
);

logic [31:0] ifetch_vaddr          ;
logic [31:0] lsu_vaddr             ;
logic [31:0] scalar_lsu_vaddr      ;
logic        lsu_xlate_req         ;
logic        fetch_req_valid       ;
logic        sfence_vma_taken      ;
logic        fetch_valid_raw       ;
logic        lsu_pre_valid         ;
logic        lsu_pre_store         ;
logic        scalar_lsu_pre_valid  ;
logic        scalar_lsu_pre_store  ;
logic [31:0] scalar_lsu_addr       ;
logic [31:0] scalar_lsu_wdata      ;
logic [3:0]  scalar_lsu_bmsk       ;
logic        scalar_lsu_wren       ;
logic        scalar_lsu_amo_en     ;
logic        scalar_lsu_valid      ;
logic        scalar_lsu_rsp_ready  ;
logic        data_access_fault     ;
logic        pmp_fetch_fault_comb  ;
logic        pmp_data_fault_comb   ;

assign fetch_req_valid = (fetch_valid_raw) & (~debug_progbuf_select) ;

assign lsu_vaddr     = scalar_lsu_vaddr     ;
assign lsu_pre_valid = scalar_lsu_pre_valid ;
assign lsu_pre_store = scalar_lsu_pre_store ;

assign sfence_vma_taken = (dcd_trap_pkg.issue) & (dcd_trap_pkg.sfence_vma) & (~trap_taken) ;

assign refetch_taken = (fence_i_taken) | (sfence_vma_taken) | (predict_fix_taken) | (pmp_csr_issue) ;

assign pmp_csr_addr_hit   = (dcd_csr_pkg.csr_addr[11:2] == 10'h0E8) | (dcd_csr_pkg.csr_addr[11:4] == 8'h3B) ;
assign pmp_csr_writes     = ~(((dcd_csr_pkg.rs1_is_x0) & ((dcd_csr_pkg.csr_op[1]) | (dcd_csr_pkg.csr_op[2]))) |
                              ((dcd_csr_pkg.uimm == 5'd0) & ((dcd_csr_pkg.csr_op[4]) | (dcd_csr_pkg.csr_op[5])))) ;
assign pmp_csr_issue      = (dcd_trap_pkg.issue) & (dcd_csr_pkg.valid) & (pmp_csr_addr_hit) & (pmp_csr_writes) &
                            (~debug_issue_kill) & (~debug_exec_active) ;
assign fetch_hold_request = (i_cache_maint_busy) | (pmp_csr_hold_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : pmp_csr_hold_register
    if (!i_rstn) pmp_csr_hold_q <= 1'b0          ;
    else         pmp_csr_hold_q <= pmp_csr_issue ;
end

assign o_imem_addr = ifetch_vaddr ;

debug_program_buffer u_debug_program_buffer (
    .i_clk             (i_clk                   ),
    .i_rstn            (i_rstn                  ),
    .i_exec_active     (debug_exec_active       ),
    .i_program_buffer  (i_debug_program_buffer  ),
    .i_req_addr        (ifetch_vaddr            ),
    .i_req_valid       (fetch_valid_raw         ),
    .o_req_select      (debug_progbuf_select    ),
    .o_req_ready       (debug_progbuf_req_ready ),
    .o_rsp_data        (debug_progbuf_rsp_data  ),
    .o_rsp_valid       (debug_progbuf_rsp_valid ),
    .i_rsp_ready       (debug_progbuf_rsp_ready )
);

assign fetch_imem_data         = (debug_progbuf_rsp_valid) ? debug_progbuf_rsp_data : i_imem_data                    ;
assign fetch_imem_valid        = (debug_progbuf_rsp_valid) | (i_imem_valid)                                          ;
assign fetch_imem_ready        = (debug_progbuf_select) ? debug_progbuf_req_ready : i_imem_ready                     ;

assign imem_fault_take_pend = (imem_fault_pend) & (~branch_miss) ;
assign fetch_imem_issued       = (debug_progbuf_select) ? (fetch_valid_raw & debug_progbuf_req_ready) : o_imem_valid ;
assign debug_progbuf_rsp_ready = o_imem_ready                                                                        ;

logic fetch_abort    ;
logic imem_fault_pre ;

assign fetch_abort  = (~debug_progbuf_select) & ((pmp_fetch_fault_comb) | (i_imem_probe_denied)) ;
assign o_imem_valid = (fetch_req_valid) & (~fetch_abort)                                          ;

assign data_access_fault = (pmp_data_fault_comb) | (i_lsu_probe_denied) ;

assign imem_fault_pre = (fetch_req_valid) & (fetch_abort) ;

logic [riscv_csr_pkg::PMP_NUM_ENTRY -1:0] pmp_locked              ;
logic                                     data_check_unrestricted ;
logic [31:0]                              scalar_probe_vaddr      ;
generate
    for (genvar entry = 0; entry < riscv_csr_pkg::PMP_NUM_ENTRY; entry++) begin : g_pmp_locked
        assign pmp_locked[entry] = pmpcfg[entry][7] ;
    end
endgenerate

assign data_check_unrestricted = (curr_priv == MACHINE) & ~(|pmp_locked) ;

logic [4:0] pmp_fetch_cause ;
logic [4:0] pmp_data_cause  ;

logic [1:0] pmp_data_access ;

assign pmp_data_access = (lsu_pre_store) ? 2'd2 : 2'd1 ;

pmp_checker #(
    .NUM_ENTRY  (riscv_csr_pkg::PMP_NUM_ENTRY )
) u_pmp_fetch (
    .i_addr         (ifetch_vaddr          ),
    .i_access       (2'd0                  ),
    .i_priv         (curr_priv             ),
    .i_pmpcfg       (pmpcfg                ),
    .i_pmpaddr      (pmpaddr               ),
    .o_permitted    (                      ),
    .o_fault        (pmp_fetch_fault_comb  ),
    .o_fault_cause  (pmp_fetch_cause       )
);

pmp_checker #(
    .NUM_ENTRY  (riscv_csr_pkg::PMP_NUM_ENTRY )
) u_pmp_data (
    .i_addr         (lsu_vaddr           ),
    .i_access       (pmp_data_access     ),
    .i_priv         (curr_priv           ),
    .i_pmpcfg       (pmpcfg              ),
    .i_pmpaddr      (pmpaddr             ),
    .o_permitted    (                    ),
    .o_fault        (pmp_data_fault_comb ),
    .o_fault_cause  (pmp_data_cause      )
);

logic imem_access_fault_qual  ;
logic load_access_fault_qual  ;
logic store_access_fault_qual ;

assign imem_access_fault_qual = (i_imem_access_fault ) ;
assign load_access_fault_qual  = (i_load_access_fault ) ;
assign store_access_fault_qual = (i_store_access_fault) ;

logic dmem_bus_error ;
assign dmem_bus_error = (load_access_fault_qual) | (store_access_fault_qual) ;

core_fetch #(
    .BOOT_ADDR            (BOOT_ADDR           ),
    .ENABLE_GSHARE        (ENABLE_GSHARE       ),
    .GSHARE_HISTORY_BITS  (GSHARE_HISTORY_BITS )
) u_core_fetch (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),

    .i_stall           (fet_stage_stall       ),
    .i_branch_miss     (branch_miss           ),
    .i_debug_stop      (debug_fetch_stop      ),
    .i_debug_redirect  (debug_resume_redirect ),
    .i_debug_pc        (debug_resume_pc       ),
    .i_debug_exec_done (o_debug_exec_done     ),

    .i_bru_prd_pkg  (bru_prd_pkg ),

    .i_imem_data          (fetch_imem_data                                  ),
    .i_imem_valid         (fetch_imem_valid                                 ),
    .i_imem_ready         (fetch_imem_ready                                 ),
    .i_imem_issued        (fetch_imem_issued                                ),
    .i_imem_fault_pre     (imem_fault_pre                                   ),
    .o_fetch_imem_addr    (ifetch_vaddr                                     ),
    .o_fetch_imem_bmsk    (o_imem_bmsk                                      ),
    .o_fetch_imem_valid   (fetch_valid_raw                                  ),
    .o_fetch_imem_ready   (o_imem_ready                                     ),

    .i_trap_vector       (trap_pc    ),
    .i_trap_return_pc    (xret_pc    ),
    .i_trap_taken        (trap_taken ),
    .i_return_from_trap  (xret_taken ),

    .i_refetch_taken     (refetch_taken      ),
    .i_cache_maint_busy  (fetch_hold_request ),
    .i_refetch_pc        (refetch_pc         ),
    .i_prd_clear_valid   (predict_fix_taken  ),
    .i_prd_clear_pc      (dcd_trap_pkg.pc    ),

    .i_imem_access_fault  (imem_access_fault_qual ),
    .o_imem_fault_pend    (imem_fault_pend        ),
    .o_imem_fault_pc      (imem_fault_pc          ),
    .o_imem_fault_epc     (imem_fault_epc         ),

    .i_decode_req         (dcd_fetch_req       ),
    .o_instr              (instr               ),
    .o_fetch_pkg          (fetch_dcd_pkg       ),
    .o_fetch_valid        (fetch_dcd_valid     ),
    .o_fetch_queue_cnt    (fetch_queue_cnt     ),
    .o_fetch_queue_full   (fetch_queue_full    ),
    .o_fetch_queue_empty  (fetch_queue_empty   ),
    .o_next_pc            (debug_next_pc       ),
    .o_next_pc_valid      (debug_next_pc_valid ),
    .o_fetch_idle         (debug_fetch_idle    ),
    .o_fecth_misalign     (                    )
);
core_decode u_core_decode (
    .i_clk    (i_clk           ),
    .i_rstn   (i_rstn          ),
    .i_stall  (dcd_stage_stall ),
    .i_flush  (dcd_stage_flush ),

    .i_curr_priv   (curr_priv  ),
    .i_mstatus_fs  (mstatus_fs ),
    .i_mcounteren         (mcounteren        ),
    .i_mstatus_tw         (mstatus_bits.TW   ),
    .i_debug_mode         (debug_exec_active ),
    .i_frm                (frm               ),
    .o_decode_req         (dcd_fetch_req     ),
    .i_instr              (instr             ),
    .i_fetch_pkg          (fetch_dcd_pkg     ),
    .i_fetch_valid        (fetch_dcd_valid   ),
    .i_fetch_queue_cnt    (fetch_queue_cnt   ),
    .i_fetch_queue_full   (fetch_queue_full  ),
    .i_fetch_queue_empty  (fetch_queue_empty ),

    .i_lsu_ready          (lsu_idle          ),
    .i_lsu_drained        (lsu_drained       ),
    .i_lsu_device_wait    (lsu_device_wait   ),
    .i_csr_wren           (csr_wren_active   ),
    .i_lsu_int_pending    (lsu_int_pending   ),
    .i_lsu_float_pending  (lsu_float_pending ),
    .i_mul_ready          (mul_idle          ),
    .i_mul_int_pending    (mul_int_pending   ),
    .i_div_ready          (div_idle          ),
    .i_fpu_stall          (fpu_stall         ),
    .i_fpu_busy           (fpu_inflight      ),
    .i_csr_inflight       (csr_inflight      ),
    .i_wb_starve          (wb_starve         ),

    .i_alu_wb_pkg_d             (alu_wb_pkg_d            ),
    .i_bru_wb_pkg_d             (bru_wb_pkg_d            ),
    .i_lsu_wb_pkg_d             (lsu_wb_pkg_d            ),
    .i_mul_wb_pkg_d             (mul_wb_pkg_d            ),
    .i_div_wb_pkg_d             (div_wb_pkg_d            ),
    .i_fpu_wb_pkg_d             (fpu_wb_pkg_d            ),
    .i_csr_wb_pkg_d             (csr_wb_pkg_d            ),
    .i_alu_wb_pkg_q             (alu_wb_pkg_q            ),
    .i_bru_wb_pkg_q             (bru_wb_pkg_q            ),
    .i_lsu_wb_pkg_q             (lsu_wb_pkg_q            ),
    .i_mul_wb_pkg_q             (mul_wb_pkg_q            ),
    .i_div_wb_pkg_q             (div_wb_pkg_q            ),
    .i_fpu_wb_pkg_q             (fpu_wb_pkg_q            ),
    .i_csr_wb_pkg_q             (csr_wb_pkg_q            ),

    .i_wb_rf_pkg        (wb_rf_pkg                                                ),
    .i_debug_gpr_addr   (i_debug_gpr_addr                                         ),
    .i_debug_gpr_wren   (i_debug_gpr_wren & o_debug_halted & (~debug_exec_active) ),
    .i_debug_gpr_wdata  (i_debug_gpr_wdata                                        ),
    .o_debug_gpr_rdata  (o_debug_gpr_rdata                                        ),

    .o_flt_rs1_addr    (flt_rs1_addr   ),
    .o_flt_rs2_addr    (flt_rs2_addr   ),
    .o_flt_rs3_addr    (flt_rs3_addr   ),
    .i_frs1_data       (frs1_data      ),
    .i_frs2_data       (frs2_data      ),
    .i_frs3_data       (frs3_data      ),
    .o_dcd_hazard_pkg  (dcd_hazard_pkg ),
    .o_alu_pkg         (dcd_alu_pkg    ),
    .o_bru_pkg         (dcd_bru_pkg    ),
    .o_lsu_pkg         (dcd_lsu_pkg    ),
    .o_mul_pkg         (dcd_mul_pkg    ),
    .o_div_pkg         (dcd_div_pkg    ),
    .o_fpu_pkg         (dcd_fpu_pkg    ),
    .o_csr_pkg         (dcd_csr_pkg    ),
    .o_stall          (stall_by_hazard   ),
    .o_lsu_xlate_req  (lsu_xlate_req     ),
    .o_discard_lsu    (                  ),
    .o_discard_mul    (                  ),
    .o_discard_div    (                  ),
    .o_dcd_trap_pkg   (dcd_trap_pkg      ),
    .o_instr_retired  (dcd_instr_retired )
);

fpu_top u_fpu (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),

    .i_flush      (1'b0             ),
    .i_trap_kill  (debug_issue_kill ),

    .i_rs1_addr         (flt_rs1_addr                                             ),
    .i_rs2_addr         (flt_rs2_addr                                             ),
    .i_rs3_addr         (flt_rs3_addr                                             ),
    .o_rs1_data         (frs1_data                                                ),
    .o_rs2_data         (frs2_data                                                ),
    .o_rs3_data         (frs3_data                                                ),
    .i_debug_fpr_addr   (i_debug_fpr_addr                                         ),
    .i_debug_fpr_wren   (i_debug_fpr_wren & o_debug_halted & (~debug_exec_active) ),
    .i_debug_fpr_wdata  (i_debug_fpr_wdata[FLEN -1:0]                             ),
    .o_debug_fpr_rdata  (debug_fpr_rdata                                          ),

    .i_fpu_pkg         (dcd_fpu_pkg    ),
    .i_dcd_hazard_pkg  (dcd_hazard_pkg ),
    .o_fpu_stall       (fpu_stall      ),
    .o_fpu_busy        (fpu_busy       ),

    .i_wb_rf_pkg  (wb_rf_pkg ),

    .o_fpu_wb_pkg  (fpu_wb_pkg_d ),
    .i_wb_ack      (wb_fpu_ack   ),

    .o_fflags_valid  (fpu_fflags_valid ),
    .o_fflags_set    (fpu_fflags_set   ),
    .o_fs_dirty      (fpu_fs_dirty     )
);

core_execute #(
    .HART_ID                (HART_ID               ),
    .LSQ_DEPTH              (LSQ_DEPTH             ),
    .STORE_BUFFER_DEPTH     (STORE_BUFFER_DEPTH    ),
    .ENABLE_LOAD_BYPASS     (ENABLE_LOAD_BYPASS    ),
    .ENABLE_STORE_FORWARD   (ENABLE_STORE_FORWARD  ),
    .ENABLE_OOO_LOAD_ISSUE  (ENABLE_OOO_LOAD_ISSUE ),
    .LOAD_BYPASS_LIMIT      (LOAD_BYPASS_LIMIT     ),
    .ENABLE_LSU_REQ_BYPASS  (ENABLE_LSU_REQ_BYPASS ),
    .LSU_CACHE_BASE_ADDR    (LSU_CACHE_BASE_ADDR   ),
    .LSU_CACHE_ADDR_MASK    (LSU_CACHE_ADDR_MASK   )
) u_core_execute (
    .i_clk        (i_clk  ),
    .i_rstn       (i_rstn ),
    .i_stall_alu  (1'b0   ),
    .i_stall_bru  (1'b0   ),
    .i_stall_lsu  (1'b0   ),
    .i_stall_mul  (1'b0   ),
    .i_stall_div  (1'b0   ),
    .i_flush_alu  (1'b0   ),
    .i_flush_bru  (1'b0   ),
    .i_flush_lsu  (1'b0   ),
    .i_flush_mul  (1'b0   ),
    .i_flush_div  (1'b0   ),

    .i_trap_kill               (debug_issue_kill       ),
    .i_debug_reservation_kill  (debug_reservation_kill ),
    .i_debug_csr_enable (o_debug_halted & (~debug_exec_active) &
                         (~debug_control_csr_select)),
    .i_debug_csr_addr  (i_debug_csr_addr ),
    .i_debug_csr_wren   (i_debug_csr_wren & o_debug_halted &
                         (~debug_exec_active)                     ),
    .i_debug_csr_wdata  (i_debug_csr_wdata    ),
    .o_debug_csr_rdata  (debug_arch_csr_rdata ),
    .i_debug_mode       (debug_exec_active    ),
    .i_debug_exec_csr_rdata (debug_control_csr_rdata ),
    .i_alu_pkg                  (dcd_alu_pkg             ),
    .i_bru_pkg                  (dcd_bru_pkg             ),
    .i_lsu_pkg                  (dcd_lsu_pkg             ),
    .i_mul_pkg                  (dcd_mul_pkg             ),
    .i_div_pkg                  (dcd_div_pkg             ),
    .i_csr_pkg                  (dcd_csr_pkg             ),
    .o_alu_wb_pkg               (alu_wb_pkg_d            ),
    .o_bru_wb_pkg               (bru_wb_pkg_d            ),
    .o_lsu_wb_pkg               (lsu_wb_pkg_d            ),
    .o_mul_wb_pkg               (mul_wb_pkg_d            ),
    .o_div_wb_pkg               (div_wb_pkg_d            ),
    .o_csr_wb_pkg               (csr_wb_pkg_d            ),

    .o_lsu_addr                (scalar_lsu_addr         ),
    .o_lsu_pre_vaddr           (scalar_lsu_vaddr        ),
    .o_lsu_pre_valid           (scalar_lsu_pre_valid    ),
    .o_lsu_pre_store           (scalar_lsu_pre_store    ),
    .o_lsu_probe_vaddr         (scalar_probe_vaddr      ),
    .i_lsu_check_unrestricted  (data_check_unrestricted ),
    .i_lsu_probe_fault         (i_lsu_probe_denied      ),
    .i_lsu_pre_paddr           (lsu_vaddr               ),
    .i_lsu_pre_xlate_done      (lsu_pre_valid           ),
    .i_lsu_pre_xlate_ready     (1'b1                    ),
    .i_lsu_xlate_req           (lsu_xlate_req           ),
    .i_lsu_pre_page_fault      (1'b0                    ),
    .i_lsu_pre_pmp_fault       (data_access_fault       ),
    .o_lsu_wdata               (scalar_lsu_wdata        ),
    .o_lsu_bmsk                (scalar_lsu_bmsk         ),
    .o_lsu_wren                (scalar_lsu_wren         ),
    .o_lsu_amo_en              (scalar_lsu_amo_en       ),
    .o_lsu_amo_op              (lsu_amo_op              ),
    .o_lsu_valid               (scalar_lsu_valid        ),
    .o_lsu_ready               (scalar_lsu_rsp_ready    ),
    .i_dmem_rdata              (i_dmem_rdata            ),
    .i_dmem_valid              (i_dmem_valid            ),
    .i_dmem_error              (dmem_bus_error          ),
    .i_dmem_ready              (i_dmem_ready            ),
    .i_mtip                    (i_mtip                  ),
    .i_msip                    (i_msip                  ),
    .i_meip                    (i_meip                  ),
    .i_mtime                   (i_mtime                 ),

    .i_trap_taken      (trap_taken       ),
    .i_trap_cause      (trap_cause       ),
    .i_trap_value      (trap_value       ),
    .i_trap_epc        (trap_epc         ),
    .i_trap_interrupt  (trap_interrupt   ),
    .i_trap_code       (trap_code        ),
    .i_mret_taken      (mret_taken       ),
    .i_sret_taken      (sret_taken       ),
    .i_dret_taken      (debug_dret_taken ),
    .i_dret_prv        (o_debug_prv      ),
    .i_instr_retired   (instr_retired    ),
    .i_instr_retired_more (2'b00         ),
    .i_pmu_events      (pmu_events       ),
    .i_pmu_freeze      (pmu_freeze       ),
    .i_lsu_wb_ready    (wb_lsu_ready     ),
    .i_mul_wb_ready    (wb_mul_ready     ),
    .i_div_wb_ready    (wb_div_ready     ),

    .i_fflags_valid  (fflags_valid ),
    .i_fflags_set    (fflags_set   ),
    .i_fs_dirty      (fs_dirty     ),

    .o_curr_priv    (curr_priv   ),
    .o_mstatus      (mstatus     ),
    .o_mstatus_mie  (mstatus_mie ),
    .o_mstatus_fs   (mstatus_fs  ),
    .o_mcounteren     (mcounteren      ),
    .o_csr_wren       (csr_wren_active ),
    .o_csr_addr       (exec_csr_addr   ),
    .o_csr_wdata      (exec_csr_wdata  ),
    .o_pmpcfg         (pmpcfg          ),
    .o_pmpaddr        (pmpaddr         ),
    .o_mie            (mie             ),
    .o_mip            (mip             ),
    .o_mepc           (mepc            ),
    .o_trap_vector    (trap_vector     ),
    .o_frm            (frm             ),

    .o_lsu_trap_pkg  (scalar_lsu_trap_pkg ),
    .o_bru_prd_pkg   (bru_prd_pkg         ),
    .o_branch_miss   (branch_miss         ),

    .o_lsu_idle           (lsu_idle          ),
    .o_lsu_accept_clean   (                  ),
    .o_lsu_space_ready    (                  ),
    .o_lsu_misalign_raw   (                  ),
    .o_lsu_drained        (lsu_drained       ),
    .o_lsu_pre_device     (                  ),
    .o_lsu_device_wait    (lsu_device_wait   ),
    .o_lsu_int_pending    (lsu_int_pending   ),
    .o_lsu_float_pending  (lsu_float_pending ),
    .o_mul_idle           (mul_idle          ),
    .o_mul_empty          (mul_empty         ),
    .o_mul_int_pending    (mul_int_pending   ),
    .o_div_idle           (div_idle          )

);

assign debug_core_quiescent = (lsu_drained) & (mul_empty) & (div_idle) &
                              (~fpu_inflight) & (~csr_inflight) & (~csr_wren_active) &
                              (~alu_wb_pkg_d.valid) & (~bru_wb_pkg_d.valid) &
                              (~lsu_wb_pkg_d.valid) & (~mul_wb_pkg_d.valid) &
                              (~div_wb_pkg_d.valid) & (~fpu_wb_pkg_d.valid) &
                              (~csr_wb_pkg_d.valid) &
                              (~alu_wb_pkg_q.valid) & (~bru_wb_pkg_q.valid) &
                              (~lsu_wb_pkg_q.valid) & (~mul_wb_pkg_q.valid) &
                              (~div_wb_pkg_q.valid) & (~fpu_wb_pkg_q.valid) &
                              (~csr_wb_pkg_q.valid) & (~wb_rf_pkg.valid) &
                              (~trap_taken) & (~branch_miss) & (~refetch_taken) &
                              (~i_cache_maint_busy) & (debug_fetch_idle) ;

hart_debug_ctrl #(
    .PRIV_M_ONLY   (1'b1 ),
    .LOADSTORE_TRIGGER (1'b1 ),
    .STOPCOUNT_EN  (1'b1 )
) u_hart_debug_ctrl (
    .i_clk                (i_clk                                       ),
    .i_rstn               (i_rstn                                      ),
    .i_haltreq            (i_debug_haltreq                             ),
    .i_resethaltreq       (i_debug_resethaltreq                        ),
    .i_resumereq          (i_debug_resumereq                           ),
    .i_clear_resumeack    (i_debug_clear_resumeack                     ),
    .i_exec_req           (i_debug_exec_req                            ),
    .i_core_quiescent     (debug_core_quiescent                        ),
    .i_instr_retired      (instr_retired | trap_taken                  ),
    .i_next_pc            (debug_next_pc                               ),
    .i_next_pc_valid      (debug_next_pc_valid                         ),
    .i_current_privilege  (curr_priv                                   ),
    .i_ebreak_taken       (debug_ebreak_taken                          ),
    .i_ebreak_pc          (dcd_trap_pkg.pc                             ),
    .i_exec_ebreak        (debug_exec_ebreak                           ),
    .i_exec_exception     (debug_exec_exception                        ),
    .i_dret_taken         (debug_dret_taken                            ),
    .i_instr_issue        ((dcd_trap_pkg.issue) & (~trap_async_take)   ),
    .i_instr_pc           (dcd_trap_pkg.pc                             ),
    .i_access_accept      (lsu_trap_pkg.accept                         ),
    .i_access_load        (lsu_trap_pkg.accept_load                    ),
    .i_access_store       (lsu_trap_pkg.accept_store                   ),
    .i_access_addr        (lsu_trap_pkg.addr                           ),
    .i_debug_csr_addr     (debug_hdc_csr_addr                          ),
    .i_debug_csr_wren     (debug_hdc_csr_wren                          ),
    .i_debug_csr_wdata    (debug_hdc_csr_wdata                         ),
    .o_debug_csr_rdata    (debug_control_csr_rdata                     ),
    .o_decode_stop        (debug_decode_stop                           ),
    .o_fetch_stop         (debug_fetch_stop                            ),
    .o_reservation_kill   (debug_reservation_kill                      ),
    .o_resume_redirect    (debug_resume_redirect                       ),
    .o_resume_pc          (debug_resume_pc                             ),
    .o_ebreak_enabled     (debug_ebreak_enabled                        ),
    .o_exec_active        (debug_exec_active                           ),
    .o_exec_done          (o_debug_exec_done                           ),
    .o_exec_error         (o_debug_exec_error                          ),
    .o_trigger_hit        (debug_trigger_hit                           ),
    .o_step_enabled       (debug_step_enabled                          ),
    .o_trigger_armed      (                                            ),
    .o_halted             (o_debug_halted                              ),
    .o_running            (o_debug_running                             ),
    .o_resumeack          (o_debug_resumeack                           ),
    .o_dpc                (o_debug_dpc                                 ),
    .o_dcsr_cause         (o_debug_cause                               ),
    .o_dcsr_prv           (o_debug_prv                                 ),
    .o_stop_count         (pmu_freeze                                  )
);

trap_ctrl u_trap_ctrl (

    .i_curr_priv     (curr_priv        ),
    .i_mstatus_mie   (mstatus_mie      ),
    .i_mie           (mie              ),
    .i_mip           (mip              ),
    .i_mepc          (mepc             ),
    .i_mtvec_vector  (trap_vector      ),
    .i_sepc          (32'h0000_0000    ),

    .i_dcd_trap_pkg  (dcd_trap_pkg                             ),
    .i_debug_ebreak  (debug_ebreak_request | debug_exec_ebreak ),
    .i_debug_mode    (debug_exec_active                        ),
    .i_debug_step    (debug_step_enabled                       ),
    .i_debug_trigger (debug_trigger_hit                        ),

    .i_imem_fault_pend     (imem_fault_take_pend    ),
    .i_imem_fault_pc       (imem_fault_pc           ),
    .i_imem_fault_epc      (imem_fault_epc          ),
    .i_lsu_trap_pkg        (lsu_trap_pkg            ),
    .i_imem_fault_page     (1'b0                    ),
    .i_csr_wren            (csr_wren_active         ),
    .i_load_access_fault   (load_access_fault_qual  ),
    .i_store_access_fault  (store_access_fault_qual ),
    .i_vector_memory_fault  (1'b0          ),
    .i_vector_memory_page   (1'b0          ),
    .i_vector_memory_store  (1'b0          ),
    .i_vector_memory_pc     (32'h0000_0000 ),
    .i_vector_memory_addr   (32'h0000_0000 ),
    .i_vector_busy          (1'b0          ),

    .o_trap_taken       (trap_taken           ),
    .o_trap_cause       (trap_cause           ),
    .o_trap_value       (trap_value           ),
    .o_trap_epc         (trap_epc             ),
    .o_trap_interrupt   (trap_interrupt       ),
    .o_trap_code        (trap_code            ),
    .o_trap_pc          (trap_pc              ),
    .o_async_take       (trap_async_take      ),
    .o_mret_taken       (mret_taken           ),
    .o_mret_pc          (mret_pc              ),
    .o_sret_taken       (sret_taken           ),
    .o_sret_pc          (sret_pc              ),
    .o_debug_exception  (debug_exec_exception ),
    .o_kill             (trap_kill            ),
    .o_flush            (trap_flush           )
);

core_writeback #(
    .WB_MAX_SHORT_BYPASS  (WB_MAX_SHORT_BYPASS )
) u_core_writeback (
    .i_clk        (i_clk  ),
    .i_rstn       (i_rstn ),
    .i_stall_alu  (1'b0   ),
    .i_stall_bru  (1'b0   ),
    .i_stall_lsu  (1'b0   ),
    .i_stall_mul  (1'b0   ),
    .i_stall_div  (1'b0   ),
    .i_stall_fpu  (1'b0   ),
    .i_stall_csr  (1'b0   ),

    .i_flush_alu   (1'b0         ),
    .i_flush_bru   (1'b0         ),
    .i_flush_lsu   (1'b0         ),
    .i_flush_mul   (1'b0         ),
    .i_flush_div   (1'b0         ),
    .i_flush_fpu   (1'b0         ),
    .i_flush_csr   (1'b0         ),
    .i_alu_wb_pkg  (alu_wb_pkg_d ),
    .i_bru_wb_pkg  (bru_wb_pkg_d ),
    .i_lsu_wb_pkg  (lsu_wb_pkg_d ),
    .i_mul_wb_pkg  (mul_wb_pkg_d ),
    .i_div_wb_pkg  (div_wb_pkg_d ),
    .i_fpu_wb_pkg  (fpu_wb_pkg_d ),
    .i_csr_wb_pkg  (csr_wb_pkg_d ),
    .o_alu_wb_pkg  (alu_wb_pkg_q ),
    .o_bru_wb_pkg  (bru_wb_pkg_q ),
    .o_lsu_wb_pkg  (lsu_wb_pkg_q ),
    .o_mul_wb_pkg  (mul_wb_pkg_q ),
    .o_div_wb_pkg  (div_wb_pkg_q ),
    .o_fpu_wb_pkg  (fpu_wb_pkg_q ),
    .o_csr_wb_pkg  (csr_wb_pkg_q ),
    .o_wb_fpu_ack  (wb_fpu_ack   ),
    .o_wb_lsu_ready  (wb_lsu_ready ),
    .o_wb_mul_ready  (wb_mul_ready ),
    .o_wb_div_ready  (wb_div_ready ),
    .o_wb_starve     (wb_starve    ),

    .o_wb_rf_pkg  (wb_rf_pkg )
);

assign o_lsu_amo_op = (lsu_amo_op) ;
assign o_lsu_addr   = scalar_lsu_addr      ;
assign o_lsu_wdata  = scalar_lsu_wdata     ;
assign o_lsu_bmsk   = scalar_lsu_bmsk      ;
assign o_lsu_wren   = scalar_lsu_wren      ;
assign o_lsu_amo_en = scalar_lsu_amo_en    ;
assign o_lsu_valid  = scalar_lsu_valid     ;
assign o_lsu_ready  = scalar_lsu_rsp_ready ;
assign lsu_trap_pkg    = scalar_lsu_trap_pkg ;
assign o_fence_i_taken = (fence_i_taken   )  ;

assign o_sfence_vma_taken = (sfence_vma_taken) ;
assign o_lsu_probe_addr   = lsu_vaddr          ;

`ifdef SIM
    logic [31:0] db_core_mstatus    ;
    logic [31:0] db_core_mepc       ;
    logic [31:0] db_core_trap_cause ;
    logic [31:0] db_core_trap_epc   ;
    logic [31:0] db_core_trap_pc    ;
    logic        db_core_trap_taken ;
    logic        db_core_mret_taken ;
    logic [2:0]  db_core_frm        ;
    logic        db_core_trap_flush ;

    assign db_core_mstatus    = (mstatus       ) ;
    assign db_core_mepc       = (mepc          ) ;
    assign db_core_trap_cause = (trap_cause    ) ;
    assign db_core_trap_epc   = (trap_epc      ) ;
    assign db_core_trap_pc    = (trap_pc       ) ;
    assign db_core_trap_taken = (trap_taken    ) ;
    assign db_core_mret_taken = (mret_taken    ) ;
    assign db_core_frm        = (frm           ) ;

    logic [4:0] db_core_fflags_set   ;
    logic       db_core_fflags_valid ;
    logic       db_core_fs_dirty     ;
    logic       db_core_fpu_stall    ;

    assign db_core_fflags_set   = (fflags_set  )   ;
    assign db_core_fflags_valid = (fflags_valid)   ;
    assign db_core_fs_dirty     = (fs_dirty    )   ;
    assign db_core_fpu_stall    = (fpu_stall   )   ;
    assign db_core_trap_flush   = (trap_flush    ) ;
`endif

endmodule
