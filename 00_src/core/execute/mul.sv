/*
 * Filename    : mul.sv
 * Module Name : mul
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Integer multiply unit. Three elastic stages, one new operation accepted per cycle.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module mul (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,
    input  logic         i_wb_ack       ,
    input  logic         i_stall        ,
    input  logic         i_flush        ,
    input  logic         i_trap_kill    ,
    input  mul_t         i_mul_pkg      ,
    output pipe_t        o_mul_pkg      ,
    output logic         o_mul_idle     ,
    output logic         o_mul_empty    ,
    output logic [31:0]  o_int_pending
);

localparam int unsigned TREE_WIDTH = 64 ;
localparam int unsigned GROUP_NUM  = 17 ;

typedef struct packed {
        logic [4:0] rd_addr   ;
        logic       high_word ;
        logic       rd_wren   ;
`ifdef SIM
        debug_t debug_pkg ;
`endif
} mul_ctrl_t ;

logic operand_valid_q ;
logic partial_valid_q ;
logic out_valid_q     ;
logic operand_advance ;
logic partial_advance ;
logic out_advance     ;
logic accept          ;
logic partial_load    ;
logic out_load        ;
logic operand_clear   ;
logic partial_clear   ;
logic out_clear       ;

logic nop_d       ;
logic mul_op_d    ;
logic mulh_op_d   ;
logic mulhu_op_d  ;
logic mulhsu_op_d ;
logic signed_a_d  ;
logic signed_b_d  ;

assign nop_d       = (i_mul_pkg.mul_op == MUL_NOP) ;
assign mul_op_d    = (i_mul_pkg.mul_op == MUL    ) ;
assign mulh_op_d   = (i_mul_pkg.mul_op == MULH   ) ;
assign mulhu_op_d  = (i_mul_pkg.mul_op == MULHU  ) ;
assign mulhsu_op_d = (i_mul_pkg.mul_op == MULHSU ) ;
assign signed_a_d  = (mul_op_d) | (mulh_op_d) | (mulhsu_op_d) ;
assign signed_b_d  = (mul_op_d) | (mulh_op_d)                 ;

assign out_advance     = (~out_valid_q    ) | (i_wb_ack       ) ;
assign partial_advance = (~partial_valid_q) | (out_advance    ) ;
assign operand_advance = (~operand_valid_q) | (partial_advance) ;
assign accept          = (operand_advance) & (i_mul_pkg.valid) & (~nop_d) & (~i_trap_kill) & (~i_flush) ;
assign partial_load    = (operand_valid_q) & (partial_advance) & (~i_flush)                             ;
assign out_load        = (partial_valid_q) & (out_advance    ) & (~i_flush)                             ;
assign operand_clear   = (i_flush) | ((partial_load) & (~accept      )) ;
assign partial_clear   = (i_flush) | ((out_load    ) & (~partial_load)) ;
assign out_clear       = (i_flush) | ((i_wb_ack    ) & (~out_load    )) ;

prim_register_clr #(.WIDTH(1)) u_operand_valid_reg (
    .i_clk    (i_clk           ),
    .i_rstn   (i_rstn          ),
    .i_clear  (operand_clear   ),
    .i_en     (accept          ),
    .i_d      (1'b1            ),
    .o_q      (operand_valid_q )
);

prim_register_clr #(.WIDTH(1)) u_partial_valid_reg (
    .i_clk    (i_clk           ),
    .i_rstn   (i_rstn          ),
    .i_clear  (partial_clear   ),
    .i_en     (partial_load    ),
    .i_d      (1'b1            ),
    .o_q      (partial_valid_q )
);

prim_register_clr #(.WIDTH(1)) u_out_valid_reg (
    .i_clk    (i_clk       ),
    .i_rstn   (i_rstn      ),
    .i_clear  (out_clear   ),
    .i_en     (out_load    ),
    .i_d      (1'b1        ),
    .o_q      (out_valid_q )
);

mul_ctrl_t   operand_ctrl_d ;
mul_ctrl_t   operand_ctrl_q ;
logic [31:0] operand_a_q    ;
logic [31:0] operand_b_q    ;
logic        signed_a_q     ;
logic        signed_b_q     ;

assign operand_ctrl_d.rd_addr   = (i_mul_pkg.rd_addr)                       ;
assign operand_ctrl_d.high_word = (mulh_op_d) | (mulhu_op_d) | (mulhsu_op_d) ;
assign operand_ctrl_d.rd_wren   = (i_mul_pkg.rd_wren)                       ;

prim_register #(.WIDTH($bits(operand_ctrl_q))) u_operand_ctrl_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (accept         ),
    .i_d     (operand_ctrl_d ),
    .o_q     (operand_ctrl_q )
);

prim_register #(.WIDTH(32)) u_operand_a_reg (
    .i_clk   (i_clk                  ),
    .i_rstn  (i_rstn                 ),
    .i_en    (accept                 ),
    .i_d     (i_mul_pkg.multiplicand ),
    .o_q     (operand_a_q            )
);

prim_register #(.WIDTH(32)) u_operand_b_reg (
    .i_clk   (i_clk                ),
    .i_rstn  (i_rstn               ),
    .i_en    (accept               ),
    .i_d     (i_mul_pkg.multiplier ),
    .o_q     (operand_b_q          )
);

prim_register #(.WIDTH(1)) u_signed_a_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (accept     ),
    .i_d     (signed_a_d ),
    .o_q     (signed_a_q )
);

prim_register #(.WIDTH(1)) u_signed_b_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (accept     ),
    .i_d     (signed_b_d ),
    .o_q     (signed_b_q )
);

mul_ctrl_t   partial_ctrl_q ;
logic [63:0] mul_product    ;

prim_register #(.WIDTH($bits(partial_ctrl_q))) u_partial_ctrl_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (partial_load   ),
    .i_d     (operand_ctrl_q ),
    .o_q     (partial_ctrl_q )
);

    logic [(TREE_WIDTH *GROUP_NUM) -1:0] partial_product_d ;
    logic [(TREE_WIDTH *GROUP_NUM) -1:0] partial_product_q ;
    logic [TREE_WIDTH -1:0]              dadda_row_a       ;
    logic [TREE_WIDTH -1:0]              dadda_row_b       ;

    prim_booth_radix4_partial_products #(
        .DATA_WIDTH  (32         ),
        .TREE_WIDTH  (TREE_WIDTH ),
        .GROUP_NUM   (GROUP_NUM  )
    ) u_booth_partial_products (
        .i_signed_a         (signed_a_q        ),
        .i_signed_b         (signed_b_q        ),
        .i_a                (operand_a_q       ),
        .i_b                (operand_b_q       ),
        .o_partial_product  (partial_product_d )
    );

    prim_register #(.WIDTH(TREE_WIDTH *GROUP_NUM)) u_partial_product_reg (
        .i_clk   (i_clk             ),
        .i_rstn  (i_rstn            ),
        .i_en    (partial_load      ),
        .i_d     (partial_product_d ),
        .o_q     (partial_product_q )
    );

    prim_dadda_reduction_tree #(
        .WIDTH        (TREE_WIDTH ),
        .OPERAND_NUM  (GROUP_NUM  )
    ) u_dadda_reduction_tree (
        .i_operands  (partial_product_q ),
        .o_row_a     (dadda_row_a       ),
        .o_row_b     (dadda_row_b       )
    );

    prim_adder_64bit u_product_adder (
        .i_a     (dadda_row_a ),
        .i_b     (dadda_row_b ),
        .i_sub   (1'b0        ),
        .o_sum   (mul_product ),
        .o_cout  (            )
    );

mul_ctrl_t   out_ctrl_q ;
logic [31:0] mul_data_d ;
logic [31:0] mul_data_q ;

assign mul_data_d = (partial_ctrl_q.high_word) ? mul_product[63:32] : mul_product[31:0] ;

prim_register #(.WIDTH($bits(out_ctrl_q))) u_out_ctrl_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (out_load       ),
    .i_d     (partial_ctrl_q ),
    .o_q     (out_ctrl_q     )
);

prim_register #(.WIDTH(32)) u_out_data_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (out_load   ),
    .i_d     (mul_data_d ),
    .o_q     (mul_data_q )
);

logic operand_pending ;
logic partial_pending ;

assign operand_pending = (operand_valid_q) & (operand_ctrl_q.rd_wren) ;
assign partial_pending = (partial_valid_q) & (partial_ctrl_q.rd_wren) ;

assign o_int_pending[0] = 1'b0 ;

generate
    for (genvar reg_index = 1; reg_index < 32; reg_index++) begin : g_pending
        assign o_int_pending[reg_index] = ((operand_pending) & (operand_ctrl_q.rd_addr == 5'(reg_index))) |
                                          ((partial_pending) & (partial_ctrl_q.rd_addr == 5'(reg_index))) ;
    end
endgenerate

pipe_t mul_wb_pkg ;

assign mul_wb_pkg.rd_data     = mul_data_q                                        ;
assign mul_wb_pkg.rd_addr     = out_ctrl_q.rd_addr                                ;
assign mul_wb_pkg.rd_wren     = (out_ctrl_q.rd_wren) & (out_valid_q)              ;
assign mul_wb_pkg.rd_is_float = 1'b0                                              ;
assign mul_wb_pkg.fflags      = 5'b0_0000                                         ;
assign mul_wb_pkg.is_fp       = 1'b0                                              ;
assign mul_wb_pkg.valid       = (out_valid_q) & (~i_flush)                        ;

assign o_mul_pkg   = mul_wb_pkg                                                   ;
assign o_mul_idle  = operand_advance                                              ;
assign o_mul_empty = (~operand_valid_q) & (~partial_valid_q) & (~out_valid_q)     ;

`ifdef SIM

    a_pending_unique: assert property (@(posedge i_clk) disable iff (!i_rstn)
        ((operand_pending) & (partial_pending) & (operand_ctrl_q.rd_addr != 5'd0)) |-> (operand_ctrl_q.rd_addr != partial_ctrl_q.rd_addr))
      else $error("mul: two operations in flight write x%0d", operand_ctrl_q.rd_addr);
`endif

`ifdef SIM
    assign operand_ctrl_d.debug_pkg = i_mul_pkg.debug_pkg  ;
    assign mul_wb_pkg.debug_pkg     = out_ctrl_q.debug_pkg ;

    logic [31:0] db_multiplier    ;
    logic [31:0] db_multiplicand  ;
    logic [31:0] db_mul_instr_bin ;
    logic [31:0] db_mul_pc        ;
    logic [4:0]  db_mul_rd_addr   ;
    logic        db_mul_wren      ;
    logic [31:0] db_operand_pc    ;
    logic [31:0] db_partial_pc    ;

    assign db_multiplier    = i_mul_pkg.multiplier           ;
    assign db_multiplicand  = i_mul_pkg.multiplicand         ;
    assign db_mul_instr_bin = out_ctrl_q.debug_pkg.instr_bin ;
    assign db_mul_pc        = out_ctrl_q.debug_pkg.pc        ;
    assign db_mul_rd_addr   = out_ctrl_q.debug_pkg.rd_addr   ;
    assign db_mul_wren      = out_ctrl_q.debug_pkg.rd_wren   ;
    assign db_operand_pc    = operand_ctrl_q.debug_pkg.pc    ;
    assign db_partial_pc    = partial_ctrl_q.debug_pkg.pc    ;
`endif

endmodule
