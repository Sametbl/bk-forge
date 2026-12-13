/*
 * Filename    : prim_leading_zero_counter_32bit.sv
 * Module Name : prim_leading_zero_counter_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Leading zero count of a 32-bit word (zeros above the first 1).
 */

`include "global_defines.svh"

module prim_leading_zero_counter_32bit (
    input  logic [31:0] i_data     ,
    output logic [4:0]  o_nlz      ,
    output logic        o_all_zero
);

logic [7:0] a  ;
logic [1:0] z0 ;
logic [1:0] z1 ;
logic [1:0] z2 ;
logic [1:0] z3 ;
logic [1:0] z4 ;
logic [1:0] z5 ;
logic [1:0] z6 ;
logic [1:0] z7 ;

nlc_4bit u_NLC_7 (.i_X(i_data[31:28]), .o_zero(z7), .o_all_zero(a[7]));
nlc_4bit u_NLC_6 (.i_X(i_data[27:24]), .o_zero(z6), .o_all_zero(a[6]));
nlc_4bit u_NLC_5 (.i_X(i_data[23:20]), .o_zero(z5), .o_all_zero(a[5]));
nlc_4bit u_NLC_4 (.i_X(i_data[19:16]), .o_zero(z4), .o_all_zero(a[4]));
nlc_4bit u_NLC_3 (.i_X(i_data[15:12]), .o_zero(z3), .o_all_zero(a[3]));
nlc_4bit u_NLC_2 (.i_X(i_data[11:8] ), .o_zero(z2), .o_all_zero(a[2]));
nlc_4bit u_NLC_1 (.i_X(i_data[7:4]  ), .o_zero(z1), .o_all_zero(a[1]));
nlc_4bit u_NLC_0 (.i_X(i_data[3:0]  ), .o_zero(z0), .o_all_zero(a[0]));

logic [4:0] NLZ      ;
logic       all_zero ;

bne u_Boundary_Nibble_Encoder (.i_a(a), .o_y(NLZ[4:2]), .o_all_zero(all_zero));

prim_mux_8x1 #(.WIDTH(1)) u_bit0_NLZ (
    .i_sel (NLZ[4:2] ),
    .i_0   (z7[0]    ),
    .i_1   (z6[0]    ),
    .i_2   (z5[0]    ),
    .i_3   (z4[0]    ),
    .i_4   (z3[0]    ),
    .i_5   (z2[0]    ),
    .i_6   (z1[0]    ),
    .i_7   (z0[0]    ),
    .o_mux (NLZ[0]   )
);

prim_mux_8x1 #(.WIDTH(1)) u_bit1_NLZ (
    .i_sel (NLZ[4:2] ),
    .i_0   (z7[1]    ),
    .i_1   (z6[1]    ),
    .i_2   (z5[1]    ),
    .i_3   (z4[1]    ),
    .i_4   (z3[1]    ),
    .i_5   (z2[1]    ),
    .i_6   (z1[1]    ),
    .i_7   (z0[1]    ),
    .o_mux (NLZ[1]   )
);

assign o_nlz      = NLZ      ;
assign o_all_zero = all_zero ;

endmodule
