/*
 * Filename    : csr_mepc.sv
 * Module Name : csr_mepc
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Exception Program Counter register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mepc_t;
import riscv_csr_pkg::CSR_ADDR_MEPC;

module csr_mepc (

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic [31:0]  i_csr_wdata         ,
    input  logic [11:0]  i_csr_waddr         ,
    input  logic         i_csr_wren          ,

    input  logic         i_trap_taken        ,
    input  logic [31:0]  i_interrupted_pc    ,
    output csr_mepc_t    o_mepc
);

localparam logic [31:0] ALIGN_MASK = `MEPC_ALIGN_MASK ;

csr_mepc_t mepc_d        ;
csr_mepc_t mepc_q        ;
logic      mepc_addr_hit ;
logic      mepc_wren     ;
logic      mepc_update   ;

assign mepc_addr_hit = (i_csr_waddr == CSR_ADDR_MEPC) ;
assign mepc_wren     = (i_csr_wren  & mepc_addr_hit ) ;
assign mepc_update   = (mepc_wren   | i_trap_taken  ) ;

always_comb begin : mepc_value_assignment
    if      (i_trap_taken) mepc_d.MEPC = (i_interrupted_pc & ALIGN_MASK) ;
    else                   mepc_d.MEPC = (i_csr_wdata      & ALIGN_MASK) ;
end

prim_register #(.WIDTH($bits(mepc_q))) u_mepc_reg (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (mepc_update ),
    .i_d     (mepc_d      ),
    .o_q     (mepc_q      )
);

assign o_mepc = mepc_q ;

endmodule
