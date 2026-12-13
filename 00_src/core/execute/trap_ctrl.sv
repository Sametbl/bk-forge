/*
 * Filename    : trap_ctrl.sv
 * Module Name : trap_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Trap controller.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import riscv_csr_pkg::*;

module trap_ctrl (

    input  priviledge_t  i_curr_priv              ,
    input  logic         i_mstatus_mie            ,
    input  csr_mie_t     i_mie                    ,
    input  csr_mip_t     i_mip                    ,
    input  logic [31:0]  i_mepc                   ,
    input  logic [31:0]  i_mtvec_vector           ,
    input  logic [31:0]  i_sepc                   ,

    input  dcd_trap_t    i_dcd_trap_pkg           ,
    input  logic         i_debug_ebreak           ,
    input  logic         i_debug_mode             ,
    input  logic         i_debug_step             ,
    input  logic         i_debug_trigger          ,

    input  logic         i_imem_fault_pend        ,
    input  logic [31:0]  i_imem_fault_pc          ,
    input  logic [31:0]  i_imem_fault_epc         ,

    input  lsu_trap_t    i_lsu_trap_pkg           ,
    input  logic         i_load_access_fault      ,
    input  logic         i_store_access_fault     ,
    input  logic         i_vector_memory_fault    ,
    input  logic         i_vector_memory_page     ,
    input  logic         i_vector_memory_store    ,
    input  logic [31:0]  i_vector_memory_pc       ,
    input  logic [31:0]  i_vector_memory_addr     ,
    input  logic         i_vector_busy            ,

    input  logic         i_imem_fault_page        ,

    input  logic         i_csr_wren               ,

    output logic         o_trap_taken             ,
    output logic [31:0]  o_trap_cause             ,
    output logic [31:0]  o_trap_value             ,
    output logic [31:0]  o_trap_epc               ,
    output logic         o_trap_interrupt         ,
    output logic [4:0]   o_trap_code              ,
    output logic [31:0]  o_trap_pc                ,
    output logic         o_async_take             ,
    output logic         o_mret_taken             ,
    output logic [31:0]  o_mret_pc                ,
    output logic         o_sret_taken             ,
    output logic [31:0]  o_sret_pc                ,

    output logic         o_debug_exception        ,
    output logic         o_kill                   ,
    output logic         o_flush
);

logic m_irq_enable ;
logic irq_meip     ;
logic irq_msip     ;
logic irq_mtip     ;
logic irq_lcofi    ;
logic irq_any      ;

assign m_irq_enable = (i_mstatus_mie) | (i_curr_priv != MACHINE) ;

assign irq_meip  = (i_mip.MEIP  ) & (i_mie.MEIE  ) & (m_irq_enable) ;
assign irq_msip  = (i_mip.MSIP  ) & (i_mie.MSIE  ) & (m_irq_enable) ;
assign irq_mtip  = (i_mip.MTIP  ) & (i_mie.MTIE  ) & (m_irq_enable) ;
assign irq_lcofi = (i_mip.LCOFIP) & (i_mie.LCOFIE) & (m_irq_enable) ;
assign irq_any   = ((irq_meip) | (irq_msip) | (irq_mtip) | (irq_lcofi)) & (~i_debug_step) ;

logic [4:0] irq_code ;

always_comb begin : interrupt_cause_priority
    if      (irq_meip) irq_code = IRQ_M_EXTERNAL ;
    else if (irq_msip) irq_code = IRQ_M_SOFTWARE ;
    else if (irq_mtip) irq_code = IRQ_M_TIMER    ;
    else               irq_code = IRQ_LCOFI      ;
end

logic issue              ;
logic issue_run          ;
logic instr_avail        ;
logic exc_load_misalign  ;
logic exc_store_misalign ;
logic exc_load_page      ;
logic exc_store_page     ;
logic exc_load_pmp       ;
logic exc_store_pmp      ;
logic exc_illegal        ;
logic exc_ecall          ;
logic exc_ebreak         ;
logic exc_sync_any       ;
logic imem_fault_take    ;
logic lsu_fault_take     ;
logic vector_fault_take  ;
logic irq_take           ;

assign issue       = (i_dcd_trap_pkg.issue      ) ;
assign issue_run   = (issue) & (~i_debug_trigger) ;
assign instr_avail = (i_dcd_trap_pkg.instr_avail) ;

assign exc_illegal        = (issue_run) & (i_dcd_trap_pkg.illegal_instr)                     ;
assign exc_ecall          = (issue_run) & (i_dcd_trap_pkg.ecall        )                     ;
assign exc_ebreak         = (issue_run) & (i_dcd_trap_pkg.ebreak       ) & (~i_debug_ebreak) ;
assign exc_load_misalign  = (issue_run) & (i_lsu_trap_pkg.load_misalign )                    ;
assign exc_store_misalign = (issue_run) & (i_lsu_trap_pkg.store_misalign)                    ;

assign exc_load_page  = (issue_run) & (i_lsu_trap_pkg.load_page_fault ) ;
assign exc_store_page = (issue_run) & (i_lsu_trap_pkg.store_page_fault) ;
assign exc_load_pmp   = (issue_run) & (i_lsu_trap_pkg.load_pmp_fault  ) ;
assign exc_store_pmp  = (issue_run) & (i_lsu_trap_pkg.store_pmp_fault ) ;

assign exc_sync_any = (exc_illegal       ) | (exc_ecall         ) | (exc_ebreak) |
                      (exc_load_misalign ) | (exc_store_misalign) |
                      (exc_load_page     ) | (exc_store_page    ) |
                      (exc_load_pmp      ) | (exc_store_pmp     );

assign imem_fault_take   = (i_imem_fault_pend) & (~instr_avail) & (~i_vector_busy) & (~i_csr_wren) ;
assign lsu_fault_take    = (i_load_access_fault) | (i_store_access_fault)          ;
assign vector_fault_take = i_vector_memory_fault                                   ;

assign irq_take = (irq_any) & (issue) & (~i_csr_wren) & (~i_vector_busy) ;

logic        trap_taken      ;
logic        trap_request    ;
logic        debug_exception ;
logic        trap_interrupt  ;
logic [4:0]  trap_code       ;
logic [31:0] trap_epc        ;
logic [31:0] trap_value      ;
logic [31:0] trap_pc         ;

assign trap_request    = (imem_fault_take) | (vector_fault_take) | (lsu_fault_take) | (irq_take) | (exc_sync_any)       ;
assign debug_exception = (i_debug_mode) & ((imem_fault_take) | (vector_fault_take) | (lsu_fault_take) | (exc_sync_any)) ;
assign trap_taken      = (trap_request) & (~i_debug_mode)                                                               ;

always_comb begin : trap_is_interrupt
    if      (imem_fault_take  ) trap_interrupt = 1'b0 ;
    else if (vector_fault_take) trap_interrupt = 1'b0 ;
    else if (lsu_fault_take   ) trap_interrupt = 1'b0 ;
    else if (irq_take         ) trap_interrupt = 1'b1 ;
    else                        trap_interrupt = 1'b0 ;
end

logic [4:0] ecall_code ;

always_comb begin : ecall_cause_by_privilege
    if      (i_curr_priv == MACHINE   ) ecall_code = EXC_ECALL_FROM_M ;
    else if (i_curr_priv == SUPERVISOR) ecall_code = EXC_ECALL_FROM_S ;
    else                                ecall_code = EXC_ECALL_FROM_U ;
end

always_comb begin : trap_cause_code
    if      (imem_fault_take    )       trap_code = (i_imem_fault_page ) ? EXC_INSTR_PAGE_FAULT
                                                                          : EXC_INSTR_ACCESS_FAULT ;
    else if (vector_fault_take) begin
        if      (i_vector_memory_page & i_vector_memory_store) trap_code = EXC_STORE_PAGE_FAULT   ;
        else if (i_vector_memory_page                        ) trap_code = EXC_LOAD_PAGE_FAULT    ;
        else if (i_vector_memory_store                       ) trap_code = EXC_STORE_ACCESS_FAULT ;
        else                                                   trap_code = EXC_LOAD_ACCESS_FAULT  ;
    end
    else if (i_load_access_fault)       trap_code = EXC_LOAD_ACCESS_FAULT  ;
    else if (i_store_access_fault)      trap_code = EXC_STORE_ACCESS_FAULT ;
    else if (irq_take           )       trap_code = irq_code               ;
    else if (exc_illegal        )       trap_code = EXC_ILLEGAL_INSTR      ;
    else if (exc_ecall          )       trap_code = ecall_code             ;
    else if (exc_ebreak         )       trap_code = EXC_BREAKPOINT         ;
    else if (exc_store_misalign )       trap_code = EXC_STORE_ADDR_MISALIGN;
    else if (exc_load_misalign  )       trap_code = EXC_LOAD_ADDR_MISALIGN ;
    else if (exc_store_page     )       trap_code = EXC_STORE_PAGE_FAULT   ;
    else if (exc_load_page      )       trap_code = EXC_LOAD_PAGE_FAULT    ;
    else if (exc_store_pmp      )       trap_code = EXC_STORE_ACCESS_FAULT ;
    else                                trap_code = EXC_LOAD_ACCESS_FAULT  ;
end

always_comb begin : trap_return_address

    if      (imem_fault_take  ) trap_epc = i_imem_fault_epc      ;
    else if (vector_fault_take) trap_epc = i_vector_memory_pc    ;
    else if (lsu_fault_take   ) trap_epc = i_lsu_trap_pkg.req_pc ;
    else                        trap_epc = i_dcd_trap_pkg.pc     ;
end

always_comb begin : trap_extra_information
    if      (imem_fault_take  ) trap_value = i_imem_fault_pc         ;
    else if (vector_fault_take) trap_value = i_vector_memory_addr    ;
    else if (lsu_fault_take   ) trap_value = i_lsu_trap_pkg.req_addr ;
    else if (irq_take         ) trap_value = 32'h0                   ;
    else if (exc_illegal      ) trap_value = i_dcd_trap_pkg.instr    ;
    else if (exc_ecall        ) trap_value = 32'h0                   ;
    else if (exc_ebreak       ) trap_value = i_dcd_trap_pkg.pc       ;
    else                        trap_value = i_lsu_trap_pkg.addr     ;
end

logic sret_taken ;

assign sret_taken = (issue_run) & (i_dcd_trap_pkg.sret) & (~trap_taken) ;

logic mret_taken ;

assign mret_taken = (issue_run) & (i_dcd_trap_pkg.mret) & (~trap_taken) ;

assign o_trap_taken     = (trap_taken                     )  ;
assign o_trap_cause     = {trap_interrupt, 26'h0, trap_code} ;
assign o_trap_value     = (trap_value                     )  ;
assign o_trap_epc       = (trap_epc                       )  ;
assign o_trap_interrupt = (trap_interrupt                 )  ;
assign o_trap_code      = (trap_code                      )  ;

assign trap_pc = i_mtvec_vector ;

assign o_trap_pc         = (trap_pc                        ) ;
assign o_async_take      = (irq_take) | (lsu_fault_take) | (vector_fault_take) ;
assign o_mret_taken      = (mret_taken                     ) ;
assign o_mret_pc         = (i_mepc                         ) ;
assign o_sret_taken      = (sret_taken                     ) ;
assign o_sret_pc         = (i_sepc                         ) ;
assign o_debug_exception = (debug_exception               )  ;

assign o_kill  = (trap_taken) | (debug_exception )          ;
assign o_flush = (trap_taken) | (mret_taken) | (sret_taken) ;

`ifdef SIM
    logic [31:0] db_trap_cause ;
    logic [31:0] db_trap_epc   ;
    logic [31:0] db_trap_value ;
    logic        db_trap_taken ;
    logic        db_mret_taken ;

    assign db_trap_cause = (o_trap_cause) ;
    assign db_trap_epc   = (o_trap_epc  ) ;
    assign db_trap_value = (o_trap_value) ;
    assign db_trap_taken = (o_trap_taken) ;
    assign db_mret_taken = (o_mret_taken) ;
`endif

endmodule
