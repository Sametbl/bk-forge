/*
 * Filename    : riscv_pkg.sv
 * Module Name : riscv_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the riscv pkg block.
 */

`include "global_defines.svh"

package riscv_pkg;

    localparam int FLEN = 32 ;

`ifdef SIM
        typedef struct packed {
                logic [31:0] instr_bin        ;
                logic [31:0] pc               ;
                logic [31:0] imm              ;
                logic [4:0]  rs1_addr         ;
                logic [4:0]  rs2_addr         ;
                logic [4:0]  rd_addr          ;
                logic        use_pc           ;
                logic        use_imm          ;
                logic        use_rs1          ;
                logic        use_rs2          ;
                logic        alu_en           ;
                logic        branch_en        ;
                logic        load_en          ;
                logic        store_en         ;
                logic        mul_en           ;
                logic        div_en           ;
                logic        rd_wren          ;
                logic        compressed       ;
                logic        valid            ;
                logic        predicted_valid  ;
                logic [1:0]  predicted_count  ;
                logic [11:0] predicted_ghr    ;
                logic [31:0] predicted_target ;
        } debug_t ;
`endif

typedef struct packed {

    logic wfi        ;
    logic sfence_vma ;
    logic sret       ;
    logic mret       ;
    logic dret       ;
    logic fclass_s   ;
    logic fle_s      ;
    logic flt_s      ;
    logic feq_s      ;
    logic fmv_w_x    ;
    logic fmv_x_w    ;
    logic fcvt_s_wu  ;
    logic fcvt_s_w   ;
    logic fcvt_wu_s  ;
    logic fcvt_w_s   ;
    logic fmax_s     ;
    logic fmin_s     ;
    logic fsgnjx_s   ;
    logic fsgnjn_s   ;
    logic fsgnj_s    ;
    logic fsqrt_s    ;
    logic fdiv_s     ;
    logic fmul_s     ;
    logic fsub_s     ;
    logic fadd_s     ;
    logic fnmsub_s   ;
    logic fnmadd_s   ;
    logic fmsub_s    ;
    logic fmadd_s    ;
    logic fsw        ;
    logic flw        ;

    logic fclass_d  ;
    logic fle_d     ;
    logic flt_d     ;
    logic feq_d     ;
    logic fcvt_d_wu ;
    logic fcvt_d_w  ;
    logic fcvt_wu_d ;
    logic fcvt_w_d  ;
    logic fcvt_d_s  ;
    logic fcvt_s_d  ;
    logic fmax_d    ;
    logic fmin_d    ;
    logic fsgnjx_d  ;
    logic fsgnjn_d  ;
    logic fsgnj_d   ;
    logic fsqrt_d   ;
    logic fdiv_d    ;
    logic fmul_d    ;
    logic fsub_d    ;
    logic fadd_d    ;
    logic fnmsub_d  ;
    logic fnmadd_d  ;
    logic fmsub_d   ;
    logic fmadd_d   ;
    logic fsd       ;
    logic fld       ;

    logic amomaxu_w ;
    logic amominu_w ;
    logic amomax_w  ;
    logic amomin_w  ;
    logic amoand_w  ;
    logic amoor_w   ;
    logic amoxor_w  ;
    logic amoadd_w  ;
    logic amoswap_w ;
    logic sc_w      ;
    logic lr_w      ;

    logic c_ebreak ;
    logic c_nop    ;

    logic c_fswsp ;
    logic c_flwsp ;
    logic c_fsw   ;
    logic c_flw   ;

    logic c_fsdsp    ;
    logic c_fldsp    ;
    logic c_fsd      ;
    logic c_fld      ;
    logic c_swsp     ;
    logic c_lwsp     ;
    logic c_sw       ;
    logic c_lw       ;
    logic c_jalr     ;
    logic c_jal      ;
    logic c_jr       ;
    logic c_j        ;
    logic c_bnez     ;
    logic c_beqz     ;
    logic c_xor      ;
    logic c_or       ;
    logic c_andi     ;
    logic c_and      ;
    logic c_srai     ;
    logic c_srli     ;
    logic c_slli     ;
    logic c_lui      ;
    logic c_li       ;
    logic c_sub      ;
    logic c_addi     ;
    logic c_add      ;
    logic c_mv       ;
    logic c_addi4spn ;
    logic c_addi16sp ;

    logic csrrci ;
    logic csrrsi ;
    logic csrrwi ;
    logic csrrc  ;
    logic csrrs  ;
    logic csrrw  ;

    logic remu   ;
    logic rem    ;
    logic divu   ;
    logic div    ;
    logic mulhu  ;
    logic mulhsu ;
    logic mulh   ;
    logic mul    ;

    logic fence_i   ;
    logic fence_tso ;
    logic fence     ;
    logic pause     ;
    logic ebreak    ;
    logic ecall     ;
    logic sra       ;
    logic srl       ;
    logic sll       ;
    logic and_      ;
    logic or_       ;
    logic xor_      ;
    logic sltu      ;
    logic slt       ;
    logic sub       ;
    logic add       ;
    logic srai      ;
    logic srli      ;
    logic slli      ;
    logic andi      ;
    logic ori       ;
    logic xori      ;
    logic sltiu     ;
    logic slti      ;
    logic addi      ;

    logic sh1add ;
    logic sh2add ;
    logic sh3add ;
    logic andn   ;
    logic orn    ;
    logic xnor_  ;
    logic min_   ;
    logic minu   ;
    logic max_   ;
    logic maxu   ;
    logic clz    ;
    logic ctz    ;
    logic cpop   ;
    logic sext_b ;
    logic sext_h ;
    logic zext_h ;
    logic rol_   ;
    logic ror_   ;
    logic rori   ;
    logic orc_b  ;
    logic rev8   ;
    logic bclr   ;
    logic bclri  ;
    logic bext   ;
    logic bexti  ;
    logic binv   ;
    logic binvi  ;
    logic bset   ;
    logic bseti  ;

    logic sw    ;
    logic sh    ;
    logic sb    ;
    logic lw    ;
    logic lhu   ;
    logic lh    ;
    logic lbu   ;
    logic lb    ;
    logic bgeu  ;
    logic bltu  ;
    logic bge   ;
    logic blt   ;
    logic bne   ;
    logic beq   ;
    logic jalr  ;
    logic jal   ;
    logic auipc ;
    logic lui   ;
    logic nop   ;
} instr_bitmap_t ;

typedef enum logic [5:0] {

    ALU_NOP      = 6'd0      ,
    ALU_ADD      = 6'd1      ,
    ALU_SUB      = 6'd2      ,
    ALU_SLT      = 6'd3      ,
    ALU_SLTU     = 6'd4      ,
    ALU_SLL      = 6'd5      ,
    ALU_SRL      = 6'd6      ,
    ALU_SRA      = 6'd7      ,
    ALU_AND      = 6'd8      ,
    ALU_OR       = 6'd9      ,
    ALU_XOR      = 6'd10     ,

    ALU_SH1ADD   = 6'd11     ,
    ALU_SH2ADD   = 6'd33     ,
    ALU_SH3ADD   = 6'd34     ,

    ALU_ANDN     = 6'd12     ,
    ALU_ORN      = 6'd13     ,
    ALU_XNOR     = 6'd14     ,
    ALU_MIN      = 6'd15     ,
    ALU_MINU     = 6'd16     ,
    ALU_MAX      = 6'd17     ,
    ALU_MAXU     = 6'd18     ,
    ALU_CLZ      = 6'd19     ,
    ALU_CTZ      = 6'd20     ,
    ALU_CPOP     = 6'd21     ,
    ALU_SEXTB    = 6'd22     ,
    ALU_SEXTH    = 6'd23     ,
    ALU_ZEXTH    = 6'd24     ,
    ALU_ROL      = 6'd25     ,
    ALU_ROR      = 6'd26     ,
    ALU_ORCB     = 6'd27     ,
    ALU_REV8     = 6'd28     ,

    ALU_BCLR     = 6'd29     ,
    ALU_BEXT     = 6'd30     ,
    ALU_BINV     = 6'd31     ,
    ALU_BSET     = 6'd32
} alu_op_e ;

typedef enum logic [2:0] {
    MUL_NOP      = 3'b000    ,
    MUL          = 3'b001    ,
    MULH         = 3'b010    ,
    MULHU        = 3'b011    ,
    MULHSU       = 3'b100
} mul_op_e ;

typedef enum logic [2:0] {
    DIV_NOP      = 3'b000    ,
    DIV          = 3'b001    ,
    DIVU         = 3'b010    ,
    REM          = 3'b011    ,
    REMU         = 3'b100
} div_op_e ;

typedef enum logic [3:0] {
    AMO_NOP      = 4'b0_111  ,
    AMO_MIN      = 4'b0_000  ,
    AMO_MAX      = 4'b0_001  ,
    AMO_MINU     = 4'b0_010  ,
    AMO_MAXU     = 4'b0_011  ,
    AMO_ADD      = 4'b0_100  ,
    AMO_XOR      = 4'b1_000  ,
    AMO_OR       = 4'b1_001  ,
    AMO_AND      = 4'b1_010  ,
    AMO_SWAP     = 4'b1_011
} amo_op_e ;

typedef enum logic [2:0] {
    FPU_NOP      = 3'b000    ,
    FPU_ADDSUB   = 3'b001    ,
    FPU_MUL      = 3'b010    ,
    FPU_DIV      = 3'b011    ,
    FPU_SQRT     = 3'b100    ,
    FPU_FMA      = 3'b101    ,
    FPU_LOGIC    = 3'b110
} fpu_unit_e ;

typedef enum logic [5:0] {
    FOP_NOP      = 6'b000000 ,
    FOP_ADD      = 6'b000001 ,
    FOP_SUB      = 6'b000010 ,
    FOP_MUL      = 6'b000011 ,
    FOP_DIV      = 6'b000100 ,
    FOP_SQRT     = 6'b000101 ,
    FOP_MADD     = 6'b000110 ,
    FOP_MSUB     = 6'b000111 ,
    FOP_NMSUB    = 6'b001000 ,
    FOP_NMADD    = 6'b001001 ,
    FOP_SGNJ     = 6'b001010 ,
    FOP_SGNJN    = 6'b001011 ,
    FOP_SGNJX    = 6'b001100 ,
    FOP_MIN      = 6'b001101 ,
    FOP_MAX      = 6'b001110 ,
    FOP_EQ       = 6'b001111 ,
    FOP_LT       = 6'b010000 ,
    FOP_LE       = 6'b010001 ,
    FOP_CLASS    = 6'b010010 ,
    FOP_CVT_W_F  = 6'b010011 ,
    FOP_CVT_WU_F = 6'b010100 ,
    FOP_CVT_F_W  = 6'b010101 ,
    FOP_CVT_F_WU = 6'b010110 ,
    FOP_MV_X_W   = 6'b010111 ,
    FOP_MV_W_X   = 6'b011000 ,
    FOP_CVT_S_D  = 6'b011001 ,
    FOP_CVT_D_S  = 6'b011010
} fpu_op_e ;

typedef enum logic [0:0] {
    FMT_S        = 1'b0      ,
    FMT_D        = 1'b1
} fpu_fmt_e ;

typedef enum logic [1:0] {
    BR_COND      = 2'b00     ,
    BR_JUMP      = 2'b01     ,
    BR_CALL      = 2'b10     ,
    BR_RET       = 2'b11
} br_class_e ;

typedef struct packed {
        logic [31:0] pc ;

        logic predicted_valid ;

        logic        predicted_own    ;
        logic [1:0]  predicted_count  ;
        logic [11:0] predicted_ghr    ;
        logic [31:0] predicted_target ;
} fetch_t ;

typedef struct packed {
        logic [31:0] bru_update_pc      ;
        logic [31:0] bru_redirection_pc ;
        logic [31:0] bru_target         ;
        logic [1:0]  bru_update_cnt     ;
        logic [11:0] bru_update_ghr     ;
        logic        bru_update_taken   ;
        logic        bru_valid          ;
        logic        is_jalr            ;

        logic        is_cond        ;
        logic        is_call        ;
        logic        is_ret         ;
        logic [31:0] bru_link_addr  ;
        logic        bru_update_own ;
} branch_t ;

typedef struct packed {
        logic [4:0]  rs1_addr ;
        logic [4:0]  rs2_addr ;
        logic [4:0]  rs3_addr ;
        logic [4:0]  rd_addr  ;
        logic [31:0] imm      ;
        logic [31:0] pc       ;
        logic        use_pc   ;
        logic        use_imm  ;
        logic        use_rs1  ;
        logic        use_rs2  ;
        logic        use_rs3  ;

        logic rs1_is_float ;
        logic rs2_is_float ;
        logic rs3_is_float ;
        logic rd_is_float  ;
        logic f_instr      ;
        logic alu_en       ;
        logic branch_en    ;
        logic load_en      ;
        logic store_en     ;
        logic mul_en       ;
        logic div_en       ;
        logic fpu_en       ;
        logic zicsr_en     ;

        alu_op_e     alu_op           ;
        logic        predicted_valid  ;
        logic        predicted_own    ;
        logic [1:0]  predicted_count  ;
        logic [11:0] predicted_ghr    ;
        logic [31:0] predicted_target ;
        logic        is_cond          ;
        logic        is_call          ;
        logic        is_ret           ;
        logic [7:0]  branch_op        ;

        logic [3:0] lsu_bytemask ;
        logic       lsu_signed   ;
        logic       lsu_double   ;

        logic    amo_en ;
        logic    lr_en  ;
        logic    sc_en  ;
        amo_op_e amo_op ;

        logic fence_i ;

        mul_op_e mul_op ;
        div_op_e div_op ;

        fpu_unit_e  fpu_unit ;
        fpu_fmt_e   fpu_fmt  ;
        fpu_op_e    fpu_op   ;
        logic [2:0] fpu_rm   ;

        logic unbox_a ;
        logic unbox_b ;
        logic unbox_c ;

        logic [11:0] zicsr_addr    ;
        logic [5:0]  zicsr_op      ;
        logic [4:0]  zicsr_uimm    ;
        logic        ebreak        ;
        logic        ecall         ;
        logic        mret          ;
        logic        sret          ;
        logic        dret          ;
        logic        sfence_vma    ;
        logic        wfi           ;
        logic        illegal_instr ;
        logic        rd_wren       ;
        logic        compressed    ;
        logic        valid         ;
`ifdef SIM
        debug_t debug_pkg ;
`endif
} decode_t ;

typedef struct packed {
        logic [4:0] rs1_addr      ;
        logic [4:0] rs2_addr      ;
        logic [4:0] rs3_addr      ;
        logic [4:0] rd_addr       ;
        logic       rs1_is_float  ;
        logic       rs2_is_float  ;
        logic       rs3_is_float  ;
        logic       rd_is_float   ;
        logic       use_rs1       ;
        logic       use_rs2       ;
        logic       use_rs3       ;
        logic       load_en       ;
        logic       store_en      ;
        logic       mul_en        ;
        logic       div_en        ;
        logic       fpu_en        ;
        fpu_unit_e  fpu_unit      ;
        fpu_fmt_e   fpu_fmt       ;
        logic       fence         ;
        logic       fence_i       ;
        logic       sfence_vma    ;
        logic       csr_state_use ;
        logic       rd_wren       ;
        logic       valid         ;
} hazard_t ;

typedef struct packed {
        alu_op_e     alu_op    ;
        logic [31:0] operand_a ;
        logic [31:0] operand_b ;
        logic [4:0]  rd_addr   ;
        logic        rd_wren   ;
        logic        valid     ;
        `ifdef SIM
        debug_t debug_pkg ;
        `endif
} alu_t ;

typedef struct packed {
        logic [7:0]  branch_op        ;
        logic [31:0] pc               ;
        logic [31:0] offset           ;
        logic [31:0] rs1_data         ;
        logic [31:0] rs2_data         ;
        logic [4:0]  rd_addr          ;
        logic        rd_wren          ;
        logic        compressed       ;
        logic        is_cond          ;
        logic        is_call          ;
        logic        is_ret           ;
        logic        valid            ;
        logic        predicted_valid  ;
        logic        predicted_own    ;
        logic [1:0]  predicted_count  ;
        logic [11:0] predicted_ghr    ;
        logic [31:0] predicted_target ;
`ifdef SIM
        debug_t debug_pkg ;
`endif
} bru_t ;

typedef struct packed {
        logic [31:0] multiplicand ;
        logic [31:0] multiplier   ;
        mul_op_e     mul_op       ;
        logic [4:0]  rd_addr      ;
        logic        rd_wren      ;
        logic        valid        ;

`ifdef SIM
        debug_t debug_pkg ;
`endif
} mul_t ;

typedef struct packed {
        logic [31:0] dividend ;
        logic [31:0] divisor  ;
        div_op_e     div_op   ;
        logic [4:0]  rd_addr  ;
        logic        rd_wren  ;
        logic        valid    ;

`ifdef SIM
        debug_t debug_pkg ;
`endif

} div_t ;

typedef struct packed {
        logic [FLEN -1:0] operand_a   ;
        logic [FLEN -1:0] operand_b   ;
        logic [FLEN -1:0] operand_c   ;
        fpu_unit_e        fpu_unit    ;
        fpu_fmt_e         fpu_fmt     ;
        fpu_op_e          fpu_op      ;
        logic [2:0]       fpu_rm      ;
        logic [4:0]       rd_addr     ;
        logic             rd_is_float ;
        logic             rd_wren     ;
        logic             valid       ;

`ifdef SIM
        debug_t debug_pkg ;
`endif

} fpu_t ;

typedef struct packed {
        logic [31:0]      base_addr    ;
        logic             base_ram_interior ;
        logic [31:0]      offset_addr  ;
        logic [FLEN -1:0] store_data   ;
        logic [31:0]      pc           ;
        logic [3:0]       lsu_bytemask ;
        logic             lsu_signed   ;
        logic             lsu_double   ;
        logic             load_en      ;
        logic             store_en     ;
        logic             amo_en       ;
        logic             lr_en        ;
        logic             sc_en        ;
        amo_op_e          amo_op       ;
        logic [4:0]       rd_addr      ;
        logic             rd_is_float  ;
        logic             rd_wren      ;
        logic             valid        ;

`ifdef SIM
        debug_t debug_pkg ;
`endif
} lsu_t ;

typedef struct packed {
        logic [31:0] rs1_data      ;
        logic [31:0] pc            ;
        logic [11:0] csr_addr      ;
        logic [5:0]  csr_op        ;
        logic [4:0]  uimm          ;
        logic [4:0]  rd_addr       ;
        logic        ebreak        ;
        logic        ecall         ;
        logic        mret          ;
        logic        wfi           ;
        logic        illegal_instr ;
        logic        rs1_is_x0     ;
        logic        rd_wren       ;
        logic        valid         ;
`ifdef SIM
        debug_t debug_pkg ;
`endif
} zicsr_t ;

typedef struct packed {
        logic [FLEN -1:0] rd_data     ;
        logic [4:0]       rd_addr     ;
        logic             rd_is_float ;
        logic [4:0]       fflags      ;
        logic             is_fp       ;
        logic             rd_wren     ;
        logic             valid       ;
`ifdef SIM
        debug_t debug_pkg ;
`endif

} pipe_t ;

typedef struct packed {
        logic [31:0] fwd_rd_data ;
        logic [4:0]  fwd_rd_addr ;
        logic        fwd_valid   ;
} fwd_t ;

typedef struct packed {
        logic [31:0] pc            ;
        logic [31:0] instr         ;
        logic        issue         ;
        logic        instr_avail   ;
        logic        illegal_instr ;
        logic        ecall         ;
        logic        ebreak        ;
        logic        mret          ;
        logic        sret          ;
        logic        dret          ;
        logic        sfence_vma    ;
        logic        wfi           ;
        logic        fence_i       ;

        logic        predict_wrong ;
        logic        compressed    ;
} dcd_trap_t ;

typedef struct packed {
        logic [31:0] pc               ;
        logic [31:0] addr             ;
        logic        load_misalign    ;
        logic        store_misalign   ;
        logic        load_page_fault  ;
        logic        store_page_fault ;
        logic        load_pmp_fault   ;
        logic        store_pmp_fault  ;
        logic [31:0] req_pc           ;
        logic [31:0] req_addr         ;
        logic        req_load         ;
        logic        req_store        ;
        logic        accept           ;
        logic        accept_load      ;
        logic        accept_store     ;
} lsu_trap_t ;

endpackage
