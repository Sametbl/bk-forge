/*
 * Filename    : lr_sc_reservation.sv
 * Module Name : lr_sc_reservation
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The reservation set of the A extension, one entry, word granule.
 */

module lr_sc_reservation (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic         i_reserve_en   ,
    input  logic [31:0]  i_reserve_addr ,

    input  logic         i_probe_en     ,
    input  logic [31:0]  i_probe_addr   ,

    input  logic         i_snoop_en     ,
    input  logic [31:0]  i_snoop_addr   ,

    input  logic         i_release_en   ,

    input  logic [31:0]  i_check_addr   ,
    output logic         o_reserved     ,
    output logic         o_hit
);

logic [29:0] reserve_word ;
logic [29:0] probe_word   ;
logic [29:0] snoop_word   ;
logic [29:0] check_word   ;

assign reserve_word = (i_reserve_addr[31:2]) ;
assign probe_word   = (i_probe_addr  [31:2]) ;
assign snoop_word   = (i_snoop_addr  [31:2]) ;
assign check_word   = (i_check_addr  [31:2]) ;

logic        valid_q    ;
logic [29:0] addr_q     ;
logic        probe_hit  ;
logic        snoop_hit  ;
logic        check_hit  ;
logic        invalidate ;

prim_cmp_eq #(.WIDTH(30)) u_probe_cmp (
    .i_a   (addr_q     ),
    .i_b   (probe_word ),
    .o_eq  (probe_hit  )
);

prim_cmp_eq #(.WIDTH(30)) u_snoop_cmp (
    .i_a   (addr_q     ),
    .i_b   (snoop_word ),
    .o_eq  (snoop_hit  )
);

prim_cmp_eq #(.WIDTH(30)) u_check_cmp (
    .i_a   (addr_q     ),
    .i_b   (check_word ),
    .o_eq  (check_hit  )
);

assign invalidate = (i_release_en) | (valid_q & i_probe_en & probe_hit) | (valid_q & i_snoop_en & snoop_hit) ;

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (!i_rstn     ) valid_q <= 1'b0 ;
    else if (i_reserve_en) valid_q <= 1'b1 ;
    else if (invalidate  ) valid_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (!i_rstn     ) addr_q <= 30'h0        ;
    else if (i_reserve_en) addr_q <= reserve_word ;
end

assign o_reserved = (valid_q)               ;
assign o_hit      = (valid_q) & (check_hit) ;

`ifdef SIM
    logic        db_res_valid ;
    logic [31:0] db_res_addr  ;
    logic        db_res_hit   ;
    logic        db_res_arm   ;
    logic        db_res_kill  ;

    assign db_res_valid = (valid_q            ) ;
    assign db_res_addr  = ({addr_q, 2'b00}    ) ;
    assign db_res_hit   = (o_hit              ) ;
    assign db_res_arm   = (i_reserve_en       ) ;
    assign db_res_kill  = (invalidate         ) ;
`endif

endmodule
