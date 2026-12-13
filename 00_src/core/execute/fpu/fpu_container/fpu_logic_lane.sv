/*
 * Filename    : fpu_logic_lane.sv
 * Module Name : fpu_logic_lane
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Two-stage, fully stalled F conversion and logic lane.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_logic_lane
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

fpu_t                lane_pkg_d       ;
fpu_t                lane_pkg_q       ;
logic                lane_busy        ;
logic                lane_accept      ;
fpu_t                result_pkg_q     ;
logic                pipeline_advance ;
logic [FLEN -1:0]    result_q         ;
logic [FFLAG_W -1:0] flags_q          ;
logic                buff_en          ;
logic                buff_clr         ;

always_comb begin : input_metadata
    lane_pkg_d       = lane_accept ? i_fpu_pkg : '0 ;
    lane_pkg_d.valid = lane_accept                  ;
end
assign lane_busy        = (lane_pkg_q.valid)                                                    ;
assign lane_accept      = (i_sel) & (i_fpu_pkg.valid) & (o_ready) & ~(i_flush) & ~(i_trap_kill) ;
assign pipeline_advance = ~result_pkg_q.valid | i_wb_ack                                        ;
assign o_ready          = pipeline_advance & ~i_flush                                           ;
assign buff_en          = pipeline_advance                                                      ;
assign buff_clr         = i_flush                                                               ;

fpu_pipeline_metadata #(.STAGES(2)) u_metadata (
    .i_clk         (i_clk), .i_rstn(i_rstn), .i_flush(i_flush                   ),
    .i_advance     (pipeline_advance), .i_accept(lane_accept), .i_pkg(i_fpu_pkg ),
    .i_hazard_pkg  (i_hazard_pkg), .o_pkg(result_pkg_q                          ),
    .o_busy        (o_busy), .o_stall(o_pending_stall                           )
);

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
logic [F32_W -1:0] operand_c ;
fpu_op_e           fpu_op    ;
logic [2:0]        fpu_rm    ;

always_comb begin : lane_package_alias
    operand_a = lane_pkg_q.operand_a[F32_W -1:0] ;
    operand_b = lane_pkg_q.operand_b[F32_W -1:0] ;
    operand_c = lane_pkg_q.operand_c[F32_W -1:0] ;
    fpu_op    = lane_pkg_q.fpu_op                ;
    fpu_rm    = lane_pkg_q.fpu_rm                ;
end

logic [F32_W -1:0]   sgnj_result  ;
logic [FFLAG_W -1:0] sgnj_flags   ;
logic [1:0]          sgnj_op      ;
logic [F32_W -1:0]   cmp_result   ;
logic [31:0]         cmp_int      ;
logic [FFLAG_W -1:0] cmp_flags    ;
logic [2:0]          cmp_op       ;
logic [31:0]         class_result ;
logic [FFLAG_W -1:0] class_flags  ;
logic [31:0]         f2i_int      ;
logic [FFLAG_W -1:0] f2i_flags    ;
logic                f2i_signed   ;
logic [F32_W -1:0]   i2f_result   ;
logic [FFLAG_W -1:0] i2f_flags    ;
logic                i2f_signed   ;
logic [F32_W -1:0]   logic_result ;
logic [FFLAG_W -1:0] logic_flags  ;

always_comb begin : sign_injection_operation_selection
    if      (fpu_op == FOP_SGNJ ) sgnj_op = SGNJ_J ;
    else if (fpu_op == FOP_SGNJN) sgnj_op = SGNJ_N ;
    else                          sgnj_op = SGNJ_X ;
end

always_comb begin : comparison_operation_selection
    if      (fpu_op == FOP_LE ) cmp_op = CMP_LE  ;
    else if (fpu_op == FOP_LT ) cmp_op = CMP_LT  ;
    else if (fpu_op == FOP_EQ ) cmp_op = CMP_EQ  ;
    else if (fpu_op == FOP_MIN) cmp_op = CMP_MIN ;
    else                        cmp_op = CMP_MAX ;
end

assign f2i_signed = (fpu_op == FOP_CVT_W_F ) ;
assign i2f_signed = (fpu_op == FOP_CVT_F_W ) ;

f32_sgnj u_f32_sgnj (
    .i_a       (operand_a   ),
    .i_b       (operand_b   ),
    .i_op      (sgnj_op     ),
    .o_result  (sgnj_result ),
    .o_flags   (sgnj_flags  )
);

f32_cmp u_f32_cmp (
    .i_a       (operand_a  ),
    .i_b       (operand_b  ),
    .i_op      (cmp_op     ),
    .o_result  (cmp_result ),
    .o_int     (cmp_int    ),
    .o_flags   (cmp_flags  )
);

f32_class u_f32_class (
    .i_a      (operand_a    ),
    .o_class  (class_result ),
    .o_flags  (class_flags  )
);

f32_f2i u_f32_f2i (
    .i_a       (operand_a  ),
    .i_signed  (f2i_signed ),
    .i_rm      (fpu_rm     ),
    .o_int     (f2i_int    ),
    .o_flags   (f2i_flags  )
);

f32_i2f u_f32_i2f (
    .i_int     (operand_a  ),
    .i_signed  (i2f_signed ),
    .i_rm      (fpu_rm     ),
    .o_result  (i2f_result ),
    .o_flags   (i2f_flags  )
);

always_comb begin : logic_result_selection
    if      (fpu_op == FOP_SGNJ    ) logic_result = sgnj_result  ;
    else if (fpu_op == FOP_SGNJN   ) logic_result = sgnj_result  ;
    else if (fpu_op == FOP_SGNJX   ) logic_result = sgnj_result  ;
    else if (fpu_op == FOP_MIN     ) logic_result = cmp_result   ;
    else if (fpu_op == FOP_MAX     ) logic_result = cmp_result   ;
    else if (fpu_op == FOP_EQ      ) logic_result = cmp_int      ;
    else if (fpu_op == FOP_LT      ) logic_result = cmp_int      ;
    else if (fpu_op == FOP_LE      ) logic_result = cmp_int      ;
    else if (fpu_op == FOP_CLASS   ) logic_result = class_result ;
    else if (fpu_op == FOP_CVT_W_F ) logic_result = f2i_int      ;
    else if (fpu_op == FOP_CVT_WU_F) logic_result = f2i_int      ;
    else if (fpu_op == FOP_CVT_F_W ) logic_result = i2f_result   ;
    else if (fpu_op == FOP_CVT_F_WU) logic_result = i2f_result   ;
    else                             logic_result = operand_a    ;
end

always_comb begin : logic_flags_selection
    if      (fpu_op == FOP_SGNJ    ) logic_flags = sgnj_flags  ;
    else if (fpu_op == FOP_SGNJN   ) logic_flags = sgnj_flags  ;
    else if (fpu_op == FOP_SGNJX   ) logic_flags = sgnj_flags  ;
    else if (fpu_op == FOP_MIN     ) logic_flags = cmp_flags   ;
    else if (fpu_op == FOP_MAX     ) logic_flags = cmp_flags   ;
    else if (fpu_op == FOP_EQ      ) logic_flags = cmp_flags   ;
    else if (fpu_op == FOP_LT      ) logic_flags = cmp_flags   ;
    else if (fpu_op == FOP_LE      ) logic_flags = cmp_flags   ;
    else if (fpu_op == FOP_CLASS   ) logic_flags = class_flags ;
    else if (fpu_op == FOP_CVT_W_F ) logic_flags = f2i_flags   ;
    else if (fpu_op == FOP_CVT_WU_F) logic_flags = f2i_flags   ;
    else if (fpu_op == FOP_CVT_F_W ) logic_flags = i2f_flags   ;
    else if (fpu_op == FOP_CVT_F_WU) logic_flags = i2f_flags   ;
    else                             logic_flags = 5'b0_0000   ;
end

logic [FLEN -1:0] boxed_result ;

fpu_nan_box u_fpu_nan_box (
    .i_data  (logic_result           ),
    .i_en    (lane_pkg_q.rd_is_float ),
    .o_data  (boxed_result           )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : result_register
    if (!i_rstn) begin
        result_q <= '0 ;
        flags_q  <= '0 ;
    end else if (pipeline_advance & lane_busy) begin
        result_q <= boxed_result ;
        flags_q  <= logic_flags  ;
    end
end

assign o_lane_pkg            = result_pkg_q                  ;
assign o_res_ready           = result_pkg_q.valid & ~i_flush ;
assign o_fpu_pkg.rd_data     = result_q                      ;
assign o_fpu_pkg.rd_addr     = result_pkg_q.rd_addr          ;
assign o_fpu_pkg.rd_is_float = result_pkg_q.rd_is_float      ;
assign o_fpu_pkg.fflags      = flags_q                       ;
assign o_fpu_pkg.is_fp       = 1'b1                          ;
assign o_fpu_pkg.rd_wren     = result_pkg_q.rd_wren          ;
assign o_fpu_pkg.valid       = result_pkg_q.valid & ~i_flush ;

`ifdef SIM
assign o_fpu_pkg.debug_pkg = result_pkg_q.debug_pkg ;
`endif

endmodule
