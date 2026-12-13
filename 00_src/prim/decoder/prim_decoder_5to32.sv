/*
 * Filename    : prim_decoder_5to32.sv
 * Module Name : prim_decoder_5to32
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 5-bit binary to 32-bit one-hot decoder, from two 4-to-16 decoders.
 */

`include "global_defines.svh"

module prim_decoder_5to32 (
    input  logic [4:0]  i_bin ,
    output logic [31:0] o_dec
);

logic [15:0] lower_16 ;
logic [15:0] upper_16 ;

prim_decoder_4to16 u_Lower_dec (
    .i_bin (i_bin[3:0] ),
    .o_dec (lower_16   )
);

prim_decoder_4to16 u_Higher_dec (
    .i_bin (i_bin[3:0] ),
    .o_dec (upper_16   )
);

prim_mux_2x1 #(.WIDTH(32)) u_mux_select_dec (
    .i_sel (i_bin[4]          ),
    .i_0   ({16'b0, lower_16} ),
    .i_1   ({upper_16, 16'b0} ),
    .o_mux (o_dec             )
);

endmodule
