/*
 * Filename    : zicsr.sv
 * Module Name : zicsr
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Execution unit of the six Zicsr instructions.
 */

`include "global_defines.svh"
import riscv_pkg::*;

module zicsr (
    input  logic         i_clk               ,
    input  logic         i_rstn              ,
    input  logic         i_stall             ,
    input  logic         i_trap_kill         ,

    output logic [11:0]  o_csr_addr          ,
    output logic [31:0]  o_csr_wdata         ,
    output logic         o_csr_wren          ,
    input  logic [31:0]  i_csr_read_data     ,
    input  logic [31:0]  i_csr_rmw_data      ,

    input  zicsr_t       i_abt_csr_pkg       ,
    output pipe_t        o_zicsr_pkg
);

zicsr_t abt_csr_pkg_q ;
logic   csr_ibuff_en  ;
logic   csr_ibuff_clr ;

assign csr_ibuff_en  = ~i_stall &  i_abt_csr_pkg.valid & ~i_trap_kill  ;
assign csr_ibuff_clr = ~i_stall & (~i_abt_csr_pkg.valid | i_trap_kill) ;

prim_register_clr #(.WIDTH($bits(abt_csr_pkg_q))) u_csr_ibuff (
            .i_clk    (i_clk         ),
            .i_rstn   (i_rstn        ),
            .i_en     (csr_ibuff_en  ),
            .i_clear  (csr_ibuff_clr ),
            .i_d      (i_abt_csr_pkg ),
            .o_q      (abt_csr_pkg_q )
);

logic [11:0] csr_addr  ;
logic [4:0]  uimm      ;
logic [4:0]  rd_addr   ;
logic [31:0] rs1_data  ;
logic        rs1_is_x0 ;
logic        rd_wren   ;
logic        valid     ;

always_comb begin : signal_alias
    csr_addr  = abt_csr_pkg_q.csr_addr  ;
    uimm      = abt_csr_pkg_q.uimm      ;
    rs1_data  = abt_csr_pkg_q.rs1_data  ;
    rd_addr   = abt_csr_pkg_q.rd_addr   ;
    rd_wren   = abt_csr_pkg_q.rd_wren   ;
    valid     = abt_csr_pkg_q.valid     ;
    rs1_is_x0 = abt_csr_pkg_q.rs1_is_x0 ;
end

logic zicsr_csrrw    ;
logic zicsr_csrrs    ;
logic zicsr_csrrc    ;
logic zicsr_csrrwi   ;
logic zicsr_csrrsi   ;
logic zicsr_csrrci   ;
logic zicsr_use_uimm ;

assign zicsr_csrrw    = abt_csr_pkg_q.csr_op[0] & (valid)            ;
assign zicsr_csrrs    = abt_csr_pkg_q.csr_op[1] & (valid)            ;
assign zicsr_csrrc    = abt_csr_pkg_q.csr_op[2] & (valid)            ;
assign zicsr_csrrwi   = abt_csr_pkg_q.csr_op[3] & (valid)            ;
assign zicsr_csrrsi   = abt_csr_pkg_q.csr_op[4] & (valid)            ;
assign zicsr_csrrci   = abt_csr_pkg_q.csr_op[5] & (valid)            ;
assign zicsr_use_uimm = (zicsr_csrrwi | zicsr_csrrsi | zicsr_csrrci) ;

logic [31:0] zicsr_operand          ;
logic [31:0] zicsr_update_clr_bits  ;
logic [31:0] zicsr_update_set_bits  ;
logic [31:0] zicsr_update_overwrite ;
logic [31:0] zicsr_update_data      ;
logic        read_only              ;

assign read_only = (rs1_is_x0       ) & (zicsr_csrrs  | zicsr_csrrc ) | (uimm == 5'b00000) & (zicsr_csrrsi | zicsr_csrrci) ;

always_comb begin : zicsr_operand_selection
    if      (zicsr_use_uimm) zicsr_operand = {27'h0, uimm} ;
    else                     zicsr_operand = rs1_data      ;
end

assign zicsr_update_overwrite = ( zicsr_operand) ;

assign zicsr_update_set_bits = ( zicsr_operand | i_csr_rmw_data) ;
assign zicsr_update_clr_bits = (~zicsr_operand & i_csr_rmw_data) ;

always_comb begin : zicsr_update_data_selection
    if      (zicsr_csrrw | zicsr_csrrwi) zicsr_update_data = zicsr_update_overwrite ;
    else if (zicsr_csrrs | zicsr_csrrsi) zicsr_update_data = zicsr_update_set_bits  ;
    else if (zicsr_csrrc | zicsr_csrrci) zicsr_update_data = zicsr_update_clr_bits  ;
    else                                 zicsr_update_data = 32'h0                  ;
end

assign o_csr_addr  = csr_addr             ;
assign o_csr_wdata = zicsr_update_data    ;
assign o_csr_wren  = valid & ~(read_only) ;

assign o_zicsr_pkg.rd_addr     = rd_addr         ;
assign o_zicsr_pkg.rd_data     = i_csr_read_data ;
assign o_zicsr_pkg.rd_wren     = rd_wren         ;
assign o_zicsr_pkg.rd_is_float = 1'b0            ;
assign o_zicsr_pkg.fflags      = 5'b0_0000       ;
assign o_zicsr_pkg.is_fp       = 1'b0            ;
assign o_zicsr_pkg.valid       = valid           ;

`ifdef SIM
assign o_zicsr_pkg.debug_pkg = abt_csr_pkg_q.debug_pkg ;

    logic [31:0] db_csr_instr_bin        ;
    logic [31:0] db_csr_pc               ;
    logic [31:0] db_csr_imm              ;
    logic [4:0]  db_csr_rs1_addr         ;
    logic [4:0]  db_csr_rs2_addr         ;
    logic [4:0]  db_csr_rd_addr          ;
    logic        db_csr_use_pc           ;
    logic        db_csr_use_imm          ;
    logic        db_csr_use_rs1          ;
    logic        db_csr_use_rs2          ;
    logic        db_csr_alu_en           ;
    logic        db_csr_branch_en        ;
    logic        db_csr_load_en          ;
    logic        db_csr_store_en         ;
    logic        db_csr_mul_en           ;
    logic        db_csr_div_en           ;
    logic        db_csr_wren             ;
    logic        db_csr_valid            ;
    logic        db_csr_predicted_valid  ;
    logic [1:0]  db_csr_predicted_count  ;
    logic [11:0] db_csr_predicted_ghr    ;
    logic [31:0] db_csr_predicted_target ;

    assign db_csr_instr_bin        = abt_csr_pkg_q.debug_pkg.instr_bin        ;
    assign db_csr_pc               = abt_csr_pkg_q.debug_pkg.pc               ;
    assign db_csr_imm              = abt_csr_pkg_q.debug_pkg.imm              ;
    assign db_csr_rs1_addr         = abt_csr_pkg_q.debug_pkg.rs1_addr         ;
    assign db_csr_rs2_addr         = abt_csr_pkg_q.debug_pkg.rs2_addr         ;
    assign db_csr_rd_addr          = abt_csr_pkg_q.debug_pkg.rd_addr          ;
    assign db_csr_use_pc           = abt_csr_pkg_q.debug_pkg.use_pc           ;
    assign db_csr_use_imm          = abt_csr_pkg_q.debug_pkg.use_imm          ;
    assign db_csr_use_rs1          = abt_csr_pkg_q.debug_pkg.use_rs1          ;
    assign db_csr_use_rs2          = abt_csr_pkg_q.debug_pkg.use_rs2          ;
    assign db_csr_alu_en           = abt_csr_pkg_q.debug_pkg.alu_en           ;
    assign db_csr_branch_en        = abt_csr_pkg_q.debug_pkg.branch_en        ;
    assign db_csr_load_en          = abt_csr_pkg_q.debug_pkg.load_en          ;
    assign db_csr_store_en         = abt_csr_pkg_q.debug_pkg.store_en         ;
    assign db_csr_mul_en           = abt_csr_pkg_q.debug_pkg.mul_en           ;
    assign db_csr_div_en           = abt_csr_pkg_q.debug_pkg.div_en           ;
    assign db_csr_wren             = abt_csr_pkg_q.debug_pkg.rd_wren          ;
    assign db_csr_valid            = abt_csr_pkg_q.debug_pkg.valid            ;
    assign db_csr_predicted_valid  = abt_csr_pkg_q.debug_pkg.predicted_valid  ;
    assign db_csr_predicted_count  = abt_csr_pkg_q.debug_pkg.predicted_count  ;
    assign db_csr_predicted_ghr    = abt_csr_pkg_q.debug_pkg.predicted_ghr    ;
    assign db_csr_predicted_target = abt_csr_pkg_q.debug_pkg.predicted_target ;

`endif

endmodule
