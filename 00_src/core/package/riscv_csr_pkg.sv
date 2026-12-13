/*
 * Filename    : riscv_csr_pkg.sv
 * Module Name : riscv_csr_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the riscv csr pkg block.
 */

`include "global_defines.svh"
package riscv_csr_pkg;

typedef enum logic [1:0] {
    MACHINE     = 2'b11 ,
    HYPERVISOR  = 2'b10 ,
    SUPERVISOR  = 2'b01 ,
    USER        = 2'b00
} priviledge_t ;

typedef enum logic [1:0] {
    EXT_OFF     = 2'b00 ,
    EXT_INITIAL = 2'b01 ,
    EXT_CLEAN   = 2'b10 ,
    EXT_DIRTY   = 2'b11
} ext_state_t ;

typedef struct packed {
    logic [1:0] MXL         ;
    logic [3:0] wpri1       ;
    logic       Z_extension ;
    logic       Y_extension ;
    logic       X_extension ;
    logic       wpri0       ;
    logic       V_extension ;
    logic       U_mode      ;
    logic       T_extension ;
    logic       S_mode      ;
    logic       R_extension ;
    logic       Q_extension ;
    logic       P_extension ;
    logic       O_extension ;
    logic       U_interrupt ;
    logic       M_extension ;
    logic       L_extension ;
    logic       K_extension ;
    logic       J_extension ;
    logic       I_extension ;
    logic       H_extension ;
    logic       G_extension ;
    logic       F_extension ;
    logic       E_extension ;
    logic       D_extension ;
    logic       C_extension ;
    logic       B_extension ;
    logic       A_extension ;
} csr_misa_t ;

typedef struct packed {
    logic       SD    ;
    logic [5:0] wpri3 ;
    logic       SDT   ;
    logic       SPELP ;
    logic       TSR   ;
    logic       TW    ;
    logic       TVM   ;
    logic       MXR   ;
    logic       SUM   ;
    logic       MPRV  ;
    logic [1:0] XS    ;
    logic [1:0] FS    ;
    logic [1:0] MPP   ;
    logic [1:0] VS    ;
    logic       SPP   ;
    logic       MPIE  ;
    logic       UBE   ;
    logic       SPIE  ;
    logic       wpri2 ;
    logic       MIE   ;
    logic       wpri1 ;
    logic       SIE   ;
    logic       wpri0 ;
} csr_mstatus_t ;

typedef struct packed {
    logic [29:0] BASE ;
    logic [1:0]  MODE ;
} csr_mtvec_t ;

typedef struct packed {
    logic [31:0] MEPC ;
} csr_mepc_t ;

typedef struct packed {
    logic        INTERRUPT ;
    logic [30:0] CODE      ;
} csr_mcause_t ;

typedef struct packed {
    logic [15:0] wpri7  ;
    logic [1:0]  wpri6  ;
    logic        LCOFIE ;
    logic        wpri8  ;
    logic        MEIE  ;
    logic        wpri5 ;
    logic        SEIE  ;
    logic        wpri4 ;
    logic        MTIE  ;
    logic        wpri3 ;
    logic        STIE  ;
    logic        wpri2 ;
    logic        MSIE  ;
    logic        wpri1 ;
    logic        SSIE  ;
    logic        wpri0 ;
} csr_mie_t ;

typedef struct packed {
    logic [15:0] wpri7  ;
    logic [1:0]  wpri6  ;
    logic        LCOFIP ;
    logic        wpri8  ;
    logic        MEIP  ;
    logic        wpri5 ;
    logic        SEIP  ;
    logic        wpri4 ;
    logic        MTIP  ;
    logic        wpri3 ;
    logic        STIP  ;
    logic        wpri2 ;
    logic        MSIP  ;
    logic        wpri1 ;
    logic        SSIP  ;
    logic        wpri0 ;
} csr_mip_t ;

typedef struct packed {
    logic [31:0] mtval ;
} csr_mtval_t ;

typedef struct packed {
    logic [31:0] mscratch ;
} csr_mscratch_t ;

typedef struct packed {
    logic [23:0] wpri ;
    logic [2:0]  FRM  ;
    logic        NV   ;
    logic        DZ   ;
    logic        OF   ;
    logic        UF   ;
    logic        NX   ;
} csr_fcsr_t ;

parameter int unsigned PMU_NUM_CNT  = `PMU_NUM_COUNTERS                          ;
parameter logic [28:0] PMU_HPM_MASK = 29'((64'd1 << PMU_NUM_CNT) - 64'd1)       ;

parameter int unsigned PMU_EVT_NUM          = 32    ;
parameter logic [7:0]  PMU_EVT_NONE         = 8'h00 ;
parameter logic [7:0]  PMU_EVT_CYCLE        = 8'h01 ;
parameter logic [7:0]  PMU_EVT_INSTRET      = 8'h02 ;
parameter logic [7:0]  PMU_EVT_ALU          = 8'h03 ;
parameter logic [7:0]  PMU_EVT_LOAD         = 8'h04 ;
parameter logic [7:0]  PMU_EVT_STORE        = 8'h05 ;
parameter logic [7:0]  PMU_EVT_ATOMIC       = 8'h06 ;
parameter logic [7:0]  PMU_EVT_BRANCH       = 8'h07 ;
parameter logic [7:0]  PMU_EVT_JUMP         = 8'h08 ;
parameter logic [7:0]  PMU_EVT_MISPREDICT   = 8'h09 ;
parameter logic [7:0]  PMU_EVT_MUL          = 8'h0A ;
parameter logic [7:0]  PMU_EVT_DIV          = 8'h0B ;
parameter logic [7:0]  PMU_EVT_FPU          = 8'h0C ;
parameter logic [7:0]  PMU_EVT_CSR          = 8'h0D ;
parameter logic [7:0]  PMU_EVT_EXCEPTION    = 8'h0E ;
parameter logic [7:0]  PMU_EVT_INTERRUPT    = 8'h0F ;
parameter logic [7:0]  PMU_EVT_FETCH_EMPTY  = 8'h10 ;
parameter logic [7:0]  PMU_EVT_ISSUE_STALL  = 8'h11 ;
parameter logic [7:0]  PMU_EVT_ITLB_MISS    = 8'h13 ;
parameter logic [7:0]  PMU_EVT_DTLB_MISS    = 8'h14 ;
parameter logic [7:0]  PMU_EVT_PTW_ACCESS   = 8'h15 ;
parameter logic [7:0]  PMU_EVT_ICACHE_MISS  = 8'h16 ;
parameter logic [7:0]  PMU_EVT_DCACHE_MISS  = 8'h17 ;
parameter logic [7:0]  PMU_EVT_DCACHE_WB    = 8'h18 ;
parameter logic [7:0]  PMU_EVT_DMEM_UNCACHED= 8'h19 ;
parameter logic [7:0]  PMU_EVT_IMEM_REQ     = 8'h1A ;
parameter logic [7:0]  PMU_EVT_DMEM_REQ     = 8'h1B ;

parameter int unsigned PMU_SOC_EVT_NUM      = 4     ;

typedef struct packed {
    logic [28:0] HPM   ;
    logic        IR    ;
    logic        wpri0 ;
    logic        CY    ;
} csr_mcountinhibit_t ;

typedef struct packed {
    logic [28:0] HPM ;
    logic        IR  ;
    logic        TM  ;
    logic        CY  ;
} csr_mcounteren_t ;

typedef struct packed {
    logic [29:0] BASE ;
    logic [1:0]  MODE ;
} csr_stvec_t ;

typedef struct packed {
    logic [31:0] SEPC ;
} csr_sepc_t ;

typedef struct packed {
    logic        INTERRUPT ;
    logic [30:0] CODE      ;
} csr_scause_t ;

typedef struct packed {
    logic [31:0] stval ;
} csr_stval_t ;

typedef struct packed {
    logic [31:0] sscratch ;
} csr_sscratch_t ;

typedef struct packed {
    logic        MODE ;
    logic [8:0]  ASID ;
    logic [21:0] PPN  ;
} csr_satp_t ;

parameter logic        SATP_MODE_BARE          = 1'b0    ;
parameter logic        SATP_MODE_SV32          = 1'b1    ;

typedef struct packed {
    logic [28:0] HPM ;
    logic        IR  ;
    logic        TM  ;
    logic        CY  ;
} csr_scounteren_t ;

typedef struct packed {
    logic [31:0] medeleg ;
} csr_medeleg_t ;

typedef struct packed {
    logic [31:0] mideleg ;
} csr_mideleg_t ;

parameter logic [11:0] CSR_ADDR_FFLAGS         = 12'h001 ;
parameter logic [11:0] CSR_ADDR_FRM            = 12'h002 ;
parameter logic [11:0] CSR_ADDR_FCSR           = 12'h003 ;

parameter logic [11:0] CSR_ADDR_SSTATUS        = 12'h100 ;
parameter logic [11:0] CSR_ADDR_SIE            = 12'h104 ;
parameter logic [11:0] CSR_ADDR_STVEC          = 12'h105 ;
parameter logic [11:0] CSR_ADDR_SCOUNTEREN     = 12'h106 ;

parameter logic [11:0] CSR_ADDR_SSCRATCH       = 12'h140 ;
parameter logic [11:0] CSR_ADDR_SEPC           = 12'h141 ;
parameter logic [11:0] CSR_ADDR_SCAUSE         = 12'h142 ;
parameter logic [11:0] CSR_ADDR_STVAL          = 12'h143 ;
parameter logic [11:0] CSR_ADDR_SIP            = 12'h144 ;

parameter logic [11:0] CSR_ADDR_SATP           = 12'h180 ;

parameter logic [11:0] CSR_ADDR_PMPCFG0        = 12'h3A0 ;
parameter logic [11:0] CSR_ADDR_PMPCFG1        = 12'h3A1 ;
parameter logic [11:0] CSR_ADDR_PMPCFG2        = 12'h3A2 ;
parameter logic [11:0] CSR_ADDR_PMPCFG3        = 12'h3A3 ;
parameter logic [11:0] CSR_ADDR_PMPADDR0       = 12'h3B0 ;
parameter logic [11:0] CSR_ADDR_PMPADDR15      = 12'h3BF ;

parameter int unsigned PMP_NUM_ENTRY           = 16      ;

parameter logic [11:0] CSR_ADDR_MVENDORID      = 12'hF11 ;
parameter logic [11:0] CSR_ADDR_MARCHID        = 12'hF12 ;
parameter logic [11:0] CSR_ADDR_MIMPID         = 12'hF13 ;
parameter logic [11:0] CSR_ADDR_MHARTID        = 12'hF14 ;
parameter logic [11:0] CSR_ADDR_MCONFIGPTR     = 12'hF15 ;

parameter logic [11:0] CSR_ADDR_MSTATUS        = 12'h300 ;
parameter logic [11:0] CSR_ADDR_MISA           = 12'h301 ;
parameter logic [11:0] CSR_ADDR_MEDELEG        = 12'h302 ;
parameter logic [11:0] CSR_ADDR_MIDELEG        = 12'h303 ;
parameter logic [11:0] CSR_ADDR_MIE            = 12'h304 ;
parameter logic [11:0] CSR_ADDR_MTVEC          = 12'h305 ;
parameter logic [11:0] CSR_ADDR_MCOUNTEREN     = 12'h306 ;
parameter logic [11:0] CSR_ADDR_MSTATUSH       = 12'h310 ;

parameter logic [11:0] CSR_ADDR_MSCRATCH       = 12'h340 ;
parameter logic [11:0] CSR_ADDR_MEPC           = 12'h341 ;
parameter logic [11:0] CSR_ADDR_MCAUSE         = 12'h342 ;
parameter logic [11:0] CSR_ADDR_MTVAL          = 12'h343 ;
parameter logic [11:0] CSR_ADDR_MIP            = 12'h344 ;

parameter logic [11:0] CSR_ADDR_MCOUNTINHIBIT  = 12'h320 ;
parameter logic [11:0] CSR_ADDR_MCYCLE         = 12'hB00 ;
parameter logic [11:0] CSR_ADDR_MINSTRET       = 12'hB02 ;
parameter logic [11:0] CSR_ADDR_MCYCLEH        = 12'hB80 ;
parameter logic [11:0] CSR_ADDR_MINSTRETH      = 12'hB82 ;

parameter logic [11:0] CSR_ADDR_MENVCFG        = 12'h30A ;
parameter logic [11:0] CSR_ADDR_MENVCFGH       = 12'h31A ;
parameter logic [11:0] CSR_ADDR_SENVCFG        = 12'h10A ;
parameter logic [11:0] CSR_ADDR_MEDELEGH       = 12'h312 ;

parameter logic [11:0] CSR_ADDR_MHPMCNT_LO     = 12'hB03 ;
parameter logic [11:0] CSR_ADDR_MHPMCNT_HI     = 12'hB1F ;
parameter logic [11:0] CSR_ADDR_MHPMCNTH_LO    = 12'hB83 ;
parameter logic [11:0] CSR_ADDR_MHPMCNTH_HI    = 12'hB9F ;
parameter logic [11:0] CSR_ADDR_MHPMEVT_LO     = 12'h323 ;
parameter logic [11:0] CSR_ADDR_MHPMEVT_HI     = 12'h33F ;
parameter logic [11:0] CSR_ADDR_HPMCNT_LO      = 12'hC03 ;
parameter logic [11:0] CSR_ADDR_HPMCNT_HI      = 12'hC1F ;
parameter logic [11:0] CSR_ADDR_HPMCNTH_LO     = 12'hC83 ;
parameter logic [11:0] CSR_ADDR_HPMCNTH_HI     = 12'hC9F ;
parameter logic [11:0] CSR_ADDR_MHPMEVTH_LO    = 12'h723 ;
parameter logic [11:0] CSR_ADDR_MHPMEVTH_HI    = 12'h73F ;
parameter logic [11:0] CSR_ADDR_MCYCLECFG      = 12'h321 ;
parameter logic [11:0] CSR_ADDR_MINSTRETCFG    = 12'h322 ;
parameter logic [11:0] CSR_ADDR_MCYCLECFGH     = 12'h721 ;
parameter logic [11:0] CSR_ADDR_MINSTRETCFGH   = 12'h722 ;
parameter logic [11:0] CSR_ADDR_SCOUNTOVF      = 12'hDA0 ;

parameter logic [11:0] CSR_ADDR_CYCLE          = 12'hC00 ;
parameter logic [11:0] CSR_ADDR_TIME           = 12'hC01 ;
parameter logic [11:0] CSR_ADDR_INSTRET        = 12'hC02 ;
parameter logic [11:0] CSR_ADDR_CYCLEH         = 12'hC80 ;
parameter logic [11:0] CSR_ADDR_TIMEH          = 12'hC81 ;
parameter logic [11:0] CSR_ADDR_INSTRETH       = 12'hC82 ;

parameter logic [4:0]  EXC_INSTR_ADDR_MISALIGN = 5'd0    ;
parameter logic [4:0]  EXC_INSTR_ACCESS_FAULT  = 5'd1    ;
parameter logic [4:0]  EXC_ILLEGAL_INSTR       = 5'd2    ;
parameter logic [4:0]  EXC_BREAKPOINT          = 5'd3    ;
parameter logic [4:0]  EXC_LOAD_ADDR_MISALIGN  = 5'd4    ;
parameter logic [4:0]  EXC_LOAD_ACCESS_FAULT   = 5'd5    ;
parameter logic [4:0]  EXC_STORE_ADDR_MISALIGN = 5'd6    ;
parameter logic [4:0]  EXC_STORE_ACCESS_FAULT  = 5'd7    ;
parameter logic [4:0]  EXC_ECALL_FROM_U        = 5'd8    ;
parameter logic [4:0]  EXC_ECALL_FROM_S        = 5'd9    ;
parameter logic [4:0]  EXC_ECALL_FROM_M        = 5'd11   ;
parameter logic [4:0]  EXC_INSTR_PAGE_FAULT    = 5'd12   ;
parameter logic [4:0]  EXC_LOAD_PAGE_FAULT     = 5'd13   ;
parameter logic [4:0]  EXC_STORE_PAGE_FAULT    = 5'd15   ;

parameter logic [4:0]  IRQ_S_SOFTWARE          = 5'd1    ;
parameter logic [4:0]  IRQ_M_SOFTWARE          = 5'd3    ;
parameter logic [4:0]  IRQ_S_TIMER             = 5'd5    ;
parameter logic [4:0]  IRQ_M_TIMER             = 5'd7    ;
parameter logic [4:0]  IRQ_S_EXTERNAL          = 5'd9    ;
parameter logic [4:0]  IRQ_M_EXTERNAL          = 5'd11   ;
parameter logic [4:0]  IRQ_LCOFI               = 5'd13   ;

endpackage
