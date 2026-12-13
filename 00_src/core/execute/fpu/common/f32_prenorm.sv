/*
 * Filename    : f32_prenorm.sv
 * Module Name : f32_prenorm
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Normalises a subnormal operand so the rest of a unit sees only.
 */

import fpu_pkg::*;

module f32_prenorm (
    input  logic [F32_MANT_W -1:0] i_mant    ,
    input  logic signed [9:0]      i_exp     ,
    output logic [F32_MANT_W -1:0] o_mant    ,
    output logic signed [9:0]      o_exp
);

logic [31:0] lz_in       ;
logic [4:0]  lz_count    ;
logic        lz_all_zero ;
logic [31:0] lz_shifted  ;

assign lz_in = ({i_mant, 8'h00}) ;

prim_leading_zero_counter_32bit u_lzc (
    .i_data      (lz_in       ),
    .o_nlz       (lz_count    ),
    .o_all_zero  (lz_all_zero )
);

prim_shifter_32bit u_shift (
    .i_data   (lz_in             ),
    .i_shamt  ({27'd0, lz_count} ),
    .i_mode   (2'b01             ),
    .o_data   (lz_shifted        )
);

assign o_mant = (lz_shifted[31:8])                  ;
assign o_exp  = (i_exp - $signed({5'd0, lz_count})) ;

endmodule
