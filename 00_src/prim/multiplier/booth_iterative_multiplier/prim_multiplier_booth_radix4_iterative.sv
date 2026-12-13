/*
 * Filename    : prim_multiplier_booth_radix4_iterative.sv
 * Module Name : prim_multiplier_booth_radix4_iterative
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Low-area iterative radix-4 Booth multiplier of any width: one Booth digit per cycle.
 */

module prim_multiplier_booth_radix4_iterative #(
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

localparam int PRODUCT_WIDTH    = 2 * DATA_WIDTH                               ;
localparam int MULTIPLIER_WIDTH = DATA_WIDTH + 2                               ;
localparam int ITERATION_NUM    = (DATA_WIDTH + 2) / 2                         ;
localparam int COUNT_WIDTH      = (ITERATION_NUM <= 1) ? 1 : $clog2(ITERATION_NUM) ;

typedef enum logic {
    IDLE    ,
    EXECUTE
} state_t ;

state_t                 curr_state     ;
state_t                 next_state     ;
logic                   IDLE_st        ;
logic                   EXECUTE_st     ;
logic                   accept         ;
logic                   last_iteration ;
logic [COUNT_WIDTH-1:0] iteration_q    ;

assign IDLE_st        = (curr_state == IDLE   )                        ;
assign EXECUTE_st     = (curr_state == EXECUTE)                        ;
assign accept         = i_valid & o_ready                              ;
assign last_iteration = iteration_q == COUNT_WIDTH'(ITERATION_NUM - 1) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        IDLE    : if      (accept        ) next_state = EXECUTE ;
                  else                     next_state = IDLE    ;

        EXECUTE : if      (i_flush       ) next_state = IDLE    ;
                  else if (last_iteration) next_state = IDLE    ;
                  else                     next_state = EXECUTE ;

        default :                          next_state = IDLE    ;
    endcase
end

logic [PRODUCT_WIDTH-1:0]    multiplicand_initial ;
logic [PRODUCT_WIDTH-1:0]    multiplicand_q       ;
logic [MULTIPLIER_WIDTH-1:0] multiplier_initial   ;
logic [MULTIPLIER_WIDTH-1:0] multiplier_q         ;
logic [2:0]                  booth_code           ;
logic                        select_once          ;
logic                        select_twice         ;
logic                        subtract_partial     ;
logic [PRODUCT_WIDTH-1:0]    adder_operand        ;

assign multiplicand_initial = {{DATA_WIDTH{i_signed_a & i_a[DATA_WIDTH-1]}}, i_a} ;
assign multiplier_initial   = {i_signed_b & i_b[DATA_WIDTH-1], i_b, 1'b0}         ;

assign booth_code       = multiplier_q[2:0]                                                                                 ;
assign select_once      = (booth_code == 3'b001) | (booth_code == 3'b010) | (booth_code == 3'b101) | (booth_code == 3'b110) ;
assign select_twice     = (booth_code == 3'b011) | (booth_code == 3'b100)                                                   ;
assign subtract_partial = (booth_code == 3'b100) | (booth_code == 3'b101) | (booth_code == 3'b110)                          ;

assign adder_operand = select_once  ? multiplicand_q           :
                       select_twice ? (multiplicand_q << 1'b1) :
                                      {PRODUCT_WIDTH{1'b0}}    ;

logic [PRODUCT_WIDTH-1:0] accumulator_q      ;
logic [PRODUCT_WIDTH-1:0] accumulator_sum    ;
logic                     unused_adder_carry ;

prim_ripple_adder #(
    .WIDTH (PRODUCT_WIDTH)
) u_accumulator_adder (
    .i_a    (accumulator_q      ),
    .i_b    (adder_operand      ),
    .i_sub  (subtract_partial   ),
    .o_sum  (accumulator_sum    ),
    .o_cout (unused_adder_carry )
);

logic [MULTIPLIER_WIDTH-1:0]        multiplier_shifted ;
logic signed [MULTIPLIER_WIDTH-1:0] multiplier_signed  ;

assign multiplier_signed  = multiplier_q            ;
assign multiplier_shifted = multiplier_signed >>> 2 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : iteration_counter
    if      (!i_rstn          ) iteration_q <= '0                 ;
    else if (i_flush || accept) iteration_q <= '0                 ;
    else if (EXECUTE_st       ) iteration_q <= iteration_q + 1'b1 ;
end

always_ff @(posedge i_clk) begin : multiplicand_register
    if      (accept                ) multiplicand_q <= multiplicand_initial ;
    else if (EXECUTE_st && !i_flush) multiplicand_q <= multiplicand_q << 2  ;
end

always_ff @(posedge i_clk) begin : multiplier_register
    if      (accept                ) multiplier_q <= multiplier_initial ;
    else if (EXECUTE_st && !i_flush) multiplier_q <= multiplier_shifted ;
end

always_ff @(posedge i_clk) begin : accumulator_register
    if      (accept                ) accumulator_q <= '0              ;
    else if (EXECUTE_st && !i_flush) accumulator_q <= accumulator_sum ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn) o_done <= 1'b0                         ;
    else if (i_flush) o_done <= 1'b0                         ;
    else              o_done <= EXECUTE_st & last_iteration ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : product_register
    if      (!i_rstn                                  ) o_product <= '0              ;
    else if (EXECUTE_st && last_iteration && !i_flush) o_product <= accumulator_sum ;
end

assign o_ready = IDLE_st & ~i_flush ;

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Iterative Booth DATA_WIDTH must be 2..1024");
end
`endif

endmodule
