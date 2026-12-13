/*
 * Filename    : csr_mscratch.sv
 * Module Name : csr_mscratch
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Scratch register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mscratch_t;
import riscv_csr_pkg::CSR_ADDR_MSCRATCH;

module csr_mscratch (

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  logic [31:0]       i_csr_wdata    ,
    input  logic [11:0]       i_csr_waddr    ,
    input  logic              i_csr_wren     ,
    output csr_mscratch_t     o_mscratch
);

csr_mscratch_t mscratch_q        ;
logic          mscratch_wren     ;
logic          mscratch_addr_hit ;

assign mscratch_addr_hit = (i_csr_waddr == CSR_ADDR_MSCRATCH) ;
assign mscratch_wren     = (i_csr_wren & mscratch_addr_hit  ) ;

prim_register #(.WIDTH($bits(mscratch_q))) u_mscratch_reg (
    .i_clk   (i_clk         ),
    .i_rstn  (i_rstn        ),
    .i_en    (mscratch_wren ),
    .i_d     (i_csr_wdata   ),
    .o_q     (mscratch_q    )
);

assign o_mscratch = mscratch_q ;

endmodule
