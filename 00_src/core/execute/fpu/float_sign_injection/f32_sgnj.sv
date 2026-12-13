/*
 * Filename    : f32_sgnj.sv
 * Module Name : f32_sgnj
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Sign injection, FSGNJ.S, FSGNJN.S and FSGNJX.S.
 */

import fpu_pkg::*;

module f32_sgnj (
    input  logic [F32_W -1:0]      i_a       ,
    input  logic [F32_W -1:0]      i_b       ,
    input  logic [1:0]             i_op      ,
    output logic [F32_W -1:0]      o_result  ,
    output logic [FFLAG_W -1:0]    o_flags
);

logic                              sign_a    ;
logic                              sign_b    ;
logic                              sign_res  ;
logic [F32_FRAC_W +F32_EXP_W -1:0] magnitude ;

assign sign_a = (i_a[F32_W -1]) ;
assign sign_b = (i_b[F32_W -1]) ;

always_comb begin : sign_select
    case (i_op)
        SGNJ_J  : sign_res = ( sign_b         ) ;
        SGNJ_N  : sign_res = (~sign_b         ) ;
        SGNJ_X  : sign_res = ( sign_a ^ sign_b) ;
        default : sign_res = ( sign_b         ) ;
    endcase
end

assign magnitude = (i_a[F32_W -2:0]) ;

assign o_result          = ({sign_res, magnitude}) ;
assign o_flags[FFLAG_NV] = (1'b0)                  ;
assign o_flags[FFLAG_DZ] = (1'b0)                  ;
assign o_flags[FFLAG_OF] = (1'b0)                  ;
assign o_flags[FFLAG_UF] = (1'b0)                  ;
assign o_flags[FFLAG_NX] = (1'b0)                  ;

endmodule
