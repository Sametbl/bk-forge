/*
 * Filename    : prim_register_clr.sv
 * Module Name : prim_register_clr
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Register with enable and synchronous clear. Clear wins.
 */

`include "global_defines.svh"

module prim_register_clr #(
    parameter int                 WIDTH     = 32              ,
    parameter logic [WIDTH -1 :0] RESET_VAL = {(WIDTH){1'b0}}
)(
    input  logic                i_clk   ,
    input  logic                i_rstn  ,
    input  logic                i_clear ,
    input  logic                i_en    ,
    input  logic [WIDTH -1 : 0] i_d     ,
    output logic [WIDTH -1 : 0] o_q
);

logic [WIDTH -1: 0] write_data ;

prim_mux_2x1 #(.WIDTH(WIDTH)) u_Clear_mux (
    .i_sel (i_clear         ),
    .i_0   (i_d             ),
    .i_1   ({(WIDTH){1'b0}} ),
    .o_mux (write_data      )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : data_register
    if      (!i_rstn        ) o_q <= RESET_VAL  ;
    else if (i_en | i_clear ) o_q <= write_data ;
end

endmodule
