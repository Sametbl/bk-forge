/*
 * Filename    : prim_decoder_4to16.sv
 * Module Name : prim_decoder_4to16
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 4-bit binary to 16-bit one-hot decoder, gate level.
 */

`include "global_defines.svh"

module prim_decoder_4to16 (
    input  logic [3:0]  i_bin ,
    output logic [15:0] o_dec
);

assign o_dec[0]  = ~i_bin[3] & ~i_bin[2] & ~i_bin[1] & ~i_bin[0] ;
assign o_dec[1]  = ~i_bin[3] & ~i_bin[2] & ~i_bin[1] &  i_bin[0] ;
assign o_dec[2]  = ~i_bin[3] & ~i_bin[2] &  i_bin[1] & ~i_bin[0] ;
assign o_dec[3]  = ~i_bin[3] & ~i_bin[2] &  i_bin[1] &  i_bin[0] ;
assign o_dec[4]  = ~i_bin[3] &  i_bin[2] & ~i_bin[1] & ~i_bin[0] ;
assign o_dec[5]  = ~i_bin[3] &  i_bin[2] & ~i_bin[1] &  i_bin[0] ;
assign o_dec[6]  = ~i_bin[3] &  i_bin[2] &  i_bin[1] & ~i_bin[0] ;
assign o_dec[7]  = ~i_bin[3] &  i_bin[2] &  i_bin[1] &  i_bin[0] ;
assign o_dec[8]  = i_bin[3] & ~i_bin[2] & ~i_bin[1] & ~i_bin[0]  ;
assign o_dec[9]  = i_bin[3] & ~i_bin[2] & ~i_bin[1] &  i_bin[0]  ;
assign o_dec[10] = i_bin[3] & ~i_bin[2] &  i_bin[1] & ~i_bin[0]  ;
assign o_dec[11] = i_bin[3] & ~i_bin[2] &  i_bin[1] &  i_bin[0]  ;
assign o_dec[12] = i_bin[3] &  i_bin[2] & ~i_bin[1] & ~i_bin[0]  ;
assign o_dec[13] = i_bin[3] &  i_bin[2] & ~i_bin[1] &  i_bin[0]  ;
assign o_dec[14] = i_bin[3] &  i_bin[2] &  i_bin[1] & ~i_bin[0]  ;
assign o_dec[15] = i_bin[3] &  i_bin[2] &  i_bin[1] &  i_bin[0]  ;

endmodule
