/*
 * Filename    : prim_register_byte_en.sv
 * Module Name : prim_register_byte_en
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register with one write enable per byte lane, for registers written through a byte mask.
 */

`include "global_defines.svh"

module prim_register_byte_en #(
    parameter int                      NUM_BYTE  = 4                    ,
    parameter logic [NUM_BYTE *8 -1:0] RESET_VAL = {(NUM_BYTE*8){1'b0}}
)(
    input  logic                    i_clk     ,
    input  logic                    i_rstn    ,
    input  logic [NUM_BYTE -1:0]    i_byte_en ,
    input  logic [NUM_BYTE *8 -1:0] i_d       ,
    output logic [NUM_BYTE *8 -1:0] o_q
);

genvar b ;
generate
    for (b = 0; b < NUM_BYTE; b++) begin : gen_byte_lane
        localparam logic [7:0] LANE_RESET_VAL = RESET_VAL[b *8 +: 8] ;

        prim_register #(.WIDTH(8), .RESET_VAL(LANE_RESET_VAL)) u_lane_reg (
            .i_clk  (i_clk           ),
            .i_rstn (i_rstn          ),
            .i_en   (i_byte_en[b]    ),
            .i_d    (i_d [b *8 +: 8] ),
            .o_q    (o_q [b *8 +: 8] )
        );
    end
endgenerate

endmodule
