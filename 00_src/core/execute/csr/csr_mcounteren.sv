/*
 * Filename    : csr_mcounteren.sv
 * Module Name : csr_mcounteren
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Counter Enable register.
 */

`include "global_defines.svh"

import riscv_csr_pkg::*;

module csr_mcounteren (

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  logic [31:0]       i_csr_wdata    ,
    input  logic [11:0]       i_csr_waddr    ,
    input  logic              i_csr_wren     ,
    output csr_mcounteren_t   o_mcounteren
);

csr_mcounteren_t mcounteren_d        ;
csr_mcounteren_t mcounteren_q        ;
logic            mcounteren_addr_hit ;
logic            mcounteren_wren     ;

assign mcounteren_addr_hit = (i_csr_waddr == CSR_ADDR_MCOUNTEREN) ;
assign mcounteren_wren     = (i_csr_wren  & mcounteren_addr_hit ) ;

always_comb begin : mcounteren_bit_assignment
    mcounteren_d.HPM = 29'h0 ;
    mcounteren_d.IR  = 1'b0  ;
    mcounteren_d.TM  = 1'b0  ;
    mcounteren_d.CY  = 1'b0  ;
end

prim_register #(.WIDTH($bits(mcounteren_q))) u_mcounteren_reg (
    .i_clk   (i_clk           ),
    .i_rstn  (i_rstn          ),
    .i_en    (mcounteren_wren ),
    .i_d     (mcounteren_d    ),
    .o_q     (mcounteren_q    )
);

assign o_mcounteren = mcounteren_q ;

`ifdef SIM
    logic [28:0] db_mcounteren_HPM ;
    logic        db_mcounteren_IR  ;
    logic        db_mcounteren_TM  ;
    logic        db_mcounteren_CY  ;

    always_comb begin
        db_mcounteren_HPM = mcounteren_q.HPM ;
        db_mcounteren_IR  = mcounteren_q.IR  ;
        db_mcounteren_TM  = mcounteren_q.TM  ;
        db_mcounteren_CY  = mcounteren_q.CY  ;
    end
`endif

endmodule
