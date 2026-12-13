/*
 * Filename    : debug_program_buffer.sv
 * Module Name : debug_program_buffer
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Internal instruction-response window for Debug Program Buffer execution.
 */

import debug_pkg::*;

module debug_program_buffer (

    input  logic              i_clk               ,
    input  logic              i_rstn              ,

    input  logic              i_exec_active       ,
    input  debug_progbuf_t    i_program_buffer    ,

    input  logic [31:0]       i_req_addr          ,
    input  logic              i_req_valid         ,
    output logic              o_req_select        ,
    output logic              o_req_ready         ,

    output logic [31:0]       o_rsp_data          ,
    output logic              o_rsp_valid         ,
    input  logic              i_rsp_ready
);

logic       in_window           ;
logic       req_is_program_word ;
logic [2:0] req_index           ;

assign in_window           = (i_req_addr >= DEBUG_PROGBUF_BASE) & (i_req_addr <= DEBUG_PROGBUF_WINDOW_LAST) ;
assign req_is_program_word = (i_req_addr < (DEBUG_PROGBUF_BASE + 32'(DEBUG_PROGBUF_SIZE * 4))) ;
assign req_index           = (i_req_addr[4:2])                                                 ;
assign o_req_select        = (i_exec_active) & (in_window)                                     ;

logic req_accept  ;
logic rsp_consume ;
logic rsp_valid_q ;

assign rsp_consume = ( rsp_valid_q) & (i_rsp_ready)                  ;
assign o_req_ready = (~rsp_valid_q) | (rsp_consume)                  ;
assign req_accept  = (i_req_valid ) & (o_req_select) & (o_req_ready) ;

logic [31:0] req_data ;

always_comb begin : program_buffer_read_mux
    if (req_is_program_word) req_data = i_program_buffer[req_index] ;
    else                     req_data = DEBUG_IMPLICIT_EBREAK       ;
end

logic [31:0] rsp_data_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : response_valid_register
    if      (!i_rstn    ) rsp_valid_q <= 1'b0 ;
    else if (req_accept ) rsp_valid_q <= 1'b1 ;
    else if (rsp_consume) rsp_valid_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : response_data_register
    if      (!i_rstn   ) rsp_data_q <= DEBUG_IMPLICIT_EBREAK ;
    else if (req_accept) rsp_data_q <= req_data              ;
end

assign o_rsp_data  = rsp_data_q  ;
assign o_rsp_valid = rsp_valid_q ;

`ifdef SIM
a_request_word_aligned: assert property (@(posedge i_clk) disable iff (!i_rstn)
    req_accept |-> (i_req_addr[1:0] == 2'b00))
  else $error("debug_program_buffer: instruction request is not word aligned");

a_response_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_rsp_valid & (~i_rsp_ready) |=> $stable(o_rsp_data))
  else $error("debug_program_buffer: response changed while backpressured");
`endif

endmodule
