/*
 * Filename    : prim_shifter_64bit.sv
 * Module Name : prim_shifter_64bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 64-bit shifter: logical right, logical left or arithmetic right by i_shamt.
 */

`include "global_defines.svh"

module prim_shifter_64bit (
    input  logic [63:0] i_data  ,
    input  logic [63:0] i_shamt ,
    input  logic [1:0]  i_mode  ,
    output logic [63:0] o_data
);

logic left_logic_mode  ;
logic right_arith_mode ;
logic reserved_mode    ;
logic shift_in_bit     ;
logic out_of_range     ;

assign left_logic_mode  = ~i_mode[1] &  i_mode[0]          ;
assign right_arith_mode = i_mode[1] & ~i_mode[0]           ;
assign reserved_mode    = i_mode[1] &  i_mode[0]           ;
assign shift_in_bit     = right_arith_mode & i_data[31]    ;
assign out_of_range     = |(i_shamt[63:6]) | reserved_mode ;

logic [63:0] reversed_in ;
logic [63:0] bin_in      ;

reverse_64bit u_reverse_in (.i_data(i_data), .o_data(reversed_in));

prim_mux_2x1 #(.WIDTH(64)) u_mux_rev_in (
    .i_sel (left_logic_mode ),
    .i_0   (i_data          ),
    .i_1   (reversed_in     ),
    .o_mux (bin_in          )
);

logic [63:0] shift_R1  ;
logic [63:0] shift_R2  ;
logic [63:0] shift_R4  ;
logic [63:0] shift_R8  ;
logic [63:0] shift_R16 ;
logic [63:0] shift_R32 ;
logic [63:0] mux_R1    ;
logic [63:0] mux_R2    ;
logic [63:0] mux_R4    ;
logic [63:0] mux_R8    ;
logic [63:0] mux_R16   ;
logic [63:0] mux_R32   ;

right_shift1_64bit  u_shift_1  (.i_data(bin_in ), .i_bit_in(shift_in_bit), .o_data(shift_R1 ));
right_shift2_64bit  u_shift_2  (.i_data(mux_R1 ), .i_bit_in(shift_in_bit), .o_data(shift_R2 ));
right_shift4_64bit  u_shift_4  (.i_data(mux_R2 ), .i_bit_in(shift_in_bit), .o_data(shift_R4 ));
right_shift8_64bit  u_shift_8  (.i_data(mux_R4 ), .i_bit_in(shift_in_bit), .o_data(shift_R8 ));
right_shift16_64bit u_shift_16 (.i_data(mux_R8 ), .i_bit_in(shift_in_bit), .o_data(shift_R16));
right_shift32_64bit u_shift_32 (.i_data(mux_R16), .i_bit_in(shift_in_bit), .o_data(shift_R32));

prim_mux_2x1 #(.WIDTH(64)) u_mux_1  (.i_sel(i_shamt[0]), .i_0(bin_in ), .i_1(shift_R1 ), .o_mux(mux_R1 ));
prim_mux_2x1 #(.WIDTH(64)) u_mux_2  (.i_sel(i_shamt[1]), .i_0(mux_R1 ), .i_1(shift_R2 ), .o_mux(mux_R2 ));
prim_mux_2x1 #(.WIDTH(64)) u_mux_4  (.i_sel(i_shamt[2]), .i_0(mux_R2 ), .i_1(shift_R4 ), .o_mux(mux_R4 ));
prim_mux_2x1 #(.WIDTH(64)) u_mux_8  (.i_sel(i_shamt[3]), .i_0(mux_R4 ), .i_1(shift_R8 ), .o_mux(mux_R8 ));
prim_mux_2x1 #(.WIDTH(64)) u_mux_16 (.i_sel(i_shamt[4]), .i_0(mux_R8 ), .i_1(shift_R16), .o_mux(mux_R16));
prim_mux_2x1 #(.WIDTH(64)) u_mux_32 (.i_sel(i_shamt[5]), .i_0(mux_R16), .i_1(shift_R32), .o_mux(mux_R32));

logic [63:0] reversed_out ;
logic [1:0]  mux_out_sel  ;

assign mux_out_sel[0] = left_logic_mode ;
assign mux_out_sel[1] = out_of_range    ;

reverse_64bit u_reverse_out (.i_data(mux_R32), .o_data(reversed_out));

prim_mux_4x1 #(.WIDTH(64)) u_mux_out (
    .i_sel (mux_out_sel  ),
    .i_0   (mux_R32      ),
    .i_1   (reversed_out ),
    .i_2   ({64{1'b0}}   ),
    .i_3   ({64{1'b0}}   ),
    .o_mux (o_data       )
);

endmodule
