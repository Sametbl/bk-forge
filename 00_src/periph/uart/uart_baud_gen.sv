/*
 * Filename    : uart_baud_gen.sv
 * Module Name : uart_baud_gen
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fractional baud rate generator, PL011 IBRD.FBRD encoding.
 */

module uart_baud_gen (

    input  logic         i_clk          ,
    input  logic         i_rstn         ,

    input  logic         i_enable       ,
    input  logic [15:0]  i_ibrd         ,
    input  logic [5:0]   i_fbrd         ,
    input  logic         i_over8        ,

    output logic         o_sample_tick
);

localparam int unsigned FracW = 6          ;
localparam int unsigned DivW  = 16 + FracW ;
localparam int unsigned AccW  = DivW + 1   ;

logic [DivW -1:0] divisor     ;
logic [DivW -1:0] div_min     ;
logic [DivW -1:0] divisor_eff ;
logic             divisor_low ;
logic [6:0]       increment   ;

assign div_min     = (i_over8) ? DivW'(32) : DivW'(64) ;
assign divisor     = {i_ibrd, i_fbrd}                  ;
assign divisor_low = (divisor < div_min)               ;
assign divisor_eff = (divisor_low) ? div_min : divisor ;
assign increment   = (i_over8) ? 7'd32 : 7'd64         ;

logic [AccW -1:0] acc         ;
logic [AccW -1:0] acc_next    ;
logic             acc_reached ;

logic [DivW -1:0] divisor_prev_q ;
logic             over8_prev_q   ;
logic             divisor_change ;

assign acc_next       = acc + AccW'(increment)                                 ;
assign acc_reached    = (acc_next >= AccW'(divisor_eff))                       ;
assign divisor_change = (divisor != divisor_prev_q) | (i_over8 != over8_prev_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : divisor_history_register
    if (!i_rstn) begin
        divisor_prev_q <= '0      ;
        over8_prev_q   <= 1'b0    ;
    end
    else begin
        divisor_prev_q <= divisor ;
        over8_prev_q   <= i_over8 ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : accumulator_register
    if      (!i_rstn       ) acc <= '0                             ;
    else if (!i_enable     ) acc <= '0                             ;
    else if (divisor_change) acc <= '0                             ;
    else if (acc_reached   ) acc <= acc_next - AccW'(divisor_eff)  ;
    else                     acc <= acc_next                       ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_tick_register
    if      (!i_rstn  ) o_sample_tick <= 1'b0        ;
    else if (!i_enable) o_sample_tick <= 1'b0        ;
    else                o_sample_tick <= acc_reached ;
end

endmodule
