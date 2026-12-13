/*
 * Filename    : uart_fifo.sv
 * Module Name : uart_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single clock look-ahead FIFO for the UART character buffers.
 */

module uart_fifo #(
    parameter int unsigned WIDTH = 13 ,
    parameter int unsigned DEPTH = 32
)(

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic                   i_flush   ,

    input  logic [$clog2(DEPTH):0] i_limit   ,

    input  logic                   i_push    ,
    input  logic [WIDTH -1:0]      i_wr_data ,

    input  logic                   i_pop     ,
    output logic [WIDTH -1:0]      o_rd_data ,

    output logic                   o_full    ,
    output logic                   o_empty   ,
    output logic [$clog2(DEPTH):0] o_count
);

localparam int unsigned AddrW = $clog2(DEPTH) ;
localparam int unsigned PtrW  = AddrW + 1     ;

logic [PtrW -1:0] wr_ptr      ;
logic [PtrW -1:0] rd_ptr      ;
logic [PtrW -1:0] count       ;
logic [PtrW -1:0] limit       ;
logic             limit_zero  ;
logic             limit_large ;
logic             push_ok     ;
logic             pop_ok      ;

assign count       = (wr_ptr - rd_ptr)         ;
assign limit_zero  = (i_limit == '0)           ;
assign limit_large = (i_limit >  PtrW'(DEPTH)) ;

always_comb begin : limit_clamp
    if      (limit_zero ) limit = PtrW'(1)     ;
    else if (limit_large) limit = PtrW'(DEPTH) ;
    else                  limit = i_limit      ;
end

assign o_empty = (count == '0   )                   ;
assign o_full  = (count >= limit)                   ;
assign o_count = (count)                            ;
assign push_ok = (i_push) & ~(o_full ) & ~(i_flush) ;
assign pop_ok  = (i_pop ) & ~(o_empty) & ~(i_flush) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : wr_ptr_register
    if      (!i_rstn) wr_ptr <= '0                ;
    else if (i_flush) wr_ptr <= '0                ;
    else if (push_ok) wr_ptr <= wr_ptr + PtrW'(1) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rd_ptr_register
    if      (!i_rstn) rd_ptr <= '0                ;
    else if (i_flush) rd_ptr <= '0                ;
    else if (pop_ok ) rd_ptr <= rd_ptr + PtrW'(1) ;
end

logic [WIDTH -1:0] mem [DEPTH] ;

generate
    for (genvar entry = 0; entry < DEPTH; entry = entry + 1) begin : g_entry
        logic entry_write ;

        assign entry_write = (push_ok) & (wr_ptr[AddrW -1:0] == AddrW'(entry)) ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : entry_register
            if      (!i_rstn    ) mem[entry] <= '0        ;
            else if (entry_write) mem[entry] <= i_wr_data ;
        end
    end
endgenerate

assign o_rd_data = mem[rd_ptr[AddrW -1:0]] ;

a_no_overflow: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (i_push & o_full & ~i_flush) |=> $stable(wr_ptr)
) else $error("uart_fifo: a push into a full FIFO moved the write pointer");

a_no_underflow: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (i_pop & o_empty & ~i_flush) |=> $stable(rd_ptr)
) else $error("uart_fifo: a pop from an empty FIFO moved the read pointer");

a_count_in_range: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_count <= PtrW'(DEPTH))
) else $error("uart_fifo: occupancy above DEPTH");

a_flush_empties: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_flush |=> o_empty
) else $error("uart_fifo: a flush did not empty the FIFO");
endmodule
