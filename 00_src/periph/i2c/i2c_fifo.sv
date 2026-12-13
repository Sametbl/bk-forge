/*
 * Filename    : i2c_fifo.sv
 * Module Name : i2c_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single clock look-ahead FIFO for the I2C command, TX and RX queues.
 */

module i2c_fifo #(
    parameter int unsigned WIDTH = 8 ,
    parameter int unsigned DEPTH = 16
)(

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,
    input  logic                   i_clear   ,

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

logic [PTR_W -1:0] wr_ptr_q ;
logic [PTR_W -1:0] rd_ptr_q ;
logic              push_ok  ;
logic              pop_ok   ;

assign o_count = (wr_ptr_q - rd_ptr_q)                     ;
assign o_empty = (wr_ptr_q == rd_ptr_q)                    ;
assign o_full  = (o_count == PTR_W'(DEPTH))                ;
assign push_ok = (i_push) & ~(o_full ) & ~(i_clear)        ;
assign pop_ok  = (i_pop ) & ~(o_empty) & ~(i_clear)        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : write_pointer_register
    if      (!i_rstn ) wr_ptr_q <= '0                  ;
    else if (i_clear ) wr_ptr_q <= '0                  ;
    else if (push_ok ) wr_ptr_q <= wr_ptr_q + PTR_W'(1) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : read_pointer_register
    if      (!i_rstn ) rd_ptr_q <= '0                  ;
    else if (i_clear ) rd_ptr_q <= '0                  ;
    else if (pop_ok  ) rd_ptr_q <= rd_ptr_q + PTR_W'(1) ;
end

logic [WIDTH -1:0] mem [DEPTH] ;

generate
    for (genvar entry = 0; entry < DEPTH; entry = entry + 1) begin : g_entry
        logic entry_write ;

        assign entry_write = (push_ok) & (wr_ptr_q[ADDR_W -1:0] == ADDR_W'(entry)) ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : entry_register
            if      (!i_rstn    ) mem[entry] <= '0        ;
            else if (entry_write) mem[entry] <= i_wr_data ;
        end
    end
endgenerate

assign o_rd_data = mem[rd_ptr_q[ADDR_W -1:0]] ;

`ifdef SIM
initial begin : parameter_checks
    if ((DEPTH < 2) || ((DEPTH & (DEPTH - 1)) != 0)) $fatal(1, "i2c_fifo: DEPTH must be a power of two, at least 2 (got %0d)", DEPTH) ;
end
`endif

endmodule
