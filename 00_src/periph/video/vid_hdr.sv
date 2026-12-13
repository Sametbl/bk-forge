/*
 * Filename    : vid_hdr.sv
 * Module Name : vid_hdr
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Stores the 32-byte response header of the video link and splits it into its fields.
 */

module vid_hdr (

    input  logic         i_clk        ,
    input  logic         i_rstn       ,

    input  logic         i_take       ,
    input  logic [4:0]   i_index      ,
    input  logic [7:0]   i_byte       ,
    input  logic [31:0]  i_crc        ,

    input  logic [31:0]  i_req_id     ,
    input  logic [15:0]  i_req_x      ,
    input  logic [15:0]  i_req_y      ,
    input  logic [15:0]  i_req_w      ,
    input  logic [15:0]  i_req_h      ,
    input  logic [1:0]   i_req_mode   ,
    input  logic [15:0]  i_req_tag    ,
    input  logic [31:0]  i_expect_len ,

    output logic [31:0]  o_frame_id   ,
    output logic [15:0]  o_x          ,
    output logic [15:0]  o_y          ,
    output logic [15:0]  o_width      ,
    output logic [15:0]  o_height     ,
    output logic [7:0]   o_format     ,
    output logic [7:0]   o_result     ,
    output logic [15:0]  o_sequence   ,
    output logic [31:0]  o_length     ,
    output logic [31:0]  o_pay_crc    ,

    output logic         o_header_bad   ,
    output logic         o_result_stale ,
    output logic         o_result_other ,
    output logic         o_id_bad       ,
    output logic         o_len_bad
);

logic [31:0][7:0] header_q ;
logic             magic_ok ;
logic             crc_ok   ;

generate
    for (genvar byte_index = 0; byte_index < 32; byte_index = byte_index + 1) begin : g_byte
        logic [7:0] value_q ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : byte_register
            if      (!i_rstn                                         ) value_q <= 8'h00  ;
            else if ((i_take) & (i_index == 5'(byte_index))          ) value_q <= i_byte ;
        end

        assign header_q[byte_index] = value_q ;
    end
endgenerate

assign magic_ok   = (header_q[0] == 8'h42) & (header_q[1] == 8'h46) & (header_q[2] == 8'h56) & (header_q[3] == 8'h31) ;
assign crc_ok     = ({header_q[31], header_q[30], header_q[29], header_q[28]} == i_crc)                                  ;
assign o_frame_id = {header_q[7], header_q[6], header_q[5], header_q[4]}                                                 ;
assign o_x        = {header_q[9], header_q[8]}                                                                           ;
assign o_y        = {header_q[11], header_q[10]}                                                                         ;
assign o_width    = {header_q[13], header_q[12]}                                                                         ;
assign o_height   = {header_q[15], header_q[14]}                                                                         ;
assign o_format   = header_q[16]                                                                                         ;
assign o_result   = header_q[17]                                                                                         ;
assign o_sequence = {header_q[19], header_q[18]}                                                                         ;
assign o_length   = {header_q[23], header_q[22], header_q[21], header_q[20]}                                             ;
assign o_pay_crc  = {header_q[27], header_q[26], header_q[25], header_q[24]}                                             ;

logic        full_request ;
logic        geometry_ok  ;
logic [32:0] area_bytes   ;
logic        length_ok    ;

assign full_request   = (i_req_w == 16'h0) & (i_req_h == 16'h0)                                                       ;
assign geometry_ok    = (o_width != 16'h0) & (o_height != 16'h0)
                      & ((full_request) ? ((o_x == 16'h0) & (o_y == 16'h0))
                                        : ((o_x == i_req_x) & (o_y == i_req_y) & (o_width <= i_req_w) & (o_height <= i_req_h))) ;
assign area_bytes     = {17'h0, o_width} * {17'h0, o_height} * 33'd2                                                  ;
assign length_ok      = ({1'b0, o_length} == area_bytes) & (o_length <= 32'h00FF_FFFF)
                      & ((i_expect_len == 32'h0) | (o_length == i_expect_len))                                        ;
assign o_header_bad   = ~(magic_ok) | ~(crc_ok)                                                                       ;
assign o_result_stale = (o_result == 8'd1)                                                                            ;
assign o_result_other = (o_result != 8'd0) & (o_result != 8'd1)                                                       ;
assign o_id_bad       = (o_sequence != i_req_tag) | ((i_req_mode == 2'd0) & (o_frame_id != i_req_id))                 ;
assign o_len_bad      = ~(geometry_ok) | ~(length_ok)                                                                 ;

endmodule
