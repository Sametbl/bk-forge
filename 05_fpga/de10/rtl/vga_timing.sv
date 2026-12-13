/*
 * Filename    : vga_timing.sv
 * Module Name : vga_timing
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : VGA raster timing
 */

module vga_timing #(
    parameter int unsigned H_VISIBLE = 640  ,
    parameter int unsigned H_FRONT   = 16   ,
    parameter int unsigned H_SYNC    = 96   ,
    parameter int unsigned H_BACK    = 48   ,
    parameter int unsigned V_VISIBLE = 480  ,
    parameter int unsigned V_FRONT   = 10   ,
    parameter int unsigned V_SYNC    = 2    ,
    parameter int unsigned V_BACK    = 33   ,
    parameter bit          HS_ACTIVE = 1'b0 ,
    parameter bit          VS_ACTIVE = 1'b0
)(

    input  logic        i_clk          ,
    input  logic        i_rstn         ,

    output logic [9:0]  o_x            ,
    output logic [9:0]  o_y            ,
    output logic        o_active_video ,
    output logic        o_hsync        ,
    output logic        o_vsync        ,
    output logic        o_vblank       ,
    output logic        o_frame_start
);

localparam int unsigned H_TOTAL = H_VISIBLE + H_FRONT + H_SYNC + H_BACK ;
localparam int unsigned V_TOTAL = V_VISIBLE + V_FRONT + V_SYNC + V_BACK ;

logic [9:0] horizontal_count_q ;
logic [9:0] vertical_count_q   ;
logic       horizontal_last    ;
logic       vertical_last      ;
logic       horizontal_sync    ;
logic       vertical_sync      ;

assign horizontal_last = (horizontal_count_q == 10'(H_TOTAL - 1)) ;
assign vertical_last   = (vertical_count_q   == 10'(V_TOTAL - 1)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : horizontal_count_register
    if      (!i_rstn        ) horizontal_count_q <= 10'd0                  ;
    else if (horizontal_last) horizontal_count_q <= 10'd0                  ;
    else                      horizontal_count_q <= horizontal_count_q + 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : vertical_count_register
    if      (!i_rstn                          ) vertical_count_q <= 10'd0                ;
    else if (horizontal_last && vertical_last ) vertical_count_q <= 10'd0                ;
    else if (horizontal_last                  ) vertical_count_q <= vertical_count_q + 1'b1 ;
end

assign horizontal_sync = (horizontal_count_q >= 10'(H_VISIBLE + H_FRONT)) &&
                         (horizontal_count_q <  10'(H_VISIBLE + H_FRONT + H_SYNC)) ;
assign vertical_sync   = (vertical_count_q >= 10'(V_VISIBLE + V_FRONT)) &&
                         (vertical_count_q <  10'(V_VISIBLE + V_FRONT + V_SYNC)) ;

assign o_x            = horizontal_count_q                                      ;
assign o_y            = vertical_count_q                                        ;
assign o_active_video = (horizontal_count_q < 10'(H_VISIBLE)) &&
                        (vertical_count_q   < 10'(V_VISIBLE))                    ;
assign o_hsync        = horizontal_sync ? HS_ACTIVE : ~HS_ACTIVE                ;
assign o_vsync        = vertical_sync   ? VS_ACTIVE : ~VS_ACTIVE                ;
assign o_vblank       = (vertical_count_q >= 10'(V_VISIBLE))                    ;
assign o_frame_start  = (horizontal_count_q == 10'd0) && (vertical_count_q == 10'd0) ;

`ifdef SIM
initial begin : parameter_check
    assert ((H_TOTAL <= 1024) && (V_TOTAL <= 1024))
        else $fatal(1, "vga_timing counters support totals up to 1024") ;
    assert ((H_VISIBLE > 0) && (V_VISIBLE > 0) && (H_SYNC > 0) && (V_SYNC > 0))
        else $fatal(1, "vga_timing parameters must describe a non-empty mode") ;
end
`endif
endmodule
