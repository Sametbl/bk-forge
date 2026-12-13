/*
 * Filename    : decoder.sv
 * Module Name : decoder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the decoder block.
 */

import riscv_pkg::*;

module decoder (

    input  logic         i_flush             ,
    input  logic [31:0]  i_instr             ,
    input  logic         i_valid             ,
    input  logic [2:0]   i_frm               ,
    input  fetch_t       i_fetch_pkg         ,
    output decode_t      o_decode_pkg        ,
    output hazard_t      o_dcd_hazard_pkg
);

logic [31:0] pc               ;
logic [31:0] instr            ;
logic        predicted_valid  ;
logic        predicted_own    ;
logic [1:0]  predicted_count  ;
logic [11:0] predicted_ghr    ;
logic [31:0] predicted_target ;

logic quadrant_00      ;
logic quadrant_01      ;
logic quadrant_10      ;
logic quadrant_11      ;
logic compressed_instr ;

always_comb begin : input_signal_alias
    instr            = i_instr                      ;
    pc               = i_fetch_pkg.pc               ;
    predicted_valid  = i_fetch_pkg.predicted_valid  ;
    predicted_own    = i_fetch_pkg.predicted_own    ;
    predicted_count  = i_fetch_pkg.predicted_count  ;
    predicted_ghr    = i_fetch_pkg.predicted_ghr    ;
    predicted_target = i_fetch_pkg.predicted_target ;
end

assign quadrant_00      = (instr[1:0] == 2'b00) ;
assign quadrant_01      = (instr[1:0] == 2'b01) ;
assign quadrant_10      = (instr[1:0] == 2'b10) ;
assign quadrant_11      = (instr[1:0] == 2'b11) ;
assign compressed_instr = ~quadrant_11          ;

logic [4:0]   rs1_addr          ;
logic [4:0]   rs2_addr          ;
logic [4:0]   rs3_addr          ;
logic [4:0]   rd_addr           ;
logic [4:0]   rs1_addr_base     ;
logic [4:0]   rs2_addr_base     ;
logic [4:0]   rs3_addr_base     ;
logic [4:0]   rd_addr_base      ;
logic [4:0]   rs1_addr_compress ;
logic [4:0]   rs2_addr_compress ;
logic [4:0]   rd_addr_compress  ;
logic [6:0]   opcode            ;
logic [2:0]   funct3_field      ;
logic [4:0]   funct5_field      ;
logic [6:0]   funct7_field      ;
logic [7:0]   funct3            ;
logic [31:0]  funct5            ;
logic [127:0] funct7            ;
logic [2:0]   c_funct3_field    ;
logic [7:0]   c_funct3          ;
logic         c_funct1          ;
logic [1:0]   c_funct2_high     ;
logic [1:0]   c_funct2_low      ;
logic [4:0]   c_rd_field        ;
logic [4:0]   c_rs2_field       ;
logic [2:0]   c_rd_prime        ;
logic [2:0]   c_rs1_prime       ;
logic         c_rd_nonzero      ;
logic         c_rs2_nonzero     ;
logic         c_rd_is_sp        ;
logic         c_imm_nonzero     ;

always_comb begin : field_extraction
    rs1_addr_base = instr[19:15] ;
    rs2_addr_base = instr[24:20] ;
    rs3_addr_base = instr[31:27] ;
    rd_addr_base  = instr[11: 7] ;
    opcode        = instr[6: 0]  ;
    funct3_field  = instr[14:12] ;
    funct5_field  = instr[31:27] ;
    funct7_field  = instr[31:25] ;

    c_funct3_field = instr[15:13] ;
    c_funct1       = instr[12]    ;
    c_funct2_high  = instr[11:10] ;
    c_funct2_low   = instr[6: 5]  ;
    c_rd_field     = instr[11: 7] ;
    c_rs2_field    = instr[6: 2]  ;
    c_rd_prime     = instr[4: 2]  ;
    c_rs1_prime    = instr[9: 7]  ;
end

assign c_rd_nonzero  = (c_rd_field  != 5'b00000)              ;
assign c_rs2_nonzero = (c_rs2_field != 5'b00000)              ;
assign c_rd_is_sp    = (c_rd_field  == 5'b00010)              ;
assign c_imm_nonzero = (instr[12] | (instr[6:2] != 5'b00000)) ;

prim_decoder_3to8    u_funct3_dec (.i_bin(funct3_field)  , .o_dec(funct3)   );
prim_decoder_5to32   u_funct5_dec (.i_bin(funct5_field)  , .o_dec(funct5) );
prim_decoder_7to128  u_funct7_dec (.i_bin(funct7_field)  , .o_dec(funct7)   );
prim_decoder_3to8    u_c_funct3_dec (.i_bin(c_funct3_field), .o_dec(c_funct3) );

logic R_type   ;
logic I_type   ;
logic L_type   ;
logic S_type   ;
logic B_type   ;
logic F_type   ;
logic E_type   ;
logic SYS_type ;

logic LUI_op   ;
logic AUIPC_op ;
logic JAL_op   ;
logic JALR_op  ;

logic F_LOAD_op  ;
logic F_STORE_op ;
logic F_MADD_op  ;
logic F_MSUB_op  ;
logic F_NMSUB_op ;
logic F_NMADD_op ;

logic A_type ;

assign R_type     = (opcode == 7'b011_0011) ;
assign I_type     = (opcode == 7'b001_0011) ;
assign L_type     = (opcode == 7'b000_0011) ;
assign S_type     = (opcode == 7'b010_0011) ;
assign B_type     = (opcode == 7'b110_0011) ;
assign F_type     = (opcode == 7'b101_0011) ;
assign E_type     = (opcode == 7'b111_0011) ;
assign SYS_type   = (opcode == 7'b000_1111) ;
assign LUI_op     = (opcode == 7'b011_0111) ;
assign JAL_op     = (opcode == 7'b110_1111) ;
assign JALR_op    = (opcode == 7'b110_0111) & (funct3[0]) ;
assign AUIPC_op   = (opcode == 7'b001_0111) ;
assign F_LOAD_op  = (opcode == 7'b000_0111) ;
assign F_STORE_op = (opcode == 7'b010_0111) ;
assign F_MADD_op  = (opcode == 7'b100_0011) ;
assign F_MSUB_op  = (opcode == 7'b100_0111) ;
assign F_NMSUB_op = (opcode == 7'b100_1011) ;
assign F_NMADD_op = (opcode == 7'b100_1111) ;
assign A_type     = (opcode == 7'b010_1111) ;

localparam bit SUPPORT_A = `SUPPORT_ATOMIC_EXTENSION ;

logic pause_hint     ;
logic fence_tso_form ;

logic rs2_is_0 ;
logic rs2_is_1 ;

assign rs2_is_0   = (rs2_addr_base == 5'd0)                                                           ;
assign rs2_is_1   = (rs2_addr_base == 5'd1)                                                           ;
assign pause_hint = (SYS_type) & (funct7[0]) & (instr[19:7] == 13'h0000) & (instr[24:20] == 5'b10000) ;

assign fence_tso_form = (SYS_type) & (funct3[0]) & (instr[31:20] == 12'h833) ;

logic f_fmt_single ;
logic f_fmt_double ;

assign f_fmt_single = (instr[26:25] == 2'b00) ;
assign f_fmt_double = (instr[26:25] == 2'b01) ;

instr_bitmap_t isa                     ;
logic          use_rs3                 ;
logic          fpu_en                  ;
logic          compressed_arithmetic   ;
logic          compressed_branch       ;
logic          compressed_load_store   ;
logic          compressed_f_load_store ;
logic          compressed_d_load_store ;
logic          compressed_use_rs1      ;
logic          compressed_use_rs2      ;
logic          compressed_use_pc       ;
logic          compressed_use_imm      ;

always_comb begin : instruction_bitmap_assignment
    isa.nop   = (opcode == 7'b000_0000) & quadrant_11 ;
    isa.lui   = LUI_op                                ;
    isa.auipc = AUIPC_op                              ;
    isa.jal   = JAL_op                                ;
    isa.jalr  = JALR_op                               ;
    isa.beq   = B_type & funct3[0]                    ;
    isa.bne   = B_type & funct3[1]                    ;
    isa.blt   = B_type & funct3[4]                    ;
    isa.bge   = B_type & funct3[5]                    ;
    isa.bltu  = B_type & funct3[6]                    ;
    isa.bgeu  = B_type & funct3[7]                    ;
    isa.lb    = L_type & funct3[0]                    ;
    isa.lh    = L_type & funct3[1]                    ;
    isa.lw    = L_type & funct3[2]                    ;
    isa.lbu   = L_type & funct3[4]                    ;
    isa.lhu   = L_type & funct3[5]                    ;
    isa.sb    = S_type & funct3[0]                    ;
    isa.sh    = S_type & funct3[1]                    ;
    isa.sw    = S_type & funct3[2]                    ;
    isa.addi  = I_type & funct3[0]                    ;
    isa.slti  = I_type & funct3[2]                    ;
    isa.sltiu = I_type & funct3[3]                    ;
    isa.xori  = I_type & funct3[4]                    ;
    isa.ori   = I_type & funct3[6]                    ;
    isa.andi  = I_type & funct3[7]                    ;

    isa.slli = I_type & funct3[1] & (funct7[0] ) ;
    isa.srli = I_type & funct3[5] & (funct7[0] ) ;
    isa.srai = I_type & funct3[5] & (funct7[32]) ;
    isa.add  = R_type & funct3[0] & funct7[0]    ;
    isa.sub  = R_type & funct3[0] & funct7[32]   ;
    isa.slt  = R_type & funct3[2] & funct7[0]    ;
    isa.sltu = R_type & funct3[3] & funct7[0]    ;
    isa.xor_ = R_type & funct3[4] & funct7[0]    ;
    isa.or_  = R_type & funct3[6] & funct7[0]    ;
    isa.and_ = R_type & funct3[7] & funct7[0]    ;
    isa.sll  = R_type & funct3[1] & funct7[0]    ;
    isa.srl  = R_type & funct3[5] & funct7[0]    ;
    isa.sra  = R_type & funct3[5] & funct7[32]   ;

    isa.sh1add = 1'b0 ;
    isa.sh2add = 1'b0 ;
    isa.sh3add = 1'b0 ;
    isa.andn   = 1'b0 ;
    isa.orn    = 1'b0 ;
    isa.xnor_  = 1'b0 ;
    isa.min_   = 1'b0 ;
    isa.minu   = 1'b0 ;
    isa.max_   = 1'b0 ;
    isa.maxu   = 1'b0 ;
    isa.rol_   = 1'b0 ;
    isa.ror_   = 1'b0 ;
    isa.zext_h = 1'b0 ;
    isa.clz    = 1'b0 ;
    isa.ctz    = 1'b0 ;
    isa.cpop   = 1'b0 ;
    isa.sext_b = 1'b0 ;
    isa.sext_h = 1'b0 ;
    isa.rori   = 1'b0 ;
    isa.orc_b  = 1'b0 ;
    isa.rev8   = 1'b0 ;
    isa.bclr   = 1'b0 ;
    isa.bext   = 1'b0 ;
    isa.binv   = 1'b0 ;
    isa.bset   = 1'b0 ;
    isa.bclri  = 1'b0 ;
    isa.bexti  = 1'b0 ;
    isa.binvi  = 1'b0 ;
    isa.bseti  = 1'b0 ;
    isa.mul    = R_type & funct7[1] & funct3[0]                                      ;
    isa.mulh   = R_type & funct7[1] & funct3[1]                                      ;
    isa.mulhsu = R_type & funct7[1] & funct3[2]                                      ;
    isa.mulhu  = R_type & funct7[1] & funct3[3]                                      ;
    isa.div    = R_type & funct7[1] & funct3[4]                                      ;
    isa.divu   = R_type & funct7[1] & funct3[5]                                      ;
    isa.rem    = R_type & funct7[1] & funct3[6]                                      ;
    isa.remu   = R_type & funct7[1] & funct3[7]                                      ;
    isa.csrrw  = E_type & funct3[1]                                                  ;
    isa.csrrs  = E_type & funct3[2]                                                  ;
    isa.csrrc  = E_type & funct3[3]                                                  ;
    isa.csrrwi = E_type & funct3[5]                                                  ;
    isa.csrrsi = E_type & funct3[6]                                                  ;
    isa.csrrci = E_type & funct3[7]                                                  ;
    isa.ecall  = E_type   & funct7[0] & (instr[19:7] == 13'h0000) & (instr[24:20] == 5'b00000) ;
    isa.ebreak = E_type   & funct7[0] & (instr[19:7] == 13'h0000) & (instr[24:20] == 5'b00001) ;
    isa.pause  = pause_hint                                                                    ;

    isa.fence     = SYS_type & funct3[0] & ~pause_hint & ~fence_tso_form ;
    isa.fence_tso = fence_tso_form                                       ;

    isa.fence_i = SYS_type & funct3[1] ;
    isa.mret    = E_type   & funct3[0] & (instr[19:7] == 13'h0000) & (instr[31:20] == 12'h302 )                       ;
    isa.sret    = E_type   & funct3[0] & (instr[19:7] == 13'h0000) & (instr[31:20] == 12'h102 )                       ;
    isa.dret    = E_type   & funct3[0] & (instr[19:7] == 13'h0000) & (instr[31:20] == 12'h7B2 )                       ;
    isa.wfi     = E_type   & funct3[0] & (instr[19:7] == 13'h0000) & (instr[31:20] == 12'h105 )                       ;

    isa.sfence_vma = E_type & funct3[0] & (instr[31:25] == 7'b0001001) & (instr[11:7] == 5'h00) ;

    isa.c_addi4spn = quadrant_00 & c_funct3[0] & (instr[12:5] != 8'h00) ;
    isa.c_lw       = quadrant_00 & c_funct3[2]                          ;
    isa.c_sw       = quadrant_00 & c_funct3[6]                          ;

    isa.c_flw = quadrant_00 & c_funct3[3] ;
    isa.c_fsw = quadrant_00 & c_funct3[7] ;

    isa.c_fld = quadrant_00 & c_funct3[1] ;
    isa.c_fsd = quadrant_00 & c_funct3[5] ;

    isa.c_nop      = (quadrant_01 & c_funct3[0] & ~c_rd_nonzero                 ) |
                     (quadrant_01 & c_funct3[2] & ~c_rd_nonzero                 ) |
                     (quadrant_01 & c_funct3[3] & ~c_rd_nonzero & c_imm_nonzero ) |
                     (quadrant_10 & c_funct3[0] & ~c_rd_nonzero & ~c_funct1     ) |
                     (quadrant_10 & c_funct3[4] & ~c_rd_nonzero & c_rs2_nonzero );
    isa.c_addi     = quadrant_01 & c_funct3[0] &                               c_rd_nonzero                     ;
    isa.c_jal      = quadrant_01 &                                             c_funct3[1]                      ;
    isa.c_li       = quadrant_01 & c_funct3[2] &                               c_rd_nonzero                     ;
    isa.c_addi16sp = quadrant_01 & c_funct3[3] &  c_rd_is_sp   &               c_imm_nonzero                    ;
    isa.c_lui      = quadrant_01 & c_funct3[3] &  c_rd_nonzero & ~c_rd_is_sp & c_imm_nonzero                    ;
    isa.c_srli     = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b00) & ~c_funct1                           ;
    isa.c_srai     = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b01) & ~c_funct1                           ;
    isa.c_andi     = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b10)                                       ;
    isa.c_sub      = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b11) & ~c_funct1 & (c_funct2_low == 2'b00) ;
    isa.c_xor      = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b11) & ~c_funct1 & (c_funct2_low == 2'b01) ;
    isa.c_or       = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b11) & ~c_funct1 & (c_funct2_low == 2'b10) ;
    isa.c_and      = quadrant_01 & c_funct3[4] & (c_funct2_high == 2'b11) & ~c_funct1 & (c_funct2_low == 2'b11) ;
    isa.c_j        = quadrant_01 & c_funct3[5]                                                                  ;
    isa.c_beqz     = quadrant_01 & c_funct3[6]                                                                  ;
    isa.c_bnez     = quadrant_01 & c_funct3[7]                                                                  ;

    isa.c_slli   = quadrant_10 & c_funct3[0] &  c_rd_nonzero & ~c_funct1                  ;
    isa.c_lwsp   = quadrant_10 & c_funct3[2] & c_rd_nonzero                               ;
    isa.c_jr     = quadrant_10 & c_funct3[4] & ~c_funct1 &  c_rd_nonzero & ~c_rs2_nonzero ;
    isa.c_mv     = quadrant_10 & c_funct3[4] & ~c_funct1 &  c_rd_nonzero & c_rs2_nonzero  ;
    isa.c_ebreak = quadrant_10 & c_funct3[4] &  c_funct1 & ~c_rd_nonzero & ~c_rs2_nonzero ;
    isa.c_jalr   = quadrant_10 & c_funct3[4] &  c_funct1 &  c_rd_nonzero & ~c_rs2_nonzero ;
    isa.c_add    = quadrant_10 & c_funct3[4] &  c_funct1 &  c_rd_nonzero & c_rs2_nonzero  ;
    isa.c_swsp   = quadrant_10 &                                           c_funct3[6]    ;

    isa.c_flwsp = quadrant_10 & c_funct3[3] ;
    isa.c_fswsp = quadrant_10 & c_funct3[7] ;

    isa.c_fldsp = quadrant_10 & c_funct3[1] ;
    isa.c_fsdsp = quadrant_10 & c_funct3[5] ;

    isa.flw       = F_LOAD_op  &                       funct3[2]    ;
    isa.fsw       = F_STORE_op &                       funct3[2]    ;
    isa.fmadd_s   = F_MADD_op  &                       f_fmt_single ;
    isa.fmsub_s   = F_MSUB_op  &                       f_fmt_single ;
    isa.fnmsub_s  = F_NMSUB_op &                       f_fmt_single ;
    isa.fnmadd_s  = F_NMADD_op &                       f_fmt_single ;
    isa.fadd_s    = F_type &                           funct7[0]    ;
    isa.fsub_s    = F_type &                           funct7[4]    ;
    isa.fmul_s    = F_type &                           funct7[8]    ;
    isa.fdiv_s    = F_type &                           funct7[12]   ;
    isa.fsqrt_s   = F_type & funct7[44] &             rs2_is_0      ;
    isa.fsgnj_s   = F_type & funct7[16] &             funct3[0]     ;
    isa.fsgnjn_s  = F_type & funct7[16] &             funct3[1]     ;
    isa.fsgnjx_s  = F_type & funct7[16] &             funct3[2]     ;
    isa.fmin_s    = F_type & funct7[20] &             funct3[0]     ;
    isa.fmax_s    = F_type & funct7[20] &             funct3[1]     ;
    isa.fle_s     = F_type & funct7[80] &             funct3[0]     ;
    isa.flt_s     = F_type & funct7[80] &             funct3[1]     ;
    isa.feq_s     = F_type & funct7[80] &             funct3[2]     ;
    isa.fcvt_w_s  = F_type & funct7[96] &             rs2_is_0      ;
    isa.fcvt_wu_s = F_type & funct7[96] &             rs2_is_1      ;
    isa.fcvt_s_w  = F_type & funct7[104] &             rs2_is_0     ;
    isa.fcvt_s_wu = F_type & funct7[104] &             rs2_is_1     ;
    isa.fmv_x_w   = F_type & funct7[112] & funct3[0] & rs2_is_0     ;
    isa.fclass_s  = F_type & funct7[112] & funct3[1] & rs2_is_0     ;
    isa.fmv_w_x   = F_type & funct7[120] & funct3[0] & rs2_is_0     ;

    isa.fld       = F_LOAD_op  &                       funct3[3]    ;
    isa.fsd       = F_STORE_op &                       funct3[3]    ;
    isa.fmadd_d   = F_MADD_op  &                       f_fmt_double ;
    isa.fmsub_d   = F_MSUB_op  &                       f_fmt_double ;
    isa.fnmsub_d  = F_NMSUB_op &                       f_fmt_double ;
    isa.fnmadd_d  = F_NMADD_op &                       f_fmt_double ;
    isa.fadd_d    = F_type &                           funct7[1]    ;
    isa.fsub_d    = F_type &                           funct7[5]    ;
    isa.fmul_d    = F_type &                           funct7[9]    ;
    isa.fdiv_d    = F_type &                           funct7[13]   ;
    isa.fsqrt_d   = F_type & funct7[45] &             rs2_is_0      ;
    isa.fsgnj_d   = F_type & funct7[17] &             funct3[0]     ;
    isa.fsgnjn_d  = F_type & funct7[17] &             funct3[1]     ;
    isa.fsgnjx_d  = F_type & funct7[17] &             funct3[2]     ;
    isa.fmin_d    = F_type & funct7[21] &             funct3[0]     ;
    isa.fmax_d    = F_type & funct7[21] &             funct3[1]     ;
    isa.fle_d     = F_type & funct7[81] &             funct3[0]     ;
    isa.flt_d     = F_type & funct7[81] &             funct3[1]     ;
    isa.feq_d     = F_type & funct7[81] &             funct3[2]     ;
    isa.fcvt_w_d  = F_type & funct7[97] &             rs2_is_0      ;
    isa.fcvt_wu_d = F_type & funct7[97] &             rs2_is_1      ;
    isa.fcvt_d_w  = F_type & funct7[105] &             rs2_is_0     ;
    isa.fcvt_d_wu = F_type & funct7[105] &             rs2_is_1     ;
    isa.fclass_d  = F_type & funct7[113] & funct3[1] & rs2_is_0     ;

    isa.fcvt_s_d = F_type & funct7[32] & rs2_is_1 ;
    isa.fcvt_d_s = F_type & funct7[33] & rs2_is_0 ;

    isa.amoadd_w  = A_type & funct3[2] & funct5[0] &            SUPPORT_A  ;
    isa.amoswap_w = A_type & funct3[2] & funct5[1] &            SUPPORT_A  ;
    isa.lr_w      = A_type & funct3[2] & funct5[2] & rs2_is_0 & SUPPORT_A  ;
    isa.sc_w      = A_type & funct3[2] & funct5[3] &            SUPPORT_A  ;
    isa.amoxor_w  = A_type & funct3[2] & funct5[4] &            SUPPORT_A  ;
    isa.amoor_w   = A_type & funct3[2] & funct5[8] &            SUPPORT_A  ;
    isa.amoand_w  = A_type & funct3[2] & funct5[12] &            SUPPORT_A ;
    isa.amomin_w  = A_type & funct3[2] & funct5[16] &            SUPPORT_A ;
    isa.amomax_w  = A_type & funct3[2] & funct5[20] &            SUPPORT_A ;
    isa.amominu_w = A_type & funct3[2] & funct5[24] &            SUPPORT_A ;
    isa.amomaxu_w = A_type & funct3[2] & funct5[28] &            SUPPORT_A ;

end

assign compressed_arithmetic = (isa.c_li   | isa.c_lui                            ) |
                               (isa.c_addi16sp | isa.c_addi4spn                   ) |
                               (isa.c_slli | isa.c_srli | isa.c_srai              ) |
                               (isa.c_mv   | isa.c_add  | isa.c_addi | isa.c_sub  ) |
                               (isa.c_and  | isa.c_andi | isa.c_or   | isa.c_xor  );

assign compressed_branch       = (isa.c_beqz | isa.c_bnez) | (isa.c_j | isa.c_jr | isa.c_jal | isa.c_jalr) ;
assign compressed_f_load_store = (isa.c_flw | isa.c_fsw | isa.c_flwsp | isa.c_fswsp)                       ;
assign compressed_d_load_store = (isa.c_fld | isa.c_fsd | isa.c_fldsp | isa.c_fsdsp)                       ;

assign compressed_load_store = (isa.c_lw | isa.c_sw | isa.c_lwsp | isa.c_swsp) | (compressed_f_load_store) | (compressed_d_load_store) ;

assign compressed_use_rs1 = (isa.c_addi16sp | isa.c_addi4spn | isa.c_lwsp | isa.c_swsp) |
                            (isa.c_flwsp| isa.c_fswsp                     ) |
                            (isa.c_fldsp| isa.c_fsdsp                     ) |
                            (isa.c_addi | isa.c_add  | isa.c_slli | isa.c_jr | isa.c_jalr) |
                            (isa.c_sub  | isa.c_xor  | isa.c_or   | isa.c_and ) |
                            (isa.c_srli | isa.c_srai | isa.c_andi              ) |
                            (isa.c_lw   | isa.c_sw   | isa.c_beqz | isa.c_bnez ) |
                            (isa.c_flw  | isa.c_fsw  ) | (isa.c_fld | isa.c_fsd );

assign compressed_use_rs2 = (isa.c_mv   | isa.c_add  | isa.c_sw   | isa.c_swsp) |
                            (isa.c_sub  | isa.c_xor  | isa.c_or   | isa.c_and ) |
                            (isa.c_beqz | isa.c_bnez ) |
                            (isa.c_fsw  | isa.c_fswsp) |
                            (isa.c_fsd  | isa.c_fsdsp);

assign compressed_use_pc  = (isa.c_jal  | isa.c_j    | isa.c_beqz | isa.c_bnez)                                                                                                                     ;
assign compressed_use_imm = (compressed_arithmetic | compressed_branch | compressed_load_store) & ~(isa.c_mv | isa.c_add | isa.c_sub | isa.c_xor | isa.c_or | isa.c_and) & ~(isa.c_jr | isa.c_jalr) ;

logic [31:0] imm_i_type       ;
logic [31:0] imm_b_type       ;
logic [31:0] imm_s_type       ;
logic [31:0] imm_shift        ;
logic [31:0] imm_jal          ;
logic [31:0] imm_ui           ;
logic [31:0] immediate        ;
logic [31:0] imm_c_addi       ;
logic [31:0] imm_c_lui        ;
logic [31:0] imm_c_addi16sp   ;
logic [31:0] imm_c_addi4spn   ;
logic [31:0] imm_c_shamt      ;
logic [31:0] imm_c_lw         ;
logic [31:0] imm_c_lwsp       ;
logic [31:0] imm_c_swsp       ;
logic [31:0] imm_c_fld        ;
logic [31:0] imm_c_fldsp      ;
logic [31:0] imm_c_fsdsp      ;
logic [31:0] imm_c_branch     ;
logic [31:0] imm_c_jump       ;
logic [31:0] imm_compress     ;
logic        imm_i_type_sel   ;
logic        imm_b_type_sel   ;
logic        imm_s_type_sel   ;
logic        imm_shift_sel    ;
logic        imm_jal_sel      ;
logic        imm_ui_sel       ;
logic        imm_compress_sel ;

always_comb begin : immediate_extraction
    imm_i_type = {{20{instr[31]}}, instr[31:20]}                                           ;
    imm_s_type = {{20{instr[31]}}, instr[31:25], instr[11:7]}                              ;
    imm_b_type = {{19{instr[31]}}, instr[31], instr[7], instr[30:25],  instr[11:8],  1'b0} ;
    imm_shift  = {27'h000_0000, instr[24:20]}                                              ;
    imm_jal    = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0} ;
    imm_ui     = {instr[31:12], 12'h000}                                                   ;
end

always_comb begin : compressed_immediate_extraction
    imm_c_addi     = {{26{instr[12]}}, instr[12], instr[6:2]}                                     ;
    imm_c_lui      = {{14{instr[12]}}, instr[12], instr[6:2], 12'h000}                            ;
    imm_c_addi16sp = {{22{instr[12]}}, instr[12], instr[4:3], instr[5], instr[2], instr[6], 4'h0} ;
    imm_c_addi4spn = {22'h00_0000, instr[10:7], instr[12:11], instr[5], instr[6], 2'b00}          ;
    imm_c_shamt    = {26'h000_0000, instr[12], instr[6:2]}                                        ;
    imm_c_lw       = {25'h000_0000, instr[5], instr[12:10], instr[6], 2'b00}                      ;
    imm_c_lwsp     = {24'h00_0000, instr[3:2], instr[12], instr[6:4], 2'b00}                      ;
    imm_c_swsp     = {24'h00_0000, instr[8:7], instr[12:9], 2'b00}                                ;

    imm_c_fld    = {24'h00_0000, instr[6:5], instr[12:10], 3'b000}                                                                ;
    imm_c_fldsp  = {23'h00_0000, instr[4:2], instr[12], instr[6:5], 3'b000}                                                       ;
    imm_c_fsdsp  = {23'h00_0000, instr[9:7], instr[12:10], 3'b000}                                                                ;
    imm_c_branch = {{23{instr[12]}}, instr[12], instr[6:5], instr[2], instr[11:10], instr[4:3], 1'b0}                             ;
    imm_c_jump   = {{20{instr[12]}}, instr[12], instr[8], instr[10:9], instr[6], instr[7], instr[2], instr[11], instr[5:3], 1'b0} ;
end

always_comb begin : compressed_immediate_select
    if      (isa.c_addi | isa.c_li | isa.c_andi  ) imm_compress = imm_c_addi     ;
    else if (isa.c_lui                           ) imm_compress = imm_c_lui      ;
    else if (isa.c_addi16sp                      ) imm_compress = imm_c_addi16sp ;
    else if (isa.c_addi4spn                      ) imm_compress = imm_c_addi4spn ;
    else if (isa.c_slli | isa.c_srli | isa.c_srai) imm_compress = imm_c_shamt    ;
    else if (isa.c_lw   | isa.c_sw               ) imm_compress = imm_c_lw       ;
    else if (isa.c_flw  | isa.c_fsw              ) imm_compress = imm_c_lw       ;
    else if (isa.c_lwsp                          ) imm_compress = imm_c_lwsp     ;
    else if (isa.c_flwsp                         ) imm_compress = imm_c_lwsp     ;
    else if (isa.c_swsp                          ) imm_compress = imm_c_swsp     ;
    else if (isa.c_fswsp                         ) imm_compress = imm_c_swsp     ;
    else if (isa.c_fld  | isa.c_fsd              ) imm_compress = imm_c_fld      ;
    else if (isa.c_fldsp                         ) imm_compress = imm_c_fldsp    ;
    else if (isa.c_fsdsp                         ) imm_compress = imm_c_fsdsp    ;
    else if (isa.c_beqz | isa.c_bnez             ) imm_compress = imm_c_branch   ;
    else if (isa.c_j    | isa.c_jal              ) imm_compress = imm_c_jump     ;
    else                                           imm_compress = 32'h0000_0000  ;
end

always_comb begin : immediate_select_signal
    imm_compress_sel = (compressed_instr) ;

    imm_shift_sel  = (isa.slli | isa.srli | isa.srai)                                                              ;
    imm_i_type_sel = (I_type | L_type | isa.jalr | isa.flw | isa.fld) & ~(imm_shift_sel)                           ;
    imm_s_type_sel = (S_type | isa.fsw | isa.fsd)                                                                  ;
    imm_b_type_sel = (B_type)                                                                                      ;
    imm_jal_sel    = (isa.jal)                                                                                     ;
    imm_ui_sel     = (isa.lui | isa.auipc)                                                                         ;
end

always_comb begin : immediate_select
    if      (imm_compress_sel) immediate = imm_compress  ;
    else if (imm_shift_sel   ) immediate = imm_shift     ;
    else if (imm_i_type_sel  ) immediate = imm_i_type    ;
    else if (imm_s_type_sel  ) immediate = imm_s_type    ;
    else if (imm_b_type_sel  ) immediate = imm_b_type    ;
    else if (imm_jal_sel     ) immediate = imm_jal       ;
    else if (imm_ui_sel      ) immediate = imm_ui        ;
    else                       immediate = 32'h0000_0000 ;
end

logic        alu_en        ;
logic        branch_en     ;
logic        load_en       ;
logic        store_en      ;
logic        mul_en        ;
logic        div_en        ;
logic        zicsr_en      ;
logic        rd_wren       ;
logic        use_rs1       ;
logic        use_rs2       ;
logic        use_pc        ;
logic        use_imm       ;
mul_op_e     mul_op        ;
div_op_e     div_op        ;
logic [11:0] zicsr_addr    ;
logic [5:0]  zicsr_op      ;
logic [4:0]  zicsr_uimm    ;
logic        illegal_instr ;
alu_op_e     alu_op        ;
logic [7:0]  branch_op     ;

logic [3:0] lsu_bytemask ;
logic       lsu_signed   ;
amo_op_e    amo_op       ;
fpu_unit_e  fpu_unit     ;
fpu_fmt_e   fpu_fmt      ;
fpu_op_e    fpu_op       ;
logic [2:0] fpu_rm       ;
logic       unbox_a      ;
logic       unbox_b      ;
logic       unbox_c      ;
logic       rs1_is_float ;
logic       rs2_is_float ;
logic       rs3_is_float ;
logic       rd_is_float  ;

localparam bit SUPPORT_F = `SUPPORT_SINGLE_FP        ;

logic f_decoded  ;
logic f_disabled ;
logic f_mem      ;
logic f_mem_enc  ;
logic f_load     ;
logic f_store    ;
logic f_arith    ;
logic f_any      ;
logic f_use_rm   ;
logic f_fma      ;
logic f_sgnj     ;
logic f_minmax   ;
logic f_cmp      ;
logic f_cvt_i2f  ;
logic f_cvt_f2i  ;
logic f_int_src  ;
logic f_int_dst  ;
logic illegal_rm ;

assign f_load    = (isa.flw | isa.c_flw | isa.c_flwsp)                          ;
assign f_store   = (isa.fsw | isa.c_fsw | isa.c_fswsp)                          ;
assign f_mem_enc = (f_load  | f_store  )                                        ;
assign f_fma     = (isa.fmadd_s  | isa.fmsub_s   | isa.fnmsub_s | isa.fnmadd_s) ;
assign f_sgnj    = (isa.fsgnj_s  | isa.fsgnjn_s  | isa.fsgnjx_s)                ;
assign f_minmax  = (isa.fmin_s   | isa.fmax_s   )                               ;
assign f_cmp     = (isa.feq_s    | isa.flt_s     | isa.fle_s    )               ;
assign f_cvt_i2f = (isa.fcvt_s_w | isa.fcvt_s_wu)                               ;
assign f_cvt_f2i = (isa.fcvt_w_s | isa.fcvt_wu_s)                               ;
assign f_int_src = (f_cvt_i2f) | (isa.fmv_w_x )                                 ;
assign f_int_dst = (f_cvt_f2i) | (isa.fmv_x_w ) | (isa.fclass_s) | (f_cmp)      ;

assign f_decoded  = (f_mem_enc                ) |
                    (f_fma      | f_sgnj      | f_minmax  | f_cmp      ) |
                    (f_cvt_i2f  | f_cvt_f2i   ) |
                    (isa.fadd_s | isa.fsub_s  | isa.fmul_s | isa.fdiv_s) |
                    (isa.fsqrt_s| isa.fclass_s| isa.fmv_x_w| isa.fmv_w_x);

assign f_mem      = (f_mem_enc) & SUPPORT_F                ;
assign f_arith    = (f_decoded) & ~(f_mem_enc) & SUPPORT_F ;
assign f_any      = (f_decoded) &  SUPPORT_F               ;
assign f_disabled = (f_decoded) & ~SUPPORT_F               ;

logic d_decoded  ;
logic d_disabled ;
logic d_mem_enc  ;
logic d_load     ;
logic d_store    ;
logic d_fma      ;
logic d_sgnj     ;
logic d_minmax   ;
logic d_cmp      ;
logic d_cvt_i2f  ;
logic d_cvt_f2i  ;

assign d_load    = (isa.fld | isa.c_fld | isa.c_fldsp)                          ;
assign d_store   = (isa.fsd | isa.c_fsd | isa.c_fsdsp)                          ;
assign d_mem_enc = (d_load  | d_store  )                                        ;
assign d_fma     = (isa.fmadd_d  | isa.fmsub_d   | isa.fnmsub_d | isa.fnmadd_d) ;
assign d_sgnj    = (isa.fsgnj_d  | isa.fsgnjn_d  | isa.fsgnjx_d)                ;
assign d_minmax  = (isa.fmin_d   | isa.fmax_d   )                               ;
assign d_cmp     = (isa.feq_d    | isa.flt_d     | isa.fle_d    )               ;
assign d_cvt_i2f = (isa.fcvt_d_w | isa.fcvt_d_wu)                               ;
assign d_cvt_f2i = (isa.fcvt_w_d | isa.fcvt_wu_d)                               ;

assign d_decoded  = (d_mem_enc                ) |
                    (d_fma      | d_sgnj      | d_minmax  | d_cmp      ) |
                    (d_cvt_i2f  | d_cvt_f2i   ) |
                    (isa.fadd_d | isa.fsub_d  | isa.fmul_d | isa.fdiv_d) |
                    (isa.fsqrt_d| isa.fclass_d) |
                    (isa.fcvt_s_d| isa.fcvt_d_s);

assign d_disabled = (d_decoded) ;

logic a_amo ;
logic a_any ;

assign a_amo = (isa.amoswap_w | isa.amoadd_w  | isa.amoxor_w  | isa.amoand_w ) | (isa.amoor_w   | isa.amomin_w  | isa.amomax_w                 ) | (isa.amominu_w | isa.amomaxu_w ) ;
assign a_any = (a_amo) | (isa.lr_w) | (isa.sc_w)                                                                                                                                    ;

assign f_use_rm = (isa.fadd_s | isa.fsub_s | isa.fmul_s | isa.fdiv_s | isa.fsqrt_s) | (f_fma     ) | (f_cvt_i2f) | (f_cvt_f2i) ;

assign fpu_rm     = (funct3_field == 3'b111) ? (i_frm) : (funct3_field)    ;
assign illegal_rm = (f_use_rm & SUPPORT_F) & (fpu_rm[2] & (fpu_rm[1] | fpu_rm[0])) ;

assign alu_en    = (R_type) & ~funct7[1]  |  (I_type) | (isa.lui) | (isa.auipc) | (compressed_arithmetic)                  ;
assign branch_en = (B_type) | (isa.jal | isa.jalr) | (compressed_branch)                                                   ;
assign load_en   = (L_type) | (isa.c_lw | isa.c_lwsp) | (f_load  & SUPPORT_F) | (a_amo | isa.lr_w) ;
assign store_en  = (S_type) | (isa.c_sw | isa.c_swsp) | (f_store & SUPPORT_F) | (isa.sc_w)         ;
assign mul_en    = (isa.mul | isa.mulh | isa.mulhu | isa.mulhsu)                                                           ;
assign div_en    = (isa.div | isa.divu | isa.rem | isa.remu)                                                               ;
assign fpu_en    = (f_arith)                                                                                   ;
assign zicsr_en  = (isa.csrrw | isa.csrrs | isa.csrrc | isa.csrrwi | isa.csrrsi | isa.csrrci)                              ;

always_comb begin : fpu_unit_selection
    if      (isa.fadd_s | isa.fsub_s | isa.fadd_d | isa.fsub_d) fpu_unit = FPU_ADDSUB ;
    else if (isa.fmul_s | isa.fmul_d                          ) fpu_unit = FPU_MUL    ;
    else if (isa.fdiv_s | isa.fdiv_d                          ) fpu_unit = FPU_DIV    ;
    else if (isa.fsqrt_s| isa.fsqrt_d                         ) fpu_unit = FPU_SQRT   ;
    else if (f_fma      | d_fma                               ) fpu_unit = FPU_FMA    ;
    else if (f_arith                                           ) fpu_unit = FPU_LOGIC  ;
    else                                                        fpu_unit = FPU_NOP    ;
end

assign fpu_fmt = (d_decoded) ? FMT_D : FMT_S ;

always_comb begin : fpu_op_selection
    if      (isa.fadd_s   | isa.fadd_d   ) fpu_op = FOP_ADD      ;
    else if (isa.fsub_s   | isa.fsub_d   ) fpu_op = FOP_SUB      ;
    else if (isa.fmul_s   | isa.fmul_d   ) fpu_op = FOP_MUL      ;
    else if (isa.fdiv_s   | isa.fdiv_d   ) fpu_op = FOP_DIV      ;
    else if (isa.fsqrt_s  | isa.fsqrt_d  ) fpu_op = FOP_SQRT     ;
    else if (isa.fmadd_s  | isa.fmadd_d  ) fpu_op = FOP_MADD     ;
    else if (isa.fmsub_s  | isa.fmsub_d  ) fpu_op = FOP_MSUB     ;
    else if (isa.fnmsub_s | isa.fnmsub_d ) fpu_op = FOP_NMSUB    ;
    else if (isa.fnmadd_s | isa.fnmadd_d ) fpu_op = FOP_NMADD    ;
    else if (isa.fsgnj_s  | isa.fsgnj_d  ) fpu_op = FOP_SGNJ     ;
    else if (isa.fsgnjn_s | isa.fsgnjn_d ) fpu_op = FOP_SGNJN    ;
    else if (isa.fsgnjx_s | isa.fsgnjx_d ) fpu_op = FOP_SGNJX    ;
    else if (isa.fmin_s   | isa.fmin_d   ) fpu_op = FOP_MIN      ;
    else if (isa.fmax_s   | isa.fmax_d   ) fpu_op = FOP_MAX      ;
    else if (isa.feq_s    | isa.feq_d    ) fpu_op = FOP_EQ       ;
    else if (isa.flt_s    | isa.flt_d    ) fpu_op = FOP_LT       ;
    else if (isa.fle_s    | isa.fle_d    ) fpu_op = FOP_LE       ;
    else if (isa.fclass_s | isa.fclass_d ) fpu_op = FOP_CLASS    ;
    else if (isa.fcvt_w_s | isa.fcvt_w_d ) fpu_op = FOP_CVT_W_F  ;
    else if (isa.fcvt_wu_s| isa.fcvt_wu_d) fpu_op = FOP_CVT_WU_F ;
    else if (isa.fcvt_s_w | isa.fcvt_d_w ) fpu_op = FOP_CVT_F_W  ;
    else if (isa.fcvt_s_wu| isa.fcvt_d_wu) fpu_op = FOP_CVT_F_WU ;
    else if (isa.fmv_x_w                 ) fpu_op = FOP_MV_X_W   ;
    else if (isa.fmv_w_x                 ) fpu_op = FOP_MV_W_X   ;
    else if (isa.fcvt_s_d                ) fpu_op = FOP_CVT_S_D  ;
    else if (isa.fcvt_d_s                ) fpu_op = FOP_CVT_D_S  ;
    else                                   fpu_op = FOP_NOP      ;
end

assign unbox_a = (f_arith) & ~(f_int_src) & ~(isa.fmv_x_w)                                             ;
assign unbox_b = (isa.fadd_s | isa.fsub_s | isa.fmul_s | isa.fdiv_s) & (SUPPORT_F) | (f_fma | f_sgnj | f_minmax | f_cmp) & (SUPPORT_F) ;
assign unbox_c = (f_fma) & (SUPPORT_F)                                                                                                 ;

assign use_rs1 = (quadrant_11 & ( ~(E_type | SYS_type) & ~(isa.lui | isa.auipc | isa.jal) | (isa.csrrw | isa.csrrs | isa.csrrc) )) | (compressed_use_rs1) ;

assign use_rs2 = (B_type | S_type | R_type) | (compressed_use_rs2) | (rs2_is_float) | (a_amo | isa.sc_w) ;

assign use_rs3 = (f_fma) | (d_fma) ;

assign rs1_is_float = (f_arith) & ~(f_int_src) ;
assign rs2_is_float = (f_mem   ) &  (f_store ) |
                      (isa.fadd_s | isa.fsub_s | isa.fmul_s | isa.fdiv_s) |
                      (f_fma     ) | (f_sgnj  ) | (f_minmax) | (f_cmp   ) |
                      (isa.fadd_d | isa.fsub_d | isa.fmul_d | isa.fdiv_d) |
                      (d_fma     ) | (d_sgnj  ) | (d_minmax) | (d_cmp   );
assign rs3_is_float = (f_fma   ) | (d_fma  ) ;
assign rd_is_float  = (f_mem   ) &  (f_load  ) |
                      (f_arith ) & ~(f_int_dst)
                      ;

assign use_pc = (B_type) | (isa.auipc  | isa.jal) | (compressed_use_pc) ;

assign use_imm      =  (L_type | I_type | S_type | B_type) |
                       (isa.auipc | isa.jal | isa.jalr | isa.lui) |
                       (compressed_use_imm) |
                       (f_mem) ;

assign rd_wren      =  (L_type | I_type | R_type) |
                       (isa.auipc | isa.jal | isa.jalr | isa.lui) |
                       (isa.csrrw | isa.csrrs | isa.csrrc | isa.csrrwi | isa.csrrsi | isa.csrrci) |
                       (compressed_arithmetic) | (isa.c_jal | isa.c_jalr) | (isa.c_lw | isa.c_lwsp) |
                       (f_load) | (f_arith) | (d_load) | (a_any)
                       ;

always_comb begin
    if      (isa.lui  | isa.auipc) alu_op = ALU_ADD  ;
    else if (isa.add  | isa.addi ) alu_op = ALU_ADD  ;
    else if (isa.sub             ) alu_op = ALU_SUB  ;
    else if (isa.slt  | isa.slti ) alu_op = ALU_SLT  ;
    else if (isa.sltu | isa.sltiu) alu_op = ALU_SLTU ;
    else if (isa.sll  | isa.slli ) alu_op = ALU_SLL  ;
    else if (isa.srl  | isa.srli ) alu_op = ALU_SRL  ;
    else if (isa.sra  | isa.srai ) alu_op = ALU_SRA  ;
    else if (isa.and_ | isa.andi ) alu_op = ALU_AND  ;
    else if (isa.or_  | isa.ori  ) alu_op = ALU_OR   ;
    else if (isa.xor_ | isa.xori ) alu_op = ALU_XOR  ;

    else if (isa.c_addi | isa.c_addi16sp | isa.c_addi4spn)      alu_op = ALU_ADD ;
    else if (isa.c_li   | isa.c_lui | isa.c_mv | isa.c_add)     alu_op = ALU_ADD ;
    else if (isa.c_sub           )                              alu_op = ALU_SUB ;
    else if (isa.c_slli          )                              alu_op = ALU_SLL ;
    else if (isa.c_srli          )                              alu_op = ALU_SRL ;
    else if (isa.c_srai          )                              alu_op = ALU_SRA ;
    else if (isa.c_and  | isa.c_andi)                           alu_op = ALU_AND ;
    else if (isa.c_or            )                              alu_op = ALU_OR  ;
    else if (isa.c_xor           )                              alu_op = ALU_XOR ;
    else                                                        alu_op = ALU_NOP ;
end

assign branch_op[0] = isa.beq  | isa.c_beqz            ;
assign branch_op[1] = isa.bne  | isa.c_bnez            ;
assign branch_op[2] = isa.blt                          ;
assign branch_op[3] = isa.bge                          ;
assign branch_op[4] = isa.bltu                         ;
assign branch_op[5] = isa.bgeu                         ;
assign branch_op[6] = isa.jal  | isa.c_jal  | isa.c_j  ;
assign branch_op[7] = isa.jalr | isa.c_jalr | isa.c_jr ;

assign lsu_bytemask[0] = (isa.sw | isa.sh | isa.sb) | (isa.lw | isa.lhu | isa.lh | isa.lbu | isa.lb) | (compressed_load_store) | (f_mem) | (a_any) ;
assign lsu_bytemask[1] = (isa.sw | isa.sh)          | (isa.lw | isa.lhu | isa.lh) | (compressed_load_store) | (f_mem) | (a_any)                    ;
assign lsu_bytemask[2] = (isa.sw)                   | (isa.lw) | (compressed_load_store) | (f_mem) | (a_any)                                       ;
assign lsu_bytemask[3] = (isa.sw)                   | (isa.lw) | (compressed_load_store) | (f_mem) | (a_any)                                       ;

assign lsu_signed = (isa.lb | isa.lh | isa.lw) | (isa.c_lw | isa.c_lwsp) ;

always_comb begin : amo_operation_select
    if      (isa.amomin_w ) amo_op = AMO_MIN  ;
    else if (isa.amomax_w ) amo_op = AMO_MAX  ;
    else if (isa.amominu_w) amo_op = AMO_MINU ;
    else if (isa.amomaxu_w) amo_op = AMO_MAXU ;
    else if (isa.amoadd_w ) amo_op = AMO_ADD  ;
    else if (isa.amoxor_w ) amo_op = AMO_XOR  ;
    else if (isa.amoor_w  ) amo_op = AMO_OR   ;
    else if (isa.amoand_w ) amo_op = AMO_AND  ;
    else if (isa.amoswap_w) amo_op = AMO_SWAP ;
    else                    amo_op = AMO_NOP  ;
end

always_comb begin
    if      (isa.mul   ) mul_op = MUL     ;
    else if (isa.mulh  ) mul_op = MULH    ;
    else if (isa.mulhu ) mul_op = MULHU   ;
    else if (isa.mulhsu) mul_op = MULHSU  ;
    else                 mul_op = MUL_NOP ;
end

always_comb begin
    if      (isa.div ) div_op = DIV     ;
    else if (isa.divu) div_op = DIVU    ;
    else if (isa.rem ) div_op = REM     ;
    else if (isa.remu) div_op = REMU    ;
    else               div_op = DIV_NOP ;
end

always_comb begin : csr_control_signal
        zicsr_addr = instr[31:20] ;
        zicsr_uimm = instr[19:15] ;

        illegal_instr = (~(|isa)
                        ) | (f_disabled) | (d_disabled) | (illegal_rm) ;
        zicsr_op[0] = isa.csrrw  ;
        zicsr_op[1] = isa.csrrs  ;
        zicsr_op[2] = isa.csrrc  ;
        zicsr_op[3] = isa.csrrwi ;
        zicsr_op[4] = isa.csrrsi ;
        zicsr_op[5] = isa.csrrci ;
end

always_comb begin : compressed_rd_address
    if      (isa.c_addi16sp                       ) rd_addr_compress = 5'b00010             ;
    else if (isa.c_jal  | isa.c_jalr              ) rd_addr_compress = 5'b00001             ;
    else if (isa.c_mv   | isa.c_add  | isa.c_addi ) rd_addr_compress = c_rd_field           ;
    else if (isa.c_li   | isa.c_lui  | isa.c_slli ) rd_addr_compress = c_rd_field           ;
    else if (isa.c_lwsp | isa.c_flwsp| isa.c_fldsp) rd_addr_compress = c_rd_field           ;
    else if (isa.c_addi4spn | isa.c_lw | isa.c_flw) rd_addr_compress = {2'b01, c_rd_prime}  ;
    else if (isa.c_fld                            ) rd_addr_compress = {2'b01, c_rd_prime}  ;
    else if (isa.c_sub  | isa.c_xor  | isa.c_or   ) rd_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_and  | isa.c_andi              ) rd_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_srli | isa.c_srai              ) rd_addr_compress = {2'b01, c_rs1_prime} ;
    else                                            rd_addr_compress = 5'b00000             ;
end

always_comb begin : compressed_rs1_address
    if      (isa.c_addi16sp | isa.c_addi4spn     ) rs1_addr_compress = 5'b00010             ;
    else if (isa.c_lwsp | isa.c_swsp             ) rs1_addr_compress = 5'b00010             ;
    else if (isa.c_flwsp| isa.c_fswsp            ) rs1_addr_compress = 5'b00010             ;
    else if (isa.c_fldsp| isa.c_fsdsp            ) rs1_addr_compress = 5'b00010             ;
    else if (isa.c_jr   | isa.c_jalr             ) rs1_addr_compress = c_rd_field           ;
    else if (isa.c_addi | isa.c_add  | isa.c_slli) rs1_addr_compress = c_rd_field           ;
    else if (isa.c_lw   | isa.c_sw               ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_flw  | isa.c_fsw              ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_fld  | isa.c_fsd              ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_beqz | isa.c_bnez             ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_sub  | isa.c_xor  | isa.c_or  ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_and  | isa.c_andi             ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else if (isa.c_srli | isa.c_srai             ) rs1_addr_compress = {2'b01, c_rs1_prime} ;
    else                                           rs1_addr_compress = 5'b00000             ;
end

always_comb begin : compressed_rs2_address
    if      (isa.c_mv   | isa.c_add  | isa.c_swsp) rs2_addr_compress = c_rs2_field         ;
    else if (isa.c_fswsp| isa.c_fsdsp            ) rs2_addr_compress = c_rs2_field         ;
    else if (isa.c_sw   | isa.c_fsw  | isa.c_fsd ) rs2_addr_compress = {2'b01, c_rd_prime} ;
    else if (isa.c_sub  | isa.c_xor  | isa.c_or  ) rs2_addr_compress = {2'b01, c_rd_prime} ;
    else if (isa.c_and                           ) rs2_addr_compress = {2'b01, c_rd_prime} ;
    else                                           rs2_addr_compress = 5'b00000            ;
end

assign rs1_addr = (compressed_instr) ? rs1_addr_compress  :  rs1_addr_base ;
assign rs2_addr = (compressed_instr) ? rs2_addr_compress  :  rs2_addr_base ;
assign rd_addr  = (compressed_instr) ? rd_addr_compress   :  rd_addr_base  ;

assign rs3_addr = (rs3_addr_base) ;

logic link_rd     ;
logic link_rs1    ;
logic uncond_jump ;
logic is_cond     ;
logic is_call     ;
logic is_ret      ;

assign link_rd     = (rd_addr  == 5'd1) | (rd_addr  == 5'd5)                             ;
assign link_rs1    = (rs1_addr == 5'd1) | (rs1_addr == 5'd5)                             ;
assign uncond_jump = (branch_op[6]) | (branch_op[7])                                     ;
assign is_cond     = (|branch_op[5:0])                                                   ;
assign is_call     = (uncond_jump  ) & (link_rd )                                        ;
assign is_ret      = (branch_op[7] ) & (link_rs1) & ~((link_rd) & (rs1_addr == rd_addr)) ;

always_comb begin : decode_pkg_assignemt

    o_decode_pkg.alu_en = alu_en ;
    o_decode_pkg.alu_op = alu_op ;

    o_decode_pkg.rs1_addr     = rs1_addr     ;
    o_decode_pkg.rs2_addr     = rs2_addr     ;
    o_decode_pkg.rs3_addr     = rs3_addr     ;
    o_decode_pkg.rd_addr      = rd_addr      ;
    o_decode_pkg.imm          = immediate    ;
    o_decode_pkg.pc           = pc           ;
    o_decode_pkg.use_pc       = use_pc       ;
    o_decode_pkg.use_imm      = use_imm      ;
    o_decode_pkg.use_rs1      = use_rs1      ;
    o_decode_pkg.use_rs2      = use_rs2      ;
    o_decode_pkg.use_rs3      = use_rs3      ;
    o_decode_pkg.rs1_is_float = rs1_is_float ;
    o_decode_pkg.rs2_is_float = rs2_is_float ;
    o_decode_pkg.rs3_is_float = rs3_is_float ;
    o_decode_pkg.rd_is_float  = rd_is_float  ;
    o_decode_pkg.f_instr      = f_any
                                ;

    o_decode_pkg.branch_en        = branch_en        ;
    o_decode_pkg.predicted_valid  = predicted_valid  ;
    o_decode_pkg.predicted_own    = predicted_own    ;
    o_decode_pkg.predicted_count  = predicted_count  ;
    o_decode_pkg.predicted_ghr    = predicted_ghr    ;
    o_decode_pkg.predicted_target = predicted_target ;
    o_decode_pkg.branch_op        = branch_op        ;
    o_decode_pkg.is_cond          = is_cond          ;
    o_decode_pkg.is_call          = is_call          ;
    o_decode_pkg.is_ret           = is_ret           ;

    o_decode_pkg.load_en      = load_en      ;
    o_decode_pkg.store_en     = store_en     ;
    o_decode_pkg.lsu_bytemask = lsu_bytemask ;
    o_decode_pkg.lsu_signed   = lsu_signed   ;
    o_decode_pkg.lsu_double   = 1'b0         ;

    o_decode_pkg.amo_en = a_amo    ;
    o_decode_pkg.lr_en  = isa.lr_w ;
    o_decode_pkg.sc_en  = isa.sc_w ;
    o_decode_pkg.amo_op = amo_op   ;

    o_decode_pkg.fence_i = isa.fence_i ;

    o_decode_pkg.mul_en = mul_en ;
    o_decode_pkg.div_en = div_en ;
    o_decode_pkg.mul_op = mul_op ;
    o_decode_pkg.div_op = div_op ;

    o_decode_pkg.fpu_en   = fpu_en   ;
    o_decode_pkg.fpu_unit = fpu_unit ;
    o_decode_pkg.fpu_fmt  = fpu_fmt  ;
    o_decode_pkg.fpu_op   = fpu_op   ;
    o_decode_pkg.fpu_rm   = fpu_rm   ;
    o_decode_pkg.unbox_a  = unbox_a  ;
    o_decode_pkg.unbox_b  = unbox_b  ;
    o_decode_pkg.unbox_c  = unbox_c  ;

    o_decode_pkg.zicsr_en      = zicsr_en                  ;
    o_decode_pkg.zicsr_addr    = zicsr_addr                ;
    o_decode_pkg.zicsr_op      = zicsr_op                  ;
    o_decode_pkg.zicsr_uimm    = zicsr_uimm                ;
    o_decode_pkg.ebreak        = isa.ebreak | isa.c_ebreak ;
    o_decode_pkg.ecall         = isa.ecall                 ;
    o_decode_pkg.mret          = isa.mret                  ;
    o_decode_pkg.sret          = isa.sret                  ;
    o_decode_pkg.dret          = isa.dret                  ;
    o_decode_pkg.sfence_vma    = isa.sfence_vma            ;
    o_decode_pkg.wfi           = isa.wfi                   ;
    o_decode_pkg.illegal_instr = illegal_instr             ;

    o_decode_pkg.rd_wren    = rd_wren          ;
    o_decode_pkg.compressed = compressed_instr ;
    o_decode_pkg.valid      = i_valid          ;
end

always_comb begin : hazard_helper_signal_assignment
    o_dcd_hazard_pkg.rs1_is_float = rs1_is_float              ;
    o_dcd_hazard_pkg.rs2_is_float = rs2_is_float              ;
    o_dcd_hazard_pkg.rs3_is_float = rs3_is_float              ;
    o_dcd_hazard_pkg.rd_is_float  = rd_is_float               ;
    o_dcd_hazard_pkg.rs1_addr     = rs1_addr                  ;
    o_dcd_hazard_pkg.rs2_addr     = rs2_addr                  ;
    o_dcd_hazard_pkg.rs3_addr     = rs3_addr                  ;
    o_dcd_hazard_pkg.rd_addr      = rd_addr                   ;
    o_dcd_hazard_pkg.use_rs1      = use_rs1                   ;
    o_dcd_hazard_pkg.use_rs2      = use_rs2                   ;
    o_dcd_hazard_pkg.use_rs3      = use_rs3                   ;
    o_dcd_hazard_pkg.load_en      = load_en                   ;
    o_dcd_hazard_pkg.store_en     = store_en                  ;
    o_dcd_hazard_pkg.mul_en       = mul_en                    ;
    o_dcd_hazard_pkg.div_en       = div_en                    ;
    o_dcd_hazard_pkg.fpu_en       = fpu_en                    ;
    o_dcd_hazard_pkg.fpu_unit     = fpu_unit                  ;
    o_dcd_hazard_pkg.fpu_fmt      = fpu_fmt                   ;
    o_dcd_hazard_pkg.fence        = isa.fence | isa.fence_tso ;
    o_dcd_hazard_pkg.fence_i      = isa.fence_i               ;
    o_dcd_hazard_pkg.sfence_vma   = isa.sfence_vma            ;

    o_dcd_hazard_pkg.csr_state_use = isa.mret | isa.sret | isa.dret | isa.ecall | isa.ebreak ;
    o_dcd_hazard_pkg.rd_wren       = rd_wren                                                 ;
    o_dcd_hazard_pkg.valid         = i_valid                                                 ;
end

`ifdef SIM
    assign o_decode_pkg.debug_pkg.instr_bin        = instr            ;
    assign o_decode_pkg.debug_pkg.pc               = pc               ;
    assign o_decode_pkg.debug_pkg.imm              = immediate        ;
    assign o_decode_pkg.debug_pkg.rs1_addr         = rs1_addr         ;
    assign o_decode_pkg.debug_pkg.rs2_addr         = rs2_addr         ;
    assign o_decode_pkg.debug_pkg.rd_addr          = rd_addr          ;
    assign o_decode_pkg.debug_pkg.use_pc           = use_pc           ;
    assign o_decode_pkg.debug_pkg.use_imm          = use_imm          ;
    assign o_decode_pkg.debug_pkg.use_rs1          = use_rs1          ;
    assign o_decode_pkg.debug_pkg.use_rs2          = use_rs2          ;
    assign o_decode_pkg.debug_pkg.alu_en           = alu_en           ;
    assign o_decode_pkg.debug_pkg.branch_en        = branch_en        ;
    assign o_decode_pkg.debug_pkg.load_en          = load_en          ;
    assign o_decode_pkg.debug_pkg.store_en         = store_en         ;
    assign o_decode_pkg.debug_pkg.mul_en           = mul_en           ;
    assign o_decode_pkg.debug_pkg.div_en           = div_en           ;
    assign o_decode_pkg.debug_pkg.rd_wren          = rd_wren          ;
    assign o_decode_pkg.debug_pkg.compressed       = compressed_instr ;
    assign o_decode_pkg.debug_pkg.valid            = i_valid          ;
    assign o_decode_pkg.debug_pkg.predicted_valid  = predicted_valid  ;
    assign o_decode_pkg.debug_pkg.predicted_count  = predicted_count  ;
    assign o_decode_pkg.debug_pkg.predicted_ghr    = predicted_ghr    ;
    assign o_decode_pkg.debug_pkg.predicted_target = predicted_target ;

logic isa_nop        ;
logic isa_lui        ;
logic isa_auipc      ;
logic isa_jal        ;
logic isa_jalr       ;
logic isa_beq        ;
logic isa_bne        ;
logic isa_blt        ;
logic isa_bge        ;
logic isa_bltu       ;
logic isa_bgeu       ;
logic isa_lb         ;
logic isa_lh         ;
logic isa_lw         ;
logic isa_lbu        ;
logic isa_lhu        ;
logic isa_sb         ;
logic isa_sh         ;
logic isa_sw         ;
logic isa_addi       ;
logic isa_slti       ;
logic isa_sltiu      ;
logic isa_xori       ;
logic isa_ori        ;
logic isa_andi       ;
logic isa_slli       ;
logic isa_srli       ;
logic isa_srai       ;
logic isa_add        ;
logic isa_sub        ;
logic isa_slt        ;
logic isa_sltu       ;
logic isa_xor_       ;
logic isa_or_        ;
logic isa_and_       ;
logic isa_sll        ;
logic isa_srl        ;
logic isa_sra        ;
logic isa_ecall      ;
logic isa_ebreak     ;
logic isa_pause      ;
logic isa_fence      ;
logic isa_fence_tso  ;
logic isa_fence_i    ;
logic isa_lr_w       ;
logic isa_sc_w       ;
logic isa_amoswap_w  ;
logic isa_amoadd_w   ;
logic isa_amoxor_w   ;
logic isa_amoand_w   ;
logic isa_amoor_w    ;
logic isa_amomin_w   ;
logic isa_amomax_w   ;
logic isa_amominu_w  ;
logic isa_amomaxu_w  ;
logic isa_mul        ;
logic isa_mulh       ;
logic isa_mulhsu     ;
logic isa_mulhu      ;
logic isa_div        ;
logic isa_divu       ;
logic isa_rem        ;
logic isa_remu       ;
logic isa_c_addi16sp ;
logic isa_c_addi4spn ;
logic isa_c_mv       ;
logic isa_c_add      ;
logic isa_c_addi     ;
logic isa_c_sub      ;
logic isa_c_li       ;
logic isa_c_lui      ;
logic isa_c_slli     ;
logic isa_c_srli     ;
logic isa_c_srai     ;
logic isa_c_and      ;
logic isa_c_andi     ;
logic isa_c_or       ;
logic isa_c_xor      ;
logic isa_c_beqz     ;
logic isa_c_bnez     ;
logic isa_c_j        ;
logic isa_c_jr       ;
logic isa_c_jal      ;
logic isa_c_jalr     ;
logic isa_c_lw       ;
logic isa_c_sw       ;
logic isa_c_lwsp     ;
logic isa_c_swsp     ;
logic isa_c_flw      ;
logic isa_c_fsw      ;
logic isa_c_flwsp    ;
logic isa_c_fswsp    ;
logic isa_c_fld      ;
logic isa_c_fsd      ;
logic isa_c_fldsp    ;
logic isa_c_fsdsp    ;
logic isa_c_nop      ;
logic isa_c_ebreak   ;

    assign isa_nop        = isa.nop        ;
    assign isa_lui        = isa.lui        ;
    assign isa_auipc      = isa.auipc      ;
    assign isa_jal        = isa.jal        ;
    assign isa_jalr       = isa.jalr       ;
    assign isa_beq        = isa.beq        ;
    assign isa_bne        = isa.bne        ;
    assign isa_blt        = isa.blt        ;
    assign isa_bge        = isa.bge        ;
    assign isa_bltu       = isa.bltu       ;
    assign isa_bgeu       = isa.bgeu       ;
    assign isa_lb         = isa.lb         ;
    assign isa_lh         = isa.lh         ;
    assign isa_lw         = isa.lw         ;
    assign isa_lbu        = isa.lbu        ;
    assign isa_lhu        = isa.lhu        ;
    assign isa_sb         = isa.sb         ;
    assign isa_sh         = isa.sh         ;
    assign isa_sw         = isa.sw         ;
    assign isa_addi       = isa.addi       ;
    assign isa_slti       = isa.slti       ;
    assign isa_sltiu      = isa.sltiu      ;
    assign isa_xori       = isa.xori       ;
    assign isa_ori        = isa.ori        ;
    assign isa_andi       = isa.andi       ;
    assign isa_slli       = isa.slli       ;
    assign isa_srli       = isa.srli       ;
    assign isa_srai       = isa.srai       ;
    assign isa_add        = isa.add        ;
    assign isa_sub        = isa.sub        ;
    assign isa_slt        = isa.slt        ;
    assign isa_sltu       = isa.sltu       ;
    assign isa_xor_       = isa.xor_       ;
    assign isa_or_        = isa.or_        ;
    assign isa_and_       = isa.and_       ;
    assign isa_sll        = isa.sll        ;
    assign isa_srl        = isa.srl        ;
    assign isa_sra        = isa.sra        ;
    assign isa_ecall      = isa.ecall      ;
    assign isa_ebreak     = isa.ebreak     ;
    assign isa_pause      = isa.pause      ;
    assign isa_fence      = isa.fence      ;
    assign isa_fence_tso  = isa.fence_tso  ;
    assign isa_fence_i    = isa.fence_i    ;
    assign isa_lr_w       = isa.lr_w       ;
    assign isa_sc_w       = isa.sc_w       ;
    assign isa_amoswap_w  = isa.amoswap_w  ;
    assign isa_amoadd_w   = isa.amoadd_w   ;
    assign isa_amoxor_w   = isa.amoxor_w   ;
    assign isa_amoand_w   = isa.amoand_w   ;
    assign isa_amoor_w    = isa.amoor_w    ;
    assign isa_amomin_w   = isa.amomin_w   ;
    assign isa_amomax_w   = isa.amomax_w   ;
    assign isa_amominu_w  = isa.amominu_w  ;
    assign isa_amomaxu_w  = isa.amomaxu_w  ;
    assign isa_mul        = isa.mul        ;
    assign isa_mulh       = isa.mulh       ;
    assign isa_mulhsu     = isa.mulhsu     ;
    assign isa_mulhu      = isa.mulhu      ;
    assign isa_div        = isa.div        ;
    assign isa_divu       = isa.divu       ;
    assign isa_rem        = isa.rem        ;
    assign isa_remu       = isa.remu       ;
    assign isa_c_addi16sp = isa.c_addi16sp ;
    assign isa_c_addi4spn = isa.c_addi4spn ;
    assign isa_c_mv       = isa.c_mv       ;
    assign isa_c_add      = isa.c_add      ;
    assign isa_c_addi     = isa.c_addi     ;
    assign isa_c_sub      = isa.c_sub      ;
    assign isa_c_li       = isa.c_li       ;
    assign isa_c_lui      = isa.c_lui      ;
    assign isa_c_slli     = isa.c_slli     ;
    assign isa_c_srli     = isa.c_srli     ;
    assign isa_c_srai     = isa.c_srai     ;
    assign isa_c_and      = isa.c_and      ;
    assign isa_c_andi     = isa.c_andi     ;
    assign isa_c_or       = isa.c_or       ;
    assign isa_c_xor      = isa.c_xor      ;
    assign isa_c_beqz     = isa.c_beqz     ;
    assign isa_c_bnez     = isa.c_bnez     ;
    assign isa_c_j        = isa.c_j        ;
    assign isa_c_jr       = isa.c_jr       ;
    assign isa_c_jal      = isa.c_jal      ;
    assign isa_c_jalr     = isa.c_jalr     ;
    assign isa_c_lw       = isa.c_lw       ;
    assign isa_c_sw       = isa.c_sw       ;
    assign isa_c_lwsp     = isa.c_lwsp     ;
    assign isa_c_swsp     = isa.c_swsp     ;
    assign isa_c_flw      = isa.c_flw      ;
    assign isa_c_fsw      = isa.c_fsw      ;
    assign isa_c_flwsp    = isa.c_flwsp    ;
    assign isa_c_fswsp    = isa.c_fswsp    ;
    assign isa_c_fld      = isa.c_fld      ;
    assign isa_c_fsd      = isa.c_fsd      ;
    assign isa_c_fldsp    = isa.c_fldsp    ;
    assign isa_c_fsdsp    = isa.c_fsdsp    ;
    assign isa_c_nop      = isa.c_nop      ;
    assign isa_c_ebreak   = isa.c_ebreak   ;
`endif

endmodule
