/*
 * Filename    : prim_divider_radix2_nonrestoring_iterative.sv
 * Module Name : prim_divider_radix2_nonrestoring_iterative
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Iterative radix-2 non-restoring divider of any width, one quotient bit per cycle, one shared adder.
 */

module prim_divider_radix2_nonrestoring_iterative #(
    parameter int DATA_WIDTH = 32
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

localparam int ARITH_WIDTH = DATA_WIDTH + 1                             ;
localparam int COUNT_WIDTH = (DATA_WIDTH <= 1) ? 1 : $clog2(DATA_WIDTH) ;

typedef enum logic [2:0] {
    IDLE                 ,
    PREPARE_DIVIDEND     ,
    PREPARE_DIVISOR      ,
    EXECUTE              ,
    CORRECT_REMAINDER    ,
    APPLY_QUOTIENT_SIGN  ,
    APPLY_REMAINDER_SIGN
} state_t ;

state_t curr_state              ;
state_t next_state              ;
logic   IDLE_st                 ;
logic   PREPARE_DIVIDEND_st     ;
logic   PREPARE_DIVISOR_st      ;
logic   EXECUTE_st              ;
logic   CORRECT_REMAINDER_st    ;
logic   APPLY_QUOTIENT_SIGN_st  ;
logic   APPLY_REMAINDER_SIGN_st ;
logic   accept                  ;
logic   last_iteration          ;

logic [COUNT_WIDTH-1:0] iteration_q ;

assign IDLE_st                 = (curr_state == IDLE                ) ;
assign PREPARE_DIVIDEND_st     = (curr_state == PREPARE_DIVIDEND    ) ;
assign PREPARE_DIVISOR_st      = (curr_state == PREPARE_DIVISOR     ) ;
assign EXECUTE_st              = (curr_state == EXECUTE             ) ;
assign CORRECT_REMAINDER_st    = (curr_state == CORRECT_REMAINDER   ) ;
assign APPLY_QUOTIENT_SIGN_st  = (curr_state == APPLY_QUOTIENT_SIGN ) ;
assign APPLY_REMAINDER_SIGN_st = (curr_state == APPLY_REMAINDER_SIGN) ;

assign o_ready        = IDLE_st & ~i_flush                          ;
assign accept         = i_valid & o_ready                           ;
assign last_iteration = iteration_q == COUNT_WIDTH'(DATA_WIDTH - 1) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        IDLE                 : if      (accept        ) next_state = PREPARE_DIVIDEND     ;
                               else                     next_state = IDLE                 ;

        PREPARE_DIVIDEND     : if      (i_flush       ) next_state = IDLE                 ;
                               else                     next_state = PREPARE_DIVISOR      ;

        PREPARE_DIVISOR      : if      (i_flush       ) next_state = IDLE                 ;
                               else                     next_state = EXECUTE              ;

        EXECUTE              : if      (i_flush       ) next_state = IDLE                 ;
                               else if (last_iteration) next_state = CORRECT_REMAINDER    ;
                               else                     next_state = EXECUTE              ;

        CORRECT_REMAINDER    : if      (i_flush       ) next_state = IDLE                 ;
                               else                     next_state = APPLY_QUOTIENT_SIGN  ;

        APPLY_QUOTIENT_SIGN  : if      (i_flush       ) next_state = IDLE                 ;
                               else                     next_state = APPLY_REMAINDER_SIGN ;

        APPLY_REMAINDER_SIGN :                          next_state = IDLE                 ;

        default              :                          next_state = IDLE                 ;
    endcase
end

logic                          divide_by_zero_q     ;
logic                          dividend_negative_q  ;
logic                          divisor_negative_q   ;
logic                          quotient_negative_q  ;
logic [DATA_WIDTH-1:0]         dividend_raw_q       ;
logic [DATA_WIDTH-1:0]         divisor_raw_q        ;
logic [DATA_WIDTH-1:0]         dividend_magnitude_q ;
logic [DATA_WIDTH-1:0]         divisor_magnitude_q  ;
logic [DATA_WIDTH-1:0]         quotient_q           ;
logic signed [ARITH_WIDTH-1:0] remainder_q          ;
logic signed [ARITH_WIDTH-1:0] shifted_remainder    ;
logic [ARITH_WIDTH-1:0]        adder_operand_a      ;
logic [ARITH_WIDTH-1:0]        adder_operand_b      ;
logic                          adder_subtract       ;
logic [ARITH_WIDTH-1:0]        adder_sum            ;
logic                          unused_adder_carry   ;

assign shifted_remainder = {remainder_q[ARITH_WIDTH-2:0], quotient_q[DATA_WIDTH-1]} ;

assign adder_operand_a = EXECUTE_st           ? shifted_remainder :
                         CORRECT_REMAINDER_st ? remainder_q       :
                                                {ARITH_WIDTH{1'b0}} ;

assign adder_operand_b = PREPARE_DIVIDEND_st     ? {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, dividend_raw_q}      :
                         PREPARE_DIVISOR_st      ? {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, divisor_raw_q}       :
                         EXECUTE_st              ? {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, divisor_magnitude_q} :
                         CORRECT_REMAINDER_st    ? (remainder_q[ARITH_WIDTH-1] ? {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, divisor_magnitude_q}
                                                                               : {ARITH_WIDTH{1'b0}})      :
                         APPLY_QUOTIENT_SIGN_st  ? {{(ARITH_WIDTH-DATA_WIDTH){1'b0}}, quotient_q}          :
                         APPLY_REMAINDER_SIGN_st ? remainder_q                                             :
                                                   {ARITH_WIDTH{1'b0}}                                     ;

assign adder_subtract = PREPARE_DIVIDEND_st     ? dividend_negative_q          :
                        PREPARE_DIVISOR_st      ? divisor_negative_q           :
                        EXECUTE_st              ? ~remainder_q[ARITH_WIDTH-1]  :
                        APPLY_QUOTIENT_SIGN_st  ? quotient_negative_q          :
                        APPLY_REMAINDER_SIGN_st ? dividend_negative_q          :
                                                  1'b0                         ;

prim_ripple_adder #(
    .WIDTH (ARITH_WIDTH)
) u_iteration_adder (
    .i_a    (adder_operand_a    ),
    .i_b    (adder_operand_b    ),
    .i_sub  (adder_subtract     ),
    .o_sum  (adder_sum          ),
    .o_cout (unused_adder_carry )
);

always_ff @(posedge i_clk) begin : dividend_raw_register
    if (accept) dividend_raw_q <= i_dividend ;
end

always_ff @(posedge i_clk) begin : divisor_raw_register
    if (accept) divisor_raw_q <= i_divisor ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dividend_negative_register
    if      (!i_rstn) dividend_negative_q <= 1'b0                               ;
    else if (accept ) dividend_negative_q <= i_signed & i_dividend[DATA_WIDTH-1] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : quotient_negative_register
    if      (!i_rstn) quotient_negative_q <= 1'b0                                                         ;
    else if (accept ) quotient_negative_q <= i_signed & (i_dividend[DATA_WIDTH-1] ^ i_divisor[DATA_WIDTH-1]) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : divisor_negative_register
    if      (!i_rstn) divisor_negative_q <= 1'b0                              ;
    else if (accept ) divisor_negative_q <= i_signed & i_divisor[DATA_WIDTH-1] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : divide_by_zero_register
    if      (!i_rstn) divide_by_zero_q <= 1'b0                            ;
    else if (accept ) divide_by_zero_q <= i_divisor == {DATA_WIDTH{1'b0}} ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : iteration_counter
    if      (!i_rstn                       ) iteration_q <= '0                 ;
    else if (i_flush || accept             ) iteration_q <= '0                 ;
    else if (EXECUTE_st && !last_iteration ) iteration_q <= iteration_q + 1'b1 ;
end

always_ff @(posedge i_clk) begin : dividend_magnitude_register
    if (PREPARE_DIVIDEND_st && !i_flush) dividend_magnitude_q <= adder_sum[DATA_WIDTH-1:0] ;
end

always_ff @(posedge i_clk) begin : divisor_magnitude_register
    if (PREPARE_DIVISOR_st && !i_flush) divisor_magnitude_q <= adder_sum[DATA_WIDTH-1:0] ;
end

always_ff @(posedge i_clk) begin : quotient_register
    if      (PREPARE_DIVISOR_st && !i_flush) quotient_q <= dividend_magnitude_q                                ;
    else if (EXECUTE_st         && !i_flush) quotient_q <= {quotient_q[DATA_WIDTH-2:0], ~adder_sum[ARITH_WIDTH-1]} ;
end

always_ff @(posedge i_clk) begin : remainder_register
    if      (PREPARE_DIVISOR_st && !i_flush                       ) remainder_q <= '0        ;
    else if ((EXECUTE_st || CORRECT_REMAINDER_st) && !i_flush     ) remainder_q <= adder_sum ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : quotient_output_register
    if      (!i_rstn                            ) o_quotient <= '0                                                         ;
    else if (APPLY_QUOTIENT_SIGN_st && !i_flush ) o_quotient <= divide_by_zero_q ? {DATA_WIDTH{1'b1}} : adder_sum[DATA_WIDTH-1:0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : remainder_output_register
    if      (!i_rstn                            ) o_remainder <= '0                                                     ;
    else if (APPLY_REMAINDER_SIGN_st && !i_flush) o_remainder <= divide_by_zero_q ? dividend_raw_q : adder_sum[DATA_WIDTH-1:0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : done_register
    if      (!i_rstn) o_done <= 1'b0                    ;
    else if (i_flush) o_done <= 1'b0                    ;
    else              o_done <= APPLY_REMAINDER_SIGN_st ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dbz_register
    if      (!i_rstn) o_dbz <= 1'b0                                       ;
    else if (i_flush) o_dbz <= 1'b0                                       ;
    else              o_dbz <= APPLY_REMAINDER_SIGN_st & divide_by_zero_q ;
end

`ifdef SIM
initial begin
    assert ((DATA_WIDTH >= 2) && (DATA_WIDTH <= 1024))
        else $fatal(1, "Radix-2 divider DATA_WIDTH must be 2..1024");
end
`endif

endmodule
