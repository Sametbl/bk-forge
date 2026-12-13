/*
 * Filename    : f64_prenorm.sv
 * Module Name : f64_prenorm
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Normalises a subnormal binary64 operand so the rest of a unit sees.
 */

import fpu_pkg::*;

module f64_prenorm (
    input  logic [F64_MANT_W -1:0] i_mant    ,
    input  logic signed [12:0]     i_exp     ,
    output logic [F64_MANT_W -1:0] o_mant    ,
    output logic signed [12:0]     o_exp
);

logic [63:0] lz_in       ;
logic [6:0]  lz_count    ;
logic        lz_all_zero ;
logic [63:0] lz_shifted  ;

assign lz_in = ({i_mant, 11'h000}) ;

prim_leading_zero_counter #(
    .WIDTH  (64 )
) u_lzc (
    .i_data      (lz_in       ),
    .o_nlz       (lz_count    ),
    .o_all_zero  (lz_all_zero )
);

prim_shifter_64bit u_shift (
    .i_data   (lz_in             ),
    .i_shamt  ({57'd0, lz_count} ),
    .i_mode   (2'b01             ),
    .o_data   (lz_shifted        )
);

assign o_mant = (lz_shifted[63:11])                 ;
assign o_exp  = (i_exp - $signed({6'd0, lz_count})) ;

endmodule
