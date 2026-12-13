/*
 * Filename    : fpu_addsub_lane.sv
 * Module Name : fpu_addsub_lane
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : FADD.S and FSUB.S.
 */

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_addsub_lane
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

assign lane_busy   = lane_pkg_q.valid                                            ;
assign lane_accept = i_sel & i_fpu_pkg.valid & o_ready & ~i_flush & ~i_trap_kill ;
assign lane_retire = lane_busy & result_valid & i_wb_ack                         ;
assign o_ready     = pipeline_ready                                              ;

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

fpu_pipeline_metadata #(.STAGES(5)) u_metadata (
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
logic [2:0]        fpu_rm    ;
fpu_op_e           fpu_op    ;

assign operand_a = dispatch_pkg_q.operand_a[F32_W -1:0] ;
assign operand_b = dispatch_pkg_q.operand_b[F32_W -1:0] ;
assign fpu_rm    = dispatch_pkg_q.fpu_rm                ;
assign fpu_op    = dispatch_pkg_q.fpu_op                ;

logic [F32_W -1:0]   addsub_result ;
logic [FFLAG_W -1:0] addsub_flags  ;
logic                addsub_sub_en ;

assign addsub_sub_en = (fpu_op == FOP_SUB) ;

fpu_addsub_pipeline #(.FLOAT_WIDTH(32)) u_pipeline (
    .i_clk     (i_clk                ),
    .i_rstn    (i_rstn               ),
    .i_flush   (i_flush              ),
    .i_start   (dispatch_pkg_q.valid ),
    .i_ack     (lane_retire          ),
    .o_valid   (result_valid         ),
    .o_ready   (pipeline_ready       ),
    .i_a       (operand_a            ),
    .i_b       (operand_b            ),
    .i_sub     (addsub_sub_en        ),
    .i_rm      (fpu_rm               ),
    .o_result  (addsub_result        ),
    .o_flags   (addsub_flags         )
);

logic [FLEN -1:0] boxed_result ;

fpu_nan_box u_fpu_nan_box (
    .i_data  (addsub_result          ),
    .i_en    (lane_pkg_q.rd_is_float ),
    .o_data  (boxed_result           )
);

assign o_lane_pkg            = lane_pkg_q                          ;
assign o_res_ready           = lane_busy & result_valid & ~i_flush ;
assign o_fpu_pkg.rd_data     = boxed_result                        ;
assign o_fpu_pkg.rd_addr     = lane_pkg_q.rd_addr                  ;
assign o_fpu_pkg.rd_is_float = lane_pkg_q.rd_is_float              ;
assign o_fpu_pkg.fflags      = addsub_flags                        ;
assign o_fpu_pkg.is_fp       = 1'b1                                ;
assign o_fpu_pkg.rd_wren     = lane_pkg_q.rd_wren                  ;
assign o_fpu_pkg.valid       = lane_busy & result_valid & ~i_flush ;

`ifdef SIM
assign o_fpu_pkg.debug_pkg = lane_pkg_q.debug_pkg ;
`endif

endmodule
