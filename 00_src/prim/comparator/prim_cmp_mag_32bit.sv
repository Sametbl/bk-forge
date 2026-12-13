/*
 * Filename    : prim_cmp_mag_32bit.sv
 * Module Name : prim_cmp_mag_32bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 32-bit magnitude comparator, signed or unsigned, built from 4-bit comparators.
 */

`include "global_defines.svh"

module prim_cmp_mag_32bit (
    input  logic [31:0] i_a         ,
    input  logic [31:0] i_b         ,
    input  logic        i_signed_en ,
    output logic        o_eq        ,
    output logic        o_gt        ,
    output logic        o_lt
);

logic A_pos_B_neg ;
logic A_neg_B_pos ;
logic same_sign   ;

assign A_pos_B_neg = ~i_a[31] &  i_b[31]   ;
assign A_neg_B_pos = i_a[31] & ~i_b[31]    ;
assign same_sign   = ~(i_a[31] ^  i_b[31]) ;

logic [7:0] eq_4 ;
logic [7:0] la_4 ;
logic [7:0] sm_4 ;

prim_cmp_mag_4bit u_Cmp_7 (.i_a(i_a[31:28]), .i_b(i_b[31:28]), .i_signed_en(1'b0), .o_eq(eq_4[7]), .o_gt(la_4[7]), .o_lt(sm_4[7]));
prim_cmp_mag_4bit u_Cmp_6 (.i_a(i_a[27:24]), .i_b(i_b[27:24]), .i_signed_en(1'b0), .o_eq(eq_4[6]), .o_gt(la_4[6]), .o_lt(sm_4[6]));
prim_cmp_mag_4bit u_Cmp_5 (.i_a(i_a[23:20]), .i_b(i_b[23:20]), .i_signed_en(1'b0), .o_eq(eq_4[5]), .o_gt(la_4[5]), .o_lt(sm_4[5]));
prim_cmp_mag_4bit u_Cmp_4 (.i_a(i_a[19:16]), .i_b(i_b[19:16]), .i_signed_en(1'b0), .o_eq(eq_4[4]), .o_gt(la_4[4]), .o_lt(sm_4[4]));
prim_cmp_mag_4bit u_Cmp_3 (.i_a(i_a[15:12]), .i_b(i_b[15:12]), .i_signed_en(1'b0), .o_eq(eq_4[3]), .o_gt(la_4[3]), .o_lt(sm_4[3]));
prim_cmp_mag_4bit u_Cmp_2 (.i_a(i_a[11:8] ), .i_b(i_b[11:8] ), .i_signed_en(1'b0), .o_eq(eq_4[2]), .o_gt(la_4[2]), .o_lt(sm_4[2]));
prim_cmp_mag_4bit u_Cmp_1 (.i_a(i_a[7:4]  ), .i_b(i_b[7:4]  ), .i_signed_en(1'b0), .o_eq(eq_4[1]), .o_gt(la_4[1]), .o_lt(sm_4[1]));
prim_cmp_mag_4bit u_Cmp_0 (.i_a(i_a[3:0]  ), .i_b(i_b[3:0]  ), .i_signed_en(1'b0), .o_eq(eq_4[0]), .o_gt(la_4[0]), .o_lt(sm_4[0]));

logic [3:0] eq_8 ;
logic [3:0] la_8 ;
logic [3:0] sm_8 ;

assign eq_8[3] = eq_4[7] & eq_4[6]             ;
assign eq_8[2] = eq_4[5] & eq_4[4]             ;
assign eq_8[1] = eq_4[3] & eq_4[2]             ;
assign eq_8[0] = eq_4[1] & eq_4[0]             ;
assign la_8[3] = la_4[7] | (eq_4[7] & la_4[6]) ;
assign la_8[2] = la_4[5] | (eq_4[5] & la_4[4]) ;
assign la_8[1] = la_4[3] | (eq_4[3] & la_4[2]) ;
assign la_8[0] = la_4[1] | (eq_4[1] & la_4[0]) ;
assign sm_8[3] = sm_4[7] | (eq_4[7] & sm_4[6]) ;
assign sm_8[2] = sm_4[5] | (eq_4[5] & sm_4[4]) ;
assign sm_8[1] = sm_4[3] | (eq_4[3] & sm_4[2]) ;
assign sm_8[0] = sm_4[1] | (eq_4[1] & sm_4[0]) ;

logic [1:0] eq_16 ;
logic [1:0] la_16 ;
logic [1:0] sm_16 ;

assign eq_16[1] = eq_8[3] & eq_8[2]             ;
assign eq_16[0] = eq_8[1] & eq_8[0]             ;
assign la_16[1] = la_8[3] | (eq_8[3] & la_8[2]) ;
assign la_16[0] = la_8[1] | (eq_8[1] & la_8[0]) ;
assign sm_16[1] = sm_8[3] | (eq_8[3] & sm_8[2]) ;
assign sm_16[0] = sm_8[1] | (eq_8[1] & sm_8[0]) ;

logic eq_32 ;
logic la_32 ;
logic sm_32 ;

assign eq_32 = eq_16[1] & eq_16[0]              ;
assign la_32 = la_16[1] | (eq_16[1] & la_16[0]) ;
assign sm_32 = sm_16[1] | (eq_16[1] & sm_16[0]) ;

logic signed_larger    ;
logic signed_smaller   ;
logic unsigned_larger  ;
logic unsigned_smaller ;

assign unsigned_larger  = la_32 & ~i_signed_en                              ;
assign unsigned_smaller = sm_32 & ~i_signed_en                              ;
assign signed_larger    = i_signed_en & (A_pos_B_neg | (same_sign & la_32)) ;
assign signed_smaller   = i_signed_en & (A_neg_B_pos | (same_sign & sm_32)) ;

assign o_eq = eq_32                             ;
assign o_gt = unsigned_larger  | signed_larger  ;
assign o_lt = unsigned_smaller | signed_smaller ;

endmodule
