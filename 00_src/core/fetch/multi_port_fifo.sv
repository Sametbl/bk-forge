/*
 * Filename    : multi_port_fifo.sv
 * Module Name : multi_port_fifo
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the multi port fifo block.
 */

module multi_port_fifo #(
    parameter int unsigned DATA_W                = 16   ,
    parameter int unsigned DEPTH                 = 8
) (

    input  logic                   i_clk               ,
    input  logic                   i_rstn              ,

    input  logic                   i_clear             ,

    input  logic                   i_wr_en0            ,
    input  logic                   i_wr_en1            ,
    input  logic [DATA_W -1:0]     i_wr_data0          ,
    input  logic [DATA_W -1:0]     i_wr_data1          ,

    input  logic                   i_rd_en0            ,
    input  logic                   i_rd_en1            ,
    output logic [DATA_W -1:0]     o_rd_data0          ,
    output logic [DATA_W -1:0]     o_rd_data1          ,
    output logic                   o_rd_valid0         ,
    output logic                   o_rd_valid1         ,

    output logic                   o_full              ,
    output logic                   o_empty             ,
    output logic                   o_error             ,
    output logic                   o_err_ovf           ,
    output logic [$clog2(DEPTH):0] o_count
);

localparam int unsigned PointerWidth = $clog2(DEPTH)     ;
localparam int unsigned CounterWidth = $clog2(DEPTH) + 1 ;

logic [DATA_W -1:0]       mem [DEPTH] ;
logic [PointerWidth -1:0] wr_ptr      ;
logic [PointerWidth -1:0] rd_ptr      ;
logic [CounterWidth -1:0] count       ;

logic [1:0]            pop_request    ;
logic                  pop_valid      ;
logic [1:0]            pop_effective  ;
logic [1:0]            push_request   ;
logic                  push_valid     ;
logic [1:0]            push_effective ;
logic [CounterWidth:0] space          ;
logic [DATA_W -1:0]    wr_first_data  ;

assign pop_request  = {1'b0, i_rd_en0} + {1'b0, i_rd_en1} ;
assign push_request = {1'b0, i_wr_en0} + {1'b0, i_wr_en1} ;

always_comb begin : effective_pop_count
    pop_valid     = 1'b0 ;
    pop_effective = 2'd0 ;

    case (pop_request)
        2'd1: begin
            pop_valid = (count >= CounterWidth'(1)) ;
            if      (pop_valid & (~i_clear)) pop_effective = 2'd1 ;
        end
        2'd2: begin
            pop_valid = (count >= CounterWidth'(2)) ;
            if      (pop_valid & (~i_clear)) pop_effective = 2'd2 ;
        end
        default: begin
            pop_valid     = 1'b0 ;
            pop_effective = 2'd0 ;
        end
    endcase
end

assign space = (CounterWidth+1)'(DEPTH) - (CounterWidth+1)'(count) + (CounterWidth+1)'(pop_effective) ;

always_comb begin : effective_push_count
    push_valid     = 1'b0 ;
    push_effective = 2'd0 ;

    case (push_request)
        2'd1: begin
            push_valid = (space >= (CounterWidth+1)'(1)) ;
            if      (push_valid & (~i_clear)) push_effective = 2'd1 ;
        end
        2'd2: begin
            push_valid = (space >= (CounterWidth+1)'(2)) ;
            if      (push_valid & (~i_clear)) push_effective = 2'd2 ;
        end
        default: begin
            push_valid     = 1'b0 ;
            push_effective = 2'd0 ;
        end
    endcase
end

assign wr_first_data = (i_wr_en0) ? i_wr_data0 : i_wr_data1 ;

always_ff @(posedge i_clk, negedge i_rstn) begin
    if (!i_rstn) begin
        for (int unsigned k = 0; k < DEPTH; k++) mem[k] <= '0;
    end
    else if (i_clear) begin
        for (int unsigned k = 0; k < DEPTH; k++) mem[k] <= '0;
    end
    else begin
        if      (push_effective >  2'd0) mem[wr_ptr] <= wr_first_data ;
        if      (push_effective == 2'd2) mem[PointerWidth'(wr_ptr +PointerWidth'(1))] <= i_wr_data1 ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin
    if (!i_rstn) begin
        wr_ptr <= '0 ;
        rd_ptr <= '0 ;
        count  <= '0 ;
    end
    else if (i_clear) begin
        wr_ptr <= '0 ;
        rd_ptr <= '0 ;
        count  <= '0 ;
    end
    else begin
        wr_ptr <= PointerWidth'(wr_ptr + PointerWidth'(push_effective))                ;
        rd_ptr <= PointerWidth'(rd_ptr + PointerWidth'(pop_effective))                 ;
        count  <= count + CounterWidth'(push_effective) - CounterWidth'(pop_effective) ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin
    if (!i_rstn) begin
        o_error   <= 1'b0 ;
        o_err_ovf <= 1'b0 ;
    end
    else if (i_clear) begin
        o_error   <= 1'b0 ;
        o_err_ovf <= 1'b0 ;
    end
    else begin
        o_error   <= (CounterWidth'(pop_request)      > count) ;
        o_err_ovf <= ((CounterWidth+1)'(push_request) > space) ;
    end
end

always_comb begin
    o_rd_valid0 = (count >= CounterWidth'(1)) ;
    o_rd_valid1 = (count >= CounterWidth'(2)) ;
end

assign o_rd_data0 = mem[rd_ptr]                                  ;
assign o_rd_data1 = mem[PointerWidth'(rd_ptr +PointerWidth'(1))] ;
assign o_full  = (count == CounterWidth'(DEPTH)) ;
assign o_empty = (count == CounterWidth'(0))     ;
assign o_count = count                           ;

`ifdef SIM
initial begin
  if (DEPTH < 4 || (DEPTH & (DEPTH - 1)) != 0)
    $fatal(1, "multi_port_fifo: DEPTH must be a power of two and >= 4");
end

a_no_overflow: assert property (@(posedge i_clk) disable iff (!i_rstn)
    count <= CounterWidth'(DEPTH))
  else $error("multi_port_fifo: occupancy=%0d exceeded DEPTH=%0d push_req=%0d push_eff=%0d pop_req=%0d pop_eff=%0d space=%0d",
              count, DEPTH, push_request, push_effective ,
              pop_request, pop_effective, space);

a_pop_when_empty: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_empty && !i_clear && (i_rd_en0 || i_rd_en1)) |=> o_error)
  else $error("pop while empty did not raise o_error");

a_valid_ordering: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_rd_valid1 |-> o_rd_valid0)
  else $error("o_rd_valid1 asserted without o_rd_valid0");

a_valid0_matches_count: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_rd_valid0 == (count >= CounterWidth'(1)))
  else $error("o_rd_valid0 disagrees with occupancy");

a_pop_needs_valid: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (i_rd_en0 && i_rd_en1 && !o_rd_valid1 && !i_clear) |=> o_error)
  else $error("double pop without two valid entries did not raise o_error");

a_clear_empties: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_clear |=> (o_empty && (o_count == CounterWidth'(0))))
  else $error("clear did not empty the FIFO");

a_clear_invalidates: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_clear |=> (!o_rd_valid0 && !o_rd_valid1))
  else $error("read ports still valid after clear");

a_clear_no_error: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_clear |=> (!o_error && !o_err_ovf))
  else $error("clear raised an error flag for a dropped request");

a_clear_beats_push: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (i_clear) |-> (push_effective == 2'd0 && pop_effective == 2'd0))
  else $error("push or pop took effect during clear");
`endif

endmodule
