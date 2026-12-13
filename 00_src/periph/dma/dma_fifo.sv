/*
 * Filename    : dma_fifo.sv
 * Module Name : dma_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : First-word-fall-through synchronous FIFO.
 */

module dma_fifo #(
    parameter int DEPTH = 32 ,
    parameter int WIDTH = 32
)(

    input  logic                    i_clk   ,
    input  logic                    i_rstn  ,
    input  logic                    i_clr   ,

    input  logic                    i_push  ,
    input  logic [WIDTH -1:0]       i_data  ,

    input  logic                    i_pop   ,
    output logic [WIDTH -1:0]       o_data  ,

    output logic                    o_full  ,
    output logic                    o_empty ,
    output logic [$clog2(DEPTH):0]  o_count
);

localparam int AW = $clog2(DEPTH) ;

logic [AW:0] wr_ptr_q   ;
logic [AW:0] rd_ptr_q   ;
logic [AW:0] count      ;
logic        fifo_full  ;
logic        fifo_empty ;
logic        push_ok    ;
logic        pop_ok     ;

assign count      = (wr_ptr_q - rd_ptr_q)        ;
assign fifo_full  = (count == (AW+1)'(DEPTH))    ;
assign fifo_empty = (count == '0)                ;
assign push_ok    = (i_push) & (~fifo_full )     ;
assign pop_ok     = (i_pop ) & (~fifo_empty)     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : write_pointer
    if      (!i_rstn) wr_ptr_q <= '0             ;
    else if (i_clr  ) wr_ptr_q <= '0             ;
    else if (push_ok) wr_ptr_q <= wr_ptr_q + 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : read_pointer
    if      (!i_rstn) rd_ptr_q <= '0             ;
    else if (i_clr  ) rd_ptr_q <= '0             ;
    else if (pop_ok ) rd_ptr_q <= rd_ptr_q + 1'b1 ;
end

logic [WIDTH -1:0] mem [DEPTH] ;

always_ff @(posedge i_clk) begin : storage_write
    if (push_ok) mem[wr_ptr_q[AW -1:0]] <= i_data ;
end

assign o_data  = mem[rd_ptr_q[AW -1:0]] ;
assign o_full  = fifo_full             ;
assign o_empty = fifo_empty            ;
assign o_count = count                 ;

endmodule
