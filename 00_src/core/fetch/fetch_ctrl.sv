/*
 * Filename    : fetch_ctrl.sv
 * Module Name : fetch_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fetch address generation and Instruction Memory handshake control.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module fetch_ctrl #(
    parameter logic [31:0] BOOT_ADDR = `PROG_START_ADDR
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic [31:0]  i_bru_redirect_pc   ,
    input  logic         i_branch_miss       ,

    input  logic         i_debug_stop        ,
    input  logic         i_debug_redirect    ,
    input  logic [31:0]  i_debug_pc          ,

    input  logic         i_queue_ready       ,
    input  logic         i_queue_turn_ready  ,

    input  logic         i_imem_valid        ,
    input  logic         i_cache_maint_busy  ,
    input  logic         i_imem_ready        ,
    input  logic         i_imem_issued       ,

    output logic [31:0]  o_fetch_imem_addr   ,
    output logic [3:0]   o_fetch_imem_bmsk   ,
    output logic         o_fetch_imem_valid  ,
    output logic         o_fetch_imem_ready  ,

    input  logic [31:0]  i_trap_vector       ,
    input  logic [31:0]  i_trap_return_pc    ,
    input  logic         i_trap_taken        ,
    input  logic         i_return_from_trap  ,

    input  logic         i_refetch_taken     ,
    input  logic [31:0]  i_refetch_pc        ,

    input  logic         i_prd_ready         ,
    input  logic [31:0]  i_prd_target        ,
    input  logic         i_prd_taken         ,
    output logic [31:0]  o_prd_pc            ,
    output logic         o_prd_pc_valid      ,

    output logic [31:0]  o_curr_pc           ,
    output logic         o_curr_pc_valid     ,
    output logic         o_turn_req          ,
    output logic [31:0]  o_turn_pc           ,
    output logic         o_turn_sequential   ,
    output logic [31:0]  o_next_pc           ,
    output logic         o_fetch_idle        ,
    output logic         o_flush             ,
    output logic         o_request_stale     ,
    output logic         o_fecth_misalign
);

typedef enum logic [1:0] {
    INIT_PC  ,
    REQUEST  ,
    RESPONSE
} state_t ;

state_t      curr_state        ;
state_t      next_state        ;
logic        INIT_PC_st        ;
logic        REQUEST_st        ;
logic        RESPONSE_st       ;
logic        flush             ;
logic        imem_req_accept   ;
logic        imem_rsq_accept   ;
logic        req_inflight      ;
logic        discard_q         ;
logic        response_turn_req ;
logic        late_redirect     ;
logic [31:0] turn_pc           ;

assign flush         = (i_branch_miss | i_trap_taken | i_return_from_trap | i_refetch_taken | i_debug_redirect) ;
assign late_redirect = i_trap_taken | i_return_from_trap | i_refetch_taken | i_debug_redirect                   ;

assign imem_req_accept   = (i_imem_issued) & (i_imem_ready)                     ;
assign imem_rsq_accept   = (o_fetch_imem_ready) & (i_imem_valid)                ;
assign req_inflight      = (REQUEST_st & o_fetch_imem_valid) | (RESPONSE_st)    ;
assign response_turn_req = (RESPONSE_st & imem_rsq_accept & i_queue_turn_ready) ;

logic request_block_q   ;
logic request_block_en  ;
logic request_wait_q    ;
logic request_block_now ;

assign request_block_en = ~(o_fetch_imem_valid & ~i_imem_ready) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_block_register
    if      (!i_rstn         ) request_block_q <= 1'b0                              ;
    else if (request_block_en) request_block_q <= i_cache_maint_busy | i_debug_stop ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : request_wait_register
    if      (!i_rstn                          ) request_wait_q <= 1'b0 ;
    else if (o_fetch_imem_valid & i_imem_ready) request_wait_q <= 1'b0 ;
    else if (o_fetch_imem_valid               ) request_wait_q <= 1'b1 ;
end

assign request_block_now = (request_block_q) | ((i_cache_maint_busy | i_debug_stop) & ~request_wait_q) ;

logic [31:0] next_pc_d       ;
logic [31:0] pc_fetch        ;
logic [31:0] pc_fetch_next   ;
logic        pc_fetch_reg_en ;
logic [31:0] pc_plus4        ;
logic        prd_redirect    ;

prim_adder_32bit  u_pc_plus4_adder (
        .i_a     ({pc_fetch[31:2], 2'b00} ),
        .i_b     (32'd4                   ),
        .i_sub   (1'b0                    ),
        .o_sum   (pc_plus4                ),
        .o_cout  (                        )
);

assign prd_redirect = (i_prd_taken) & (i_prd_ready) ;

always_comb begin : next_pc_mux
    if      (INIT_PC_st        ) next_pc_d = BOOT_ADDR         ;
    else if (i_debug_redirect  ) next_pc_d = i_debug_pc        ;
    else if (i_trap_taken      ) next_pc_d = i_trap_vector     ;
    else if (i_return_from_trap) next_pc_d = i_trap_return_pc  ;
    else if (i_refetch_taken   ) next_pc_d = i_refetch_pc      ;
    else if (i_branch_miss     ) next_pc_d = i_bru_redirect_pc ;
    else if (prd_redirect      ) next_pc_d = i_prd_target      ;
    else                         next_pc_d = pc_plus4          ;
end

assign pc_fetch_reg_en = (INIT_PC_st) | (flush) | (imem_rsq_accept & ~discard_q) ;

prim_register #(.WIDTH(32), .RESET_VAL(BOOT_ADDR)) u_pc_fetch_reg (
    .i_clk   (i_clk           ),
    .i_rstn  (i_rstn          ),
    .i_en    (pc_fetch_reg_en ),
    .i_d     (next_pc_d       ),
    .o_q     (pc_fetch        )
);
always_comb begin
    if      (pc_fetch_reg_en) pc_fetch_next = next_pc_d ;
    else                      pc_fetch_next = pc_fetch  ;
end

assign o_prd_pc       = (pc_fetch_next  ) ;
assign o_prd_pc_valid = (pc_fetch_reg_en) ;

logic [31:0] imem_addr_d      ;
logic [31:0] imem_addr_q      ;
logic        imem_addr_reg_en ;

assign imem_addr_d      = {pc_fetch_next[31:2], 2'b00}                                ;
assign imem_addr_reg_en = (response_turn_req) | ~(o_fetch_imem_valid & ~i_imem_ready) ;

prim_register #(.WIDTH(32), .RESET_VAL(BOOT_ADDR)) u_imem_addr_reg (
    .i_clk   (i_clk            ),
    .i_rstn  (i_rstn           ),
    .i_en    (imem_addr_reg_en ),
    .i_d     (imem_addr_d      ),
    .o_q     (imem_addr_q      )
);

always_comb begin : turnover_pc_selection
    if      (i_branch_miss) turn_pc = i_bru_redirect_pc ;
    else if (discard_q    ) turn_pc = pc_fetch          ;
    else if (prd_redirect ) turn_pc = i_prd_target      ;
    else                    turn_pc = pc_plus4          ;
end
assign o_fetch_imem_addr  = response_turn_req ? {turn_pc[31:2], 2'b00} : imem_addr_q                                     ;
assign o_fetch_imem_bmsk  = (4'b1111    )                                                                                ;
assign o_fetch_imem_valid = ((REQUEST_st & i_queue_ready) | (response_turn_req & ~late_redirect)) & ~(request_block_now) ;
assign o_fetch_imem_ready = (RESPONSE_st)                                                                                ;

logic discard_set ;
logic discard_clr ;
logic fetch_push  ;

assign discard_set = (flush) & (req_inflight) & ~(imem_rsq_accept) ;
assign discard_clr = (imem_rsq_accept)                             ;

prim_register_clr #(.WIDTH(1)) u_discard_reg (
    .i_clk    (i_clk       ),
    .i_rstn   (i_rstn      ),
    .i_en     (discard_set ),
    .i_clear  (discard_clr ),
    .i_d      (1'b1        ),
    .o_q      (discard_q   )
);

logic stale_request_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : stale_request_register
    if      (!i_rstn                                           ) stale_request_q <= 1'b0 ;
    else if ((flush) & (o_fetch_imem_valid & ~i_imem_ready)    ) stale_request_q <= 1'b1 ;
    else if (~(o_fetch_imem_valid & ~i_imem_ready)             ) stale_request_q <= 1'b0 ;
end

assign fetch_push = (imem_rsq_accept) & ~(discard_q) & ~(flush) ;

assign INIT_PC_st  = (curr_state == INIT_PC  ) ;
assign REQUEST_st  = (curr_state == REQUEST  ) ;
assign RESPONSE_st = (curr_state == RESPONSE ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (!i_rstn) curr_state <= INIT_PC    ;
    else              curr_state <= next_state ;
end

always_comb begin
  case(curr_state)
    INIT_PC  : if      (i_prd_ready                      ) next_state = REQUEST  ;
               else                                        next_state = INIT_PC  ;

    REQUEST  : if      (imem_req_accept                  ) next_state = RESPONSE ;
               else                                        next_state = REQUEST  ;

    RESPONSE : if      (imem_rsq_accept & imem_req_accept) next_state = RESPONSE ;
               else if (imem_rsq_accept                  ) next_state = REQUEST  ;
               else                                        next_state = RESPONSE ;

    default  :                                             next_state = INIT_PC  ;
  endcase
end

assign o_curr_pc       = (pc_fetch  )                         ;

assign o_turn_req        = (response_turn_req)                           ;
assign o_turn_pc         = (turn_pc          )                           ;
assign o_turn_sequential = ~(i_branch_miss) & ~(discard_q) & ~(prd_redirect) ;
assign o_curr_pc_valid = (fetch_push)                         ;
assign o_next_pc       = (pc_fetch  )                         ;
assign o_fetch_idle    = (REQUEST_st) & (~o_fetch_imem_valid) ;
assign o_flush         = (flush     )                         ;
assign o_request_stale = (stale_request_q)                    ;

assign o_fecth_misalign = (fetch_push) & (pc_fetch[0]) ;

`ifdef SIM

a_req_addr_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_fetch_imem_valid && !i_imem_ready) |=> $stable(o_fetch_imem_addr))
  else $error("fetch_ctrl: IMEM request address changed before it was accepted");

a_req_valid_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_fetch_imem_valid && !i_imem_ready) |=> o_fetch_imem_valid)
  else $error("fetch_ctrl: IMEM request valid retracted before it was accepted");

a_single_outstanding: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (RESPONSE_st && o_fetch_imem_valid) |-> imem_rsq_accept)
  else $error("fetch_ctrl: a second request was issued while one was still outstanding");

a_no_fetch_while_blocked: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (request_block_q) |-> !o_fetch_imem_valid)
  else $error("fetch_ctrl: a fetch was issued while maintenance or Debug stop was active");

a_no_new_fetch_on_block: assert property (@(posedge i_clk) disable iff (!i_rstn)
    ((i_cache_maint_busy || i_debug_stop) && !request_wait_q) |-> !o_fetch_imem_valid)
  else $error("fetch_ctrl: a new fetch escaped on the first blocked cycle");

a_rsp_expected: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (imem_rsq_accept) |-> RESPONSE_st)
  else $error("fetch_ctrl: response consumed outside of the RESPONSE state");

a_discard_holds_pc: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (imem_rsq_accept && discard_q && !flush) |=> $stable(o_curr_pc))
  else $error("fetch_ctrl: the fetch PC advanced past the redirect target on a discarded response");

a_req_word_aligned: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_fetch_imem_valid) |-> (o_fetch_imem_addr[1:0] == 2'b00))
  else $error("fetch_ctrl: IMEM request address is not word aligned");
`endif

endmodule
