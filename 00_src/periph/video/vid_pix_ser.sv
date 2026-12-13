/*
 * Filename    : vid_pix_ser.sv
 * Module Name : vid_pix_ser
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Turns a word stream (two RGB565 pixels per word) into the byte stream of the LCD, with the overlay on the way.
 */

module vid_pix_ser #(
    parameter int unsigned N_BOX = 4
)(

    input  logic                      i_clk        ,
    input  logic                      i_rstn       ,

    input  logic                      i_clear      ,
    input  logic                      i_run        ,
    input  logic [15:0]               i_width      ,
    input  logic                      i_swap       ,

    input  logic                      i_valid      ,
    input  logic [31:0]               i_data       ,
    output logic                      o_ready      ,

    output logic                      o_valid      ,
    output logic [7:0]                o_byte       ,
    input  logic                      i_ready      ,

    input  logic [N_BOX-1:0]          i_active     ,
    input  logic [N_BOX-1:0][15:0]    i_box_x      ,
    input  logic [N_BOX-1:0][15:0]    i_box_y      ,
    input  logic [N_BOX-1:0][15:0]    i_box_w      ,
    input  logic [N_BOX-1:0][15:0]    i_box_h      ,
    input  logic [N_BOX-1:0][3:0]     i_box_thick  ,
    input  logic [N_BOX-1:0][15:0]    i_box_color  ,

    output logic [31:0]               o_drawn_count
);

logic [31:0] word_q      ;
logic        have_q      ;
logic [1:0]  byte_q      ;
logic [15:0] x_q         ;
logic [15:0] y_q         ;
logic        byte_take   ;
logic        pixel_end   ;
logic        row_end     ;

assign o_ready   = ~(have_q) & (i_run)                        ;
assign byte_take = (o_valid) & (i_ready)                      ;
assign pixel_end = (byte_take) & (byte_q[0])                  ;
assign row_end   = (x_q == (i_width - 16'd1))                 ;

always_ff @(posedge i_clk, negedge i_rstn) begin : word_register
    if      (!i_rstn                  ) word_q <= 32'h0   ;
    else if ((i_valid) & (o_ready)    ) word_q <= i_data  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : have_register
    if      (!i_rstn                                  ) have_q <= 1'b0 ;
    else if (i_clear                                  ) have_q <= 1'b0 ;
    else if ((i_valid) & (o_ready)                    ) have_q <= 1'b1 ;
    else if ((byte_take) & (byte_q == 2'd3)           ) have_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : byte_register
    if      (!i_rstn                          ) byte_q <= 2'd0          ;
    else if (i_clear                          ) byte_q <= 2'd0          ;
    else if (byte_take                        ) byte_q <= byte_q + 2'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : position_register
    if (!i_rstn) begin
        x_q <= 16'h0 ;
        y_q <= 16'h0 ;
    end
    else if (i_clear) begin
        x_q <= 16'h0 ;
        y_q <= 16'h0 ;
    end
    else if (pixel_end) begin
        x_q <= (row_end) ? 16'h0 : (x_q + 16'd1) ;
        y_q <= (row_end) ? (y_q + 16'd1) : y_q   ;
    end
end

logic [15:0] pixel_in    ;
logic [15:0] pixel_out   ;
logic        pixel_drawn ;

assign pixel_in = (byte_q[1]) ? word_q[31:16] : word_q[15:0] ;

vid_overlay #(
    .N_BOX  (N_BOX )
) u_overlay (
    .i_x          (x_q          ),
    .i_y          (y_q          ),
    .i_pixel      (pixel_in     ),
    .i_active     (i_active     ),
    .i_box_x      (i_box_x      ),
    .i_box_y      (i_box_y      ),
    .i_box_w      (i_box_w      ),
    .i_box_h      (i_box_h      ),
    .i_box_thick  (i_box_thick  ),
    .i_box_color  (i_box_color  ),
    .o_pixel      (pixel_out    ),
    .o_drawn      (pixel_drawn  )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : drawn_counter
    if      (!i_rstn                          ) o_drawn_count <= 32'h0                   ;
    else if (i_clear                          ) o_drawn_count <= 32'h0                   ;
    else if ((pixel_end) & (pixel_drawn)      ) o_drawn_count <= o_drawn_count + 32'h1   ;
end

assign o_valid = (have_q)                                                                          ;
assign o_byte  = ((byte_q[0]) ^ (i_swap)) ? pixel_out[15:8] : pixel_out[7:0]                       ;

endmodule
