/*
 * Filename    : vid_overlay.sv
 * Module Name : vid_overlay
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Draws up to N_BOX rectangle outlines over a pixel: colour, thickness and position per box.
 */

module vid_overlay #(
    parameter int unsigned N_BOX = 4
)(

    input  logic [15:0]               i_x          ,
    input  logic [15:0]               i_y          ,
    input  logic [15:0]               i_pixel      ,

    input  logic [N_BOX-1:0]          i_active     ,
    input  logic [N_BOX-1:0][15:0]    i_box_x      ,
    input  logic [N_BOX-1:0][15:0]    i_box_y      ,
    input  logic [N_BOX-1:0][15:0]    i_box_w      ,
    input  logic [N_BOX-1:0][15:0]    i_box_h      ,
    input  logic [N_BOX-1:0][3:0]     i_box_thick  ,
    input  logic [N_BOX-1:0][15:0]    i_box_color  ,

    output logic [15:0]               o_pixel      ,
    output logic                      o_drawn
);

logic signed [19:0]         x_pos     ;
logic signed [19:0]         y_pos     ;
logic [N_BOX-1:0]           on_rim    ;
logic [N_BOX:0][15:0]       pixel_chain ;

assign x_pos          = {4'h0, i_x} ;
assign y_pos          = {4'h0, i_y} ;
assign pixel_chain[0] = i_pixel     ;

generate
    for (genvar box = 0; box < N_BOX; box = box + 1) begin : g_box
        logic signed [19:0] edge_l   ;
        logic signed [19:0] edge_r  ;
        logic signed [19:0] edge_t    ;
        logic signed [19:0] edge_b ;
        logic signed [19:0] thick  ;
        logic               in_box ;
        logic               rim    ;

        assign edge_l   = {{4{i_box_x[box][15]}}, i_box_x[box]}                                           ;
        assign edge_t    = {{4{i_box_y[box][15]}}, i_box_y[box]}                                           ;
        assign edge_r  = edge_l + {4'h0, i_box_w[box]}                                                     ;
        assign edge_b = edge_t  + {4'h0, i_box_h[box]}                                                     ;
        assign thick  = {16'h0, i_box_thick[box]}                                                       ;
        assign in_box = (x_pos >= edge_l) & (x_pos < edge_r) & (y_pos >= edge_t) & (y_pos < edge_b)           ;
        assign rim    = (x_pos < (edge_l + thick)) | (x_pos >= (edge_r - thick)) | (y_pos < (edge_t + thick)) | (y_pos >= (edge_b - thick)) ;
        assign on_rim[box]          = (i_active[box]) & (in_box) & (rim)                                ;
        assign pixel_chain[box + 1] = (on_rim[box]) ? i_box_color[box] : pixel_chain[box]              ;
    end
endgenerate

assign o_pixel = pixel_chain[N_BOX]  ;
assign o_drawn = |on_rim             ;

endmodule
