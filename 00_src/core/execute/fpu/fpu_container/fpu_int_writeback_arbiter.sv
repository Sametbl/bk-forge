/*
 * Filename    : fpu_int_writeback_arbiter.sv
 * Module Name : fpu_int_writeback_arbiter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Picks which logic lane presents the container's INTEGER result.
 */

module fpu_int_writeback_arbiter (
    input  logic    i_logic_valid       ,
    input  logic    i_wb_ack            ,
    output logic    o_ack_logic         ,
    output logic    o_int_valid
);

assign o_int_valid = (i_logic_valid)            ;
assign o_ack_logic = (i_logic_valid) & (i_wb_ack) ;

endmodule
