/*
 * Filename    : spi_fifo.sv
 * Module Name : spi_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single clock look-ahead FIFO for the SPI data bytes.
 */

module spi_fifo #(
    parameter int unsigned WIDTH = 8 ,
    parameter int unsigned DEPTH = 64
)(

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic                   i_flush   ,

    input  logic                   i_push    ,
    input  logic [WIDTH -1:0]      i_wr_data ,

    input  logic                   i_pop     ,
    output logic [WIDTH -1:0]      o_rd_data ,

    output logic                   o_full    ,
    output logic                   o_empty   ,
    output logic [$clog2(DEPTH):0] o_count
);

localparam int unsigned ADDR_W = $clog2(DEPTH) ;
localparam int unsigned PTR_W  = ADDR_W + 1    ;

`ifdef SIM
generate
    if ((DEPTH < 2) || ((DEPTH & (DEPTH - 1)) != 0)) begin : g_depth_check
        $error("spi_fifo: DEPTH = %0d, it must be a power of two and at least 2", DEPTH);
    end
endgenerate
`endif

logic [PTR_W -1:0] wr_ptr  ;
logic [PTR_W -1:0] rd_ptr  ;
logic              push_ok ;
logic              pop_ok  ;

assign o_count = (wr_ptr - rd_ptr)                  ;
assign o_empty = (o_count == '0)                    ;
assign o_full  = (o_count == PTR_W'(DEPTH))         ;
assign push_ok = (i_push) & ~(o_full ) & ~(i_flush) ;
assign pop_ok  = (i_pop ) & ~(o_empty) & ~(i_flush) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : wr_ptr_register
    if      (!i_rstn) wr_ptr <= '0               ;
    else if (i_flush) wr_ptr <= '0               ;
    else if (push_ok) wr_ptr <= wr_ptr + PTR_W'(1) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rd_ptr_register
    if      (!i_rstn) rd_ptr <= '0               ;
    else if (i_flush) rd_ptr <= '0               ;
    else if (pop_ok ) rd_ptr <= rd_ptr + PTR_W'(1) ;
end

logic [WIDTH -1:0] mem [DEPTH] ;

generate
    for (genvar entry = 0; entry < DEPTH; entry = entry + 1) begin : g_entry
        logic entry_write ;

        assign entry_write = (push_ok) & (wr_ptr[ADDR_W -1:0] == ADDR_W'(entry)) ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : entry_register
            if      (!i_rstn    ) mem[entry] <= '0        ;
            else if (entry_write) mem[entry] <= i_wr_data ;
        end
    end
endgenerate

assign o_rd_data = mem[rd_ptr[ADDR_W -1:0]] ;

`ifdef SIM
assert_count_max : assert property (@(posedge i_clk) disable iff (!i_rstn) (o_count <= PTR_W'(DEPTH)))
    else $error("spi_fifo: occupancy above DEPTH") ;

assert_flush_empties : assert property (@(posedge i_clk) disable iff (!i_rstn) i_flush |=> (wr_ptr == rd_ptr))
    else $error("spi_fifo: the pointers differ after a flush") ;
`endif

endmodule
