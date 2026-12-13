/*
 * Filename    : prim_multiplier_booth_dadda_comb.sv
 * Module Name : prim_multiplier_booth_dadda_comb
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Combinational radix-4 Booth-Dadda multiplier of any width, each operand signed or unsigned.
 */

`include "global_defines.svh"

module prim_multiplier_booth_dadda_comb #(
    parameter int DATA_WIDTH = 32
)(
    input  logic                        i_signed_a ,
    input  logic                        i_signed_b ,
    input  logic [DATA_WIDTH -1:0]      i_a        ,
    input  logic [DATA_WIDTH -1:0]      i_b        ,
    output logic [(2 *DATA_WIDTH) -1:0] o_product
);

localparam int TREE_WIDTH = 2 * DATA_WIDTH       ;
localparam int GROUP_NUM  = (DATA_WIDTH + 2) / 2 ;

logic [(TREE_WIDTH *GROUP_NUM) -1:0] partial_product ;

prim_booth_radix4_partial_products #(
    .DATA_WIDTH (DATA_WIDTH ),
    .TREE_WIDTH (TREE_WIDTH ),
    .GROUP_NUM  (GROUP_NUM  )
) u_booth_partial_products (
    .i_signed_a        (i_signed_a      ),
    .i_signed_b        (i_signed_b      ),
    .i_a               (i_a             ),
    .i_b               (i_b             ),
    .o_partial_product (partial_product )
);

logic [TREE_WIDTH -1:0] dadda_row_a ;
logic [TREE_WIDTH -1:0] dadda_row_b ;

prim_dadda_reduction_tree #(
    .WIDTH       (TREE_WIDTH ),
    .OPERAND_NUM (GROUP_NUM  )
) u_dadda_reduction_tree (
    .i_operands (partial_product ),
    .o_row_a    (dadda_row_a     ),
    .o_row_b    (dadda_row_b     )
);

assign o_product = dadda_row_a + dadda_row_b ;

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Booth-Dadda combinational DATA_WIDTH must be 2..1024");
end
`endif

endmodule
