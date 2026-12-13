/*
 * Filename    : csr_mstatus.sv
 * Module Name : csr_mstatus
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Machine Status register.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_mstatus (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic [11:0]  i_csr_waddr    ,
    input  logic [31:0]  i_csr_wdata    ,
    input  logic         i_csr_wren     ,

    input  priviledge_t  i_curr_priv    ,
    input  logic         i_trap_taken   ,
    input  logic         i_mret         ,
    input  logic         i_sret         ,

    input  logic         i_fs_dirty     ,

    output csr_mstatus_t o_mstatus
);

localparam logic [31:0] MSTATUS_RESET = (32'(MACHINE) << 11) ;

csr_mstatus_t mstatus_d        ;
csr_mstatus_t mstatus_q        ;
logic         mstatus_wren     ;
logic         mstatus_update   ;
logic         mstatus_addr_hit ;
logic any_state_dirty ;
logic fs_needs_dirty  ;
logic mie_after_sw    ;

assign mstatus_addr_hit = (i_csr_waddr == CSR_ADDR_MSTATUS)               ;
assign mstatus_wren     = (mstatus_addr_hit & i_csr_wren  )               ;
assign mie_after_sw     = (mstatus_wren) ? i_csr_wdata[3] : mstatus_q.MIE ;

assign fs_needs_dirty = (i_fs_dirty) & (mstatus_q.FS != 2'(EXT_DIRTY)) ;

assign mstatus_update = (i_mret) | (i_sret) | (i_trap_taken) | (mstatus_wren) | (fs_needs_dirty)
                        ;

always_comb begin: mstatus_wpri_bit_assignment
    mstatus_d.wpri3 = { 6{`CSR_RESERVED}} ;
    mstatus_d.wpri2 = `CSR_RESERVED       ;
    mstatus_d.wpri1 = `CSR_RESERVED       ;
    mstatus_d.wpri0 = `CSR_RESERVED       ;
end

always_comb begin: mstatus_unimplemented_bit_assignment
    mstatus_d.SDT   = 1'b0  ;
    mstatus_d.SPELP = 1'b0  ;
    mstatus_d.UBE   = 1'b0  ;
    mstatus_d.XS    = 2'b00 ;
    mstatus_d.VS = 2'b00 ;
end

always_comb begin: supervisor_and_user_bit_assignment
    mstatus_d.SIE  = 1'b0 ;
    mstatus_d.SPIE = 1'b0 ;
    mstatus_d.SPP  = 1'b0 ;
    mstatus_d.TSR  = 1'b0 ;
    mstatus_d.TVM  = 1'b0 ;
    mstatus_d.MXR  = 1'b0 ;
    mstatus_d.SUM  = 1'b0 ;
    mstatus_d.TW   = 1'b0 ;
    mstatus_d.MPRV = 1'b0 ;
end

always_comb begin: previous_privilege_mode_bit
    if      (i_trap_taken) mstatus_d.MPP = 2'(i_curr_priv) ;
    else if (i_mret      ) mstatus_d.MPP = 2'(MACHINE    ) ;
    else if (mstatus_wren) mstatus_d.MPP = 2'(MACHINE    ) ;
    else                   mstatus_d.MPP = mstatus_q.MPP   ;
end

always_comb begin: previous_interrupt_enable_bit
    if      (i_trap_taken) mstatus_d.MPIE = mie_after_sw   ;
    else if (i_mret      ) mstatus_d.MPIE = 1'b1           ;
    else if (mstatus_wren) mstatus_d.MPIE = i_csr_wdata[7] ;
    else                   mstatus_d.MPIE = mstatus_q.MPIE ;
end

always_comb begin: interrupt_enable_bit
    if      (i_trap_taken) mstatus_d.MIE = 1'b0           ;
    else if (i_mret      ) mstatus_d.MIE = mstatus_q.MPIE ;
    else if (mstatus_wren) mstatus_d.MIE = i_csr_wdata[3] ;
    else                   mstatus_d.MIE = mstatus_q.MIE  ;
end

always_comb begin: float_state_bit
    if      (i_fs_dirty  ) mstatus_d.FS = 2'(EXT_DIRTY)      ;
    else if (mstatus_wren) mstatus_d.FS = i_csr_wdata[14:13] ;
    else                   mstatus_d.FS = mstatus_q.FS       ;
end

assign any_state_dirty = (mstatus_d.FS == 2'(EXT_DIRTY)) | (mstatus_d.VS == 2'(EXT_DIRTY)) | (mstatus_d.XS == 2'(EXT_DIRTY)) ;
assign mstatus_d.SD    = (any_state_dirty)                                                                                   ;

prim_register #(.WIDTH($bits(mstatus_q)), .RESET_VAL(MSTATUS_RESET)) u_mstatus_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (mstatus_update ),
    .i_d     (mstatus_d      ),
    .o_q     (mstatus_q      )
);

assign o_mstatus[0]     = mstatus_q.wpri0 ;
assign o_mstatus[1]     = mstatus_q.SIE   ;
assign o_mstatus[2]     = mstatus_q.wpri1 ;
assign o_mstatus[3]     = mstatus_q.MIE   ;
assign o_mstatus[4]     = mstatus_q.wpri2 ;
assign o_mstatus[5]     = mstatus_q.SPIE  ;
assign o_mstatus[6]     = mstatus_q.UBE   ;
assign o_mstatus[7]     = mstatus_q.MPIE  ;
assign o_mstatus[8]     = mstatus_q.SPP   ;
assign o_mstatus[10: 9] = mstatus_q.VS    ;
assign o_mstatus[12:11] = mstatus_q.MPP   ;
assign o_mstatus[14:13] = mstatus_q.FS    ;
assign o_mstatus[16:15] = mstatus_q.XS    ;
assign o_mstatus[17]    = mstatus_q.MPRV  ;
assign o_mstatus[18]    = mstatus_q.SUM   ;
assign o_mstatus[19]    = mstatus_q.MXR   ;
assign o_mstatus[20]    = mstatus_q.TVM   ;
assign o_mstatus[21]    = mstatus_q.TW    ;
assign o_mstatus[22]    = mstatus_q.TSR   ;
assign o_mstatus[23]    = mstatus_q.SPELP ;
assign o_mstatus[24]    = mstatus_q.SDT   ;
assign o_mstatus[30:25] = mstatus_q.wpri3 ;
assign o_mstatus[31]    = mstatus_q.SD    ;

`ifdef SIM
        logic       db_mstatus_SD   ;
        logic       db_mstatus_TSR  ;
        logic       db_mstatus_TW   ;
        logic       db_mstatus_TVM  ;
        logic       db_mstatus_MXR  ;
        logic       db_mstatus_SUM  ;
        logic       db_mstatus_MPRV ;
        logic [1:0] db_mstatus_XS   ;
        logic [1:0] db_mstatus_FS   ;
        logic [1:0] db_mstatus_VS   ;
        logic       db_mstatus_SPP  ;
        logic       db_mstatus_UBE  ;
        logic       db_mstatus_SPIE ;
        logic       db_mstatus_SIE  ;
        logic       db_mstatus_MPIE ;
        logic       db_mstatus_MIE  ;
        logic [1:0] db_mstatus_MPP  ;

        always_comb begin
            db_mstatus_SD   = mstatus_q.SD   ;
            db_mstatus_TSR  = mstatus_q.TSR  ;
            db_mstatus_TW   = mstatus_q.TW   ;
            db_mstatus_TVM  = mstatus_q.TVM  ;
            db_mstatus_MXR  = mstatus_q.MXR  ;
            db_mstatus_SUM  = mstatus_q.SUM  ;
            db_mstatus_MPRV = mstatus_q.MPRV ;
            db_mstatus_XS   = mstatus_q.XS   ;
            db_mstatus_FS   = mstatus_q.FS   ;
            db_mstatus_VS   = mstatus_q.VS   ;
            db_mstatus_SPP  = mstatus_q.SPP  ;
            db_mstatus_UBE  = mstatus_q.UBE  ;
            db_mstatus_SPIE = mstatus_q.SPIE ;
            db_mstatus_SIE  = mstatus_q.SIE  ;
            db_mstatus_MPIE = mstatus_q.MPIE ;
            db_mstatus_MIE  = mstatus_q.MIE  ;
            db_mstatus_MPP  = mstatus_q.MPP  ;
        end
`endif

endmodule
