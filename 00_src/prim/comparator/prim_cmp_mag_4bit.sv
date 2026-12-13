/*
 * Filename    : prim_cmp_mag_4bit.sv
 * Module Name : prim_cmp_mag_4bit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : 4-bit magnitude comparator, signed or unsigned, gate level.
 */

`include "global_defines.svh"

module prim_cmp_mag_4bit (
    input  logic [3:0] i_a         ,
    input  logic [3:0] i_b         ,
    input  logic       i_signed_en ,
    output logic       o_eq        ,
    output logic       o_gt        ,
    output logic       o_lt
);

logic [3:0] AB_eq ;

assign AB_eq[3] = ~(i_a[3] ^ i_b[3]) ;
assign AB_eq[2] = ~(i_a[2] ^ i_b[2]) ;
assign AB_eq[1] = ~(i_a[1] ^ i_b[1]) ;
assign AB_eq[0] = ~(i_a[0] ^ i_b[0]) ;

logic eq_u ;
logic gt_u ;
logic lt_u ;

assign lt_u = ~(eq_u | gt_u)                            ;
assign eq_u = AB_eq[3] & AB_eq[2] & AB_eq[1] & AB_eq[0] ;
assign gt_u = (i_a[3] & ~i_b[3]                                 ) |
              (i_a[2] & ~i_b[2] & AB_eq[3]                      ) |
              (i_a[1] & ~i_b[1] & AB_eq[3] & AB_eq[2]           ) |
              (i_a[0] & ~i_b[0] & AB_eq[3] & AB_eq[2] & AB_eq[1]) ;

logic A_pos_B_neg ;
logic A_neg_B_pos ;
logic same_sign   ;

assign A_pos_B_neg = ~i_a[3] &  i_b[3]   ;
assign A_neg_B_pos = i_a[3] & ~i_b[3]    ;
assign same_sign   = ~(i_a[3] ^  i_b[3]) ;

logic signed_larger    ;
logic signed_smaller   ;
logic unsigned_larger  ;
logic unsigned_smaller ;

assign unsigned_larger  = gt_u & ~i_signed_en                              ;
assign unsigned_smaller = lt_u & ~i_signed_en                              ;
assign signed_larger    = i_signed_en & (A_pos_B_neg | (same_sign & gt_u)) ;
assign signed_smaller   = i_signed_en & (A_neg_B_pos | (same_sign & lt_u)) ;

assign o_eq = eq_u                              ;
assign o_gt = unsigned_larger  | signed_larger  ;
assign o_lt = unsigned_smaller | signed_smaller ;

endmodule
