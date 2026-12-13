/*
 * Filename    : vid_link_head.sv
 * Module Name : vid_link_head
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Head bytes and sizes of the four video link transactions (REQUEST, READ_HEADER, READ_PAYLOAD, ABORT).
 */

module vid_link_head
    import vid_pkg::*;
(
    input  kind_t            i_kind        ,
    input  logic [23:0]      i_burst       ,
    input  logic [23:0]      i_offset      ,
    input  logic [5:0]       i_head_index  ,
    input  logic [15:0][7:0] i_req_body    ,
    input  logic [31:0]      i_req_crc     ,

    output logic [5:0]       o_head_count  ,
    output logic [2:0]       o_dummy_count ,
    output logic [23:0]      o_data_count  ,
    output logic [7:0]       o_head_byte   ,
    output logic [3:0]       o_head_tag
);

localparam logic [7:0] OP_REQUEST = 8'hA1 ;
localparam logic [7:0] OP_HEADER  = 8'hA2 ;
localparam logic [7:0] OP_PAYLOAD = 8'hA3 ;
localparam logic [7:0] OP_ABORT   = 8'hA4 ;

logic        is_req    ;
logic        is_hdr    ;
logic        is_pay    ;
logic [4:0]  arg_index ;

assign is_req    = (i_kind == K_REQ)         ;
assign is_hdr    = (i_kind == K_HDR)         ;
assign is_pay    = (i_kind == K_PAY)         ;
assign arg_index = 5'(i_head_index - 6'd1)   ;

assign o_head_count  = (is_req) ? 6'd21 : ((is_pay) ? 6'd4 : 6'd1)              ;
assign o_dummy_count = ((is_hdr) | (is_pay)) ? 3'd4 : 3'd0                      ;
assign o_data_count  = (is_hdr) ? 24'd32 : ((is_pay) ? i_burst : 24'd0)         ;
assign o_head_tag    = (i_head_index == 6'd0) ? 4'h8 : 4'hA                     ;

always_comb begin : head_byte_select
    o_head_byte = 8'h00 ;
    if (i_head_index == 6'd0) begin
        case (i_kind)
            K_REQ   : o_head_byte = OP_REQUEST ;
            K_HDR   : o_head_byte = OP_HEADER  ;
            K_PAY   : o_head_byte = OP_PAYLOAD ;
            default : o_head_byte = OP_ABORT   ;
        endcase
    end
    else if (is_req) begin
        o_head_byte = (arg_index < 5'd16) ? i_req_body[arg_index[3:0]] : i_req_crc[8*(arg_index[1:0]) +: 8] ;
    end
    else if (is_pay) begin
        o_head_byte = i_offset[8*(i_head_index[1:0] - 2'd1) +: 8] ;
    end
end

endmodule
