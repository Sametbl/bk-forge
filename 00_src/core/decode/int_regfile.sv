/*
 * Filename    : int_regfile.sv
 * Module Name : int_regfile
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the int regfile block.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module int_regfile (
    input  logic         i_clk          ,
    input  logic         i_rstn         ,
    input  pipe_t        i_wb_pkg       ,
    input  logic [4:0]   i_rs1_addr     ,
    input  logic [4:0]   i_rs2_addr     ,

    input  logic [4:0]   i_debug_addr   ,
    input  logic         i_debug_wren   ,
    input  logic [31:0]  i_debug_wdata  ,
    output logic [31:0]  o_debug_rdata  ,
    output logic [31:0]  o_rs1_data     ,
    output logic [31:0]  o_rs2_data         ,
    output logic         o_rs1_ram_interior
);

logic [31:0] R [32] ;
localparam logic [31:0] RAM_BASE = `SOC_DMEM_BASE_ADDR;
localparam logic [31:0] RAM_MASK = `SOC_DMEM_ADDR_MASK;
localparam logic [31:0] RAM_LAST = RAM_BASE | RAM_MASK;
logic [31:0] ram_interior_q;
logic        wb_ram_interior;
logic        debug_ram_interior;

logic [31:0] rs1_data     ;
logic [31:0] rs2_data     ;
logic [31:0] rd_data      ;
logic [4:0]  rd_addr      ;
logic        rd_wren      ;
logic        valid        ;
logic        rd_addr_zero ;
logic        rd_is_float  ;
logic        write_valid  ;

always_comb begin : signal_alias_and_rename
    rd_addr     = i_wb_pkg.rd_addr     ;
    rd_data     = i_wb_pkg.rd_data     ;
    rd_wren     = i_wb_pkg.rd_wren     ;
    valid       = i_wb_pkg.valid       ;
    rd_is_float = i_wb_pkg.rd_is_float ;
end

assign rd_addr_zero = (rd_addr == 5'b00000)                            ;
assign write_valid  = (rd_wren & valid & ~rd_addr_zero & ~rd_is_float) ;

assign wb_ram_interior = ((rd_data & ~RAM_MASK) == RAM_BASE) &
                         (rd_data[31:16] > RAM_BASE[31:16]) & (rd_data[31:16] < RAM_LAST[31:16]);
assign debug_ram_interior = ((i_debug_wdata & ~RAM_MASK) == RAM_BASE) &
                            (i_debug_wdata[31:16] > RAM_BASE[31:16]) & (i_debug_wdata[31:16] < RAM_LAST[31:16]);

always_ff @(posedge i_clk or negedge i_rstn) begin : ram_tag_register
    if      (!i_rstn) ram_interior_q <= '0;
    else if (i_debug_wren & (i_debug_addr != 5'd0)) ram_interior_q[i_debug_addr] <= debug_ram_interior;
    else if (write_valid) ram_interior_q[rd_addr] <= wb_ram_interior;
end

always_ff @(posedge i_clk or negedge i_rstn) begin
    if      (!i_rstn                              ) R               <= '{default: 32'h0} ;
    else if (i_debug_wren & (i_debug_addr != 5'd0)) R[i_debug_addr] <= i_debug_wdata     ;
    else if (write_valid                          ) R[rd_addr]      <= rd_data           ;
    else                                            R               <= R                 ;
end

assign rs1_data      = R[i_rs1_addr]                                            ;
assign rs2_data      = R[i_rs2_addr]                                            ;
assign o_debug_rdata = (i_debug_addr == 5'd0) ? 32'h0000_0000 : R[i_debug_addr] ;

assign o_rs1_data = rs1_data ;
assign o_rs2_data = rs2_data ;
assign o_rs1_ram_interior = ram_interior_q[i_rs1_addr];

`ifdef SIM
a_ram_tag_matches_operand: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_rs1_ram_interior == (((rs1_data & ~RAM_MASK) == RAM_BASE) &
                          (rs1_data[31:16] > RAM_BASE[31:16]) & (rs1_data[31:16] < RAM_LAST[31:16])))
  else $error("int_regfile: RAM range tag differs from stored operand");
`endif

`ifdef SIM
a_debug_write_exclusive: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_debug_wren |-> !write_valid)
  else $error("int_regfile: Debug and normal writeback wrote the register file together");
`endif

`ifdef SIM

    logic [31:0] R0, R8,  R16, R24 ;
    logic [31:0] R1, R9,  R17, R25 ;
    logic [31:0] R2, R10, R18, R26 ;
    logic [31:0] R3, R11, R19, R27 ;
    logic [31:0] R4, R12, R20, R28 ;
    logic [31:0] R5, R13, R21, R29 ;
    logic [31:0] R6, R14, R22, R30 ;
    logic [31:0] R7, R15, R23, R31 ;

    assign R0  = R[0]  ;
    assign R1  = R[1]  ;
    assign R2  = R[2]  ;
    assign R3  = R[3]  ;
    assign R4  = R[4]  ;
    assign R5  = R[5]  ;
    assign R6  = R[6]  ;
    assign R7  = R[7]  ;
    assign R8  = R[8]  ;
    assign R9  = R[9]  ;
    assign R10 = R[10] ;
    assign R11 = R[11] ;
    assign R12 = R[12] ;
    assign R13 = R[13] ;
    assign R14 = R[14] ;
    assign R15 = R[15] ;
    assign R16 = R[16] ;
    assign R17 = R[17] ;
    assign R18 = R[18] ;
    assign R19 = R[19] ;
    assign R20 = R[20] ;
    assign R21 = R[21] ;
    assign R22 = R[22] ;
    assign R23 = R[23] ;
    assign R24 = R[24] ;
    assign R25 = R[25] ;
    assign R26 = R[26] ;
    assign R27 = R[27] ;
    assign R28 = R[28] ;
    assign R29 = R[29] ;
    assign R30 = R[30] ;
    assign R31 = R[31] ;

`endif

`ifdef SIM

    logic [31:0] db_rf_instr_bin        ;
    logic [31:0] db_rf_pc               ;
    logic [31:0] db_rf_imm              ;
    logic [4:0]  db_rf_rs1_addr         ;
    logic [4:0]  db_rf_rs2_addr         ;
    logic [4:0]  db_rf_rd_addr          ;
    logic        db_rf_use_pc           ;
    logic        db_rf_use_imm          ;
    logic        db_rf_use_rs1          ;
    logic        db_rf_use_rs2          ;
    logic        db_rf_alu_en           ;
    logic        db_rf_branch_en        ;
    logic        db_rf_load_en          ;
    logic        db_rf_store_en         ;
    logic        db_rf_mul_en           ;
    logic        db_rf_div_en           ;
    logic        db_rf_wren             ;
    logic        db_rf_valid            ;
    logic        db_rf_predicted_valid  ;
    logic [1:0]  db_rf_predicted_count  ;
    logic [11:0] db_rf_predicted_ghr    ;
    logic [31:0] db_rf_predicted_target ;

    assign db_rf_instr_bin        = i_wb_pkg.debug_pkg.instr_bin        ;
    assign db_rf_pc               = i_wb_pkg.debug_pkg.pc               ;
    assign db_rf_imm              = i_wb_pkg.debug_pkg.imm              ;
    assign db_rf_rs1_addr         = i_wb_pkg.debug_pkg.rs1_addr         ;
    assign db_rf_rs2_addr         = i_wb_pkg.debug_pkg.rs2_addr         ;
    assign db_rf_rd_addr          = i_wb_pkg.debug_pkg.rd_addr          ;
    assign db_rf_use_pc           = i_wb_pkg.debug_pkg.use_pc           ;
    assign db_rf_use_imm          = i_wb_pkg.debug_pkg.use_imm          ;
    assign db_rf_use_rs1          = i_wb_pkg.debug_pkg.use_rs1          ;
    assign db_rf_use_rs2          = i_wb_pkg.debug_pkg.use_rs2          ;
    assign db_rf_alu_en           = i_wb_pkg.debug_pkg.alu_en           ;
    assign db_rf_branch_en        = i_wb_pkg.debug_pkg.branch_en        ;
    assign db_rf_load_en          = i_wb_pkg.debug_pkg.load_en          ;
    assign db_rf_store_en         = i_wb_pkg.debug_pkg.store_en         ;
    assign db_rf_mul_en           = i_wb_pkg.debug_pkg.mul_en           ;
    assign db_rf_div_en           = i_wb_pkg.debug_pkg.div_en           ;
    assign db_rf_wren             = i_wb_pkg.debug_pkg.rd_wren          ;
    assign db_rf_valid            = i_wb_pkg.debug_pkg.valid            ;
    assign db_rf_predicted_valid  = i_wb_pkg.debug_pkg.predicted_valid  ;
    assign db_rf_predicted_count  = i_wb_pkg.debug_pkg.predicted_count  ;
    assign db_rf_predicted_ghr    = i_wb_pkg.debug_pkg.predicted_ghr    ;
    assign db_rf_predicted_target = i_wb_pkg.debug_pkg.predicted_target ;

`endif

endmodule
