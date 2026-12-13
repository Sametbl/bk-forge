/*
 * Filename    : prim_multiplier.sv
 * Module Name : prim_multiplier
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Integer multiplier of any width, each operand signed or unsigned; ARCHITECTURE picks the implementation.
 */

module prim_multiplier #(
    parameter int    DATA_WIDTH        = 32                      ,
    parameter string ARCHITECTURE      = "BOOTH_DADDA_PIPELINED" ,
    parameter int    PIPELINE_INTERVAL = 0
)(

    input  logic                        i_clk      ,
    input  logic                        i_rstn     ,
    input  logic                        i_flush    ,

    input  logic                        i_valid    ,
    input  logic                        i_signed_a ,
    input  logic                        i_signed_b ,
    input  logic [DATA_WIDTH -1:0]      i_a        ,
    input  logic [DATA_WIDTH -1:0]      i_b        ,
    output logic                        o_ready    ,

    output logic                        o_done     ,
    output logic [(2 *DATA_WIDTH) -1:0] o_product
);

generate
    if (ARCHITECTURE == "BOOTH_DADDA_COMB") begin : gen_booth_dadda_comb
        prim_multiplier_booth_dadda_comb #(
            .DATA_WIDTH  (DATA_WIDTH )
        ) u_booth_dadda_comb (
            .i_signed_a (i_signed_a ),
            .i_signed_b (i_signed_b ),
            .i_a        (i_a        ),
            .i_b        (i_b        ),
            .o_product  (o_product  )
        );

        assign o_ready = ~i_flush           ;
        assign o_done  = i_valid & ~i_flush ;
    end
    else if (ARCHITECTURE == "BOOTH_DADDA_PIPELINED") begin : gen_booth_dadda_pipelined
        prim_multiplier_booth_dadda_pipelined #(
            .DATA_WIDTH  (DATA_WIDTH )
        ) u_booth_dadda_pipelined (
            .i_clk      (i_clk      ),
            .i_rstn     (i_rstn     ),
            .i_flush    (i_flush    ),
            .i_valid    (i_valid    ),
            .i_signed_a (i_signed_a ),
            .i_signed_b (i_signed_b ),
            .i_a        (i_a        ),
            .i_b        (i_b        ),
            .o_ready    (o_ready    ),
            .o_done     (o_done     ),
            .o_product  (o_product  )
        );
    end
    else if (ARCHITECTURE == "BOOTH_WALLACE_PIPELINED") begin : gen_booth_wallace_pipelined
        prim_multiplier_booth_wallace_pipelined #(
            .DATA_WIDTH        (DATA_WIDTH        ),
            .PIPELINE_INTERVAL (PIPELINE_INTERVAL )
        ) u_booth_wallace_pipelined (
            .i_clk      (i_clk      ),
            .i_rstn     (i_rstn     ),
            .i_flush    (i_flush    ),
            .i_valid    (i_valid    ),
            .i_signed_a (i_signed_a ),
            .i_signed_b (i_signed_b ),
            .i_a        (i_a        ),
            .i_b        (i_b        ),
            .o_ready    (o_ready    ),
            .o_done     (o_done     ),
            .o_product  (o_product  )
        );
    end
    else if (ARCHITECTURE == "BOOTH_RADIX4_ITERATIVE") begin : gen_booth_radix4_iterative
        prim_multiplier_booth_radix4_iterative #(
            .DATA_WIDTH  (DATA_WIDTH )
        ) u_booth_radix4_iterative (
            .i_clk      (i_clk      ),
            .i_rstn     (i_rstn     ),
            .i_flush    (i_flush    ),
            .i_valid    (i_valid    ),
            .i_signed_a (i_signed_a ),
            .i_signed_b (i_signed_b ),
            .i_a        (i_a        ),
            .i_b        (i_b        ),
            .o_ready    (o_ready    ),
            .o_done     (o_done     ),
            .o_product  (o_product  )
        );
    end
    else begin : gen_unsupported_architecture
        assign o_ready   = 1'b0                   ;
        assign o_done    = 1'b0                   ;
        assign o_product = {(2*DATA_WIDTH){1'b0}} ;

        initial begin
            $fatal(1, "Unsupported prim_multiplier ARCHITECTURE: %s", ARCHITECTURE);
        end
    end
endgenerate

endmodule
