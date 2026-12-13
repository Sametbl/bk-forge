/*
 * Filename    : prim_adder.sv
 * Module Name : prim_adder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Adder and subtractor of any width; ARCHITECTURE picks the carry network.
 */

module prim_adder #(
    parameter int    WIDTH        = 32            ,
    parameter string ARCHITECTURE = "KOGGE_STONE"
)(
    input  logic [WIDTH -1:0] i_a    ,
    input  logic [WIDTH -1:0] i_b    ,
    input  logic              i_sub  ,
    output logic [WIDTH -1:0] o_sum  ,
    output logic              o_cout
);

generate
    if (ARCHITECTURE == "RIPPLE") begin : g_ripple
        prim_ripple_adder #(.WIDTH(WIDTH)) u_adder (
            .i_a    (i_a    ),
            .i_b    (i_b    ),
            .i_sub  (i_sub  ),
            .o_sum  (o_sum  ),
            .o_cout (o_cout )
        );
    end
    else if (ARCHITECTURE == "CARRY_LOOKAHEAD") begin : g_carry_lookahead
        prim_carry_lookahead_adder #(.WIDTH(WIDTH)) u_adder (
            .i_a    (i_a    ),
            .i_b    (i_b    ),
            .i_sub  (i_sub  ),
            .o_sum  (o_sum  ),
            .o_cout (o_cout )
        );
    end
    else if (ARCHITECTURE == "BRENT_KUNG") begin : g_brent_kung
        prim_brent_kung_adder #(.WIDTH(WIDTH)) u_adder (
            .i_a    (i_a    ),
            .i_b    (i_b    ),
            .i_sub  (i_sub  ),
            .o_sum  (o_sum  ),
            .o_cout (o_cout )
        );
    end
    else begin : g_kogge_stone
        prim_kogge_stone_adder #(.WIDTH(WIDTH)) u_adder (
            .i_a    (i_a    ),
            .i_b    (i_b    ),
            .i_sub  (i_sub  ),
            .o_sum  (o_sum  ),
            .o_cout (o_cout )
        );
    end
endgenerate

`ifdef SIM
initial begin
    assert ((WIDTH >= 2) &&
            ((ARCHITECTURE == "RIPPLE"         ) ||
             (ARCHITECTURE == "CARRY_LOOKAHEAD") ||
             (ARCHITECTURE == "BRENT_KUNG"     ) ||
             (ARCHITECTURE == "KOGGE_STONE"    ) ||
             (ARCHITECTURE == "DEFAULT"        )))
        else $fatal(1, "Unsupported prim_adder configuration");
end
`endif

endmodule
