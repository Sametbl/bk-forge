/*
 * Filename    : tl_uh_atomic_alu.sv
 * Module Name : tl_uh_atomic_alu
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One beat wide datapath of the TL-UH atomic operations.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_atomic_alu #(
    parameter int DATA_WIDTH = TL_DATA_W
)(
    input  logic [2:0]                  i_opcode       ,
    input  logic [2:0]                  i_param        ,
    input  logic [DATA_WIDTH -1:0]      i_old_data     ,
    input  logic [DATA_WIDTH -1:0]      i_operand      ,
    input  logic [DATA_WIDTH /8 -1:0]   i_mask         ,
    input  logic                        i_carry_in     ,
    input  logic                        i_lt_in        ,
    input  logic                        i_last_beat    ,
    output logic [DATA_WIDTH -1:0]      o_result       ,
    output logic                        o_carry_out    ,
    output logic                        o_lt_out       ,
    output logic                        o_take_result
);

localparam int MASK_WIDTH = DATA_WIDTH / 8                            ;
localparam int LANE_IDX_W = (MASK_WIDTH > 1) ? $clog2(MASK_WIDTH) : 1 ;

logic                        is_arith  ;
logic                        is_logic  ;
logic                        is_add    ;
logic                        is_min    ;
logic                        is_max    ;
logic                        is_signed ;
logic [MASK_WIDTH -1:0][7:0] old_byte  ;
logic [MASK_WIDTH -1:0][7:0] op_byte   ;

assign is_arith  = (i_opcode == TL_ARITHMETIC)                                           ;
assign is_logic  = (i_opcode == TL_LOGICAL   )                                           ;
assign is_add    = (is_arith & (i_param == TL_ARITH_ADD ))                               ;
assign is_min    = (is_arith & ((i_param == TL_ARITH_MIN) | (i_param == TL_ARITH_MINU))) ;
assign is_max    = (is_arith & ((i_param == TL_ARITH_MAX) | (i_param == TL_ARITH_MAXU))) ;
assign is_signed = (is_arith & ((i_param == TL_ARITH_MIN) | (i_param == TL_ARITH_MAX ))) ;
assign old_byte  = (i_old_data)                                                          ;
assign op_byte   = (i_operand )                                                          ;

logic [MASK_WIDTH -1:0][7:0] logic_byte  ;
logic [MASK_WIDTH -1:0][7:0] result_byte ;
logic [MASK_WIDTH -1:0][8:0] add_sum     ;

genvar lane ;
generate
    for (lane = 0; lane < MASK_WIDTH; lane++) begin : gen_byte_lane
        logic                   carry_in_lane  ;
        logic                   carry_out_lane ;
        logic                   lt_in_lane     ;
        logic                   lt_out_lane    ;
        logic [LANE_IDX_W -1:0] top_lane_in    ;
        logic [LANE_IDX_W -1:0] top_lane_out   ;

        if (lane == 0) begin : gen_first_lane
            assign carry_in_lane = (i_carry_in      ) ;
            assign lt_in_lane    = (i_lt_in         ) ;
            assign top_lane_in   = {LANE_IDX_W{1'b0}} ;
        end
        else begin : gen_later_lane
            assign carry_in_lane = gen_byte_lane[lane -1].carry_out_lane ;
            assign lt_in_lane    = gen_byte_lane[lane -1].lt_out_lane    ;
            assign top_lane_in   = gen_byte_lane[lane -1].top_lane_out   ;
        end

        logic                   lane_differ    ;

        assign add_sum[lane]    = {1'b0, old_byte[lane]} + {1'b0, op_byte[lane]} + {8'h00, carry_in_lane} ;
        assign carry_out_lane   = (i_mask[lane]) ? add_sum[lane][8] : carry_in_lane                       ;

        assign logic_byte[lane] = (i_param == TL_LOGIC_XOR) ? (old_byte[lane] ^ op_byte[lane]) :
                                  (i_param == TL_LOGIC_OR ) ? (old_byte[lane] | op_byte[lane]) :
                                  (i_param == TL_LOGIC_AND) ? (old_byte[lane] & op_byte[lane]) : op_byte[lane] ;

        assign result_byte[lane] = (~i_mask[lane]) ? old_byte[lane]     :
                                   (is_add       ) ? add_sum[lane][7:0] :
                                   (is_logic     ) ? logic_byte[lane]   : op_byte[lane] ;

        assign lane_differ  = (i_mask[lane] & (old_byte[lane] != op_byte[lane]))      ;
        assign lt_out_lane  = (lane_differ ) ? (old_byte[lane] < op_byte[lane]) : lt_in_lane ;
        assign top_lane_out = (i_mask[lane]) ? LANE_IDX_W'(lane) : top_lane_in        ;
    end
endgenerate

logic                   carry_chain_out ;
logic                   lt_walk         ;
logic [LANE_IDX_W -1:0] top_lane        ;

assign carry_chain_out = (gen_byte_lane[MASK_WIDTH -1].carry_out_lane) ;
assign lt_walk         = (gen_byte_lane[MASK_WIDTH -1].lt_out_lane   ) ;
assign top_lane        = (gen_byte_lane[MASK_WIDTH -1].top_lane_out  ) ;
assign o_carry_out     = (carry_chain_out                            ) ;
assign o_result        = (result_byte                                ) ;

logic sign_differ ;

assign sign_differ = (old_byte[top_lane][7] != op_byte[top_lane][7])                           ;
assign o_lt_out    = (i_last_beat & is_signed & sign_differ) ? old_byte[top_lane][7] : lt_walk ;

assign o_take_result = (is_min) ? ~o_lt_out : (is_max) ?  o_lt_out : 1'b1 ;

`ifdef SIM

    logic [TL_DBG_NAME_W -1:0] db_amo_op_name     ;
    logic [DATA_WIDTH -1:0]    db_amo_old_data    ;
    logic [DATA_WIDTH -1:0]    db_amo_operand     ;
    logic [DATA_WIDTH -1:0]    db_amo_result      ;
    logic [DATA_WIDTH /8 -1:0] db_amo_mask        ;
    logic                      db_amo_is_arith    ;
    logic                      db_amo_is_logic    ;
    logic                      db_amo_is_signed   ;
    logic                      db_amo_carry_in    ;
    logic                      db_amo_carry_out   ;
    logic                      db_amo_lt_in       ;
    logic                      db_amo_lt_out      ;
    logic                      db_amo_last_beat   ;
    logic                      db_amo_sign_differ ;
    logic [LANE_IDX_W -1:0]    db_amo_top_lane    ;
    logic                      db_amo_take_result ;

    assign db_amo_op_name     = tl_dbg_a_param_name(i_opcode, i_param) ;
    assign db_amo_old_data    = (i_old_data   )                        ;
    assign db_amo_operand     = (i_operand    )                        ;
    assign db_amo_result      = (o_result     )                        ;
    assign db_amo_mask        = (i_mask       )                        ;
    assign db_amo_is_arith    = (is_arith     )                        ;
    assign db_amo_is_logic    = (is_logic     )                        ;
    assign db_amo_is_signed   = (is_signed    )                        ;
    assign db_amo_carry_in    = (i_carry_in   )                        ;
    assign db_amo_carry_out   = (o_carry_out  )                        ;
    assign db_amo_lt_in       = (i_lt_in      )                        ;
    assign db_amo_lt_out      = (o_lt_out     )                        ;
    assign db_amo_last_beat   = (i_last_beat  )                        ;
    assign db_amo_sign_differ = (sign_differ  )                        ;
    assign db_amo_top_lane    = (top_lane     )                        ;
    assign db_amo_take_result = (o_take_result)                        ;

`endif

endmodule
