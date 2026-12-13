/*
 * Filename    : csr_mie.sv
 * Module Name : csr_mie
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Interrupt Enable register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::csr_mie_t;
import riscv_csr_pkg::CSR_ADDR_MIE;

module csr_mie (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,
    output csr_mie_t     o_mie
);

csr_mie_t mie_d        ;
csr_mie_t mie_q        ;
logic     mie_addr_hit ;
logic     mie_wren     ;

assign mie_addr_hit = (i_csr_waddr == CSR_ADDR_MIE) ;
assign mie_wren     = (i_csr_wren & mie_addr_hit  ) ;

always_comb begin : mie_reserved_bit_assignment
    mie_d.wpri0 = `CSR_RESERVED       ;
    mie_d.wpri1 = `CSR_RESERVED       ;
    mie_d.wpri2 = `CSR_RESERVED       ;
    mie_d.wpri3 = `CSR_RESERVED       ;
    mie_d.wpri4 = `CSR_RESERVED       ;
    mie_d.wpri5 = `CSR_RESERVED       ;
    mie_d.wpri6 = {2 {`CSR_RESERVED}} ;
    mie_d.wpri8 = `CSR_RESERVED       ;
    mie_d.wpri7 = {16{`CSR_RESERVED}} ;
end

always_comb begin : machine_enable_bit_assignment
    mie_d.MEIE = i_csr_wdata[11] ;
    mie_d.MTIE = i_csr_wdata[7]  ;
    mie_d.MSIE = i_csr_wdata[3]  ;
end

always_comb begin : supervisor_enable_bit_assignment
    mie_d.SEIE = 1'b0 ;
    mie_d.STIE = 1'b0 ;
    mie_d.SSIE = 1'b0 ;
end

always_comb begin : counter_overflow_enable_bit
    mie_d.LCOFIE = i_csr_wdata[13] ;
end

prim_register #(.WIDTH($bits(mie_q))) u_mie_reg (
    .i_clk   (i_clk    ),
    .i_rstn  (i_rstn   ),
    .i_en    (mie_wren ),
    .i_d     (mie_d    ),
    .o_q     (mie_q    )
);

assign o_mie = mie_q ;

`ifdef SIM
        logic db_mie_MEIE ;
        logic db_mie_MTIE ;
        logic db_mie_MSIE ;
        logic db_mie_SEIE ;
        logic db_mie_STIE ;
        logic db_mie_SSIE ;

        always_comb begin
            db_mie_MEIE = mie_q.MEIE ;
            db_mie_MTIE = mie_q.MTIE ;
            db_mie_MSIE = mie_q.MSIE ;
            db_mie_SEIE = mie_q.SEIE ;
            db_mie_STIE = mie_q.STIE ;
            db_mie_SSIE = mie_q.SSIE ;
        end
`endif

endmodule
