/*
 * Filename    : uart_pkg.sv
 * Module Name : uart_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Shared types and framing helpers of the UART peripheral.
 */

`include "global_defines.svh"
package uart_pkg;

localparam int unsigned UART_DATA_W     = 9               ;
localparam int unsigned UART_RX_ENTRY_W = UART_DATA_W + 4 ;

typedef struct packed {
    logic                    noise ;
    logic                    brk   ;
    logic                    perr  ;
    logic                    ferr  ;
    logic [UART_DATA_W -1:0] data  ;
} uart_rx_entry_t ;

typedef struct packed {

    logic uarten ;
    logic txe    ;
    logic rxe    ;
    logic lbe    ;

    logic ctsen ;
    logic rtsen ;
    logic rts   ;

    logic       brk  ;
    logic       fen  ;
    logic [3:0] wlen ;
    logic       pen  ;
    logic       eps  ;
    logic       sps  ;
    logic       stp2 ;

    logic [15:0] ibrd ;
    logic [5:0]  fbrd ;

    logic over8  ;
    logic onebit ;

    logic [15:0] rtor ;
} uart_cfg_t ;

`ifdef SIM

function automatic logic [UART_DATA_W -1:0] f_data_mask(input logic [3:0] wlen);
    f_data_mask = (9'h1FF >> (4'd9 - wlen)) ;
endfunction

function automatic logic f_parity_bit(input logic [UART_DATA_W -1:0] data,
                                      input logic [3:0] wlen ,
                                      input logic       eps  ,
                                      input logic                   sps );
    logic ones ;
    ones         = ^(data & f_data_mask(wlen))       ;
    f_parity_bit = sps ? ~eps : (eps ? ones : ~ones) ;
endfunction

function automatic int unsigned f_frame_bits(input logic [3:0] wlen,
                                             input logic pen ,
                                             input logic       stp2);
    f_frame_bits = 1 + int'(wlen) + (pen ? 1 : 0) + (stp2 ? 2 : 1) ;
endfunction

function automatic logic [31:0] f_byte_merge(input logic [31:0] cur  ,
                                             input logic [31:0] wdata ,
                                             input logic [3:0] bmask);
    for (int unsigned b = 0; b < 4; b++) begin
        f_byte_merge[b *8 +: 8] = bmask[b] ? wdata[b *8 +: 8] : cur[b *8 +: 8] ;
    end
endfunction

function automatic int unsigned f_trigger_level(input logic [2:0]    sel  ,
                                                input int unsigned   depth);
    int unsigned lvl ;
    case (sel)
        3'b000  : lvl = depth / 8       ;
        3'b001  : lvl = depth / 4       ;
        3'b010  : lvl = depth / 2       ;
        3'b011  : lvl = (depth * 3) / 4 ;
        3'b100  : lvl = (depth * 7) / 8 ;
        default : lvl = depth / 2       ;
    endcase
    f_trigger_level = (lvl == 0) ? 1 : lvl ;
endfunction

`endif

endpackage
