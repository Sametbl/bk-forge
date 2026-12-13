/*
 * Filename    : f32_round_inc.sv
 * Module Name : f32_round_inc
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The rounding decision: given the tail, does the magnitude get +1?
 */

import fpu_pkg::*;

module f32_round_inc (
    input  logic [2:0]   i_rm      ,
    input  logic         i_sign    ,
    input  logic         i_lsb     ,
    input  logic         i_g       ,
    input  logic         i_r       ,
    input  logic         i_s       ,
    output logic         o_inc
);

logic tail_nonzero ;
logic any_nonzero  ;

assign tail_nonzero = (i_r | i_s              ) ;
assign any_nonzero  = (i_g | i_r | i_s        ) ;

always_comb begin : rounding_decision
    case (i_rm)
        FRM_RNE : o_inc = ( i_g & (i_lsb | tail_nonzero)) ;
        FRM_RTZ : o_inc = ( 1'b0                        ) ;
        FRM_RDN : o_inc = ( i_sign & any_nonzero        ) ;
        FRM_RUP : o_inc = (~i_sign & any_nonzero        ) ;
        FRM_RMM : o_inc = ( i_g                         ) ;
        default : o_inc = ( 1'b0                        ) ;
    endcase
end

endmodule
