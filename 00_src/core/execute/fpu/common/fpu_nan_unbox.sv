/*
 * Filename    : fpu_nan_unbox.sv
 * Module Name : fpu_nan_unbox
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Narrows an FLEN wide register value into a single precision operand.
 */

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_nan_unbox
(
    input  logic [FLEN -1:0]  i_data    ,
    input  logic              i_en      ,
    output logic [31:0]       o_data
);

logic properly_boxed ;
logic canonicalise   ;

generate
    if (FLEN > 32) begin : g_unbox
        assign properly_boxed = (&i_data[FLEN -1:32])      ;
        assign canonicalise   = (i_en) & ~(properly_boxed) ;
    end
    else begin : g_no_unbox
        assign properly_boxed = 1'b1 ;
        assign canonicalise   = 1'b0 ;
    end
endgenerate

assign o_data = (canonicalise) ? F32_CANON_NAN : i_data[31:0] ;

endmodule
