/*
 * Filename    : prim_booth_radix4_partial_products.sv
 * Module Name : prim_booth_radix4_partial_products
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Radix-4 Booth partial-product generator, each operand signed or unsigned.
 */

module prim_booth_radix4_partial_products #(
    parameter int DATA_WIDTH = 32                  ,
    parameter int TREE_WIDTH = 2 * DATA_WIDTH      ,
    parameter int GROUP_NUM  = (DATA_WIDTH + 2) / 2
)(
    input  logic                              i_signed_a        ,
    input  logic                              i_signed_b        ,
    input  logic [DATA_WIDTH-1:0]             i_a               ,
    input  logic [DATA_WIDTH-1:0]             i_b               ,
    output logic [(TREE_WIDTH*GROUP_NUM)-1:0] o_partial_product
);

localparam int MULTIPLIER_WIDTH = DATA_WIDTH + 1 ;

logic [TREE_WIDTH-1:0]       multiplicand_wide ;
logic [MULTIPLIER_WIDTH-1:0] multiplier_wide   ;

assign multiplicand_wide = {{(TREE_WIDTH-DATA_WIDTH){i_signed_a & i_a[DATA_WIDTH-1]}}, i_a} ;
assign multiplier_wide   = {i_signed_b & i_b[DATA_WIDTH-1], i_b}                            ;

genvar group_index ;
generate
    for (group_index = 0; group_index < GROUP_NUM; group_index = group_index + 1) begin : gen_booth_group
        logic [2:0]            booth_code         ;
        logic [TREE_WIDTH-1:0] multiplicand_once  ;
        logic [TREE_WIDTH-1:0] multiplicand_twice ;
        logic [TREE_WIDTH-1:0] selected_product   ;

        if (group_index == 0) begin : gen_low_bit_zero
            assign booth_code[0] = 1'b0 ;
        end
        else begin : gen_low_bit
            assign booth_code[0] = multiplier_wide[(2*group_index)-1] ;
        end

        if ((2*group_index) < MULTIPLIER_WIDTH) begin : gen_middle_bit
            assign booth_code[1] = multiplier_wide[2*group_index] ;
        end
        else begin : gen_middle_sign
            assign booth_code[1] = multiplier_wide[MULTIPLIER_WIDTH-1] ;
        end

        if (((2*group_index)+1) < MULTIPLIER_WIDTH) begin : gen_high_bit
            assign booth_code[2] = multiplier_wide[(2*group_index)+1] ;
        end
        else begin : gen_high_sign
            assign booth_code[2] = multiplier_wide[MULTIPLIER_WIDTH-1] ;
        end

        assign multiplicand_once  = multiplicand_wide         ;
        assign multiplicand_twice = multiplicand_wide << 1'b1 ;

        assign selected_product = ((booth_code == 3'b001) || (booth_code == 3'b010)) ? multiplicand_once            :
                                  (booth_code == 3'b011)                             ? multiplicand_twice           :
                                  (booth_code == 3'b100)                             ? (~multiplicand_twice + 1'b1) :
                                  ((booth_code == 3'b101) || (booth_code == 3'b110)) ? (~multiplicand_once + 1'b1)  :
                                                                                       {TREE_WIDTH{1'b0}}           ;

        assign o_partial_product[(group_index+1)*TREE_WIDTH-1 -: TREE_WIDTH] = selected_product << (2 * group_index) ;
    end
endgenerate

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Booth-Dadda DATA_WIDTH must be 2..1024");
    assert (TREE_WIDTH >= (2*DATA_WIDTH))
        else $fatal(1, "Booth partial-product TREE_WIDTH is too small");
end
`endif

endmodule
