/*
 * Filename    : writeback_arbiter.sv
 * Module Name : writeback_arbiter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Re-ordering module for Register file write ports.
 */

import riscv_pkg::*;

module writeback_arbiter #(
    parameter int unsigned MAX_SHORT_BYPASS = 8
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic         i_alu_valid         ,
    input  logic         i_bru_valid         ,
    input  logic         i_lsu_valid         ,
    input  logic         i_mul_valid         ,
    input  logic         i_div_valid         ,
    input  logic         i_fpu_valid         ,
    input  logic         i_csr_valid         ,

    output logic         o_ack_wb_lsu        ,
    output logic         o_ack_wb_mul        ,
    output logic         o_ack_wb_div        ,
    output logic         o_ack_wb_fpu        ,
    output logic         o_wb_starve         ,
    output logic [2:0]   o_wb_sel
);

logic alu_valid ;
logic bru_valid ;
logic csr_valid ;
logic req_lsu   ;
logic req_mul   ;
logic req_div   ;
logic req_fpu   ;

assign  alu_valid = i_alu_valid ;
assign  bru_valid = i_bru_valid ;
assign  csr_valid = i_csr_valid ;
assign  req_lsu   = i_lsu_valid ;
assign  req_mul   = i_mul_valid ;
assign  req_div   = i_div_valid ;
assign  req_fpu   = i_fpu_valid ;

localparam int WB_SEL_W         = 3                            ;
localparam int WB_ACK_W         = 4                            ;

logic [WB_SEL_W -1:0] wb_mux_sel ;
logic [WB_ACK_W -1:0] wb_ack     ;

always_comb begin
    if (alu_valid) begin
        wb_ack     = '0           ;
        wb_mux_sel = WB_SEL_W'(1) ;
    end
    else if (bru_valid) begin
        wb_ack     = '0           ;
        wb_mux_sel = WB_SEL_W'(2) ;
    end
    else if (csr_valid) begin
        wb_ack     = '0           ;
        wb_mux_sel = WB_SEL_W'(3) ;
    end
    else if (req_lsu) begin
        wb_ack     = WB_ACK_W'(1) ;
        wb_mux_sel = WB_SEL_W'(4) ;
    end
    else if (req_mul) begin
        wb_ack     = WB_ACK_W'(2) ;
        wb_mux_sel = WB_SEL_W'(5) ;
    end
    else if (req_div) begin
        wb_ack     = WB_ACK_W'(4) ;
        wb_mux_sel = WB_SEL_W'(6) ;
    end
    else if (req_fpu) begin
        wb_ack     = WB_ACK_W'(8) ;
        wb_mux_sel = WB_SEL_W'(7) ;
    end
    else begin
        wb_ack     = '0 ;
        wb_mux_sel = '0 ;
    end
end

logic long_pending  ;
logic short_winning ;
logic wb_collision  ;

localparam int WB_DEFER_COUNT_W = (MAX_SHORT_BYPASS < 1) ? 1 :
                                   $clog2(MAX_SHORT_BYPASS + 1);

logic [WB_DEFER_COUNT_W -1:0] short_bypass_count_q ;
logic                         force_long_grant     ;

assign long_pending  = (req_lsu   | req_mul   | req_div  | req_fpu)
                       ;
assign short_winning = (alu_valid | bru_valid | csr_valid          ) ;
assign wb_collision  = (long_pending) & (short_winning)              ;

assign force_long_grant = (wb_collision) & ((MAX_SHORT_BYPASS == 0) | (short_bypass_count_q == WB_DEFER_COUNT_W'(MAX_SHORT_BYPASS))) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : short_bypass_counter
    if      (!i_rstn                         ) short_bypass_count_q <= {WB_DEFER_COUNT_W{1'b0}} ;
    else if (!wb_collision | force_long_grant) short_bypass_count_q <= {WB_DEFER_COUNT_W{1'b0}} ;
    else                                       short_bypass_count_q <= short_bypass_count_q +
                                                                         WB_DEFER_COUNT_W'(1);
end

assign o_wb_sel = wb_mux_sel ;

assign o_ack_wb_lsu = wb_ack[0] ;
assign o_ack_wb_mul = wb_ack[1] ;
assign o_ack_wb_div = wb_ack[2] ;
assign o_ack_wb_fpu = wb_ack[3] ;
assign o_wb_starve = (force_long_grant) ;

endmodule
