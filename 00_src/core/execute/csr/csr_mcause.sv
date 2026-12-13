/*
 * Filename    : csr_mcause.sv
 * Module Name : csr_mcause
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Trap Cause register.
 */

`include "global_defines.svh"
 import riscv_csr_pkg::*;

module csr_mcause  (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,

    input  logic         i_trap_taken   ,
    input  logic [31:0]  i_trap_cause   ,
    output csr_mcause_t  o_mcause
);

csr_mcause_t mcause_d        ;
csr_mcause_t mcause_q        ;
logic        mcause_addr_hit ;
logic        mcause_wren     ;
logic        mcause_update   ;

assign mcause_addr_hit = (i_csr_waddr == CSR_ADDR_MCAUSE) ;
assign mcause_wren     = (i_csr_wren  & mcause_addr_hit ) ;
assign mcause_update   = (mcause_wren | i_trap_taken    ) ;

always_comb begin : mcause_value_assignment
    if      (i_trap_taken) mcause_d = i_trap_cause ;
    else                   mcause_d = i_csr_wdata  ;
end

prim_register #(.WIDTH($bits(mcause_q))) u_mcause_reg (
    .i_clk   (i_clk         ),
    .i_rstn  (i_rstn        ),
    .i_en    (mcause_update ),
    .i_d     (mcause_d      ),
    .o_q     (mcause_q      )
);

assign o_mcause = mcause_q ;

`ifdef SIM
        logic        db_mcause_interrupt ;
        logic [30:0] db_mcause_code      ;

        always_comb begin
            db_mcause_interrupt = mcause_q.INTERRUPT ;
            db_mcause_code      = mcause_q.CODE      ;
        end
`endif

endmodule
