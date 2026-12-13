/*
 * Filename    : plic_max_tree.sv
 * Module Name : plic_max_tree
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Parameterized "largest value and its index" reduction tree.
 */

`include "global_defines.svh"
module plic_max_tree #(
    parameter int NUM_ENTRY   = 32                                       ,
    parameter int DATA_WIDTH  = 4                                        ,
    parameter int INDEX_WIDTH = (NUM_ENTRY <= 1) ? 1 : $clog2(NUM_ENTRY)
)(
    input  logic [NUM_ENTRY *DATA_WIDTH -1:0]     i_data         ,
    output logic [DATA_WIDTH -1:0]                o_max_data     ,
    output logic [INDEX_WIDTH -1:0]               o_max_index
);

localparam int LEVELS = (NUM_ENTRY <= 1) ? 0 : $clog2(NUM_ENTRY) ;
localparam int PADDED = 1 << LEVELS                              ;

logic [DATA_WIDTH -1:0]  node_data  [2 *PADDED] ;
logic [INDEX_WIDTH -1:0] node_index [2 *PADDED] ;

assign node_data[0]  = {(DATA_WIDTH ){1'b0}} ;
assign node_index[0] = {(INDEX_WIDTH){1'b0}} ;

generate
for (genvar k = 0; k < PADDED; k++) begin : gen_leaf
    localparam int LEAF_NODE = PADDED + k ;

    if (k < NUM_ENTRY) begin : gen_real_entry
        assign node_data[LEAF_NODE] = i_data[k *DATA_WIDTH +: DATA_WIDTH] ;
    end
    else begin : gen_pad_entry
        assign node_data[LEAF_NODE] = {(DATA_WIDTH){1'b0}} ;
    end

    assign node_index[LEAF_NODE] = INDEX_WIDTH'(k) ;
end
endgenerate

generate
for (genvar n = 1; n < PADDED; n++) begin : gen_node
    logic take_right ;

    assign take_right    = (node_data[2 *n] < node_data[2 *n +1])                ;
    assign node_data[n]  = take_right ? node_data [2 *n +1] : node_data [2 *n]   ;
    assign node_index[n] = take_right ? node_index[2 *n +1] : node_index[2 *n]   ;
end
endgenerate

assign o_max_data  = node_data [1] ;
assign o_max_index = node_index[1] ;

endmodule
