/*
 * Filename    : csr_misa.sv
 * Module Name : csr_misa
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine ISA register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;
import riscv_csr_pkg::CSR_ADDR_MISA;

    module csr_misa (

        input  logic          i_clk          ,
        input  logic          i_rstn         ,
        output csr_misa_t     o_misa
    );

        logic [31:0] misa_default ;

        assign misa_default = `MISA_RV32 | `MISA_RVI | `MISA_RVM | `MISA_RVC | `MISA_RVA | `MISA_RVF ;

        prim_register #(.WIDTH($bits(o_misa))) u_misa_reg (
            .i_clk   (i_clk        ),
            .i_rstn  (i_rstn       ),
            .i_en    (1'b1         ),
            .i_d     (misa_default ),
            .o_q     (o_misa       )
        );

    endmodule
