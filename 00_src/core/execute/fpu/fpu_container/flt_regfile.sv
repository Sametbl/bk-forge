/*
 * Filename    : flt_regfile.sv
 * Module Name : flt_regfile
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Floating point register file, f0 ..
 */

`include "global_defines.svh"
import riscv_pkg::*;

module flt_regfile (

    input  logic              i_clk          ,
    input  logic              i_rstn         ,

    input  pipe_t             i_wb_pkg       ,

    input  logic [4:0]        i_rs1_addr     ,
    input  logic [4:0]        i_rs2_addr     ,
    input  logic [4:0]        i_rs3_addr     ,

    input  logic [4:0]        i_debug_addr   ,
    input  logic              i_debug_wren   ,
    input  logic [FLEN -1:0]  i_debug_wdata  ,
    output logic [FLEN -1:0]  o_debug_rdata  ,
    output logic [FLEN -1:0]  o_rs1_data     ,
    output logic [FLEN -1:0]  o_rs2_data     ,
    output logic [FLEN -1:0]  o_rs3_data
);

logic [FLEN -1:0] F [32] ;

logic [FLEN -1:0] rs1_data    ;
logic [FLEN -1:0] rs2_data    ;
logic [FLEN -1:0] rs3_data    ;
logic [FLEN -1:0] rd_data     ;
logic [4:0]       rd_addr     ;
logic             rd_wren     ;
logic             rd_is_float ;
logic             valid       ;
logic             write_valid ;

always_comb begin : signal_alias_and_rename
    rd_addr     = i_wb_pkg.rd_addr     ;
    rd_data     = i_wb_pkg.rd_data     ;
    rd_wren     = i_wb_pkg.rd_wren     ;
    rd_is_float = i_wb_pkg.rd_is_float ;
    valid       = i_wb_pkg.valid       ;
end

assign write_valid = (rd_wren) & (valid) & (rd_is_float) ;

always_ff @(posedge i_clk or negedge i_rstn) begin
    if      (!i_rstn     ) F               <= '{default: {FLEN{1'b0}}} ;
    else if (i_debug_wren) F[i_debug_addr] <= i_debug_wdata            ;
    else if (write_valid ) F[rd_addr]      <= rd_data                  ;
    else                   F               <= F                        ;
end

assign rs1_data      = F[i_rs1_addr]   ;
assign rs2_data      = F[i_rs2_addr]   ;
assign rs3_data      = F[i_rs3_addr]   ;
assign o_debug_rdata = F[i_debug_addr] ;

assign o_rs1_data = rs1_data ;
assign o_rs2_data = rs2_data ;
assign o_rs3_data = rs3_data ;

`ifdef SIM
a_debug_write_exclusive: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_debug_wren |-> !write_valid)
  else $error("flt_regfile: Debug and normal writeback wrote the register file together");
`endif

`ifdef SIM

    logic [FLEN -1:0] F0,  F8,  F16, F24 ;
    logic [FLEN -1:0] F1,  F9,  F17, F25 ;
    logic [FLEN -1:0] F2,  F10, F18, F26 ;
    logic [FLEN -1:0] F3,  F11, F19, F27 ;
    logic [FLEN -1:0] F4,  F12, F20, F28 ;
    logic [FLEN -1:0] F5,  F13, F21, F29 ;
    logic [FLEN -1:0] F6,  F14, F22, F30 ;
    logic [FLEN -1:0] F7,  F15, F23, F31 ;

    always_comb begin
        F0 = F[0];  F8  = F[8];  F16 = F[16];  F24 = F[24]  ;
        F1 = F[1];  F9  = F[9];  F17 = F[17];  F25 = F[25]  ;
        F2 = F[2];  F10 = F[10];  F18 = F[18];  F26 = F[26] ;
        F3 = F[3];  F11 = F[11];  F19 = F[19];  F27 = F[27] ;
        F4 = F[4];  F12 = F[12];  F20 = F[20];  F28 = F[28] ;
        F5 = F[5];  F13 = F[13];  F21 = F[21];  F29 = F[29] ;
        F6 = F[6];  F14 = F[14];  F22 = F[22];  F30 = F[30] ;
        F7 = F[7];  F15 = F[15];  F23 = F[23];  F31 = F[31] ;
    end
`endif

endmodule
