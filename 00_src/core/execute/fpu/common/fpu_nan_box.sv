/*
 * Filename    : fpu_nan_box.sv
 * Module Name : fpu_nan_box
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Widens a single precision result into a NaN BOXED FLEN wide value.
 */

import riscv_pkg::*;

module fpu_nan_box (
    input  logic [31:0]       i_data    ,
    input  logic              i_en      ,
    output logic [FLEN -1:0]  o_data
);

logic [FLEN -1:0] boxed_data ;
logic [FLEN -1:0] plain_data ;

generate
    if (FLEN > 32) begin : g_box
        assign boxed_data = {{(FLEN-32){1'b1}}, i_data} ;
        assign plain_data = {{(FLEN-32){1'b0}}, i_data} ;
    end
    else begin : g_no_box
        assign boxed_data = i_data ;
        assign plain_data = i_data ;
    end
endgenerate

assign o_data = (i_en) ? boxed_data : plain_data ;

endmodule
