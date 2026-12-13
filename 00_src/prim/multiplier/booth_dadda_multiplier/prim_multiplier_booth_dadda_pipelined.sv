/*
 * Filename    : prim_multiplier_booth_dadda_pipelined.sv
 * Module Name : prim_multiplier_booth_dadda_pipelined
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Radix-4 Booth-Dadda multiplier of any width, three register stages, one result per cycle.
 */

`include "global_defines.svh"

module prim_multiplier_booth_dadda_pipelined #(
    parameter int DATA_WIDTH = 32
)(

    input  logic                      i_clk      ,
    input  logic                      i_rstn     ,
    input  logic                      i_flush    ,

    input  logic                      i_valid    ,
    input  logic                      i_signed_a ,
    input  logic                      i_signed_b ,
    input  logic [DATA_WIDTH-1:0]     i_a        ,
    input  logic [DATA_WIDTH-1:0]     i_b        ,
    output logic                      o_ready    ,

    output logic                      o_done     ,
    output logic [(2*DATA_WIDTH)-1:0] o_product
);

localparam int TREE_WIDTH = 2 * DATA_WIDTH       ;
localparam int GROUP_NUM  = (DATA_WIDTH + 2) / 2 ;

logic accept          ;
logic operand_valid_q ;
logic partial_valid_q ;

assign accept = i_valid & o_ready ;

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_valid_register
    if      (!i_rstn ) operand_valid_q <= 1'b0   ;
    else if (i_flush ) operand_valid_q <= 1'b0   ;
    else               operand_valid_q <= accept ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : partial_valid_register
    if      (!i_rstn ) partial_valid_q <= 1'b0            ;
    else if (i_flush ) partial_valid_q <= 1'b0            ;
    else               partial_valid_q <= operand_valid_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn ) o_done <= 1'b0            ;
    else if (i_flush ) o_done <= 1'b0            ;
    else               o_done <= partial_valid_q ;
end

logic                  signed_a_q  ;
logic                  signed_b_q  ;
logic [DATA_WIDTH-1:0] operand_a_q ;
logic [DATA_WIDTH-1:0] operand_b_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_a_register
    if      (!i_rstn) operand_a_q <= {DATA_WIDTH{1'b0}} ;
    else if (accept ) operand_a_q <= i_a                ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_b_register
    if      (!i_rstn) operand_b_q <= {DATA_WIDTH{1'b0}} ;
    else if (accept ) operand_b_q <= i_b                ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : signed_a_register
    if      (!i_rstn) signed_a_q <= 1'b0       ;
    else if (accept ) signed_a_q <= i_signed_a ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : signed_b_register
    if      (!i_rstn) signed_b_q <= 1'b0       ;
    else if (accept ) signed_b_q <= i_signed_b ;
end

logic [(2*DATA_WIDTH)-1:0] product_result ;

logic [(TREE_WIDTH*GROUP_NUM)-1:0] partial_product_d ;
logic [(TREE_WIDTH*GROUP_NUM)-1:0] partial_product_q ;

prim_booth_radix4_partial_products #(
    .DATA_WIDTH (DATA_WIDTH ),
    .TREE_WIDTH (TREE_WIDTH ),
    .GROUP_NUM  (GROUP_NUM  )
) u_booth_partial_products (
    .i_signed_a        (signed_a_q        ),
    .i_signed_b        (signed_b_q        ),
    .i_a               (operand_a_q       ),
    .i_b               (operand_b_q       ),
    .o_partial_product (partial_product_d )
);

always_ff @(posedge i_clk) begin : partial_product_register
    if (operand_valid_q) partial_product_q <= partial_product_d ;
end

logic [TREE_WIDTH-1:0] dadda_row_a ;
logic [TREE_WIDTH-1:0] dadda_row_b ;

prim_dadda_reduction_tree #(
    .WIDTH       (TREE_WIDTH ),
    .OPERAND_NUM (GROUP_NUM  )
) u_dadda_reduction_tree (
    .i_operands (partial_product_q ),
    .o_row_a    (dadda_row_a       ),
    .o_row_b    (dadda_row_b       )
);

assign product_result = dadda_row_a + dadda_row_b ;

always_ff @(posedge i_clk, negedge i_rstn) begin : product_register
    if      (!i_rstn        ) o_product <= '0             ;
    else if (partial_valid_q) o_product <= product_result ;
end

assign o_ready = ~i_flush ;

endmodule
