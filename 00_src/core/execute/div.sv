/*
 * Filename    : div.sv
 * Module Name : div
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the div block.
 */

import riscv_pkg::*;

module div
(
    input  logic    i_clk          ,
    input  logic    i_rstn         ,
    input  logic    i_wb_ack       ,
    input  logic    i_stall        ,
    input  logic    i_flush        ,
    input  logic    i_trap_kill    ,
    input  div_t    i_div_pkg      ,
    output pipe_t   o_div_pkg      ,
    output logic    o_div_idle
);

typedef struct packed {
        logic [4:0] rd_addr ;
        div_op_e    div_op  ;
        logic       rd_wren ;
        logic       valid   ;
`ifdef SIM
        debug_t debug_pkg ;
`endif
} div_ctrl_t ;

typedef enum logic [1:0] {
    IDLE    ,
    EXECUTE ,
    REQUEST
} state_t ;

state_t    curr_state    ;
state_t    next_state    ;
div_ctrl_t div_ctrl_d    ;
div_ctrl_t div_ctrl_q    ;
logic      IDLE_st       ;
logic      REQUEST_st    ;
logic      div_signed_en ;
logic      div_done      ;

logic [31:0] dividend_d       ;
logic [31:0] divisor_d        ;
logic [31:0] div_quotient     ;
logic [31:0] div_remainder    ;
logic [31:0] div_data         ;
logic        unused_div_ready ;
logic        unused_div_dbz   ;
logic        unused_stall     ;

logic div_op_d   , div_op_q  ;
logic divu_op_q ;
logic rem_op_d   , rem_op_q  ;
logic remu_op_q ;
logic nop_d     ;

always_comb begin
    nop_d     = (i_div_pkg.div_op == DIV_NOP  ) ;
    div_op_d  = (i_div_pkg.div_op == DIV      ) ;
    rem_op_d  = (i_div_pkg.div_op == REM      ) ;
    div_op_q  = (div_ctrl_q.div_op == DIV     ) ;
    divu_op_q = (div_ctrl_q.div_op == DIVU    ) ;
    rem_op_q  = (div_ctrl_q.div_op == REM     ) ;
    remu_op_q = (div_ctrl_q.div_op == REMU    ) ;
end

assign unused_stall = i_stall ;

assign dividend_d = i_div_pkg.dividend ;
assign divisor_d  = i_div_pkg.divisor  ;

logic div_start ;
logic pre_valid ;

assign IDLE_st    = (curr_state == IDLE      ) ;
assign REQUEST_st = (curr_state == REQUEST   ) ;

always_comb begin : start_div_configuration
    pre_valid     = i_div_pkg.valid                                                                    ;
    div_signed_en = (div_op_d| rem_op_d)                                                               ;
    div_start     = ~i_flush & ~i_trap_kill & (pre_valid & ~nop_d) & (IDLE_st | REQUEST_st & i_wb_ack) ;
end

always_comb begin : register_input_assigment
    div_ctrl_d.div_op  = i_div_pkg.div_op  ;
    div_ctrl_d.rd_addr = i_div_pkg.rd_addr ;
    div_ctrl_d.rd_wren = i_div_pkg.rd_wren ;
    div_ctrl_d.valid   = pre_valid         ;
end

prim_register_clr #(.WIDTH($bits(div_ctrl_q)))   u_div_input_buffer (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),

    .i_clear  (i_flush | (REQUEST_st & i_wb_ack & ~div_start) ),
    .i_en     (div_start                                      ),
    .i_d      (div_ctrl_d                                     ),
    .o_q      (div_ctrl_q                                     )
);

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin
    case (curr_state)
        IDLE    : if      (div_start) next_state = EXECUTE ;
                  else                next_state = IDLE    ;

        EXECUTE : if      (i_flush  ) next_state = IDLE    ;
                  else if (div_done ) next_state = REQUEST ;
                  else                next_state = EXECUTE ;

        REQUEST : if      (i_flush  ) next_state = IDLE    ;
                  else if (div_start) next_state = EXECUTE ;
                  else if (i_wb_ack ) next_state = IDLE    ;
                  else                next_state = REQUEST ;

        default :                     next_state = IDLE    ;
    endcase
end

prim_divider #(
    .DATA_WIDTH    (32                     ),
    .ARCHITECTURE  ("RADIX4_SRT_ITERATIVE" )
) u_divider (
    .i_clk        (i_clk            ),
    .i_rstn       (i_rstn           ),
    .i_valid      (div_start        ),
    .i_flush      (i_flush          ),
    .i_signed     (div_signed_en    ),
    .i_dividend   (dividend_d       ),
    .i_divisor    (divisor_d        ),
    .o_quotient   (div_quotient     ),
    .o_remainder  (div_remainder    ),
    .o_done       (div_done         ),
    .o_dbz        (unused_div_dbz   ),
    .o_ready      (unused_div_ready )
);

always_comb begin
    if      (div_op_q | divu_op_q) div_data = div_quotient  ;
    else if (rem_op_q | remu_op_q) div_data = div_remainder ;
    else                           div_data = 32'h0         ;
end

pipe_t div_wb_pkg ;

always_comb begin : register_output_assigment
    div_wb_pkg.rd_data     = {{(FLEN -32){1'b0}}, div_data}           ;
    div_wb_pkg.rd_addr     = div_ctrl_q.rd_addr                       ;
    div_wb_pkg.rd_wren     = div_ctrl_q.rd_wren                       ;
    div_wb_pkg.rd_is_float = 1'b0                                     ;
    div_wb_pkg.fflags      = 5'b0_0000                                ;
    div_wb_pkg.is_fp       = 1'b0                                     ;
    div_wb_pkg.valid       = div_ctrl_q.valid & REQUEST_st & ~i_flush ;
end

assign o_div_pkg  = div_wb_pkg                        ;
assign o_div_idle = IDLE_st | (REQUEST_st & i_wb_ack) ;

`ifdef SIM
assign div_wb_pkg.debug_pkg = div_ctrl_q.debug_pkg ;

    logic [31:0] db_div_instr_bin        ;
    logic [31:0] db_div_pc               ;
    logic [31:0] db_div_imm              ;
    logic [4:0]  db_div_rs1_addr         ;
    logic [4:0]  db_div_rs2_addr         ;
    logic [4:0]  db_div_rd_addr          ;
    logic        db_div_use_pc           ;
    logic        db_div_use_imm          ;
    logic        db_div_use_rs1          ;
    logic        db_div_use_rs2          ;
    logic        db_div_alu_en           ;
    logic        db_div_branch_en        ;
    logic        db_div_load_en          ;
    logic        db_div_store_en         ;
    logic        db_div_mul_en           ;
    logic        db_div_div_en           ;
    logic        db_div_wren             ;
    logic        db_div_valid            ;
    logic        db_div_predicted_valid  ;
    logic [1:0]  db_div_predicted_count  ;
    logic [11:0] db_div_predicted_ghr    ;
    logic [31:0] db_div_predicted_target ;

    assign div_ctrl_d.debug_pkg    = i_div_pkg.debug_pkg                   ;
    assign db_div_instr_bin        = div_ctrl_q.debug_pkg.instr_bin        ;
    assign db_div_pc               = div_ctrl_q.debug_pkg.pc               ;
    assign db_div_imm              = div_ctrl_q.debug_pkg.imm              ;
    assign db_div_rs1_addr         = div_ctrl_q.debug_pkg.rs1_addr         ;
    assign db_div_rs2_addr         = div_ctrl_q.debug_pkg.rs2_addr         ;
    assign db_div_rd_addr          = div_ctrl_q.debug_pkg.rd_addr          ;
    assign db_div_use_pc           = div_ctrl_q.debug_pkg.use_pc           ;
    assign db_div_use_imm          = div_ctrl_q.debug_pkg.use_imm          ;
    assign db_div_use_rs1          = div_ctrl_q.debug_pkg.use_rs1          ;
    assign db_div_use_rs2          = div_ctrl_q.debug_pkg.use_rs2          ;
    assign db_div_alu_en           = div_ctrl_q.debug_pkg.alu_en           ;
    assign db_div_branch_en        = div_ctrl_q.debug_pkg.branch_en        ;
    assign db_div_load_en          = div_ctrl_q.debug_pkg.load_en          ;
    assign db_div_store_en         = div_ctrl_q.debug_pkg.store_en         ;
    assign db_div_mul_en           = div_ctrl_q.debug_pkg.mul_en           ;
    assign db_div_div_en           = div_ctrl_q.debug_pkg.div_en           ;
    assign db_div_wren             = div_ctrl_q.debug_pkg.rd_wren          ;
    assign db_div_valid            = div_ctrl_q.debug_pkg.valid            ;
    assign db_div_predicted_valid  = div_ctrl_q.debug_pkg.predicted_valid  ;
    assign db_div_predicted_count  = div_ctrl_q.debug_pkg.predicted_count  ;
    assign db_div_predicted_ghr    = div_ctrl_q.debug_pkg.predicted_ghr    ;
    assign db_div_predicted_target = div_ctrl_q.debug_pkg.predicted_target ;
`endif

endmodule
