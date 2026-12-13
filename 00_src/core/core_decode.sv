/*
 * Filename    : core_decode.sv
 * Module Name : core_decode
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the core decode block.
 */

`include "global_defines.svh"

import riscv_pkg::*;
import riscv_csr_pkg::priviledge_t;
import riscv_csr_pkg::csr_mcounteren_t;
import riscv_csr_pkg::EXT_OFF;

module core_decode
(
    input  logic              i_clk                              ,
    input  logic              i_rstn                             ,
    input  logic              i_flush                            ,
    input  logic              i_stall                            ,

    input  priviledge_t       i_curr_priv                        ,
    input  logic [1:0]        i_mstatus_fs                       ,

    input  logic              i_debug_mode                       ,
    input  logic [2:0]        i_frm                              ,
    input  csr_mcounteren_t   i_mcounteren                       ,
    input  logic              i_mstatus_tw                       ,

    output logic [1:0]        o_decode_req                       ,
    input  logic [31:0]       i_instr                            ,
    input  fetch_t [1:0]      i_fetch_pkg                        ,
    input  logic [1:0]        i_fetch_valid                      ,

    input  logic [3:0]        i_fetch_queue_cnt                  ,
    input  logic              i_fetch_queue_full                 ,
    input  logic              i_fetch_queue_empty                ,

    input  logic              i_lsu_ready                        ,
    input  logic              i_lsu_drained                      ,
    input  logic              i_lsu_device_wait                  ,
    input  logic              i_csr_wren                         ,
    input  logic [31:0]       i_lsu_int_pending                  ,
    input  logic [31:0]       i_lsu_float_pending                ,
    input  logic              i_mul_ready                        ,
    input  logic [31:0]       i_mul_int_pending                  ,
    input  logic              i_div_ready                        ,

    input  logic              i_fpu_stall                        ,
    input  logic              i_fpu_busy                         ,

    input  logic              i_csr_inflight                     ,

    input  logic              i_wb_starve                        ,

    input  pipe_t             i_alu_wb_pkg_d                     ,
    input  pipe_t             i_bru_wb_pkg_d                     ,
    input  pipe_t             i_lsu_wb_pkg_d                     ,
    input  pipe_t             i_mul_wb_pkg_d                     ,
    input  pipe_t             i_div_wb_pkg_d                     ,
    input  pipe_t             i_fpu_wb_pkg_d                     ,
    input  pipe_t             i_csr_wb_pkg_d                     ,

    input  pipe_t             i_alu_wb_pkg_q                     ,
    input  pipe_t             i_bru_wb_pkg_q                     ,
    input  pipe_t             i_lsu_wb_pkg_q                     ,
    input  pipe_t             i_mul_wb_pkg_q                     ,
    input  pipe_t             i_div_wb_pkg_q                     ,
    input  pipe_t             i_fpu_wb_pkg_q                     ,
    input  pipe_t             i_csr_wb_pkg_q                     ,

    input  pipe_t             i_wb_rf_pkg                        ,

    input  logic [4:0]        i_debug_gpr_addr                   ,
    input  logic              i_debug_gpr_wren                   ,
    input  logic [31:0]       i_debug_gpr_wdata                  ,
    output logic [31:0]       o_debug_gpr_rdata                  ,

    output logic [4:0]        o_flt_rs1_addr                     ,
    output logic [4:0]        o_flt_rs2_addr                     ,
    output logic [4:0]        o_flt_rs3_addr                     ,
    input  logic [FLEN -1:0]  i_frs1_data                        ,
    input  logic [FLEN -1:0]  i_frs2_data                        ,
    input  logic [FLEN -1:0]  i_frs3_data                        ,
    output hazard_t           o_dcd_hazard_pkg                   ,

    output alu_t              o_alu_pkg                          ,
    output bru_t              o_bru_pkg                          ,
    output lsu_t              o_lsu_pkg                          ,
    output mul_t              o_mul_pkg                          ,
    output div_t              o_div_pkg                          ,
    output fpu_t              o_fpu_pkg                          ,
    output zicsr_t            o_csr_pkg                          ,

    output logic              o_discard_lsu                      ,
    output logic              o_discard_mul                      ,
    output logic              o_discard_div                      ,
    output logic              o_stall                            ,
    output logic              o_lsu_xlate_req                    ,

    output dcd_trap_t         o_dcd_trap_pkg                     ,
    output logic              o_instr_retired
);

decode_t dcd_abt_pkg        ;
hazard_t dcd_hazard_pkg     ;
alu_t    abt_alu_pkg        ;
bru_t    abt_bru_pkg        ;
lsu_t    abt_lsu_pkg        ;
mul_t    abt_mul_pkg        ;
div_t    abt_div_pkg        ;
fpu_t    abt_fpu_pkg        ;
zicsr_t  abt_csr_pkg        ;

logic [31:0] rf_rs1_data            ;
logic [31:0] rf_rs2_data            ;
logic        rf_rs1_ram_interior    ;
logic        forwarded_ram_interior ;
logic [31:0] rs1_forwarded_base     ;
logic [31:0] rs2_forwarded_base     ;
logic [4:0]  flt_rs1_addr           ;
logic [4:0]  flt_rs2_addr           ;
logic [4:0]  flt_rs3_addr           ;
logic        rs1_is_float           ;
logic        rs2_is_float           ;
logic [31:0] rs1_forwarded          ;
logic [31:0] rs2_forwarded          ;
logic [4:0]  int_rs1_addr           ;
logic [4:0]  int_rs2_addr           ;
logic        use_rs1                ;
logic        use_rs2                ;
logic        valid                  ;
logic        stall_by_hazard        ;
logic        lsu_xlate_req_raw      ;
logic        fpu_csr_hazard         ;
logic        csr_fpu_hazard         ;
logic        discard_lsu            ;
logic        discard_mul            ;
logic        discard_div            ;
logic        illegal_csr_acc        ;
logic        fp_disabled            ;
logic        illegal_priv      ;
logic        illegal_instr     ;
logic        compressed_instr  ;
logic        instr_avail_c     ;
logic        instr_avail_f     ;
logic        instr_avail       ;
logic        instr_consume     ;
logic [31:0] instr             ;

assign int_rs1_addr = (dcd_abt_pkg.rs1_addr )                                   ;
assign int_rs2_addr = (dcd_abt_pkg.rs2_addr )                                   ;
assign use_rs1      = (dcd_abt_pkg.use_rs1  )                                   ;
assign use_rs2      = (dcd_abt_pkg.use_rs2  )                                   ;
assign rs1_is_float = (dcd_abt_pkg.rs1_is_float)                                ;
assign rs2_is_float = (dcd_abt_pkg.rs2_is_float)                                ;

assign flt_rs1_addr = (dcd_abt_pkg.rs1_addr ) ;
assign flt_rs2_addr = (dcd_abt_pkg.rs2_addr ) ;
assign flt_rs3_addr = (dcd_abt_pkg.rs3_addr ) ;

assign compressed_instr = ~(i_instr[1:0] == 2'b11)                                      ;
assign instr_avail_c    = ( compressed_instr) & (i_fetch_valid[0])                      ;
assign instr_avail_f    = (~compressed_instr) & (i_fetch_valid[0]) & (i_fetch_valid[1]) ;
assign instr_avail      = (instr_avail_c) | (instr_avail_f)                             ;

assign instr_consume   = (instr_avail) & ~(i_stall) & ~(i_flush) ;
assign o_decode_req[0] = (instr_consume)                         ;
assign o_decode_req[1] = (instr_consume) & (instr_avail_f)       ;

assign valid = (instr_avail) & ~(i_flush) ;

always_comb begin
    instr[15:0] = i_instr[15:0] ;

    if      (compressed_instr) instr[31:16] = 16'h0          ;
    else                       instr[31:16] = i_instr[31:16] ;
end

decoder  u_decoder (
    .i_flush           (i_flush            ),
    .i_instr           (instr              ),
    .i_valid           (valid              ),
    .i_frm             (i_frm              ),
    .i_fetch_pkg       (i_fetch_pkg[0]     ),
    .o_decode_pkg      (dcd_abt_pkg        ),
    .o_dcd_hazard_pkg  (dcd_hazard_pkg )
);

hazard_detection  u_hazard_detection_unit (
    .i_dcd_hazard_pkg     (dcd_hazard_pkg                                ),
    .i_lsu_ready          (i_lsu_ready                                   ),
    .i_lsu_drained        (i_lsu_drained                                 ),
    .i_device_wait        (i_lsu_device_wait                             ),
    .i_csr_wren           (i_csr_wren                                    ),
    .i_mul_ready          (i_mul_ready                                   ),
    .i_div_ready          (i_div_ready                                   ),
    .i_fpu_stall          (i_fpu_stall                                   ),
    .i_lsu_int_pending    (i_lsu_int_pending                             ),
    .i_lsu_float_pending  (i_lsu_float_pending                           ),
    .i_lsu_result_valid   (i_lsu_wb_pkg_d.valid & i_lsu_wb_pkg_d.rd_wren ),
    .i_lsu_result_rd      (i_lsu_wb_pkg_d.rd_addr                        ),
    .i_lsu_result_float   (i_lsu_wb_pkg_d.rd_is_float                    ),
    .i_mul_int_pending    (i_mul_int_pending                             ),
    .i_mul_result_valid   (i_mul_wb_pkg_d.valid                          ),
    .i_mul_wren           (i_mul_wb_pkg_d.rd_wren                        ),
    .i_div_wren           (i_div_wb_pkg_d.rd_wren                        ),
    .i_rd_addr_mul        (i_mul_wb_pkg_d.rd_addr                        ),
    .i_rd_addr_div        (i_div_wb_pkg_d.rd_addr                        ),
    .i_mul_is_float       (i_mul_wb_pkg_d.rd_is_float                    ),
    .i_div_is_float       (i_div_wb_pkg_d.rd_is_float                    ),

    .i_lsu_wb_wren      (i_lsu_wb_pkg_q.rd_wren & i_lsu_wb_pkg_q.valid                     ),
    .i_lsu_wb_grant     (i_wb_rf_pkg.rd_wren & i_wb_rf_pkg.valid & i_wb_rf_pkg.rd_is_float ),
    .i_mul_wb_wren      (i_mul_wb_pkg_q.rd_wren & i_mul_wb_pkg_q.valid                     ),
    .i_div_wb_wren      (i_div_wb_pkg_q.rd_wren & i_div_wb_pkg_q.valid                     ),
    .i_rd_addr_lsu_wb   (i_lsu_wb_pkg_q.rd_addr                                            ),
    .i_rd_addr_mul_wb   (i_mul_wb_pkg_q.rd_addr                                            ),
    .i_rd_addr_div_wb   (i_div_wb_pkg_q.rd_addr                                            ),
    .i_lsu_wb_is_float  (i_lsu_wb_pkg_q.rd_is_float                                        ),
    .i_mul_wb_is_float  (i_mul_wb_pkg_q.rd_is_float                                        ),
    .i_div_wb_is_float  (i_div_wb_pkg_q.rd_is_float                                        ),

    .i_fpu_wren        (i_fpu_wb_pkg_d.rd_wren & i_fpu_wb_pkg_d.valid ),
    .i_rd_addr_fpu     (i_fpu_wb_pkg_d.rd_addr                        ),
    .i_fpu_wb_wren     (i_fpu_wb_pkg_q.rd_wren & i_fpu_wb_pkg_q.valid ),
    .i_rd_addr_fpu_wb  (i_fpu_wb_pkg_q.rd_addr                        ),
    .o_discard_lsu     (discard_lsu                                   ),
    .o_discard_mul     (discard_mul                                   ),
    .o_discard_div     (discard_div                                   ),
    .o_stall           (stall_by_hazard                               ),
    .o_stall_but_lsq   (                                              )
);

int_regfile  u_int_regfile (
    .i_clk               (i_clk               ),
    .i_rstn              (i_rstn              ),
    .i_wb_pkg            (i_wb_rf_pkg         ),
    .i_rs1_addr          (int_rs1_addr        ),
    .i_rs2_addr          (int_rs2_addr        ),
    .i_debug_addr        (i_debug_gpr_addr    ),
    .i_debug_wren        (i_debug_gpr_wren    ),
    .i_debug_wdata       (i_debug_gpr_wdata   ),
    .o_debug_rdata       (o_debug_gpr_rdata   ),
    .o_rs1_data          (rf_rs1_data         ),
    .o_rs2_data          (rf_rs2_data         ),
    .o_rs1_ram_interior  (rf_rs1_ram_interior )
);

forwarding_unit u_forwarding_unit (
    .i_rs1_addr                 (int_rs1_addr              ),
    .i_rs2_addr                 (int_rs2_addr              ),
    .i_rs1_data                 (rf_rs1_data               ),
    .i_rs2_data                 (rf_rs2_data               ),
    .i_rs1_ram_interior         (rf_rs1_ram_interior       ),
    .i_valid                    (valid                     ),
    .i_use_rs1                  (use_rs1                   ),
    .i_use_rs2                  (use_rs2                   ),
    .i_rs1_is_float             (rs1_is_float              ),
    .i_rs2_is_float             (rs2_is_float              ),
    .i_alu_wb_pkg_d             (i_alu_wb_pkg_d            ),
    .i_bru_wb_pkg_d             (i_bru_wb_pkg_d            ),
    .i_lsu_wb_pkg_d             (i_lsu_wb_pkg_d            ),
    .i_mul_wb_pkg_d             (i_mul_wb_pkg_d            ),
    .i_div_wb_pkg_d             (i_div_wb_pkg_d            ),
    .i_fpu_wb_pkg_d             (i_fpu_wb_pkg_d            ),
    .i_csr_wb_pkg_d             (i_csr_wb_pkg_d            ),
    .i_alu_wb_pkg_q             (i_alu_wb_pkg_q            ),
    .i_bru_wb_pkg_q             (i_bru_wb_pkg_q            ),
    .i_lsu_wb_pkg_q             (i_lsu_wb_pkg_q            ),
    .i_mul_wb_pkg_q             (i_mul_wb_pkg_q            ),
    .i_div_wb_pkg_q             (i_div_wb_pkg_q            ),
    .i_fpu_wb_pkg_q             (i_fpu_wb_pkg_q            ),
    .i_csr_wb_pkg_q             (i_csr_wb_pkg_q            ),
    .o_rs1_forwarded            (rs1_forwarded_base        ),
    .o_rs2_forwarded            (rs2_forwarded_base        ),
    .o_rs1_ram_interior         (forwarded_ram_interior    )

);

csr_access_check  u_csr_access_check (
    .i_csr_addr    (dcd_abt_pkg.zicsr_addr ),
    .i_csr_op      (dcd_abt_pkg.zicsr_op   ),
    .i_rs1_addr    (dcd_abt_pkg.rs1_addr   ),
    .i_uimm        (dcd_abt_pkg.zicsr_uimm ),
    .i_zicsr_en    (dcd_abt_pkg.zicsr_en   ),
    .i_debug_mode  (i_debug_mode           ),
    .i_curr_priv   (i_curr_priv            ),
    .i_mstatus_fs  (i_mstatus_fs           ),
    .i_mcounteren      (i_mcounteren    ),
    .o_addr_valid      (                ),
    .o_illegal_access  (illegal_csr_acc )
);

assign fp_disabled = (dcd_abt_pkg.f_instr) & (i_mstatus_fs == 2'(EXT_OFF)) ;

assign rs1_forwarded = rs1_forwarded_base ;
assign rs2_forwarded = rs2_forwarded_base ;

priv_instr_check  u_priv_instr_check (
    .i_mret          (dcd_abt_pkg.mret       ),
    .i_sret          (dcd_abt_pkg.sret       ),
    .i_dret          (dcd_abt_pkg.dret       ),
    .i_wfi           (dcd_abt_pkg.wfi        ),
    .i_sfence_vma    (dcd_abt_pkg.sfence_vma ),
    .i_curr_priv     (i_curr_priv            ),
    .i_mstatus_tw    (i_mstatus_tw           ),
    .i_debug_mode    (i_debug_mode           ),
    .o_illegal_priv  (illegal_priv           )
);

assign illegal_instr = (dcd_abt_pkg.illegal_instr) | (illegal_csr_acc) | (fp_disabled)
                       | (illegal_priv) ;

always_comb begin : decode_trap_report
    o_dcd_trap_pkg.pc            = dcd_abt_pkg.pc         ;
    o_dcd_trap_pkg.instr         = instr                  ;
    o_dcd_trap_pkg.issue         = instr_consume          ;
    o_dcd_trap_pkg.instr_avail   = instr_avail            ;
    o_dcd_trap_pkg.illegal_instr = illegal_instr          ;
    o_dcd_trap_pkg.ecall         = dcd_abt_pkg.ecall      ;
    o_dcd_trap_pkg.ebreak        = dcd_abt_pkg.ebreak     ;
    o_dcd_trap_pkg.mret          = dcd_abt_pkg.mret       ;
    o_dcd_trap_pkg.sret          = dcd_abt_pkg.sret       ;
    o_dcd_trap_pkg.dret          = dcd_abt_pkg.dret       ;
    o_dcd_trap_pkg.sfence_vma    = dcd_abt_pkg.sfence_vma ;
    o_dcd_trap_pkg.wfi           = dcd_abt_pkg.wfi        ;

    o_dcd_trap_pkg.fence_i = dcd_abt_pkg.fence_i ;

    o_dcd_trap_pkg.predict_wrong = (dcd_abt_pkg.predicted_valid) & (~dcd_abt_pkg.branch_en) &
                                   (~dcd_abt_pkg.mret) & (~dcd_abt_pkg.sret) & (~dcd_abt_pkg.dret) ;
    o_dcd_trap_pkg.compressed    = (dcd_abt_pkg.compressed)                                  ;
end

assign o_instr_retired = (instr_consume)
                         ;

arbitrator   u_dispath (
    .i_invalidate  (i_stall       ),
    .i_decode_pkg  (dcd_abt_pkg   ),
    .i_rs1_data    (rs1_forwarded ),
    .i_rs2_data    (rs2_forwarded ),
    .i_frs1_data  (i_frs1_data ),
    .i_frs2_data  (i_frs2_data ),
    .i_frs3_data  (i_frs3_data ),
    .o_alu_pkg        (abt_alu_pkg       ),
    .o_bru_pkg        (abt_bru_pkg       ),
    .o_lsu_pkg        (abt_lsu_pkg       ),
    .o_lsu_xlate_req  (lsu_xlate_req_raw ),
    .o_mul_pkg        (abt_mul_pkg       ),
    .o_div_pkg        (abt_div_pkg       ),
    .o_fpu_pkg        (abt_fpu_pkg       ),
    .o_csr_pkg        (abt_csr_pkg       )
);

assign fpu_csr_hazard = (instr_avail) & (dcd_abt_pkg.f_instr ) & (i_csr_inflight) ;
assign csr_fpu_hazard = (instr_avail) & (dcd_abt_pkg.zicsr_en) & (i_fpu_busy    ) ;

assign o_discard_lsu = discard_lsu ;
assign o_discard_mul = discard_mul ;
assign o_discard_div = discard_div ;

assign o_lsu_xlate_req = lsu_xlate_req_raw ;

assign o_stall = (stall_by_hazard) | (fpu_csr_hazard) | (csr_fpu_hazard) | (i_wb_starve)
                 ;

assign o_flt_rs1_addr   = flt_rs1_addr   ;
assign o_flt_rs2_addr   = flt_rs2_addr   ;
assign o_flt_rs3_addr   = flt_rs3_addr   ;
assign o_dcd_hazard_pkg = dcd_hazard_pkg ;
assign o_alu_pkg        = abt_alu_pkg    ;
assign o_bru_pkg        = abt_bru_pkg    ;
always_comb begin : lsu_range_tag_output
    o_lsu_pkg                   = abt_lsu_pkg            ;
    o_lsu_pkg.base_ram_interior = forwarded_ram_interior ;
end
assign o_mul_pkg = abt_mul_pkg ;
assign o_div_pkg = abt_div_pkg ;
assign o_fpu_pkg = abt_fpu_pkg ;
assign o_csr_pkg = abt_csr_pkg ;

`ifdef SIM
a_instruction_availability_known: assert property (@(posedge i_clk) disable iff (!i_rstn)
    !$isunknown(instr_avail))
  else $error("core_decode: instruction availability X instr=0x%08h valid=%b compressed=%b stall=%b flush=%b",
              i_instr, i_fetch_valid, compressed_instr, i_stall, i_flush);
`endif

`ifdef SIM
    always_ff @(posedge i_clk) begin
        if ($countones(u_decoder.isa) > 1) begin
            $display("\033[0;31m[FATAL] t=%0t | instr_bitmap_t isa is not one-hot, popcount=%0d, isa=0x%0h\033[0m",
                      $time, $countones(u_decoder.isa), u_decoder.isa);
            $fatal(1, "isa_bitmap violation: multiple bits set simultaneously, popcount = %0d", $countones(u_decoder.isa)) ;
        end
    end

`endif

endmodule
