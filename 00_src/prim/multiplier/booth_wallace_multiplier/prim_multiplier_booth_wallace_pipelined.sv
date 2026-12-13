/*
 * Filename    : prim_multiplier_booth_wallace_pipelined.sv
 * Module Name : prim_multiplier_booth_wallace_pipelined
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Radix-4 Booth-Wallace multiplier of any width, pipelined, one result per cycle.
 */

module prim_multiplier_booth_wallace_pipelined #(
    parameter int DATA_WIDTH        = 32 ,
    parameter int PIPELINE_INTERVAL = 0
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
logic wallace_valid   ;

assign accept = i_valid & o_ready ;

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_valid_register
    if      (!i_rstn) operand_valid_q <= 1'b0   ;
    else if (i_flush) operand_valid_q <= 1'b0   ;
    else              operand_valid_q <= accept ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : partial_valid_register
    if      (!i_rstn) partial_valid_q <= 1'b0            ;
    else if (i_flush) partial_valid_q <= 1'b0            ;
    else              partial_valid_q <= operand_valid_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn) o_done <= 1'b0          ;
    else if (i_flush) o_done <= 1'b0          ;
    else              o_done <= wallace_valid ;
end

logic                  signed_a_q  ;
logic                  signed_b_q  ;
logic [DATA_WIDTH-1:0] operand_a_q ;
logic [DATA_WIDTH-1:0] operand_b_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_a_register
    if      (!i_rstn) operand_a_q <= '0  ;
    else if (accept ) operand_a_q <= i_a ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : operand_b_register
    if      (!i_rstn) operand_b_q <= '0  ;
    else if (accept ) operand_b_q <= i_b ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : signed_a_register
    if      (!i_rstn) signed_a_q <= 1'b0       ;
    else if (accept ) signed_a_q <= i_signed_a ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : signed_b_register
    if      (!i_rstn) signed_b_q <= 1'b0       ;
    else if (accept ) signed_b_q <= i_signed_b ;
end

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

logic [TREE_WIDTH-1:0] wallace_row_a      ;
logic [TREE_WIDTH-1:0] wallace_row_b      ;
logic [TREE_WIDTH-1:0] product_result     ;
logic                  unused_final_carry ;

prim_wallace_reduction_tree_pipelined #(
    .WIDTH             (TREE_WIDTH        ),
    .OPERAND_NUM       (GROUP_NUM         ),
    .PIPELINE_INTERVAL (PIPELINE_INTERVAL ),
    .REDUCTION_LEVEL   (0                 )
) u_wallace_reduction_tree (
    .i_clk      (i_clk             ),
    .i_rstn     (i_rstn            ),
    .i_flush    (i_flush           ),
    .i_valid    (partial_valid_q   ),
    .i_operands (partial_product_q ),
    .o_valid    (wallace_valid     ),
    .o_row_a    (wallace_row_a     ),
    .o_row_b    (wallace_row_b     )
);

prim_kogge_stone_final_adder #(
    .WIDTH (TREE_WIDTH)
) u_final_adder (
    .i_a    (wallace_row_a      ),
    .i_b    (wallace_row_b      ),
    .o_sum  (product_result     ),
    .o_cout (unused_final_carry )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : product_register
    if      (!i_rstn      ) o_product <= '0             ;
    else if (wallace_valid) o_product <= product_result ;
end

assign o_ready = ~i_flush ;

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Booth-Wallace DATA_WIDTH must be 2..1024");
    assert (PIPELINE_INTERVAL >= 0)
        else $fatal(1, "Booth-Wallace PIPELINE_INTERVAL cannot be negative");
end
`endif

endmodule
