/*
 * Filename    : alu.sv
 * Module Name : alu
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the alu block.
 */

import riscv_pkg ::*;

module alu (

    input  logic    i_clk          ,
    input  logic    i_rstn         ,
    input  logic    i_stall        ,
    input  logic    i_flush        ,
    input  logic    i_trap_kill    ,
    input  alu_t    i_alu_pkg      ,

    output pipe_t   o_alu_pkg
);

alu_t alu_pkg_d          ;
alu_t alu_pkg_q          ;
logic alu_input_buff_en  ;
logic alu_input_buff_clr ;

assign alu_pkg_d          = (i_alu_pkg)                                                 ;
assign alu_input_buff_en  = (~i_stall) & ( alu_pkg_d.valid)                             ;
assign alu_input_buff_clr = (~i_stall) & (~alu_pkg_d.valid) | (i_flush) | (i_trap_kill) ;

prim_register_clr #(.WIDTH($bits(alu_pkg_q))) u_alu_ibuff (
    .i_clk    (i_clk              ),
    .i_rstn   (i_rstn             ),
    .i_en     (alu_input_buff_en  ),
    .i_clear  (alu_input_buff_clr ),
    .i_d      (alu_pkg_d          ),
    .o_q      (alu_pkg_q          )
);

alu_op_e     alu_op    ;
logic [31:0] operand_a ;
logic [31:0] operand_b ;
logic [4:0]  rd_addr   ;
logic        rd_wren   ;
logic        valid     ;

always_comb begin : alu_pkg_alias
    alu_op    = alu_pkg_q.alu_op    ;
    valid     = alu_pkg_q.valid     ;
    operand_a = alu_pkg_q.operand_a ;
    operand_b = alu_pkg_q.operand_b ;
    rd_addr   = alu_pkg_q.rd_addr   ;
    rd_wren   = alu_pkg_q.rd_wren   ;
end

logic [31:0] result_selected ;
logic [31:0] result_adder    ;
logic [31:0] result_cmp_lt   ;
logic [31:0] result_shift    ;
logic [31:0] result_and      ;
logic [31:0] result_or       ;
logic [31:0] result_xor      ;

logic       adder_sub_en  ;
logic       cmp_signed_en ;
logic [1:0] shift_mode    ;

logic cmp_result_lt ;

assign shift_mode[0] = (alu_op == ALU_SLL) ;
assign shift_mode[1] = (alu_op == ALU_SRA) ;
assign adder_sub_en  = (alu_op == ALU_SUB) ;

assign cmp_signed_en = (alu_op == ALU_SLT) | (alu_op == ALU_MIN) | (alu_op == ALU_MAX) ;

logic [31:0] adder_a ;

always_comb begin : bitmanip_shift_add_operand
    if      (alu_op == ALU_SH1ADD) adder_a = {operand_a[30:0], 1'b0 }  ;
    else if (alu_op == ALU_SH2ADD) adder_a = {operand_a[29:0], 2'b00}  ;
    else if (alu_op == ALU_SH3ADD) adder_a = {operand_a[28:0], 3'b000} ;
    else                           adder_a = operand_a                 ;
end

prim_adder_32bit u_adder_32bit (
    .i_a     (adder_a      ),
    .i_b     (operand_b    ),
    .i_sub   (adder_sub_en ),
    .o_sum   (result_adder ),
    .o_cout  (             )
);

prim_cmp_lt_32bit u_comparator_lt (
    .i_a          (operand_a     ),
    .i_b          (operand_b     ),
    .i_signed_en  (cmp_signed_en ),
    .o_lt         (cmp_result_lt )
);

assign result_cmp_lt = {{31{1'b0}}, cmp_result_lt} ;

prim_shifter_32bit u_shifter_32bit (
    .i_data   (operand_a               ),
    .i_shamt  ({27'h0, operand_b[4:0]} ),
    .i_mode   (shift_mode              ),
    .o_data   (result_shift            )
);

assign result_and = (operand_a & operand_b) ;
assign result_or  = (operand_a | operand_b) ;
assign result_xor = (operand_a ^ operand_b) ;

logic [31:0] result_andn   ;
logic [31:0] result_orn    ;
logic [31:0] result_xnor   ;
logic [31:0] result_minmax ;
logic [31:0] result_sext_b ;
logic [31:0] result_sext_h ;
logic [31:0] result_zext_h ;
logic [31:0] result_orc_b  ;
logic [31:0] result_rev8   ;

assign result_andn = (operand_a & ~operand_b) ;
assign result_orn  = (operand_a | ~operand_b) ;
assign result_xnor = ~(operand_a ^ operand_b) ;

logic take_max ;

assign take_max      = (alu_op == ALU_MAX) | (alu_op == ALU_MAXU)           ;
assign result_minmax = ((cmp_result_lt ^ take_max)) ? operand_a : operand_b ;
assign result_sext_b = {{24{operand_a[7]}}, operand_a[7:0]}                 ;
assign result_sext_h = {{16{operand_a[15]}}, operand_a[15:0]}               ;
assign result_zext_h = { 16'h0000          , operand_a[15:0]}               ;

assign result_orc_b = {{8{|operand_a[31:24]}}, {8{|operand_a[23:16]}}, {8{|operand_a[15: 8]}}, {8{|operand_a[7: 0]}}} ;
assign result_rev8  = {operand_a[7:0], operand_a[15:8], operand_a[23:16], operand_a[31:24]}                           ;

always_comb begin
    if      (alu_op == ALU_ADD ) result_selected = result_adder  ;
    else if (alu_op == ALU_SUB ) result_selected = result_adder  ;
    else if (alu_op == ALU_SLT ) result_selected = result_cmp_lt ;
    else if (alu_op == ALU_SLTU) result_selected = result_cmp_lt ;
    else if (alu_op == ALU_SLL ) result_selected = result_shift  ;
    else if (alu_op == ALU_SRL ) result_selected = result_shift  ;
    else if (alu_op == ALU_SRA ) result_selected = result_shift  ;
    else if (alu_op == ALU_AND ) result_selected = result_and    ;
    else if (alu_op == ALU_OR  ) result_selected = result_or     ;
    else if (alu_op == ALU_XOR ) result_selected = result_xor    ;

    else if (alu_op == ALU_SH1ADD) result_selected = result_adder  ;
    else if (alu_op == ALU_SH2ADD) result_selected = result_adder  ;
    else if (alu_op == ALU_SH3ADD) result_selected = result_adder  ;

    else if (alu_op == ALU_ANDN )  result_selected = result_andn   ;
    else if (alu_op == ALU_ORN  )  result_selected = result_orn    ;
    else if (alu_op == ALU_XNOR )  result_selected = result_xnor   ;
    else if (alu_op == ALU_MIN  )  result_selected = result_minmax ;
    else if (alu_op == ALU_MINU )  result_selected = result_minmax ;
    else if (alu_op == ALU_MAX  )  result_selected = result_minmax ;
    else if (alu_op == ALU_MAXU )  result_selected = result_minmax ;
    else if (alu_op == ALU_SEXTB)  result_selected = result_sext_b ;
    else if (alu_op == ALU_SEXTH)  result_selected = result_sext_h ;
    else if (alu_op == ALU_ZEXTH)  result_selected = result_zext_h ;
    else if (alu_op == ALU_ORCB )  result_selected = result_orc_b  ;
    else if (alu_op == ALU_REV8 )  result_selected = result_rev8   ;

    else                            result_selected = 32'h0;
end

assign o_alu_pkg.rd_data     = result_selected                ;
assign o_alu_pkg.rd_addr     = rd_addr                        ;
assign o_alu_pkg.rd_wren     = rd_wren                        ;
assign o_alu_pkg.rd_is_float = 1'b0                           ;
assign o_alu_pkg.fflags      = 5'b0_0000                      ;
assign o_alu_pkg.is_fp       = 1'b0                           ;
assign o_alu_pkg.valid       = (valid) & ~(i_stall | i_flush) ;

`ifdef SIM
assign o_alu_pkg.debug_pkg = alu_pkg_q.debug_pkg ;

    logic [31:0] db_alu_instr_bin        ;
    logic [31:0] db_alu_pc               ;
    logic [31:0] db_alu_imm              ;
    logic [4:0]  db_alu_rs1_addr         ;
    logic [4:0]  db_alu_rs2_addr         ;
    logic [4:0]  db_alu_rd_addr          ;
    logic        db_alu_use_pc           ;
    logic        db_alu_use_imm          ;
    logic        db_alu_use_rs1          ;
    logic        db_alu_use_rs2          ;
    logic        db_alu_alu_en           ;
    logic        db_alu_branch_en        ;
    logic        db_alu_load_en          ;
    logic        db_alu_store_en         ;
    logic        db_alu_mul_en           ;
    logic        db_alu_div_en           ;
    logic        db_alu_wren             ;
    logic        db_alu_valid            ;
    logic        db_alu_predicted_valid  ;
    logic [1:0]  db_alu_predicted_count  ;
    logic [11:0] db_alu_predicted_ghr    ;
    logic [31:0] db_alu_predicted_target ;

    assign db_alu_instr_bin        = alu_pkg_q.debug_pkg.instr_bin        ;
    assign db_alu_pc               = alu_pkg_q.debug_pkg.pc               ;
    assign db_alu_imm              = alu_pkg_q.debug_pkg.imm              ;
    assign db_alu_rs1_addr         = alu_pkg_q.debug_pkg.rs1_addr         ;
    assign db_alu_rs2_addr         = alu_pkg_q.debug_pkg.rs2_addr         ;
    assign db_alu_rd_addr          = alu_pkg_q.debug_pkg.rd_addr          ;
    assign db_alu_use_pc           = alu_pkg_q.debug_pkg.use_pc           ;
    assign db_alu_use_imm          = alu_pkg_q.debug_pkg.use_imm          ;
    assign db_alu_use_rs1          = alu_pkg_q.debug_pkg.use_rs1          ;
    assign db_alu_use_rs2          = alu_pkg_q.debug_pkg.use_rs2          ;
    assign db_alu_alu_en           = alu_pkg_q.debug_pkg.alu_en           ;
    assign db_alu_branch_en        = alu_pkg_q.debug_pkg.branch_en        ;
    assign db_alu_load_en          = alu_pkg_q.debug_pkg.load_en          ;
    assign db_alu_store_en         = alu_pkg_q.debug_pkg.store_en         ;
    assign db_alu_mul_en           = alu_pkg_q.debug_pkg.mul_en           ;
    assign db_alu_div_en           = alu_pkg_q.debug_pkg.div_en           ;
    assign db_alu_wren             = alu_pkg_q.debug_pkg.rd_wren          ;
    assign db_alu_valid            = alu_pkg_q.debug_pkg.valid            ;
    assign db_alu_predicted_valid  = alu_pkg_q.debug_pkg.predicted_valid  ;
    assign db_alu_predicted_count  = alu_pkg_q.debug_pkg.predicted_count  ;
    assign db_alu_predicted_ghr    = alu_pkg_q.debug_pkg.predicted_ghr    ;
    assign db_alu_predicted_target = alu_pkg_q.debug_pkg.predicted_target ;

logic ALU_ADD_op  ;
logic ALU_SUB_op  ;
logic ALU_SLT_op  ;
logic ALU_SLTU_op ;
logic ALU_SLL_op  ;
logic ALU_SRL_op  ;
logic ALU_SRA_op  ;
logic ALU_AND_op  ;
logic ALU_OR_op   ;
logic ALU_XOR_op  ;

assign ALU_ADD_op  = (alu_op == ALU_ADD ) ;
assign ALU_SUB_op  = (alu_op == ALU_SUB ) ;
assign ALU_SLT_op  = (alu_op == ALU_SLT ) ;
assign ALU_SLTU_op = (alu_op == ALU_SLTU) ;
assign ALU_SLL_op  = (alu_op == ALU_SLL ) ;
assign ALU_SRL_op  = (alu_op == ALU_SRL ) ;
assign ALU_SRA_op  = (alu_op == ALU_SRA ) ;
assign ALU_AND_op  = (alu_op == ALU_AND ) ;
assign ALU_OR_op   = (alu_op == ALU_OR  ) ;
assign ALU_XOR_op  = (alu_op == ALU_XOR ) ;

`endif

endmodule
