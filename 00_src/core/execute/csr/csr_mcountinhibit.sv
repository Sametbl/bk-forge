/*
 * Filename    : csr_mcountinhibit.sv
 * Module Name : csr_mcountinhibit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Counter Inhibit register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_mcountinhibit (

    input  logic                   i_clk               ,
    input  logic                   i_rstn              ,

    input  logic [31:0]            i_csr_wdata         ,
    input  logic [11:0]            i_csr_waddr         ,
    input  logic                   i_csr_wren          ,
    output csr_mcountinhibit_t     o_mcountinhibit
);

csr_mcountinhibit_t mcountinhibit_d        ;
csr_mcountinhibit_t mcountinhibit_q        ;
logic               mcountinhibit_addr_hit ;
logic               mcountinhibit_wren     ;

assign mcountinhibit_addr_hit = (i_csr_waddr == CSR_ADDR_MCOUNTINHIBIT) ;
assign mcountinhibit_wren     = (i_csr_wren  & mcountinhibit_addr_hit ) ;

always_comb begin : mcountinhibit_bit_assignment
    mcountinhibit_d.HPM   = i_csr_wdata[31:3] & PMU_HPM_MASK ;
    mcountinhibit_d.IR    = i_csr_wdata[2] ;
    mcountinhibit_d.wpri0 = 1'b0           ;
    mcountinhibit_d.CY    = i_csr_wdata[0] ;
end

prim_register #(.WIDTH($bits(mcountinhibit_q))) u_mcountinhibit_reg (
    .i_clk   (i_clk              ),
    .i_rstn  (i_rstn             ),
    .i_en    (mcountinhibit_wren ),
    .i_d     (mcountinhibit_d    ),
    .o_q     (mcountinhibit_q    )
);

assign o_mcountinhibit = mcountinhibit_q ;

endmodule
