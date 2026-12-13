/*
 * Filename    : vid_rx_pack.sv
 * Module Name : vid_rx_pack
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Packs payload bytes into 32-bit words and buffers them in a FIFO that a DMA drains.
 */

module vid_rx_pack #(
    parameter int unsigned FIFO_WORDS = 1024
)(

    input  logic         i_clk         ,
    input  logic         i_rstn        ,

    input  logic         i_valid       ,
    input  logic [7:0]   i_byte        ,
    input  logic         i_first       ,
    input  logic         i_last        ,
    input  logic         i_ok          ,
    input  logic         i_term        ,
    input  logic [17:0]  i_row_bytes   ,
    output logic         o_ready       ,

    output logic [$clog2(FIFO_WORDS):0] o_free  ,
    output logic         o_empty       ,

    output logic [31:0]  o_data        ,
    output logic [3:0]   o_keep        ,
    output logic         o_sof         ,
    output logic         o_eol         ,
    output logic         o_last        ,
    output logic         o_ok          ,
    output logic         o_valid       ,
    input  logic         i_ready
);

localparam int unsigned COUNT_W = $clog2(FIFO_WORDS) + 1 ;

logic [3:0][7:0] word_q       ;
logic [1:0]      held_q       ;
logic            first_q      ;
logic [17:0]     row_q        ;
logic            fifo_full    ;
logic            byte_take    ;
logic            term_take    ;
logic [17:0]     row_position ;
logic            row_end      ;

assign o_ready      = ~(fifo_full)                                                      ;
assign byte_take    = (i_valid) & (o_ready)                                             ;
assign term_take    = (i_term) & ~(i_valid) & (o_ready)                                 ;
assign row_position = (i_first) ? 18'd0 : row_q                                         ;
assign row_end      = (i_row_bytes != 18'd0) & ((row_position + 18'd1) == i_row_bytes)  ;

logic [3:0][7:0] lane_data  ;
logic [3:0]      lane_keep  ;
logic            word_done  ;
logic            push_word  ;
logic [39:0]     entry_in   ;
logic            entry_last ;
logic            entry_ok   ;
logic            entry_eol  ;
logic            entry_sof  ;

generate
    for (genvar lane = 0; lane < 4; lane = lane + 1) begin : g_lane
        assign lane_data[lane] = ((byte_take) & (held_q == 2'(lane))) ? i_byte : ((held_q > 2'(lane)) ? word_q[lane] : 8'h00) ;
        assign lane_keep[lane] = ((byte_take) ? (held_q >= 2'(lane)) : (held_q > 2'(lane)))                                   ;
    end
endgenerate

assign word_done  = ((byte_take) & ((held_q == 2'd3) | (i_last))) | (term_take)                  ;
assign push_word  = (word_done)                                                                  ;
assign entry_last = (i_last & byte_take) | (term_take)                                           ;
assign entry_ok   = (i_last) & (i_ok) & (byte_take)                                              ;
assign entry_eol  = (byte_take) & (row_end)                                                      ;
assign entry_sof  = (first_q) | ((byte_take) & (i_first))                                        ;
assign entry_in   = {entry_ok, entry_last, entry_eol, entry_sof, lane_keep, lane_data}           ;

always_ff @(posedge i_clk, negedge i_rstn) begin : word_register
    if (!i_rstn) begin
        word_q <= '0 ;
    end
    else if (byte_take) begin
        word_q[held_q] <= i_byte ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : held_register
    if      (!i_rstn   ) held_q <= 2'd0          ;
    else if (word_done ) held_q <= 2'd0          ;
    else if (byte_take ) held_q <= held_q + 2'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : first_register
    if      (!i_rstn                    ) first_q <= 1'b0 ;
    else if (word_done                  ) first_q <= 1'b0 ;
    else if ((byte_take) & (i_first)    ) first_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : row_register
    if      (!i_rstn                 ) row_q <= 18'd0                   ;
    else if (term_take               ) row_q <= 18'd0                   ;
    else if ((byte_take) & (row_end) ) row_q <= 18'd0                   ;
    else if (byte_take               ) row_q <= row_position + 18'd1    ;
end

logic [39:0]       entry_out  ;
logic [COUNT_W-1:0] fifo_count ;
logic              pop_word   ;

dma_fifo #(
    .DEPTH  (FIFO_WORDS ),
    .WIDTH  (40         )
) u_fifo (
    .i_clk    (i_clk      ),
    .i_rstn   (i_rstn     ),
    .i_clr    (1'b0       ),
    .i_push   (push_word  ),
    .i_data   (entry_in   ),
    .i_pop    (pop_word   ),
    .o_data   (entry_out  ),
    .o_full   (fifo_full  ),
    .o_empty  (o_empty    ),
    .o_count  (fifo_count )
);

assign o_free = COUNT_W'(FIFO_WORDS) - fifo_count ;

assign o_data  = entry_out[31:0]                  ;
assign o_keep  = entry_out[35:32]                 ;
assign o_sof   = entry_out[36]                    ;
assign o_eol   = entry_out[37]                    ;
assign o_last  = entry_out[38]                    ;
assign o_ok    = entry_out[39]                    ;
assign o_valid = ~(o_empty)                       ;
assign pop_word = (o_valid) & (i_ready)           ;

endmodule
