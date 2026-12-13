/*
 * Filename    : soc_vid_check.sv
 * Module Name : soc_vid_check
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : SoC bench side of the video SoC test: publishes the two source frames and checks the LCD picture when the simulation ends.
 */

`timescale 1ns/1ps

`ifdef C_TEST_VID01
`define SOC_VID_CHECK_ON
`endif

`ifdef SOC_VID_CHECK_ON
module soc_vid_check;

localparam int unsigned FRAME_W   = 64      ;
localparam int unsigned FRAME_H   = 48      ;
localparam int unsigned ROI_X     = 8       ;
localparam int unsigned ROI_Y     = 4       ;
localparam int unsigned ROI_W     = 16      ;
localparam int unsigned ROI_H     = 8       ;
localparam int unsigned PANEL_X   = 4       ;
localparam int unsigned PANEL_Y   = 2       ;
localparam int unsigned BOX_X     = 2       ;
localparam int unsigned BOX_Y     = 1       ;
localparam int unsigned BOX_W     = 8       ;
localparam int unsigned BOX_H     = 5       ;
localparam int unsigned REQUESTS  = 7       ;
localparam logic [15:0] BOX_COLOUR = 16'hF800 ;

int unsigned id_first  ;
int unsigned id_second ;
int          checks    ;
int          errors    ;

function automatic void check(input string what, input int got, input int expected);
    checks++ ;
    if (got !== expected) begin
        errors++ ;
        $display("VID01-SOC-CHECK mismatch: %s : got %0d expected %0d", what, got, expected);
    end
endfunction

initial begin : publish
    #1 ;
    tb_soc.u_vid_fpga.publish_frame(0, 0, id_first)  ;
    tb_soc.u_vid_fpga.publish_frame(1, 0, id_second) ;
    tb_soc.u_vid_fpga.clear_counts() ;
    tb_soc.u_vid_lcd.clear_counts()  ;
end

logic [15:0] expected_pixel ;
int          mismatches ;
int          first_x    ;
int          first_y    ;
int          wx ;
int          wy ;
logic        on_rim ;

final begin : verdict
    mismatches = 0 ;
    first_x    = -1 ;
    first_y    = -1 ;
    for (int y = 0; y < FRAME_H; y++) begin
        for (int x = 0; x < FRAME_W; x++) begin
            wx = x - PANEL_X ;
            wy = y - PANEL_Y ;
            if ((wx >= 0) && (wx < ROI_W) && (wy >= 0) && (wy < ROI_H)) begin
                on_rim = ((wx >= BOX_X) && (wx < (BOX_X + BOX_W)) && (wy >= BOX_Y) && (wy < (BOX_Y + BOX_H)))
                       && ((wx == BOX_X) || (wx == (BOX_X + BOX_W - 1)) || (wy == BOX_Y) || (wy == (BOX_Y + BOX_H - 1))) ;
                expected_pixel = (on_rim) ? BOX_COLOUR : tb_soc.u_vid_fpga.frame_pixel(id_second, ROI_X + wx, ROI_Y + wy) ;
            end
            else begin
                expected_pixel = 16'h0000 ;
            end
            if (tb_soc.u_vid_lcd.gram[y*FRAME_W + x] !== expected_pixel) begin
                if (mismatches == 0) begin first_x = x ; first_y = y ; end
                mismatches++ ;
            end
        end
    end
    check("frame IDs given by the model", int'(id_first) + 1000 * int'(id_second), 100 + 1000 * 101);
    check("LCD pixels differing from the expected picture", mismatches, 0);
    check("LCD checks clean", tb_soc.u_vid_lcd.errors_total(), 0);
    check("FPGA model checks clean", tb_soc.u_vid_fpga.errors_total(), 0);
    check("FPGA requests", tb_soc.u_vid_fpga.requests, REQUESTS);
    check("LCD pictures sent", tb_soc.u_vid_lcd.ramwr_count, 2);
    check("TE pulses were generated", (tb_soc.u_vid_lcd.te_pulses > 0) ? 1 : 0, 1);
    check("RAMWR started within 50 us of a TE pulse", ((tb_soc.u_vid_lcd.ramwr_after_te >= 0.0) && (tb_soc.u_vid_lcd.ramwr_after_te < 50000.0)) ? 1 : 0, 1);
    if (errors != 0) begin
        $display("VID01-SOC-CHECK LCD errors: proto %0d overrun %0d oe %0d x %0d timing %0d contention %0d", tb_soc.u_vid_lcd.err_proto, tb_soc.u_vid_lcd.err_overrun, tb_soc.u_vid_lcd.err_oe,
                 tb_soc.u_vid_lcd.err_x, tb_soc.u_vid_lcd.err_timing, tb_soc.u_vid_lcd.err_contention);
        $display("VID01-SOC-CHECK FPGA errors: contention %0d x %0d timing %0d proto %0d", tb_soc.u_vid_fpga.err_contention, tb_soc.u_vid_fpga.err_x, tb_soc.u_vid_fpga.err_timing, tb_soc.u_vid_fpga.err_proto);
    end
    if (errors == 0) $display("VID01-SOC-CHECK PASSED - %0d checks", checks);
    else             $display("VID01-SOC-CHECK FAILED - %0d errors in %0d checks (first different pixel %0d, %0d)", errors, checks, first_x, first_y);
end

endmodule
`endif
