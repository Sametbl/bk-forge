/*
 * Filename    : bru.sv
 * Module Name : bru
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the bru block.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module bru (
    input  logic    i_clk          ,
    input  logic    i_rstn         ,
    input  logic    i_buffer_stall ,
    input  logic    i_invalidate   ,
    input  logic    i_trap_kill    ,
    input  bru_t    i_bru_pkg      ,

    output branch_t o_prd_upd_pkg  ,
    output pipe_t   o_bru_pkg      ,

    output logic    o_branch_miss
);

bru_t bru_pkg_q          ;
logic bru_input_buff_en  ;
logic bru_input_buff_clr ;

assign bru_input_buff_en  = (~i_buffer_stall                    )                 ;
assign bru_input_buff_clr = (~i_buffer_stall & ~i_bru_pkg.valid ) | (i_trap_kill) ;

prim_register_clr #(.WIDTH($bits(bru_pkg_q))) u_bru_ibuff (
            .i_clk    (i_clk              ),
            .i_rstn   (i_rstn             ),
            .i_en     (bru_input_buff_en  ),
            .i_clear  (bru_input_buff_clr ),
            .i_d      (i_bru_pkg          ),
            .o_q      (bru_pkg_q          )
);

logic [7:0]  branch_op        ;
logic [31:0] pc               ;
logic [31:0] offset           ;
logic [31:0] rs1_data         ;
logic [31:0] rs2_data         ;
logic [4:0]  rd_addr          ;
logic        rd_wren          ;
logic        compressed       ;
logic        valid            ;
logic        predicted_valid  ;
logic [1:0]  predicted_count  ;
logic [11:0] predicted_ghr    ;
logic [31:0] predicted_target ;
logic        is_cond          ;
logic        is_call          ;
logic        is_ret           ;
logic        predicted_own    ;

always_comb begin : input_signal_alias
    branch_op        = bru_pkg_q.branch_op                                ;
    pc               = bru_pkg_q.pc                                       ;
    offset           = bru_pkg_q.offset                                   ;
    rs1_data         = bru_pkg_q.rs1_data                                 ;
    rs2_data         = bru_pkg_q.rs2_data                                 ;
    rd_addr          = bru_pkg_q.rd_addr                                  ;
    rd_wren          = bru_pkg_q.rd_wren                                  ;
    compressed       = bru_pkg_q.compressed                               ;
    valid            = bru_pkg_q.valid & ~(i_invalidate | i_buffer_stall) ;
    predicted_count  = bru_pkg_q.predicted_count                          ;
    predicted_ghr    = bru_pkg_q.predicted_ghr                            ;
    predicted_target = bru_pkg_q.predicted_target                         ;
    predicted_valid  = bru_pkg_q.predicted_valid                          ;
    is_cond          = bru_pkg_q.is_cond                                  ;
    is_call          = bru_pkg_q.is_call                                  ;
    is_ret           = bru_pkg_q.is_ret                                   ;
    predicted_own    = bru_pkg_q.predicted_own                            ;
end

logic beq  ;
logic bne  ;
logic blt  ;
logic bge  ;
logic bltu ;
logic bgeu ;
logic jal  ;
logic jalr ;

assign beq  = branch_op[0] ;
assign bne  = branch_op[1] ;
assign blt  = branch_op[2] ;
assign bge  = branch_op[3] ;
assign bltu = branch_op[4] ;
assign bgeu = branch_op[5] ;
assign jal  = branch_op[6] ;
assign jalr = branch_op[7] ;

logic br_signed_cmp ;
logic rs1_eq_rs2    ;
logic rs1_lt_rs2    ;
logic rs1_gt_rs2    ;

assign br_signed_cmp = ~bltu & ~bgeu ;

prim_cmp_mag_32bit  u_Branch_comparison (
    .i_a          (rs1_data      ),
    .i_b          (rs2_data      ),
    .i_signed_en  (br_signed_cmp ),
    .o_eq         (rs1_eq_rs2    ),
    .o_gt         (rs1_gt_rs2    ),
    .o_lt         (rs1_lt_rs2    )
);

logic [31:0] base_addr     ;
logic [31:0] target_raw    ;
logic [31:0] target        ;
logic [31:0] link_offset   ;
logic [31:0] bru_link_addr ;

always_comb begin
    if      (jalr) base_addr = rs1_data ;
    else           base_addr = pc       ;
end

prim_adder_32bit u_bru_target_adder (
    .i_a     (base_addr  ),
    .i_b     (offset     ),
    .i_sub   (1'b0       ),
    .o_sum   (target_raw ),
    .o_cout  (           )
);

assign target = (jalr) ? {target_raw[31:1], 1'b0} : (target_raw) ;

assign link_offset = (compressed) ? 32'h2 : 32'h4 ;

prim_adder_32bit u_bru_link_addr_adder (
    .i_a     (pc            ),
    .i_b     (link_offset   ),
    .i_sub   (1'b0          ),
    .o_sum   (bru_link_addr ),
    .o_cout  (              )
);

logic [1:0] updated_bht_counter ;
logic       br_taken            ;

assign br_taken =  (beq  &  rs1_eq_rs2) |
                   (bne  & ~rs1_eq_rs2) |
                   (blt  &  rs1_lt_rs2) |
                   (bge  &  rs1_gt_rs2) |
                   (bge  &  rs1_eq_rs2) |
                   (bltu &  rs1_lt_rs2) |
                   (bgeu &  rs1_gt_rs2) |
                   (bgeu &  rs1_eq_rs2) |
                   (jal  |  jalr);

saturation_adder_2bit  u_update_bht_counter (
    .i_en   (valid               ),
    .i_sub  (~br_taken           ),
    .i_bin  (predicted_count     ),
    .o_bin  (updated_bht_counter )
);

logic [31:0] redirected_pc            ;
logic        br_miss_t                ;
logic        br_miss_nt               ;
logic        br_mispredict_target     ;
logic        predicted_target_matched ;
logic        branch_misprediction     ;

assign predicted_target_matched = (target == predicted_target)                                           ;
assign br_miss_t                = (valid & ~br_taken) & ( predicted_valid)                               ;
assign br_miss_nt               = (valid &  br_taken) & (~predicted_valid)                               ;
assign br_mispredict_target     = (valid &  br_taken) & ( predicted_valid) & (~predicted_target_matched) ;
assign branch_misprediction     = (br_miss_t | br_miss_nt | br_mispredict_target)                        ;

prim_mux_2x1 #(.WIDTH(32)) u_bru_redirect_addr_mux (
    .i_sel  (br_miss_t     ),
    .i_0    (target        ),
    .i_1    (bru_link_addr ),
    .o_mux  (redirected_pc )
);

assign o_prd_upd_pkg.bru_update_pc      = pc                  ;
assign o_prd_upd_pkg.bru_redirection_pc = redirected_pc       ;
assign o_prd_upd_pkg.bru_target         = target              ;
assign o_prd_upd_pkg.bru_update_cnt     = updated_bht_counter ;
assign o_prd_upd_pkg.bru_update_ghr     = predicted_ghr       ;
assign o_prd_upd_pkg.bru_update_taken   = br_taken            ;
assign o_prd_upd_pkg.bru_valid          = valid               ;
assign o_prd_upd_pkg.is_jalr            = jalr                ;

assign o_prd_upd_pkg.is_cond        = is_cond       ;
assign o_prd_upd_pkg.is_call        = is_call       ;
assign o_prd_upd_pkg.is_ret         = is_ret        ;
assign o_prd_upd_pkg.bru_link_addr  = bru_link_addr ;
assign o_prd_upd_pkg.bru_update_own = predicted_own ;

assign o_bru_pkg.rd_data     = bru_link_addr        ;
assign o_bru_pkg.rd_addr     = rd_addr              ;
assign o_bru_pkg.rd_wren     = rd_wren              ;
assign o_bru_pkg.valid       = valid                ;
assign o_bru_pkg.rd_is_float = 1'b0                 ;
assign o_bru_pkg.fflags      = 5'b0_0000            ;
assign o_bru_pkg.is_fp       = 1'b0                 ;
assign o_branch_miss         = branch_misprediction ;

`ifdef SIM
assign o_bru_pkg.debug_pkg = bru_pkg_q.debug_pkg ;

    logic [31:0] db_bru_instr_bin        ;
    logic [31:0] db_bru_pc               ;
    logic [31:0] db_bru_imm              ;
    logic [4:0]  db_bru_rs1_addr         ;
    logic [4:0]  db_bru_rs2_addr         ;
    logic [4:0]  db_bru_rd_addr          ;
    logic        db_bru_use_pc           ;
    logic        db_bru_use_imm          ;
    logic        db_bru_use_rs1          ;
    logic        db_bru_use_rs2          ;
    logic        db_bru_alu_en           ;
    logic        db_bru_branch_en        ;
    logic        db_bru_load_en          ;
    logic        db_bru_store_en         ;
    logic        db_bru_mul_en           ;
    logic        db_bru_div_en           ;
    logic        db_bru_wren             ;
    logic        db_bru_compressed       ;
    logic        db_bru_valid            ;
    logic        db_bru_predicted_valid  ;
    logic [1:0]  db_bru_predicted_count  ;
    logic [11:0] db_bru_predicted_ghr    ;
    logic [31:0] db_bru_predicted_target ;

    assign db_bru_instr_bin        = bru_pkg_q.debug_pkg.instr_bin        ;
    assign db_bru_pc               = bru_pkg_q.debug_pkg.pc               ;
    assign db_bru_imm              = bru_pkg_q.debug_pkg.imm              ;
    assign db_bru_rs1_addr         = bru_pkg_q.debug_pkg.rs1_addr         ;
    assign db_bru_rs2_addr         = bru_pkg_q.debug_pkg.rs2_addr         ;
    assign db_bru_rd_addr          = bru_pkg_q.debug_pkg.rd_addr          ;
    assign db_bru_use_pc           = bru_pkg_q.debug_pkg.use_pc           ;
    assign db_bru_use_imm          = bru_pkg_q.debug_pkg.use_imm          ;
    assign db_bru_use_rs1          = bru_pkg_q.debug_pkg.use_rs1          ;
    assign db_bru_use_rs2          = bru_pkg_q.debug_pkg.use_rs2          ;
    assign db_bru_alu_en           = bru_pkg_q.debug_pkg.alu_en           ;
    assign db_bru_branch_en        = bru_pkg_q.debug_pkg.branch_en        ;
    assign db_bru_load_en          = bru_pkg_q.debug_pkg.load_en          ;
    assign db_bru_store_en         = bru_pkg_q.debug_pkg.store_en         ;
    assign db_bru_mul_en           = bru_pkg_q.debug_pkg.mul_en           ;
    assign db_bru_div_en           = bru_pkg_q.debug_pkg.div_en           ;
    assign db_bru_wren             = bru_pkg_q.debug_pkg.rd_wren          ;
    assign db_bru_compressed       = bru_pkg_q.debug_pkg.compressed       ;
    assign db_bru_valid            = bru_pkg_q.debug_pkg.valid            ;
    assign db_bru_predicted_valid  = bru_pkg_q.debug_pkg.predicted_valid  ;
    assign db_bru_predicted_count  = bru_pkg_q.debug_pkg.predicted_count  ;
    assign db_bru_predicted_ghr    = bru_pkg_q.debug_pkg.predicted_ghr    ;
    assign db_bru_predicted_target = bru_pkg_q.debug_pkg.predicted_target ;
`endif

endmodule
