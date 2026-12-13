/*
 * Filename    : fpu_forwarding_cell.sv
 * Module Name : fpu_forwarding_cell
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Perform forwarding check from one float forwarding source.
 */

module fpu_forwarding_cell(
    input  logic [4:0]   i_rs1     ,
    input  logic [4:0]   i_rs2     ,
    input  logic [4:0]   i_rs3     ,
    input  logic [4:0]   i_rd      ,
    input  logic         i_vld     ,
    output logic         o_hit1    ,
    output logic         o_hit2    ,
    output logic         o_hit3
);

logic rs1_matched ;
logic rs2_matched ;
logic rs3_matched ;

assign rs1_matched = (i_rd == i_rs1) ;
assign rs2_matched = (i_rd == i_rs2) ;
assign rs3_matched = (i_rd == i_rs3) ;

assign o_hit1 = (rs1_matched) & (i_vld) ;
assign o_hit2 = (rs2_matched) & (i_vld) ;
assign o_hit3 = (rs3_matched) & (i_vld) ;

endmodule
