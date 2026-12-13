/*
 * Filename    : csr_mip.sv
 * Module Name : csr_mip
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Interrupt Pending register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mip_t;
import riscv_csr_pkg::CSR_ADDR_MIP;

module csr_mip (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,

    input  logic         i_msip         ,
    input  logic         i_mtip         ,
    input  logic         i_meip         ,
    input  logic         i_lcofi_set    ,
    output csr_mip_t     o_mip
);

csr_mip_t mip_d        ;
csr_mip_t mip_q        ;
logic     mip_addr_hit ;
logic     mip_wren_sw  ;
logic     mip_changed  ;
logic     mip_update   ;

assign mip_addr_hit = (i_csr_waddr == CSR_ADDR_MIP) ;
assign mip_wren_sw  = (i_csr_wren  & mip_addr_hit ) ;

always_comb begin : mip_reserved_bit_assignment
    mip_d.wpri0 = `CSR_RESERVED       ;
    mip_d.wpri1 = `CSR_RESERVED       ;
    mip_d.wpri2 = `CSR_RESERVED       ;
    mip_d.wpri3 = `CSR_RESERVED       ;
    mip_d.wpri4 = `CSR_RESERVED       ;
    mip_d.wpri5 = `CSR_RESERVED       ;
    mip_d.wpri6 = { 2{`CSR_RESERVED}} ;
    mip_d.wpri8 = `CSR_RESERVED       ;
    mip_d.wpri7 = {16{`CSR_RESERVED}} ;
end

always_comb begin : machine_pending_bit_assignment
    mip_d.MEIP = (i_meip) ;
    mip_d.MTIP = (i_mtip) ;
    mip_d.MSIP = (i_msip) ;
end

always_comb begin : supervisor_pending_bit_assignment
    mip_d.SEIP = 1'b0 ;
    mip_d.STIP = 1'b0 ;
    mip_d.SSIP = 1'b0 ;
end

always_comb begin : counter_overflow_pending_bit
    if      (i_lcofi_set) mip_d.LCOFIP = 1'b1            ;
    else if (mip_wren_sw) mip_d.LCOFIP = i_csr_wdata[13] ;
    else                  mip_d.LCOFIP = mip_q.LCOFIP    ;
end

assign mip_changed = (mip_d != mip_q) ;
assign mip_update  = (mip_changed   ) ;

prim_register #(.WIDTH($bits(mip_q))) u_mip_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (mip_update ),
    .i_d     (mip_d      ),
    .o_q     (mip_q      )
);

assign o_mip = mip_q ;

`ifdef SIM
        logic db_mip_MEIP ;
        logic db_mip_MTIP ;
        logic db_mip_MSIP ;
        logic db_mip_SEIP ;
        logic db_mip_STIP ;
        logic db_mip_SSIP ;
        always_comb begin
            db_mip_MEIP = mip_q.MEIP ;
            db_mip_MTIP = mip_q.MTIP ;
            db_mip_MSIP = mip_q.MSIP ;
            db_mip_SEIP = mip_q.SEIP ;
            db_mip_STIP = mip_q.STIP ;
            db_mip_SSIP = mip_q.SSIP ;
        end
`endif

endmodule
