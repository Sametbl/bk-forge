/*
 * Filename    : priv_instr_check.sv
 * Module Name : priv_instr_check
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Legality check of a privileged instruction, evaluated in Decode.
 */

`include "global_defines.svh"

import riscv_csr_pkg::*;

module priv_instr_check (
    input  logic         i_mret         ,
    input  logic         i_sret         ,
    input  logic         i_dret         ,
    input  logic         i_wfi          ,
    input  logic         i_sfence_vma   ,

    input  priviledge_t  i_curr_priv    ,
    input  logic         i_mstatus_tw   ,
    input  logic         i_debug_mode   ,
    output logic         o_illegal_priv
);

logic in_machine    ;
logic below_machine ;

assign in_machine    = (i_curr_priv == MACHINE) ;
assign below_machine = (~in_machine           ) ;

logic mret_illegal   ;
logic sret_illegal   ;
logic dret_illegal   ;
logic wfi_illegal    ;
logic sfence_illegal ;

assign mret_illegal   = (i_mret) & (below_machine)                 ;
assign dret_illegal   = (i_dret) & (~i_debug_mode)                 ;
assign sret_illegal   = (i_sret)                                   ;
assign wfi_illegal    = (i_wfi) & (below_machine) & (i_mstatus_tw) ;
assign sfence_illegal = (i_sfence_vma)                             ;

assign o_illegal_priv = (mret_illegal) | (sret_illegal) | (dret_illegal) | (wfi_illegal ) | (sfence_illegal) ;

`ifdef SIM
    logic [1:0] db_curr_priv    ;
    logic       db_mret_illegal ;
    logic       db_sret_illegal ;
    logic       db_dret_illegal ;
    logic       db_wfi_illegal  ;

    always_comb begin
        db_curr_priv    = 2'(i_curr_priv) ;
        db_mret_illegal = mret_illegal    ;
        db_sret_illegal = sret_illegal    ;
        db_dret_illegal = dret_illegal    ;
        db_wfi_illegal  = wfi_illegal     ;
    end
`endif

endmodule
