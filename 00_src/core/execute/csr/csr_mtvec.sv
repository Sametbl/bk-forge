/*
 * Filename    : csr_mtvec.sv
 * Module Name : csr_mtvec
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Trap-Vector Base Address register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mtvec_t;
import riscv_csr_pkg::CSR_ADDR_MTVEC;

module csr_mtvec (

    input  logic         i_clk               ,
    input  logic         i_rstn              ,
    input  logic [31:0]  i_csr_wdata         ,
    input  logic [11:0]  i_csr_waddr         ,
    input  logic         i_csr_wren          ,

    input  logic         i_trap_interrupt    ,
    input  logic [4:0]   i_trap_code         ,
    output logic [31:0]  o_trap_vector       ,
    output csr_mtvec_t   o_mtvec
);

csr_mtvec_t mtvec_d         ;
csr_mtvec_t mtvec_q         ;
logic       mtvec_addr_hit  ;
logic       mtvec_wren      ;
logic [1:0] mtvec_mode_warl ;

assign mtvec_addr_hit = (i_csr_waddr == CSR_ADDR_MTVEC) ;
assign mtvec_wren     = (i_csr_wren & mtvec_addr_hit  ) ;

always_comb begin : mtvec_mode_warl_legalisation
    if      (i_csr_wdata[1]) mtvec_mode_warl = 2'b00            ;
    else                     mtvec_mode_warl = i_csr_wdata[1:0] ;
end

assign mtvec_d.BASE = i_csr_wdata[31:2] ;
assign mtvec_d.MODE = mtvec_mode_warl   ;

prim_register #(.WIDTH($bits(mtvec_q))) u_mtvec_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (mtvec_wren ),
    .i_d     (mtvec_d    ),
    .o_q     (mtvec_q    )
);

logic [31:0] trap_vector     ;
logic        trap_vector_sel ;
logic        trap_vect_mode  ;

logic [31:0] trap_base_addr     ;
logic [31:0] trap_offset_addr   ;
logic [31:0] trap_vectored_addr ;

assign trap_vect_mode = (~mtvec_q.MODE[1] & mtvec_q.MODE[0]) ;

assign trap_base_addr   = ( {mtvec_q.BASE, 2'b00}        )      ;
assign trap_offset_addr = { 25'h0, i_trap_code, 2'b00    }      ;
assign trap_vector_sel  = (trap_vect_mode) & (i_trap_interrupt) ;

prim_adder_32bit u_trap_pc_adder (
    .i_a     (trap_base_addr     ),
    .i_b     (trap_offset_addr   ),
    .i_sub   (1'b0               ),
    .o_sum   (trap_vectored_addr ),
    .o_cout  (                   )
);
prim_mux_2x1 #(.WIDTH(32)) u_trap_pc_mux (
    .i_sel  (trap_vector_sel    ),
    .i_0    (trap_base_addr     ),
    .i_1    (trap_vectored_addr ),
    .o_mux  (trap_vector        )
);

assign o_trap_vector = trap_vector ;
assign o_mtvec       = mtvec_q     ;

endmodule
