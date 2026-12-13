/*
 * Filename    : arbitrator.sv
 * Module Name : arbitrator
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the arbitrator block.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module arbitrator (
    input  logic              i_invalidate        ,
    input  decode_t           i_decode_pkg        ,
    input  logic [31:0]       i_rs1_data          ,
    input  logic [31:0]       i_rs2_data          ,

    input  logic [FLEN -1:0]  i_frs1_data         ,
    input  logic [FLEN -1:0]  i_frs2_data         ,
    input  logic [FLEN -1:0]  i_frs3_data         ,

    output alu_t              o_alu_pkg           ,
    output bru_t              o_bru_pkg           ,
    output lsu_t              o_lsu_pkg           ,

    output logic              o_lsu_xlate_req     ,
    output mul_t              o_mul_pkg           ,
    output div_t              o_div_pkg           ,
    output fpu_t              o_fpu_pkg           ,
    output zicsr_t            o_csr_pkg
);

logic [31:0] pc       ;
logic [31:0] imm      ;
logic [4:0]  rs1_addr ;
logic [4:0]  rs2_addr ;
logic [4:0]  rd_addr  ;
logic        rd_wren  ;
logic        valid    ;

logic use_rs1      ;
logic use_rs2      ;
logic use_imm      ;
logic use_pc       ;
logic rs1_is_float ;
logic rs2_is_float ;
logic rd_is_float  ;

logic alu_en    ;
logic branch_en ;
logic load_en   ;
logic store_en  ;
logic mul_en    ;
logic div_en    ;
logic fpu_en    ;
logic zicsr_en  ;

fpu_unit_e  fpu_unit ;
fpu_fmt_e   fpu_fmt  ;
fpu_op_e    fpu_op   ;
logic [2:0] fpu_rm   ;
logic       unbox_a  ;
logic       unbox_b  ;
logic       unbox_c  ;

alu_op_e alu_op ;

logic [7:0]  branch_op        ;
logic        predicted_valid  ;
logic [1:0]  predicted_count  ;
logic [31:0] predicted_target ;
logic        compressed       ;

logic [3:0] lsu_bytemask ;
logic       lsu_signed   ;
logic       lsu_double   ;

logic    amo_en ;
logic    lr_en  ;
logic    sc_en  ;
amo_op_e amo_op ;

mul_op_e mul_op ;
div_op_e div_op ;

logic [11:0] zicsr_addr    ;
logic [5:0]  zicsr_op      ;
logic [4:0]  zicsr_uimm    ;
logic        ebreak        ;
logic        ecall         ;
logic        mret          ;
logic        wfi           ;
logic        illegal_instr ;

always_comb begin : signal_aliass_and_extraction
        pc               = i_decode_pkg.pc                    ;
        imm              = i_decode_pkg.imm                   ;
        rs1_addr         = i_decode_pkg.rs1_addr              ;
        rs2_addr         = i_decode_pkg.rs2_addr              ;
        rd_addr          = i_decode_pkg.rd_addr               ;
        rd_wren          = i_decode_pkg.rd_wren               ;
        valid            = i_decode_pkg.valid & ~i_invalidate ;
        use_rs1          = i_decode_pkg.use_rs1               ;
        use_rs2          = i_decode_pkg.use_rs2               ;
        use_imm          = i_decode_pkg.use_imm               ;
        use_pc           = i_decode_pkg.use_pc                ;
        rs1_is_float     = i_decode_pkg.rs1_is_float          ;
        rs2_is_float     = i_decode_pkg.rs2_is_float          ;
        rd_is_float      = i_decode_pkg.rd_is_float           ;
        alu_en           = i_decode_pkg.alu_en                ;
        branch_en        = i_decode_pkg.branch_en             ;
        load_en          = i_decode_pkg.load_en               ;
        store_en         = i_decode_pkg.store_en              ;
        mul_en           = i_decode_pkg.mul_en                ;
        div_en           = i_decode_pkg.div_en                ;
        fpu_en           = i_decode_pkg.fpu_en                ;
        zicsr_en         = i_decode_pkg.zicsr_en              ;
        alu_op           = i_decode_pkg.alu_op                ;
        branch_op        = i_decode_pkg.branch_op             ;
        predicted_valid  = i_decode_pkg.predicted_valid       ;
        predicted_count  = i_decode_pkg.predicted_count       ;
        predicted_target = i_decode_pkg.predicted_target      ;
        compressed       = i_decode_pkg.compressed            ;
        lsu_bytemask     = i_decode_pkg.lsu_bytemask          ;
        lsu_signed       = i_decode_pkg.lsu_signed            ;
        lsu_double       = i_decode_pkg.lsu_double            ;
        amo_en           = i_decode_pkg.amo_en                ;
        lr_en            = i_decode_pkg.lr_en                 ;
        sc_en            = i_decode_pkg.sc_en                 ;
        amo_op           = i_decode_pkg.amo_op                ;
        mul_op           = i_decode_pkg.mul_op                ;
        div_op           = i_decode_pkg.div_op                ;
        fpu_unit         = i_decode_pkg.fpu_unit              ;
        fpu_fmt          = i_decode_pkg.fpu_fmt               ;
        fpu_op           = i_decode_pkg.fpu_op                ;
        fpu_rm           = i_decode_pkg.fpu_rm                ;
        unbox_a          = i_decode_pkg.unbox_a               ;
        unbox_b          = i_decode_pkg.unbox_b               ;
        unbox_c          = i_decode_pkg.unbox_c               ;
        zicsr_addr       = i_decode_pkg.zicsr_addr            ;
        zicsr_op         = i_decode_pkg.zicsr_op              ;
        zicsr_uimm       = i_decode_pkg.zicsr_uimm            ;
        ebreak           = i_decode_pkg.ebreak                ;
        ecall            = i_decode_pkg.ecall                 ;
        mret             = i_decode_pkg.mret                  ;
        wfi              = i_decode_pkg.wfi                   ;
        illegal_instr    = i_decode_pkg.illegal_instr         ;
end

logic alu_request ;
logic bru_request ;
logic lsu_request ;
logic mul_request ;
logic div_request ;
logic fpu_request ;
logic csr_request ;

assign alu_request     = (valid) & (alu_en            )              ;
assign bru_request     = (valid) & (branch_en         )              ;
assign lsu_request     = (valid) & (load_en | store_en)              ;
assign o_lsu_xlate_req = (i_decode_pkg.valid) & (load_en | store_en) ;
assign mul_request     = (valid) & (mul_en            )              ;
assign div_request     = (valid) & (div_en            )              ;
assign fpu_request     = (valid) & (fpu_en            )              ;
assign csr_request     = (valid) & (zicsr_en          )              ;

logic [31:0] alu_operand_a ;
logic [31:0] alu_operand_b ;

always_comb begin : alu_operand_a_selection
        if      (use_rs1) alu_operand_a = i_rs1_data ;
        else if (use_pc ) alu_operand_a = pc         ;
        else              alu_operand_a = 32'h0      ;
end

logic [FLEN -1:0] fpu_operand_a_raw ;
logic [FLEN -1:0] fpu_operand_a     ;
logic [FLEN -1:0] fpu_operand_b     ;
logic [FLEN -1:0] fpu_operand_c     ;
logic [31:0]      unboxed_a         ;
logic [31:0]      unboxed_b         ;
logic [31:0]      unboxed_c         ;

always_comb begin : fpu_operand_a_selection
        if      (rs1_is_float) fpu_operand_a_raw = i_frs1_data       ;
        else                   fpu_operand_a_raw = FLEN'(i_rs1_data) ;
end

fpu_nan_unbox u_fpu_nan_unbox_a (
    .i_data  (fpu_operand_a_raw ),
    .i_en    (unbox_a           ),
    .o_data  (unboxed_a         )
);

fpu_nan_unbox u_fpu_nan_unbox_b (
    .i_data  (i_frs2_data ),
    .i_en    (unbox_b     ),
    .o_data  (unboxed_b   )
);

fpu_nan_unbox u_fpu_nan_unbox_c (
    .i_data  (i_frs3_data ),
    .i_en    (unbox_c     ),
    .o_data  (unboxed_c   )
);

assign fpu_operand_a = (unbox_a) ? FLEN'(unboxed_a) : fpu_operand_a_raw ;
assign fpu_operand_b = (unbox_b) ? FLEN'(unboxed_b) : i_frs2_data       ;

assign fpu_operand_c = (unbox_c) ? FLEN'(unboxed_c) : i_frs3_data ;

always_comb begin : alu_operand_b_selection
        if      (use_rs2) alu_operand_b = i_rs2_data ;
        else if (use_imm) alu_operand_b = imm        ;
        else              alu_operand_b = 32'h0      ;
end

always_comb begin : input_pkg_alu
        o_alu_pkg.alu_op    = alu_op        ;
        o_alu_pkg.operand_a = alu_operand_a ;
        o_alu_pkg.operand_b = alu_operand_b ;
        o_alu_pkg.rd_addr   = rd_addr       ;
        o_alu_pkg.rd_wren   = rd_wren       ;
        o_alu_pkg.valid     = alu_request   ;
end

always_comb begin : input_pkg_bru
        o_bru_pkg.branch_op        = branch_op                  ;
        o_bru_pkg.pc               = pc                         ;
        o_bru_pkg.offset           = imm                        ;
        o_bru_pkg.rs1_data         = i_rs1_data                 ;
        o_bru_pkg.rs2_data         = i_rs2_data                 ;
        o_bru_pkg.rd_addr          = rd_addr                    ;
        o_bru_pkg.rd_wren          = rd_wren                    ;
        o_bru_pkg.compressed       = compressed                 ;
        o_bru_pkg.valid            = bru_request                ;
        o_bru_pkg.predicted_valid  = predicted_valid            ;
        o_bru_pkg.predicted_count  = predicted_count            ;
        o_bru_pkg.predicted_target = predicted_target           ;
        o_bru_pkg.predicted_ghr    = i_decode_pkg.predicted_ghr ;
        o_bru_pkg.is_cond          = i_decode_pkg.is_cond       ;
        o_bru_pkg.is_call          = i_decode_pkg.is_call       ;
        o_bru_pkg.is_ret           = i_decode_pkg.is_ret        ;
        o_bru_pkg.predicted_own    = i_decode_pkg.predicted_own ;
end

always_comb begin : input_pkg_lsu
        o_lsu_pkg.load_en  = load_en  ;
        o_lsu_pkg.store_en = store_en ;

        o_lsu_pkg.store_data   = (rs2_is_float) ? i_frs2_data : FLEN'(i_rs2_data) ;
        o_lsu_pkg.base_addr    = i_rs1_data                                       ;
        o_lsu_pkg.base_ram_interior = 1'b0 ;
        o_lsu_pkg.offset_addr  = imm                                              ;
        o_lsu_pkg.pc           = pc                                               ;
        o_lsu_pkg.rd_addr      = rd_addr                                          ;
        o_lsu_pkg.rd_is_float  = rd_is_float                                      ;
        o_lsu_pkg.lsu_bytemask = lsu_bytemask                                     ;
        o_lsu_pkg.lsu_signed   = lsu_signed                                       ;
        o_lsu_pkg.lsu_double   = lsu_double                                       ;

        o_lsu_pkg.amo_en  = amo_en      ;
        o_lsu_pkg.lr_en   = lr_en       ;
        o_lsu_pkg.sc_en   = sc_en       ;
        o_lsu_pkg.amo_op  = amo_op      ;
        o_lsu_pkg.rd_wren = rd_wren     ;
        o_lsu_pkg.valid   = lsu_request ;
end

always_comb begin : input_pkg_mul
        o_mul_pkg.multiplicand = i_rs1_data  ;
        o_mul_pkg.multiplier   = i_rs2_data  ;
        o_mul_pkg.rd_addr      = rd_addr     ;
        o_mul_pkg.mul_op       = mul_op      ;
        o_mul_pkg.rd_wren      = rd_wren     ;
        o_mul_pkg.valid        = mul_request ;
end

always_comb begin : input_pkg_div
        o_div_pkg.dividend = i_rs1_data  ;
        o_div_pkg.divisor  = i_rs2_data  ;
        o_div_pkg.rd_addr  = rd_addr     ;
        o_div_pkg.div_op   = div_op      ;
        o_div_pkg.rd_wren  = rd_wren     ;
        o_div_pkg.valid    = div_request ;
end

always_comb begin : input_pkg_fpu
        o_fpu_pkg.operand_a   = fpu_operand_a ;
        o_fpu_pkg.operand_b   = fpu_operand_b ;
        o_fpu_pkg.operand_c   = fpu_operand_c ;
        o_fpu_pkg.fpu_unit    = fpu_unit      ;
        o_fpu_pkg.fpu_fmt     = fpu_fmt       ;
        o_fpu_pkg.fpu_op      = fpu_op        ;
        o_fpu_pkg.fpu_rm      = fpu_rm        ;
        o_fpu_pkg.rd_addr     = rd_addr       ;
        o_fpu_pkg.rd_is_float = rd_is_float   ;
        o_fpu_pkg.rd_wren     = rd_wren       ;
        o_fpu_pkg.valid       = fpu_request   ;
end

always_comb begin : input_pkg_zicsr
        o_csr_pkg.rs1_data      = i_rs1_data             ;
        o_csr_pkg.pc            = pc                     ;
        o_csr_pkg.csr_addr      = zicsr_addr             ;
        o_csr_pkg.csr_op        = zicsr_op               ;
        o_csr_pkg.uimm          = zicsr_uimm             ;
        o_csr_pkg.rd_addr       = rd_addr                ;
        o_csr_pkg.ebreak        = ebreak                 ;
        o_csr_pkg.ecall         = ecall                  ;
        o_csr_pkg.mret          = mret                   ;
        o_csr_pkg.wfi           = wfi                    ;
        o_csr_pkg.illegal_instr = illegal_instr          ;
        o_csr_pkg.rs1_is_x0     = (rs1_addr == 5'b00000) ;
        o_csr_pkg.rd_wren       = rd_wren                ;
        o_csr_pkg.valid         = csr_request            ;
end

`ifdef SIM
        assign o_alu_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_bru_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_lsu_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_mul_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_div_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_fpu_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
        assign o_csr_pkg.debug_pkg = i_decode_pkg.debug_pkg ;
`endif

endmodule
