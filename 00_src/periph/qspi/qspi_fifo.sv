/*
 * Filename    : qspi_fifo.sv
 * Module Name : qspi_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single clock look-ahead FIFO for the QSPI data: 0 to 4 entries pushed and popped per clock.
 */

module qspi_fifo #(
    parameter int unsigned WIDTH = 8 ,
    parameter int unsigned DEPTH = 32
)(

    input  logic                   i_clk        ,
    input  logic                   i_rstn       ,
    input  logic                   i_flush      ,

    input  logic [2:0]             i_push_count ,
    input  logic [3:0][WIDTH -1:0] i_wr_data    ,

    input  logic [2:0]             i_pop_count  ,
    output logic [3:0][WIDTH -1:0] o_rd_data    ,

    output logic                   o_full       ,
    output logic                   o_empty      ,
    output logic [$clog2(DEPTH):0] o_count
);

localparam int unsigned ADDR_W = $clog2(DEPTH) ;
localparam int unsigned PTR_W  = ADDR_W + 1    ;

`ifdef SIM
generate
    if ((DEPTH < 4) || ((DEPTH & (DEPTH - 1)) != 0)) begin : g_depth_check
        $error("qspi_fifo: DEPTH = %0d, it must be a power of two and at least 4", DEPTH);
    end
endgenerate
`endif

logic [PTR_W -1:0] wr_ptr  ;
logic [PTR_W -1:0] rd_ptr  ;
logic              push_ok ;
logic              pop_ok  ;

assign o_count = (wr_ptr - rd_ptr)                                                              ;
assign o_empty = (o_count == '0)                                                                ;
assign o_full  = (o_count == PTR_W'(DEPTH))                                                     ;
assign push_ok = (i_push_count != 3'd0) & ((8'(o_count) + 8'(i_push_count)) <= 8'(DEPTH)) & ~(i_flush) ;
assign pop_ok  = (i_pop_count  != 3'd0) & (8'(i_pop_count) <= 8'(o_count)) & ~(i_flush)                  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : wr_ptr_register
    if      (!i_rstn) wr_ptr <= '0                         ;
    else if (i_flush) wr_ptr <= '0                         ;
    else if (push_ok) wr_ptr <= wr_ptr + PTR_W'(i_push_count) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rd_ptr_register
    if      (!i_rstn) rd_ptr <= '0                         ;
    else if (i_flush) rd_ptr <= '0                         ;
    else if (pop_ok ) rd_ptr <= rd_ptr + PTR_W'(i_pop_count)  ;
end

logic [WIDTH -1:0] mem [DEPTH] ;

generate
    for (genvar entry = 0; entry < DEPTH; entry = entry + 1) begin : g_entry
        logic [ADDR_W -1:0] slot        ;
        logic               entry_write ;

        assign slot        = ADDR_W'(entry) - wr_ptr[ADDR_W -1:0]                 ;
        assign entry_write = (push_ok) & (32'(slot) < 32'(i_push_count))                  ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : entry_register
            if      (!i_rstn    ) mem[entry] <= '0                                      ;
            else if (entry_write) mem[entry] <= i_wr_data[slot[1:0]] ;
        end
    end

    for (genvar ahead = 0; ahead < 4; ahead = ahead + 1) begin : g_look_ahead
        assign o_rd_data[ahead] = mem[rd_ptr[ADDR_W -1:0] + ADDR_W'(ahead)] ;
    end
endgenerate

`ifdef SIM
assert_count_max : assert property (@(posedge i_clk) disable iff (!i_rstn) (o_count <= PTR_W'(DEPTH)))
    else $error("qspi_fifo: occupancy above DEPTH") ;

assert_flush_empties : assert property (@(posedge i_clk) disable iff (!i_rstn) i_flush |=> (wr_ptr == rd_ptr))
    else $error("qspi_fifo: the pointers differ after a flush") ;

assert_count_args : assert property (@(posedge i_clk) disable iff (!i_rstn) (i_push_count <= 3'd4) & (i_pop_count <= 3'd4))
    else $error("qspi_fifo: push or pop count above 4") ;
`endif

endmodule
