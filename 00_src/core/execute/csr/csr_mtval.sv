/*
 * Filename    : csr_mtval.sv
 * Module Name : csr_mtval
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Trap Information register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mtval_t;
import riscv_csr_pkg::CSR_ADDR_MTVAL;

module csr_mtval (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,

    input  logic         i_trap_taken   ,
    input  logic [31:0]  i_trap_value   ,
    output csr_mtval_t   o_mtval
);

csr_mtval_t mtval_d        ;
csr_mtval_t mtval_q        ;
logic       mtval_addr_hit ;
logic       mtval_wren     ;
logic       mtval_update   ;

assign mtval_addr_hit = (i_csr_waddr == CSR_ADDR_MTVAL ) ;
assign mtval_wren     = (i_csr_wren  & mtval_addr_hit  ) ;
assign mtval_update   = (mtval_wren  | i_trap_taken    ) ;

always_comb begin : mtval_value_assignment
    if      (i_trap_taken) mtval_d = i_trap_value ;
    else                   mtval_d = i_csr_wdata  ;
end

prim_register #(.WIDTH($bits(mtval_q))) u_mtval_reg (
    .i_clk   (i_clk        ),
    .i_rstn  (i_rstn       ),
    .i_en    (mtval_update ),
    .i_d     (mtval_d      ),
    .o_q     (mtval_q      )
);

assign o_mtval = mtval_q ;

endmodule
