/*
 * Filename    : forwarding_cell.sv
 * Module Name : forwarding_cell
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Perform forwarding check from a forwarding source.
 */

module forwarding_cell(
    input  logic [4:0]   i_rs1     ,
    input  logic [4:0]   i_rs2     ,
    input  logic [4:0]   i_rd      ,
    input  logic         i_vld     ,
    output logic         o_hit1    ,
    output logic         o_hit2
);

logic rs1_matched ;
logic rs2_matched ;
logic rd_addr_R0  ;

assign rd_addr_R0  = (i_rd == 5'b00000  )                    ;
assign rs1_matched = (i_rd == i_rs1     )                    ;
assign rs2_matched = (i_rd == i_rs2     )                    ;
assign o_hit1      = (rs1_matched) & (i_vld) & ~(rd_addr_R0) ;
assign o_hit2      = (rs2_matched) & (i_vld) & ~(rd_addr_R0) ;

endmodule
