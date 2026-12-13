/*
 * Filename    : fpu_fma_lane.sv
 * Module Name : fpu_fma_lane
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : FMADD.S, FMSUB.S, FNMSUB.S and FNMADD.S.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_fma_lane
(
    input  hazard_t i_hazard_pkg        ,
    output logic    o_busy              ,
    output logic    o_pending_stall     ,

    input  logic    i_clk               ,
    input  logic    i_rstn              ,
    input  logic    i_flush             ,
    input  logic    i_trap_kill         ,
    input  fpu_t    i_fpu_pkg           ,
    input  logic    i_sel               ,
    input  logic    i_wb_ack            ,
    output fpu_t    o_lane_pkg          ,
    output logic    o_res_ready         ,
    output pipe_t   o_fpu_pkg           ,
    output logic    o_ready
);

fpu_t lane_pkg_q     ;
logic lane_busy      ;
logic lane_accept    ;
logic lane_retire    ;
logic result_valid   ;
logic pipeline_ready ;
logic fma_valid      ;

assign lane_busy    = lane_pkg_q.valid                                            ;
assign lane_accept  = i_sel & i_fpu_pkg.valid & o_ready & ~i_flush & ~i_trap_kill ;
assign lane_retire  = lane_busy & result_valid & i_wb_ack                         ;
assign o_ready      = pipeline_ready                                              ;
assign result_valid = fma_valid                                                   ;

fpu_t dispatch_pkg_q ;
fpu_t dispatch_pkg_d ;

always_comb begin : dispatch_package_next
    dispatch_pkg_d = dispatch_pkg_q ;

    if      (i_sel) dispatch_pkg_d = i_fpu_pkg ;
    dispatch_pkg_d.valid = lane_accept ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dispatch_package_register
    if      (!i_rstn       ) dispatch_pkg_q <= '0             ;
    else if (i_flush       ) dispatch_pkg_q <= '0             ;
    else if (pipeline_ready) dispatch_pkg_q <= dispatch_pkg_d ;
end

fpu_pipeline_metadata #(.STAGES(8)) u_metadata (
    .i_clk         (i_clk           ),
    .i_rstn        (i_rstn          ),
    .i_flush       (i_flush         ),
    .i_advance     (pipeline_ready  ),
    .i_accept      (lane_accept     ),
    .i_pkg         (i_fpu_pkg       ),
    .i_hazard_pkg  (i_hazard_pkg    ),
    .o_pkg         (lane_pkg_q      ),
    .o_busy        (o_busy          ),
    .o_stall       (o_pending_stall )
);

logic [F32_W -1:0] operand_a ;
logic [F32_W -1:0] operand_b ;
logic [F32_W -1:0] operand_c ;
logic [F32_W -1:0] operand_c_checked ;
fpu_op_e           fpu_op    ;
logic [2:0]        fpu_rm    ;

always_comb begin : lane_package_alias
    operand_a = dispatch_pkg_q.operand_a[F32_W -1:0] ;
    operand_b = dispatch_pkg_q.operand_b[F32_W -1:0] ;
    operand_c = operand_c_checked                    ;
    fpu_op    = dispatch_pkg_q.fpu_op                ;
    fpu_rm    = dispatch_pkg_q.fpu_rm                ;
end

assign operand_c_checked = dispatch_pkg_q.operand_c[F32_W -1:0] ;

logic [F32_W -1:0]   fma_result ;
logic [FFLAG_W -1:0] fma_flags  ;
logic [1:0]          fma_op     ;

always_comb begin : fma_operation_selection
    if      (fpu_op == FOP_MADD ) fma_op = FMA_MADD  ;
    else if (fpu_op == FOP_MSUB ) fma_op = FMA_MSUB  ;
    else if (fpu_op == FOP_NMSUB) fma_op = FMA_NMSUB ;
    else                          fma_op = FMA_NMADD ;
end

fpu_fma_pipeline #(.WIDTH(32)) u_fma_pipeline (
    .i_ready   (lane_retire          ),
    .o_ready   (pipeline_ready       ),
    .i_clk     (i_clk                ),
    .i_rstn    (i_rstn               ),
    .i_flush   (i_flush              ),
    .i_valid   (dispatch_pkg_q.valid ),
    .o_valid   (fma_valid            ),
    .i_a       (operand_a            ),
    .i_b       (operand_b            ),
    .i_c       (operand_c            ),
    .i_op      (fma_op               ),
    .i_rm      (fpu_rm               ),
    .o_result  (fma_result           ),
    .o_flags   (fma_flags            )
);

logic [FLEN -1:0] boxed_result ;

fpu_nan_box u_fpu_nan_box (
    .i_data  (fma_result             ),
    .i_en    (lane_pkg_q.rd_is_float ),
    .o_data  (boxed_result           )
);

assign o_lane_pkg            = lane_pkg_q                       ;
assign o_res_ready           = lane_busy & fma_valid & ~i_flush ;
assign o_fpu_pkg.rd_data     = boxed_result                     ;
assign o_fpu_pkg.rd_addr     = lane_pkg_q.rd_addr               ;
assign o_fpu_pkg.rd_is_float = lane_pkg_q.rd_is_float           ;
assign o_fpu_pkg.fflags      = fma_flags                        ;
assign o_fpu_pkg.is_fp       = 1'b1                             ;
assign o_fpu_pkg.rd_wren     = lane_pkg_q.rd_wren               ;
assign o_fpu_pkg.valid       = o_res_ready                      ;

`ifdef SIM
assign o_fpu_pkg.debug_pkg = lane_pkg_q.debug_pkg ;
`endif

endmodule
