/*
 * Filename    : csr_access_check.sv
 * Module Name : csr_access_check
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Legality check of a Zicsr access, evaluated in the Decode stage.
 */

`include "global_defines.svh"

import riscv_csr_pkg::*;

module csr_access_check (

    input  logic [11:0]       i_csr_addr          ,
    input  logic [5:0]        i_csr_op            ,
    input  logic [4:0]        i_rs1_addr          ,
    input  logic [4:0]        i_uimm              ,
    input  logic              i_zicsr_en          ,
    input  logic              i_debug_mode        ,
    input  priviledge_t       i_curr_priv         ,
    input  logic [1:0]        i_mstatus_fs        ,
    input  csr_mcounteren_t   i_mcounteren        ,
    output logic              o_addr_valid        ,
    output logic              o_illegal_access
);

logic op_csrrw     ;
logic op_csrrs     ;
logic op_csrrc     ;
logic op_csrrwi    ;
logic op_csrrsi    ;
logic op_csrrci    ;
logic write_always ;
logic write_set    ;
logic write_seti   ;
logic csr_write    ;

assign op_csrrw     = i_csr_op[0]                                        ;
assign op_csrrs     = i_csr_op[1]                                        ;
assign op_csrrc     = i_csr_op[2]                                        ;
assign op_csrrwi    = i_csr_op[3]                                        ;
assign op_csrrsi    = i_csr_op[4]                                        ;
assign op_csrrci    = i_csr_op[5]                                        ;
assign write_always = (op_csrrw  | op_csrrwi)                            ;
assign write_set    = (op_csrrs  | op_csrrc ) & (i_rs1_addr != 5'b00000) ;
assign write_seti   = (op_csrrsi | op_csrrci) & (i_uimm     != 5'b00000) ;
assign csr_write    = (write_always) | (write_set) | (write_seti)        ;

logic hit_float      ;
logic hit_counter    ;
logic hit_info       ;
logic hit_setup      ;
logic hit_handle     ;
logic hit_mcounter   ;
logic hit_pmp        ;
logic hit_envcfg     ;
logic hit_hpm        ;
logic hit_pmu_cfg    ;
logic hit_debug      ;
logic addr_valid ;

assign hit_float = (i_csr_addr == CSR_ADDR_FFLAGS) | (i_csr_addr == CSR_ADDR_FRM) | (i_csr_addr == CSR_ADDR_FCSR) ;

assign hit_counter  = (i_csr_addr == CSR_ADDR_CYCLE     ) |
                      (i_csr_addr == CSR_ADDR_TIME      ) |
                      (i_csr_addr == CSR_ADDR_TIMEH     ) |
                      (i_csr_addr == CSR_ADDR_CYCLEH    ) |
                      (i_csr_addr == CSR_ADDR_INSTRET   ) |
                      (i_csr_addr == CSR_ADDR_INSTRETH  );

assign hit_info     = (i_csr_addr == CSR_ADDR_MVENDORID ) |
                      (i_csr_addr == CSR_ADDR_MARCHID   ) |
                      (i_csr_addr == CSR_ADDR_MIMPID    ) |
                      (i_csr_addr == CSR_ADDR_MHARTID   ) |
                      (i_csr_addr == CSR_ADDR_MCONFIGPTR);

assign hit_setup    = (i_csr_addr == CSR_ADDR_MSTATUS   ) |
                      (i_csr_addr == CSR_ADDR_MCOUNTEREN) |
                      (i_csr_addr == CSR_ADDR_MISA      ) |
                      (i_csr_addr == CSR_ADDR_MIE       ) |
                      (i_csr_addr == CSR_ADDR_MTVEC     ) |
                      (i_csr_addr == CSR_ADDR_MSTATUSH  );

assign hit_handle   = (i_csr_addr == CSR_ADDR_MSCRATCH  ) |
                      (i_csr_addr == CSR_ADDR_MEPC      ) |
                      (i_csr_addr == CSR_ADDR_MCAUSE    ) |
                      (i_csr_addr == CSR_ADDR_MTVAL     ) |
                      (i_csr_addr == CSR_ADDR_MIP       );

assign hit_pmp = ((i_csr_addr >= CSR_ADDR_PMPCFG0 ) & (i_csr_addr <= CSR_ADDR_PMPCFG3 )) | ((i_csr_addr >= CSR_ADDR_PMPADDR0) & (i_csr_addr <= CSR_ADDR_PMPADDR15)) ;

assign hit_mcounter = (i_csr_addr == CSR_ADDR_MCOUNTINHIBIT) |
                      (i_csr_addr == CSR_ADDR_MCYCLE       ) |
                      (i_csr_addr == CSR_ADDR_MCYCLEH      ) |
                      (i_csr_addr == CSR_ADDR_MINSTRET     ) |
                      (i_csr_addr == CSR_ADDR_MINSTRETH    );

assign hit_envcfg     = (i_csr_addr == CSR_ADDR_MENVCFG   ) |
                        (i_csr_addr == CSR_ADDR_MENVCFGH  ) |
                        (i_csr_addr == CSR_ADDR_MEDELEGH  ) ;

assign hit_hpm        = ((i_csr_addr >= CSR_ADDR_MHPMCNT_LO ) & (i_csr_addr <= CSR_ADDR_MHPMCNT_HI )) |
                        ((i_csr_addr >= CSR_ADDR_MHPMCNTH_LO) & (i_csr_addr <= CSR_ADDR_MHPMCNTH_HI)) |
                        ((i_csr_addr >= CSR_ADDR_MHPMEVT_LO ) & (i_csr_addr <= CSR_ADDR_MHPMEVT_HI )) |
                        ((i_csr_addr >= CSR_ADDR_HPMCNT_LO  ) & (i_csr_addr <= CSR_ADDR_HPMCNT_HI  )) |
                        ((i_csr_addr >= CSR_ADDR_HPMCNTH_LO ) & (i_csr_addr <= CSR_ADDR_HPMCNTH_HI )) |
                        ((i_csr_addr >= CSR_ADDR_MHPMEVTH_LO) & (i_csr_addr <= CSR_ADDR_MHPMEVTH_HI));

assign hit_pmu_cfg    = (i_csr_addr == CSR_ADDR_MCYCLECFG   ) | (i_csr_addr == CSR_ADDR_MINSTRETCFG ) |
                        (i_csr_addr == CSR_ADDR_MCYCLECFGH  ) | (i_csr_addr == CSR_ADDR_MINSTRETCFGH) ;

assign hit_debug    = (i_debug_mode) & (i_csr_addr[11:2] == 10'h1EC) ;

assign addr_valid   = (hit_float ) | (hit_counter) | (hit_info    ) | (hit_debug  ) |
                      (hit_setup ) | (hit_handle ) | (hit_mcounter) |
                      (hit_pmp    ) |
                      (hit_envcfg) | (hit_hpm    ) | (hit_pmu_cfg )
                      ;

logic [1:0] addr_priv_level ;
logic       addr_read_only  ;
logic       priv_too_low    ;
logic       write_read_only ;
logic       addr_unknown    ;
logic       float_disabled  ;
logic       hit_cycle       ;
logic       hit_instret     ;
logic       hit_time        ;
logic       hit_hpm_shadow  ;
logic [4:0] hpm_index       ;
logic       below_machine   ;
logic       counter_denied  ;
logic       hpm_denied      ;
logic       in_user         ;

assign addr_priv_level = (i_csr_addr[9:8])                 ;
assign addr_read_only  = (i_csr_addr[11] & i_csr_addr[10]) ;

assign priv_too_low    = (addr_priv_level > 2'(i_curr_priv)) & (~hit_debug) ;
assign write_read_only = (csr_write) & (addr_read_only)      ;
assign addr_unknown    = (~addr_valid)                       ;

assign float_disabled = (hit_float) & (i_mstatus_fs == 2'(EXT_OFF)) ;

assign hit_cycle      = (i_csr_addr == CSR_ADDR_CYCLE  ) | (i_csr_addr == CSR_ADDR_CYCLEH  )                                                                                      ;
assign hit_instret    = (i_csr_addr == CSR_ADDR_INSTRET) | (i_csr_addr == CSR_ADDR_INSTRETH)                                                                                      ;
assign hit_time       = (i_csr_addr == CSR_ADDR_TIME   ) | (i_csr_addr == CSR_ADDR_TIMEH   )                                                                                      ;
assign hit_hpm_shadow = ((i_csr_addr >= CSR_ADDR_HPMCNT_LO ) & (i_csr_addr <= CSR_ADDR_HPMCNT_HI )) | ((i_csr_addr >= CSR_ADDR_HPMCNTH_LO) & (i_csr_addr <= CSR_ADDR_HPMCNTH_HI)) ;
assign hpm_index      = i_csr_addr[4:0] - 5'd3                                                                                                                                    ;
assign below_machine  = (i_curr_priv != MACHINE)                                                                                                                                  ;
assign in_user        = (i_curr_priv == USER   )                                                                                                                                  ;
assign hpm_denied     = (below_machine & hit_hpm_shadow & ~i_mcounteren.HPM[hpm_index]) | (in_user       & hit_hpm_shadow)                         ;

assign counter_denied  = ( (below_machine) & ( (hit_cycle   & ~i_mcounteren.CY) |
                                               (hit_time    & ~i_mcounteren.TM) |
                                               (hit_instret & ~i_mcounteren.IR) ) ) |
                         ( (in_user      ) & ( (hit_cycle) | (hit_time) | (hit_instret) ) ) |
                         (hpm_denied);

assign o_addr_valid = (addr_valid) ;
assign o_illegal_access = (i_zicsr_en) & ( (addr_unknown   ) |
                                           (write_read_only) |
                                           (priv_too_low   ) |
                                           (float_disabled ) |
                                           (counter_denied ) );

`ifdef SIM
    logic [1:0] db_curr_priv      ;
    logic       db_mcounteren_IR  ;
    logic       db_mcounteren_TM  ;
    logic       db_mcounteren_CY  ;
    logic       db_counter_denied ;

    always_comb begin
        db_curr_priv      = 2'(i_curr_priv) ;
        db_mcounteren_IR  = i_mcounteren.IR ;
        db_mcounteren_TM  = i_mcounteren.TM ;
        db_mcounteren_CY  = i_mcounteren.CY ;
        db_counter_denied = counter_denied  ;
    end
`endif

endmodule
