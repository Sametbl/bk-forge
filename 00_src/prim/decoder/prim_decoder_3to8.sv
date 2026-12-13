/*
 * Filename    : prim_decoder_3to8.sv
 * Module Name : prim_decoder_3to8
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 3-bit binary to 8-bit one-hot decoder, gate level.
 */

`include "global_defines.svh"

module prim_decoder_3to8 (
    input  logic [2:0] i_bin ,
    output logic [7:0] o_dec
);

assign o_dec[0] = ~i_bin[2] & ~i_bin[1] & ~i_bin[0] ;
assign o_dec[1] = ~i_bin[2] & ~i_bin[1] &  i_bin[0] ;
assign o_dec[2] = ~i_bin[2] &  i_bin[1] & ~i_bin[0] ;
assign o_dec[3] = ~i_bin[2] &  i_bin[1] &  i_bin[0] ;
assign o_dec[4] = i_bin[2] & ~i_bin[1] & ~i_bin[0]  ;
assign o_dec[5] = i_bin[2] & ~i_bin[1] &  i_bin[0]  ;
assign o_dec[6] = i_bin[2] &  i_bin[1] & ~i_bin[0]  ;
assign o_dec[7] = i_bin[2] &  i_bin[1] &  i_bin[0]  ;

endmodule
