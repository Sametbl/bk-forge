/*
 * Filename    : fpu_div_lane.sv
 * Module Name : fpu_div_lane
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : FDIV.S.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_div_lane
(

    input  logic    i_clk          ,
    input  logic    i_rstn         ,
    input  logic    i_flush        ,
    input  logic    i_trap_kill    ,
    input  fpu_t    i_fpu_pkg      ,
    input  logic    i_sel          ,
    input  logic    i_wb_ack       ,
    output fpu_t    o_lane_pkg     ,
    output logic    o_res_ready    ,
    output pipe_t   o_fpu_pkg      ,
    output logic    o_ready
);

fpu_t lane_pkg_d  ;
fpu_t lane_pkg_q  ;
logic lane_busy   ;
logic lane_accept ;
logic lane_retire ;
logic buff_en     ;
logic buff_clr    ;
logic unit_ready  ;
logic unit_valid  ;
logic unit_start  ;
logic unit_take   ;

assign lane_pkg_d  = (i_fpu_pkg)                                                           ;
assign lane_busy   = (lane_pkg_q.valid)                                                    ;
assign lane_retire = (lane_busy) & (unit_valid) & (i_wb_ack)                               ;
assign lane_accept = (i_sel) & (i_fpu_pkg.valid) & (o_ready) & ~(i_flush) & ~(i_trap_kill) ;

assign o_ready     = ((~lane_busy & unit_ready) | lane_retire) & ~i_flush ;
assign buff_en     = (lane_accept)                                                         ;
assign buff_clr    = (i_flush) | (lane_retire & ~lane_accept)                              ;
assign unit_start  = lane_busy & ~unit_valid & ~i_flush ;
assign unit_take   = (i_wb_ack ) | ~(lane_busy)                                            ;

prim_register_clr #(.WIDTH($bits(lane_pkg_q))) u_lane_input_buffer (
    .i_clk    (i_clk      ),
    .i_rstn   (i_rstn     ),
    .i_en     (buff_en    ),
    .i_clear  (buff_clr   ),
    .i_d      (lane_pkg_d ),
    .o_q      (lane_pkg_q )
);

logic [F32_W -1:0] operand_a ;
logic [F32_W -1:0] operand_b ;
logic [2:0]        fpu_rm    ;

always_comb begin : lane_package_alias
    operand_a = lane_pkg_q.operand_a[F32_W -1:0] ;
    operand_b = lane_pkg_q.operand_b[F32_W -1:0] ;
    fpu_rm    = lane_pkg_q.fpu_rm                ;
end

logic [F32_W -1:0]   unit_result ;
logic [FFLAG_W -1:0] unit_flags  ;

f32_div u_f32_div (
    .i_clk     (i_clk       ),
    .i_rstn    (i_rstn      ),
    .i_a       (operand_a   ),
    .i_b       (operand_b   ),
    .i_rm      (fpu_rm      ),
    .i_valid   (unit_start  ),
    .o_ready   (unit_ready  ),
    .o_result  (unit_result ),
    .o_flags   (unit_flags  ),
    .o_valid   (unit_valid  ),
    .i_ready   (unit_take   )
);

logic [FLEN -1:0] boxed_result ;

fpu_nan_box u_fpu_nan_box (
    .i_data  (unit_result            ),
    .i_en    (lane_pkg_q.rd_is_float ),
    .o_data  (boxed_result           )
);

assign o_lane_pkg            = lane_pkg_q                 ;
assign o_res_ready           = lane_busy & unit_valid & ~i_flush ;
assign o_fpu_pkg.rd_data     = boxed_result               ;
assign o_fpu_pkg.rd_addr     = lane_pkg_q.rd_addr         ;
assign o_fpu_pkg.rd_is_float = lane_pkg_q.rd_is_float     ;
assign o_fpu_pkg.fflags      = unit_flags                 ;
assign o_fpu_pkg.is_fp       = 1'b1                       ;
assign o_fpu_pkg.rd_wren     = lane_pkg_q.rd_wren         ;
assign o_fpu_pkg.valid       = lane_busy & unit_valid & ~i_flush ;

`ifdef SIM
assign o_fpu_pkg.debug_pkg = lane_pkg_q.debug_pkg ;
`endif

endmodule
