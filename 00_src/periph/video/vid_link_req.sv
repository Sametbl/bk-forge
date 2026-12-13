/*
 * Filename    : vid_link_req.sv
 * Module Name : vid_link_req
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Copy of the request registers taken when a frame starts, and the 16 argument bytes of the REQUEST command.
 */

module vid_link_req (

    input  logic              i_clk    ,
    input  logic              i_rstn   ,

    input  logic              i_load   ,
    input  logic [31:0]       i_id     ,
    input  logic [15:0]       i_x      ,
    input  logic [15:0]       i_y      ,
    input  logic [15:0]       i_w      ,
    input  logic [15:0]       i_h      ,
    input  logic [7:0]        i_format ,
    input  logic [1:0]        i_mode   ,
    input  logic [15:0]       i_tag    ,

    output logic [31:0]       o_id     ,
    output logic [15:0]       o_x      ,
    output logic [15:0]       o_y      ,
    output logic [15:0]       o_w      ,
    output logic [15:0]       o_h      ,
    output logic [1:0]        o_mode   ,
    output logic [15:0]       o_tag    ,
    output logic [15:0][7:0]  o_body
);

logic [7:0] format_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : request_register
    if (!i_rstn) begin
        o_id     <= 32'h0 ;
        o_x      <= 16'h0 ;
        o_y      <= 16'h0 ;
        o_w      <= 16'h0 ;
        o_h      <= 16'h0 ;
        format_q <= 8'h0  ;
        o_mode   <= 2'h0  ;
        o_tag    <= 16'h0 ;
    end
    else if (i_load) begin
        o_id     <= i_id     ;
        o_x      <= i_x      ;
        o_y      <= i_y      ;
        o_w      <= i_w      ;
        o_h      <= i_h      ;
        format_q <= i_format ;
        o_mode   <= i_mode   ;
        o_tag    <= i_tag    ;
    end
end

assign o_body = {o_tag[15:8], o_tag[7:0], 6'h0, o_mode, format_q, o_h[15:8], o_h[7:0], o_w[15:8], o_w[7:0],
                 o_y[15:8], o_y[7:0], o_x[15:8], o_x[7:0], o_id[31:24], o_id[23:16], o_id[15:8], o_id[7:0]} ;

endmodule
