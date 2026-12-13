/*
 * Filename    : prim_decoder_6to64.sv
 * Module Name : prim_decoder_6to64
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 6-bit binary to 64-bit one-hot decoder, from two 5-to-32 decoders.
 */

`include "global_defines.svh"

module prim_decoder_6to64 (
    input  logic [5:0]  i_bin ,
    output logic [63:0] o_dec
);

logic [31:0] lower_32 ;
logic [31:0] upper_32 ;

prim_decoder_5to32 u_Lower_dec (
    .i_bin (i_bin[4:0] ),
    .o_dec (lower_32   )
);

prim_decoder_5to32 u_Higher_dec (
    .i_bin (i_bin[4:0] ),
    .o_dec (upper_32   )
);

prim_mux_2x1 #(.WIDTH(64)) u_mux_select_dec (
    .i_sel (i_bin[5]          ),
    .i_0   ({32'b0, lower_32} ),
    .i_1   ({upper_32, 32'b0} ),
    .o_mux (o_dec             )
);

endmodule
