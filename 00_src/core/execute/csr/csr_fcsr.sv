/*
 * Filename    : csr_fcsr.sv
 * Module Name : csr_fcsr
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Floating point Control and Status register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_fcsr (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [31:0]  i_csr_wdata    ,
    input  logic [11:0]  i_csr_waddr    ,
    input  logic         i_csr_wren     ,

    input  logic         i_fflags_valid ,
    input  logic [4:0]   i_fflags_set   ,

    output csr_fcsr_t    o_fcsr         ,
    output logic [2:0]   o_frm
);

csr_fcsr_t  fcsr_d          ;
csr_fcsr_t  fcsr_q          ;
logic       fflags_addr_hit ;
logic       frm_addr_hit    ;
logic       fcsr_addr_hit   ;
logic       fflags_wren     ;
logic       frm_wren        ;
logic       fcsr_wren       ;
logic       fcsr_update     ;
logic [4:0] fflags_q        ;
logic [4:0] fflags_written  ;
logic [4:0] fflags_next     ;

assign fflags_addr_hit = (i_csr_waddr == CSR_ADDR_FFLAGS)                        ;
assign frm_addr_hit    = (i_csr_waddr == CSR_ADDR_FRM   )                        ;
assign fcsr_addr_hit   = (i_csr_waddr == CSR_ADDR_FCSR  )                        ;
assign fflags_wren     = (i_csr_wren & fflags_addr_hit  )                        ;
assign frm_wren        = (i_csr_wren & frm_addr_hit     )                        ;
assign fcsr_wren       = (i_csr_wren & fcsr_addr_hit    )                        ;
assign fcsr_update     = (fflags_wren | frm_wren | fcsr_wren | i_fflags_valid)   ;
assign fflags_q        = {fcsr_q.NV, fcsr_q.DZ, fcsr_q.OF, fcsr_q.UF, fcsr_q.NX} ;

always_comb begin : accrued_flags_software_value
    if      (fflags_wren) fflags_written = i_csr_wdata[4:0] ;
    else if (fcsr_wren  ) fflags_written = i_csr_wdata[4:0] ;
    else                  fflags_written = fflags_q         ;
end

always_comb begin : accrued_flags_next_value
    if      (i_fflags_valid) fflags_next = (fflags_written | i_fflags_set) ;
    else                     fflags_next = (fflags_written               ) ;
end

always_comb begin : accrued_flags_bit_assignment
    {fcsr_d.NV, fcsr_d.DZ, fcsr_d.OF, fcsr_d.UF, fcsr_d.NX} = fflags_next ;
end

always_comb begin : rounding_mode_bit_assignment
    if      (frm_wren ) fcsr_d.FRM = i_csr_wdata[2:0] ;
    else if (fcsr_wren) fcsr_d.FRM = i_csr_wdata[7:5] ;
    else                fcsr_d.FRM = fcsr_q.FRM       ;
end

always_comb begin : fcsr_reserved_bit_assignment
    fcsr_d.wpri = 24'h00_0000 ;
end

prim_register #(.WIDTH($bits(fcsr_q))) u_fcsr_reg (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (fcsr_update ),
    .i_d     (fcsr_d      ),
    .o_q     (fcsr_q      )
);

assign o_fcsr = fcsr_q     ;
assign o_frm  = fcsr_q.FRM ;

`ifdef SIM
        logic [2:0] db_fcsr_frm    ;
        logic [4:0] db_fcsr_fflags ;

        always_comb begin
            db_fcsr_frm    = fcsr_q.FRM ;
            db_fcsr_fflags = fflags_q   ;
        end
`endif

endmodule
