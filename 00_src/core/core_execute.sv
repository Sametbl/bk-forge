/*
 * Filename    : core_execute.sv
 * Module Name : core_execute
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Execute stage.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import riscv_csr_pkg::*;

module core_execute
#(
    parameter logic [31:0] HART_ID               = 32'h0000_0000       ,
    parameter int unsigned LSQ_DEPTH             = 4                   ,
    parameter int unsigned STORE_BUFFER_DEPTH    = 4                   ,
    parameter bit          ENABLE_LOAD_BYPASS    = 1'b1                ,
    parameter bit          ENABLE_STORE_FORWARD  = 1'b1                ,
    parameter bit          ENABLE_OOO_LOAD_ISSUE = 1'b1                ,
    parameter int unsigned LOAD_BYPASS_LIMIT     = 4                   ,
    parameter bit          ENABLE_LSU_REQ_BYPASS = 1'b1                ,
    parameter logic [31:0] LSU_CACHE_BASE_ADDR   = `SOC_DMEM_BASE_ADDR ,
    parameter logic [31:0] LSU_CACHE_ADDR_MASK   = `SOC_DMEM_ADDR_MASK
)(

    input  logic                                            i_clk                         ,
    input  logic                                            i_rstn                        ,

    input  logic                                            i_stall_alu                   ,
    input  logic                                            i_stall_bru                   ,
    input  logic                                            i_stall_lsu                   ,
    input  logic                                            i_stall_mul                   ,
    input  logic                                            i_stall_div                   ,

    input  logic                                            i_flush_alu                   ,
    input  logic                                            i_flush_bru                   ,
    input  logic                                            i_flush_lsu                   ,
    input  logic                                            i_flush_mul                   ,
    input  logic                                            i_flush_div                   ,

    input  logic                                            i_trap_kill                   ,

    input  logic                                            i_debug_reservation_kill      ,

    input  logic                                            i_debug_csr_enable            ,
    input  logic [11:0]                                     i_debug_csr_addr              ,
    input  logic                                            i_debug_csr_wren              ,
    input  logic [31:0]                                     i_debug_csr_wdata             ,
    output logic [31:0]                                     o_debug_csr_rdata             ,

    input  logic                                            i_debug_mode                  ,
    input  logic [31:0]                                     i_debug_exec_csr_rdata        ,

    input  alu_t                                            i_alu_pkg                     ,
    input  bru_t                                            i_bru_pkg                     ,
    input  lsu_t                                            i_lsu_pkg                     ,
    input  mul_t                                            i_mul_pkg                     ,
    input  div_t                                            i_div_pkg                     ,
    input  zicsr_t                                          i_csr_pkg                     ,

    output pipe_t                                           o_alu_wb_pkg                  ,
    output pipe_t                                           o_bru_wb_pkg                  ,
    output pipe_t                                           o_lsu_wb_pkg                  ,
    output pipe_t                                           o_mul_wb_pkg                  ,
    output pipe_t                                           o_div_wb_pkg                  ,
    output pipe_t                                           o_csr_wb_pkg                  ,

    output logic [31:0]                                     o_lsu_addr                    ,

    output logic [31:0]                                     o_lsu_pre_vaddr               ,
    output logic                                            o_lsu_pre_valid               ,
    output logic                                            o_lsu_pre_store               ,
    output logic [31:0]                                     o_lsu_probe_vaddr             ,
    input  logic                                            i_lsu_check_unrestricted      ,
    input  logic                                            i_lsu_probe_fault             ,
    input  logic [31:0]                                     i_lsu_pre_paddr               ,
    input  logic                                            i_lsu_pre_xlate_done          ,
    input  logic                                            i_lsu_pre_xlate_ready         ,
    input  logic                                            i_lsu_xlate_req               ,
    input  logic                                            i_lsu_pre_page_fault          ,
    input  logic                                            i_lsu_pre_pmp_fault           ,
    output logic [31:0]                                     o_lsu_wdata                   ,
    output logic [3:0]                                      o_lsu_bmsk                    ,
    output logic                                            o_lsu_wren                    ,
    output logic                                            o_lsu_amo_en                  ,
    output amo_op_e                                         o_lsu_amo_op                  ,
    output logic                                            o_lsu_valid                   ,
    output logic                                            o_lsu_ready                   ,

    input  logic [31:0]                                     i_dmem_rdata                  ,
    input  logic                                            i_dmem_valid                  ,
    input  logic                                            i_dmem_error                  ,
    input  logic                                            i_dmem_ready                  ,

    input  logic                                            i_mtip                        ,
    input  logic                                            i_msip                        ,
    input  logic                                            i_meip                        ,
    input  logic [63:0]                                     i_mtime                       ,

    input  logic                                            i_trap_taken                  ,
    input  logic [31:0]                                     i_trap_cause                  ,
    input  logic [31:0]                                     i_trap_value                  ,
    input  logic [31:0]                                     i_trap_epc                    ,
    input  logic                                            i_trap_interrupt              ,
    input  logic [4:0]                                      i_trap_code                   ,
    input  logic                                            i_mret_taken                  ,
    input  logic                                            i_sret_taken                  ,
    input  logic                                            i_dret_taken                  ,
    input  logic [1:0]                                      i_dret_prv                    ,

    input  logic                                            i_instr_retired               ,
    input  logic [1:0]                                      i_instr_retired_more          ,
    input  logic [riscv_csr_pkg::PMU_EVT_NUM -1:0][1:0]     i_pmu_events                  ,
    input  logic                                            i_pmu_freeze                  ,

    input  logic                                            i_lsu_wb_ready                ,
    input  logic                                            i_mul_wb_ready                ,
    input  logic                                            i_div_wb_ready                ,

    input  logic                                            i_fflags_valid                ,
    input  logic [4:0]                                      i_fflags_set                  ,
    input  logic                                            i_fs_dirty                    ,

    output priviledge_t                                     o_curr_priv                   ,
    output logic [31:0]                                     o_mstatus                     ,
    output logic                                            o_mstatus_mie                 ,
    output logic [1:0]                                      o_mstatus_fs                  ,

    output csr_mcounteren_t                                 o_mcounteren                  ,
    output logic                                            o_csr_wren                    ,
    output logic [11:0]                                     o_csr_addr                    ,
    output logic [31:0]                                     o_csr_wdata                   ,

    output logic [riscv_csr_pkg::PMP_NUM_ENTRY -1:0][7:0]   o_pmpcfg                      ,
    output logic [riscv_csr_pkg::PMP_NUM_ENTRY -1:0][31:0]  o_pmpaddr                     ,
    output csr_mie_t                                        o_mie                         ,
    output csr_mip_t                                        o_mip                         ,
    output logic [31:0]                                     o_mepc                        ,
    output logic [31:0]                                     o_trap_vector                 ,
    output logic [2:0]                                      o_frm                         ,

    output lsu_trap_t                                       o_lsu_trap_pkg                ,
    output branch_t                                         o_bru_prd_pkg                 ,
    output logic                                            o_branch_miss                 ,

    output logic                                            o_lsu_idle                    ,
    output logic                                            o_lsu_accept_clean            ,
    output logic                                            o_lsu_space_ready             ,
    output logic                                            o_lsu_misalign_raw            ,
    output logic                                            o_lsu_drained                 ,
    output logic                                            o_lsu_pre_device              ,
    output logic                                            o_lsu_device_wait             ,
    output logic [31:0]                                     o_lsu_int_pending             ,
    output logic [31:0]                                     o_lsu_float_pending           ,
    output logic                                            o_mul_idle                    ,
    output logic                                            o_mul_empty                   ,
    output logic [31:0]                                     o_mul_int_pending             ,
    output logic                                            o_div_idle

);

pipe_t       alu_wb_pkg               ;
pipe_t       bru_wb_pkg               ;
pipe_t       lsu_wb_pkg               ;
pipe_t       mul_wb_pkg               ;
pipe_t       div_wb_pkg               ;
pipe_t       csr_wb_pkg               ;
branch_t     bru_prd_pkg              ;
logic        branch_miss              ;
logic        lsu_ready                ;
logic        lsu_drained              ;
logic        lsu_backend_ready        ;
logic        mul_idle                 ;
logic        mul_empty                ;
logic [31:0] mul_int_pending          ;
logic        div_idle                 ;
logic [31:0] lsq_int_pending          ;
logic [31:0] lsq_float_pending        ;
logic [31:0] lsu_active_int_pending   ;
logic [31:0] lsu_active_float_pending ;
lsu_t        lsq_backend_pkg          ;
logic [31:0] lsq_backend_paddr        ;
logic [31:0] lsq_backend_paddr_hi     ;
logic [3:0]  lsq_forward_mask         ;
logic [31:0] lsq_forward_data         ;
logic        lsq_reservation_cancel   ;
lsu_trap_t   lsq_trap_pkg             ;
lsu_trap_t   lsu_backend_trap_pkg     ;
logic [11:0] csr_addr                 ;
logic [31:0] csr_wdata                ;
logic        csr_wren                 ;
logic [11:0] csr_access_addr          ;
logic [31:0] csr_access_wdata         ;
logic        csr_access_wren          ;
logic [31:0] csr_read_data            ;
logic [31:0] csr_rmw_data             ;
logic        debug_csr_hit            ;
logic [31:0] zicsr_read_data          ;
logic [31:0] zicsr_rmw_data           ;

assign csr_access_addr  = (i_debug_csr_enable) ? i_debug_csr_addr  : csr_addr  ;
assign csr_access_wdata = (i_debug_csr_enable) ? i_debug_csr_wdata : csr_wdata ;
assign csr_access_wren  = (i_debug_csr_enable) ? i_debug_csr_wren  : (csr_wren & ~debug_csr_hit) ;

assign debug_csr_hit    = (i_debug_mode) & (csr_addr[11:2] == 10'h1EC) ;
assign zicsr_read_data  = (debug_csr_hit) ? i_debug_exec_csr_rdata : csr_read_data ;
assign zicsr_rmw_data   = (debug_csr_hit) ? i_debug_exec_csr_rdata : csr_rmw_data  ;

assign o_csr_wren        = (csr_wren     ) ;
assign o_csr_addr        = (csr_addr     ) ;
assign o_csr_wdata       = (csr_wdata    ) ;
assign o_debug_csr_rdata = (csr_read_data) ;

alu u_execute_alu (
    .i_clk        (i_clk       ),
    .i_rstn       (i_rstn      ),
    .i_stall      (i_stall_alu ),
    .i_flush      (i_flush_alu ),
    .i_trap_kill  (i_trap_kill ),
    .i_alu_pkg    (i_alu_pkg   ),
    .o_alu_pkg    (alu_wb_pkg  )
);

bru u_execute_bru (
    .i_clk           (i_clk       ),
    .i_rstn          (i_rstn      ),
    .i_buffer_stall  (i_stall_bru ),
    .i_invalidate    (i_flush_bru ),
    .i_trap_kill     (i_trap_kill ),
    .i_bru_pkg       (i_bru_pkg   ),

    .o_prd_upd_pkg  (bru_prd_pkg ),
    .o_bru_pkg      (bru_wb_pkg  ),

    .o_branch_miss  (branch_miss )
);

load_store_queue #(
    .LSQ_DEPTH              (LSQ_DEPTH             ),
    .STORE_BUFFER_DEPTH     (STORE_BUFFER_DEPTH    ),
    .ENABLE_LOAD_BYPASS     (ENABLE_LOAD_BYPASS    ),
    .ENABLE_STORE_FORWARD   (ENABLE_STORE_FORWARD  ),
    .ENABLE_OOO_LOAD_ISSUE  (ENABLE_OOO_LOAD_ISSUE ),
    .LOAD_BYPASS_LIMIT      (LOAD_BYPASS_LIMIT     ),
    .CACHE_BASE_ADDR        (LSU_CACHE_BASE_ADDR   ),
    .CACHE_ADDR_MASK        (LSU_CACHE_ADDR_MASK   )
) u_load_store_queue (
    .i_clk                 (i_clk                         ),
    .i_rstn                (i_rstn                        ),
    .i_trap_kill           (i_trap_kill                   ),
    .i_check_invalidate    (o_csr_wren | i_debug_csr_wren ),
    .i_check_unrestricted  (i_lsu_check_unrestricted      ),
    .i_probe_fault         (i_lsu_probe_fault             ),
    .o_probe_vaddr         (o_lsu_probe_vaddr             ),
    .i_reservation_kill  (i_trap_kill | i_mret_taken | i_sret_taken |
                          i_debug_reservation_kill),
    .i_lsu_pkg             (i_lsu_pkg              ),
    .o_ready               (lsu_ready              ),
    .o_accept_clean        (o_lsu_accept_clean     ),
    .o_space_ready         (o_lsu_space_ready      ),
    .o_misalign_raw        (o_lsu_misalign_raw     ),
    .o_pre_device          (o_lsu_pre_device       ),
    .o_pre_vaddr           (o_lsu_pre_vaddr        ),
    .o_pre_valid           (o_lsu_pre_valid        ),
    .o_pre_store           (o_lsu_pre_store        ),
    .i_pre_paddr           (i_lsu_pre_paddr        ),
    .i_pre_xlate_done      (i_lsu_pre_xlate_done   ),
    .i_pre_xlate_ready     (i_lsu_pre_xlate_ready  ),
    .i_xlate_req           (i_lsu_xlate_req        ),
    .i_pre_page_fault      (i_lsu_pre_page_fault   ),
    .i_pre_pmp_fault       (i_lsu_pre_pmp_fault    ),
    .i_backend_ready       (lsu_backend_ready      ),
    .o_backend_pkg         (lsq_backend_pkg        ),
    .o_backend_paddr       (lsq_backend_paddr      ),
    .o_backend_paddr_hi    (lsq_backend_paddr_hi   ),
    .o_forward_mask        (lsq_forward_mask       ),
    .o_forward_data        (lsq_forward_data       ),
    .o_reservation_cancel  (lsq_reservation_cancel ),
    .o_drained             (lsu_drained            ),
    .o_device_wait         (o_lsu_device_wait      ),
    .o_int_pending         (lsq_int_pending        ),
    .o_float_pending       (lsq_float_pending      ),
    .o_trap_pkg            (lsq_trap_pkg           )
);

lsu #(
    .ENABLE_REQUEST_BYPASS  (ENABLE_LSU_REQ_BYPASS )
) u_execute_lsu (
    .i_clk    (i_clk       ),
    .i_rstn   (i_rstn      ),
    .i_stall  (i_stall_lsu ),
    .i_flush  (i_flush_lsu ),

    .i_trap_kill            (1'b0                                                  ),
    .i_reservation_kill     (i_trap_kill | i_sret_taken | i_debug_reservation_kill ),
    .i_lsu_pkg              (lsq_backend_pkg                                       ),
    .i_bypass_unrestricted  (i_lsu_check_unrestricted                              ),
    .i_forward_mask         (lsq_forward_mask                                      ),
    .i_forward_data         (lsq_forward_data                                      ),
    .i_reservation_cancel   (lsq_reservation_cancel                                ),
    .i_wb_ack               (i_lsu_wb_ready                                        ),

    .i_mret_taken  (i_mret_taken ),

    .i_snoop_valid   (1'b0                 ),
    .i_snoop_addr    (32'h0                ),
    .i_lsu_paddr     (lsq_backend_paddr    ),
    .i_lsu_paddr_hi  (lsq_backend_paddr_hi ),

    .i_dmem_rdata  (i_dmem_rdata ),
    .i_dmem_valid  (i_dmem_valid ),
    .i_dmem_error  (i_dmem_error ),
    .i_dmem_ready  (i_dmem_ready ),

    .o_lsu_addr             (o_lsu_addr                ),
    .o_lsu_wdata            (o_lsu_wdata               ),
    .o_lsu_bmsk             (o_lsu_bmsk                ),
    .o_lsu_wren             (o_lsu_wren                ),
    .o_lsu_amo_en           (o_lsu_amo_en              ),
    .o_lsu_amo_op           (o_lsu_amo_op              ),
    .o_lsu_valid            (o_lsu_valid               ),
    .o_lsu_ready            (o_lsu_ready               ),
    .o_lsu_pkg              (lsu_wb_pkg                ),
    .o_lsu_idle             (lsu_backend_ready         ),

    .o_trap_pkg  (lsu_backend_trap_pkg )
);

assign lsu_active_int_pending   = ({32{lsu_wb_pkg.rd_wren & ~lsu_wb_pkg.rd_is_float & (lsu_wb_pkg.rd_addr != 5'b00000)}} & (32'h0000_0001 << lsu_wb_pkg.rd_addr)) ;
assign lsu_active_float_pending = ({32{lsu_wb_pkg.rd_wren & lsu_wb_pkg.rd_is_float}} & (32'h0000_0001 << lsu_wb_pkg.rd_addr))                                     ;

always_comb begin : lsu_trap_merge
    o_lsu_trap_pkg                = lsu_backend_trap_pkg        ;
    o_lsu_trap_pkg.pc             = lsq_trap_pkg.pc             ;
    o_lsu_trap_pkg.addr           = lsq_trap_pkg.addr           ;
    o_lsu_trap_pkg.load_misalign  = lsq_trap_pkg.load_misalign  ;
    o_lsu_trap_pkg.store_misalign = lsq_trap_pkg.store_misalign ;

    o_lsu_trap_pkg.load_page_fault  = lsq_trap_pkg.load_page_fault  ;
    o_lsu_trap_pkg.store_page_fault = lsq_trap_pkg.store_page_fault ;
    o_lsu_trap_pkg.load_pmp_fault   = lsq_trap_pkg.load_pmp_fault   ;
    o_lsu_trap_pkg.store_pmp_fault  = lsq_trap_pkg.store_pmp_fault  ;
    o_lsu_trap_pkg.accept           = lsq_trap_pkg.accept           ;
    o_lsu_trap_pkg.accept_load      = lsq_trap_pkg.accept_load      ;
    o_lsu_trap_pkg.accept_store     = lsq_trap_pkg.accept_store     ;
end

mul  u_execute_mul (
    .i_clk        (i_clk          ),
    .i_rstn       (i_rstn         ),
    .i_stall        (i_stall_mul     ),
    .i_flush        (i_flush_mul     ),
    .i_trap_kill    (i_trap_kill     ),
    .i_wb_ack       (i_mul_wb_ready  ),
    .i_mul_pkg      (i_mul_pkg       ),
    .o_mul_pkg      (mul_wb_pkg      ),
    .o_mul_idle     (mul_idle        ),
    .o_mul_empty    (mul_empty       ),
    .o_int_pending  (mul_int_pending )
);

div  u_execute_div (
    .i_clk        (i_clk          ),
    .i_rstn       (i_rstn         ),
    .i_wb_ack     (i_div_wb_ready ),
    .i_stall      (i_stall_div    ),
    .i_flush      (i_flush_div    ),
    .i_trap_kill  (i_trap_kill    ),
    .i_div_pkg    (i_div_pkg      ),
    .o_div_pkg    (div_wb_pkg     ),
    .o_div_idle   (div_idle       )
);

zicsr u_execute_zicsr (
    .i_clk        (i_clk       ),
    .i_rstn       (i_rstn      ),
    .i_stall      (1'b0        ),
    .i_trap_kill  (i_trap_kill ),

    .o_csr_addr       (csr_addr      ),
    .o_csr_wdata      (csr_wdata     ),
    .o_csr_wren       (csr_wren      ),
    .i_csr_read_data  (zicsr_read_data ),
    .i_csr_rmw_data   (zicsr_rmw_data  ),

    .i_abt_csr_pkg  (i_csr_pkg  ),
    .o_zicsr_pkg    (csr_wb_pkg )
);

csr_regfile #(
    .HART_ID  (HART_ID )
) u_csr_regfile (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),

    .i_msip   (i_msip  ),
    .i_mtip   (i_mtip  ),
    .i_meip   (i_meip  ),
    .i_mtime  (i_mtime ),

    .i_csr_addr       (csr_access_addr  ),
    .i_csr_wdata      (csr_access_wdata ),
    .i_csr_wren       (csr_access_wren  ),
    .o_csr_read_data  (csr_read_data    ),
    .o_csr_rmw_data   (csr_rmw_data     ),

    .i_trap_taken      (i_trap_taken     ),
    .i_trap_cause      (i_trap_cause     ),
    .i_trap_value      (i_trap_value     ),
    .i_trap_epc        (i_trap_epc       ),
    .i_trap_interrupt  (i_trap_interrupt ),
    .i_trap_code       (i_trap_code      ),
    .i_mret_taken      (i_mret_taken     ),
    .i_sret_taken      (i_sret_taken     ),
    .i_dret_taken      (i_dret_taken     ),
    .i_dret_prv        (i_dret_prv       ),

    .i_instr_retired    (i_instr_retired   ),
    .i_instr_retired_more (i_instr_retired_more ),
    .i_dmem_error         (i_dmem_error         ),
    .i_pmu_events         (i_pmu_events         ),
    .i_pmu_freeze         (i_pmu_freeze         ),

    .i_fflags_valid  (i_fflags_valid ),
    .i_fflags_set    (i_fflags_set   ),
    .i_fs_dirty      (i_fs_dirty     ),

    .o_current_privilege  (o_curr_priv   ),
    .o_mstatus            (o_mstatus     ),
    .o_mstatus_mie        (o_mstatus_mie ),
    .o_mstatus_fs         (o_mstatus_fs  ),
    .o_mcounteren     (o_mcounteren    ),
    .o_pmpcfg         (o_pmpcfg        ),
    .o_pmpaddr        (o_pmpaddr       ),
    .o_mie            (o_mie           ),
    .o_mip            (o_mip           ),
    .o_mepc           (o_mepc          ),
    .o_trap_vector    (o_trap_vector   ),
    .o_frm            (o_frm           )
);

assign o_lsu_idle          = lsu_ready                                    ;
assign o_lsu_drained       = lsu_drained                                  ;
assign o_lsu_int_pending   = lsq_int_pending | lsu_active_int_pending     ;
assign o_lsu_float_pending = lsq_float_pending | lsu_active_float_pending ;
assign o_mul_idle          = mul_idle                                     ;
assign o_mul_empty         = mul_empty                                    ;
assign o_mul_int_pending   = mul_int_pending                              ;
assign o_div_idle          = div_idle                                     ;

assign o_alu_wb_pkg  = alu_wb_pkg  ;
assign o_bru_wb_pkg  = bru_wb_pkg  ;
assign o_lsu_wb_pkg  = lsu_wb_pkg  ;
assign o_mul_wb_pkg  = mul_wb_pkg  ;
assign o_div_wb_pkg  = div_wb_pkg  ;
assign o_csr_wb_pkg  = csr_wb_pkg  ;
assign o_bru_prd_pkg = bru_prd_pkg ;
assign o_branch_miss = branch_miss ;

endmodule
