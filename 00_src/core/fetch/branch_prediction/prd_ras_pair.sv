/*
 * Filename    : prd_ras_pair.sv
 * Module Name : prd_ras_pair
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Two return stacks: the committed one follows resolved calls and returns, the speculative one follows fetched ones.
 */

`include "global_defines.svh"

module prd_ras_pair #(
    parameter int ENTRIES     = `PRD_RAS_ENTRIES     ,
    parameter int PTR_W       = (ENTRIES <= 1) ? 1 : $clog2(ENTRIES)
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,

    input  logic         i_push             ,
    input  logic [31:0]  i_push_addr        ,
    input  logic         i_pop              ,

    input  logic         i_spec_push        ,
    input  logic [31:0]  i_spec_push_addr   ,
    input  logic         i_spec_pop         ,

    input  logic         i_flush            ,

    output logic [31:0]  o_top              ,
    output logic         o_valid
);

logic [31:0]                committed_top        ;
logic                       committed_valid      ;
logic [PTR_W -1:0]          committed_next_ptr   ;
logic [PTR_W :0]            committed_next_count ;
logic [31:0]                committed_next_top   ;
logic [ENTRIES -1:0][31:0]  committed_next_stack ;

prd_ras #(.ENTRIES(ENTRIES)) u_committed_stack (
    .i_clk         (i_clk                ),
    .i_rstn        (i_rstn               ),
    .i_push        (i_push               ),
    .i_push_addr   (i_push_addr          ),
    .i_pop         (i_pop                ),
    .o_top         (committed_top        ),
    .o_valid       (committed_valid      ),
    .i_load        (1'b0                 ),
    .i_load_ptr    ({PTR_W{1'b0}}        ),
    .i_load_count  ({(PTR_W+1){1'b0}}    ),
    .i_load_top    (32'h0                ),
    .i_load_stack  ({ENTRIES{32'h0}}     ),
    .o_next_ptr    (committed_next_ptr   ),
    .o_next_count  (committed_next_count ),
    .o_next_top    (committed_next_top   ),
    .o_next_stack  (committed_next_stack )
);

logic [31:0]                speculative_top        ;
logic                       speculative_valid      ;
logic [PTR_W -1:0]          speculative_next_ptr   ;
logic [PTR_W :0]            speculative_next_count ;
logic [31:0]                speculative_next_top   ;
logic [ENTRIES -1:0][31:0]  speculative_next_stack ;

prd_ras #(.ENTRIES(ENTRIES)) u_speculative_stack (
    .i_clk         (i_clk                  ),
    .i_rstn        (i_rstn                 ),
    .i_push        (i_spec_push            ),
    .i_push_addr   (i_spec_push_addr       ),
    .i_pop         (i_spec_pop             ),
    .o_top         (speculative_top        ),
    .o_valid       (speculative_valid      ),
    .i_load        (i_flush                ),
    .i_load_ptr    (committed_next_ptr     ),
    .i_load_count  (committed_next_count   ),
    .i_load_top    (committed_next_top     ),
    .i_load_stack  (committed_next_stack   ),
    .o_next_ptr    (speculative_next_ptr   ),
    .o_next_count  (speculative_next_count ),
    .o_next_top    (speculative_next_top   ),
    .o_next_stack  (speculative_next_stack )
);

assign o_top   = speculative_top   ;
assign o_valid = speculative_valid ;

`ifdef SIM

logic repaired_q ;
logic idle_cycle ;
logic stacks_match ;

assign idle_cycle   = ~(i_push | i_pop | i_spec_push | i_spec_pop | i_flush)                                  ;
assign stacks_match = (speculative_next_ptr   === committed_next_ptr  ) & (speculative_next_count === committed_next_count) &
                      (speculative_next_top   === committed_next_top  ) & (speculative_next_stack === committed_next_stack) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : repaired_register
    if (!i_rstn) repaired_q <= 1'b0    ;
    else         repaired_q <= i_flush ;
end

always_ff @(posedge i_clk) begin : repair_check
    if (i_rstn & repaired_q & idle_cycle & ~stacks_match) $error("prd_ras_pair: the speculative return stack differs from the committed one after a repair");
end
`endif

endmodule
