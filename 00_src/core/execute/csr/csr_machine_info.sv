/*
 * Filename    : csr_machine_info.sv
 * Module Name : csr_machine_info
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Information registers.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_machine_info #(
    parameter logic [31:0] HART_ID    = 32'h0000_0000 ,
    parameter logic [31:0] VENDOR_ID  = 32'h0000_0000 ,
    parameter logic [31:0] ARCH_ID    = 32'h0000_0000 ,
    parameter logic [31:0] IMP_ID     = 32'h0000_0000 ,
    parameter logic [31:0] CONFIG_PTR = 32'h0000_0000
)(
    output logic [31:0]  o_mvendorid    ,
    output logic [31:0]  o_marchid      ,
    output logic [31:0]  o_mimpid       ,
    output logic [31:0]  o_mhartid      ,
    output logic [31:0]  o_mconfigptr
);

assign o_mvendorid  = VENDOR_ID  ;
assign o_marchid    = ARCH_ID    ;
assign o_mimpid     = IMP_ID     ;
assign o_mhartid    = HART_ID    ;
assign o_mconfigptr = CONFIG_PTR ;

endmodule
