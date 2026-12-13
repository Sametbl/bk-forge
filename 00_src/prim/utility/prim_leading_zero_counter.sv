/*
 * Filename    : prim_leading_zero_counter.sv
 * Module Name : prim_leading_zero_counter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Leading zero counter of any width, built from 32-bit leading zero counters.
 */

module prim_leading_zero_counter #(
    parameter int WIDTH   = 78                ,
    parameter int COUNT_W = $clog2(WIDTH + 1)
)(
    input  logic [WIDTH -1:0]   i_data     ,
    output logic [COUNT_W -1:0] o_nlz      ,
    output logic                o_all_zero
);

localparam int GROUPS = (WIDTH + 31) / 32       ;
localparam int PAD_W  = GROUPS * 32 - WIDTH     ;
localparam int ACC_W  = $clog2(GROUPS * 32 + 1) ;

logic [GROUPS *32 -1:0] padded ;

generate
    if (PAD_W > 0) begin : gen_pad
        assign padded = ({i_data, {PAD_W{1'b0}}}) ;
    end
    else begin : gen_no_pad
        assign padded = (i_data) ;
    end
endgenerate

logic [GROUPS -1:0] grp_zero                ;
logic [4:0]         grp_nlz   [0:GROUPS -1] ;

genvar g ;
generate
    for (g = 0; g < GROUPS; g++) begin : gen_group
        prim_leading_zero_counter_32bit u_lzc (
            .i_data     (padded[GROUPS *32 -32 *g -1 -: 32] ),
            .o_nlz      (grp_nlz[g]                         ),
            .o_all_zero (grp_zero[g]                        )
        );
    end
endgenerate

logic [ACC_W -1:0] acc [0:GROUPS] ;

logic              all_zero       ;

assign acc[GROUPS] = (ACC_W'(0)) ;

genvar a ;
generate
    for (a = 0; a < GROUPS; a++) begin : gen_accumulate
        assign acc[a] = (grp_zero[a]) ? (acc[a +1] + ACC_W'(32)) : ({{(ACC_W-5){1'b0}}, grp_nlz[a]}) ;
    end
endgenerate

assign all_zero = (&grp_zero) ;

assign o_nlz      = (all_zero) ? COUNT_W'(WIDTH) : acc[0][COUNT_W -1:0] ;
assign o_all_zero = (all_zero)                                          ;

endmodule
