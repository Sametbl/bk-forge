/*
 * Filename    : prim_divider.sv
 * Module Name : prim_divider
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Integer divider of any width, signed or unsigned; ARCHITECTURE picks the implementation.
 */

module prim_divider #(
    parameter int    DATA_WIDTH        = 32                              ,
    parameter string ARCHITECTURE      = "RADIX2_NONRESTORING_ITERATIVE" ,
    parameter int    PIPELINE_INTERVAL = 1
)(

    input  logic                  i_clk       ,
    input  logic                  i_rstn      ,
    input  logic                  i_flush     ,

    input  logic                  i_valid     ,
    input  logic                  i_signed    ,
    input  logic [DATA_WIDTH-1:0] i_dividend  ,
    input  logic [DATA_WIDTH-1:0] i_divisor   ,
    output logic                  o_ready     ,

    output logic                  o_done      ,
    output logic                  o_dbz       ,
    output logic [DATA_WIDTH-1:0] o_quotient  ,
    output logic [DATA_WIDTH-1:0] o_remainder
);

generate
    if (ARCHITECTURE == "RADIX2_NONRESTORING_ITERATIVE") begin : gen_radix2_nonrestoring
        prim_divider_radix2_nonrestoring_iterative #(
            .DATA_WIDTH (DATA_WIDTH)
        ) u_radix2_nonrestoring (
            .i_clk       (i_clk       ),
            .i_rstn      (i_rstn      ),
            .i_flush     (i_flush     ),
            .i_valid     (i_valid     ),
            .i_signed    (i_signed    ),
            .i_dividend  (i_dividend  ),
            .i_divisor   (i_divisor   ),
            .o_ready     (o_ready     ),
            .o_done      (o_done      ),
            .o_dbz       (o_dbz       ),
            .o_quotient  (o_quotient  ),
            .o_remainder (o_remainder )
        );
    end
    else if (ARCHITECTURE == "RADIX4_SRT_ITERATIVE") begin : gen_radix4_srt
        prim_divider_radix4_srt_iterative #(
            .DATA_WIDTH (DATA_WIDTH)
        ) u_radix4_srt (
            .i_clk       (i_clk       ),
            .i_rstn      (i_rstn      ),
            .i_flush     (i_flush     ),
            .i_valid     (i_valid     ),
            .i_signed    (i_signed    ),
            .i_dividend  (i_dividend  ),
            .i_divisor   (i_divisor   ),
            .o_ready     (o_ready     ),
            .o_done      (o_done      ),
            .o_dbz       (o_dbz       ),
            .o_quotient  (o_quotient  ),
            .o_remainder (o_remainder )
        );
    end
    else if (ARCHITECTURE == "RADIX4_SRT_PIPELINED") begin : gen_radix4_srt_pipelined
        prim_divider_radix4_srt_pipelined #(
            .DATA_WIDTH        (DATA_WIDTH        ),
            .PIPELINE_INTERVAL (PIPELINE_INTERVAL )
        ) u_radix4_srt_pipelined (
            .i_clk       (i_clk       ),
            .i_rstn      (i_rstn      ),
            .i_flush     (i_flush     ),
            .i_valid     (i_valid     ),
            .i_signed    (i_signed    ),
            .i_dividend  (i_dividend  ),
            .i_divisor   (i_divisor   ),
            .o_ready     (o_ready     ),
            .o_done      (o_done      ),
            .o_dbz       (o_dbz       ),
            .o_quotient  (o_quotient  ),
            .o_remainder (o_remainder )
        );
    end
    else begin : gen_unsupported_architecture
        assign o_ready     = 1'b0               ;
        assign o_done      = 1'b0               ;
        assign o_dbz       = 1'b0               ;
        assign o_quotient  = {DATA_WIDTH{1'b0}} ;
        assign o_remainder = {DATA_WIDTH{1'b0}} ;

        initial begin
            $fatal(1, "Unsupported prim_divider ARCHITECTURE: %s", ARCHITECTURE);
        end
    end
endgenerate

endmodule
