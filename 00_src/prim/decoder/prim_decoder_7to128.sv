/*
 * Filename    : prim_decoder_7to128.sv
 * Module Name : prim_decoder_7to128
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 7-bit binary to 128-bit one-hot decoder, from two 6-to-64 decoders.
 */

`include "global_defines.svh"

module prim_decoder_7to128 (
    input  logic [6:0]   i_bin ,
    output logic [127:0] o_dec
);

logic [63:0] lower_64 ;
logic [63:0] upper_64 ;

prim_decoder_6to64 u_Lower_dec (
    .i_bin (i_bin[5:0] ),
    .o_dec (lower_64   )
);

prim_decoder_6to64 u_Higher_dec (
    .i_bin (i_bin[5:0] ),
    .o_dec (upper_64   )
);

prim_mux_2x1 #(.WIDTH(128)) u_mux_select_dec (
    .i_sel (i_bin[6]          ),
    .i_0   ({64'b0, lower_64} ),
    .i_1   ({upper_64, 64'b0} ),
    .o_mux (o_dec             )
);

endmodule
