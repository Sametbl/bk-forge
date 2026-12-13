/*
 * Filename    : vga_peripheral.sv
 * Module Name : vga_peripheral
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : VGA peripheral
 */

module vga_peripheral #(
    parameter int unsigned FRAME_WIDTH  = 160 ,
    parameter int unsigned FRAME_HEIGHT = 120
)(

    input  logic        i_clk             ,
    input  logic        i_rstn            ,
    input  logic [31:0] i_bus_addr        ,
    input  logic [31:0] i_bus_wdata       ,
    input  logic [3:0]  i_bus_bmask       ,
    input  logic        i_bus_wren        ,
    input  logic        i_bus_valid       ,
    output logic        o_bus_ready       ,
    output logic [31:0] o_bus_rdata       ,
    output logic        o_bus_valid       ,
    input  logic        i_bus_ready       ,
    output logic        o_bus_err         ,

    input  logic        i_pixel_clk       ,
    output logic [7:0]  o_red             ,
    output logic [7:0]  o_green           ,
    output logic [7:0]  o_blue            ,
    output logic        o_hsync           ,
    output logic        o_vsync           ,
    output logic        o_blank_n         ,
    output logic        o_sync_n
);

localparam int unsigned PIXEL_COUNT     = FRAME_WIDTH * FRAME_HEIGHT                 ;
localparam int unsigned WORD_COUNT      = (PIXEL_COUNT + 3) / 4                      ;
localparam int unsigned WORD_ADDR_WIDTH = (WORD_COUNT <= 1) ? 1 : $clog2(WORD_COUNT) ;
localparam logic [15:0] CONTROL_OFFSET  = 16'hF000                                   ;
localparam logic [15:0] STATUS_OFFSET   = 16'hF004                                   ;
localparam logic [15:0] GEOMETRY_OFFSET = 16'hF008                                   ;
localparam logic [15:0] FRAME_OFFSET    = 16'hF00C                                   ;
localparam logic [15:0] VERSION_OFFSET  = 16'hF010                                   ;

logic [1:0]  control_q          ;
logic        vblank_sync_q      ;
logic [31:0] frame_binary_sync  ;
logic        pending_q          ;
logic        response_valid_q   ;
logic        timing_vblank      ;
logic        timing_frame_start ;

logic [15:0]                 bus_offset                ;
logic                        bus_address_local         ;
logic                        framebuffer_hit           ;
logic                        request_accept            ;
logic                        framebuffer_cpu_enable    ;
logic [WORD_ADDR_WIDTH -1:0] framebuffer_cpu_word_addr ;

assign bus_offset                = i_bus_addr[15:0]                                        ;
assign bus_address_local         = (i_bus_addr[31:16] == 16'd0)                            ;
assign framebuffer_hit           = (bus_address_local) && (bus_offset < 16'(PIXEL_COUNT))  ;
assign o_bus_ready               = ~(pending_q) & ~(response_valid_q)                      ;
assign request_accept            = (i_bus_valid) & (o_bus_ready)                           ;
assign framebuffer_cpu_enable    = (request_accept) & (framebuffer_hit)                    ;
assign framebuffer_cpu_word_addr = bus_offset[WORD_ADDR_WIDTH +1:2]                        ;

logic [1:0]  control_write_mask  ;
logic [1:0]  control_write_value ;
logic        control_write       ;
logic [31:0] register_read_data  ;

assign control_write_mask  = {2{i_bus_bmask[0]}}                                                            ;
assign control_write_value = (control_q & ~control_write_mask) | (i_bus_wdata[1:0] & control_write_mask)    ;
assign control_write       = (request_accept) && (bus_address_local) && (i_bus_wren) && (bus_offset == CONTROL_OFFSET) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : control_register
    if      (!i_rstn      ) control_q <= 2'b11               ;
    else if (control_write) control_q <= control_write_value ;
end

always_comb begin : register_read_mux
    if (!bus_address_local) register_read_data = 32'd0 ;
    else begin
        case (bus_offset)
            CONTROL_OFFSET  : register_read_data = {30'd0, control_q}                     ;
            STATUS_OFFSET   : register_read_data = {29'd0, vblank_sync_q, control_q[1:0]} ;
            GEOMETRY_OFFSET : register_read_data = {16'(FRAME_HEIGHT), 16'(FRAME_WIDTH)}  ;
            FRAME_OFFSET    : register_read_data = frame_binary_sync                      ;
            VERSION_OFFSET  : register_read_data = 32'h0001_0000                          ;
            default         : register_read_data = 32'd0                                  ;
        endcase
    end
end

logic        pending_framebuffer_q ;
logic [31:0] pending_rdata_q       ;
logic [31:0] response_rdata_q      ;
logic [31:0] framebuffer_cpu_rdata ;
logic        response_done         ;

assign response_done = (response_valid_q) && (i_bus_ready) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : pending_register
    if      (!i_rstn       ) pending_q <= 1'b0 ;
    else if (request_accept) pending_q <= 1'b1 ;
    else if (pending_q     ) pending_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pending_framebuffer_register
    if      (!i_rstn       ) pending_framebuffer_q <= 1'b0                          ;
    else if (request_accept) pending_framebuffer_q <= framebuffer_hit & ~i_bus_wren ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pending_rdata_register
    if      (!i_rstn       ) pending_rdata_q <= 32'd0              ;
    else if (request_accept) pending_rdata_q <= register_read_data ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : response_valid_register
    if      (!i_rstn      ) response_valid_q <= 1'b0 ;
    else if (pending_q    ) response_valid_q <= 1'b1 ;
    else if (response_done) response_valid_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : response_rdata_register
    if      (!i_rstn  ) response_rdata_q <= 32'd0                                                        ;
    else if (pending_q) response_rdata_q <= (pending_framebuffer_q) ? framebuffer_cpu_rdata : pending_rdata_q ;
end

assign o_bus_rdata = (response_rdata_q) ;
assign o_bus_valid = (response_valid_q) ;
assign o_bus_err   = (1'b0)             ;

logic [1:0]  control_meta_q    ;
logic [1:0]  control_pixel_q   ;
logic [31:0] frame_count_q     ;
logic [31:0] frame_gray        ;
logic        vblank_meta_q     ;
logic [31:0] frame_gray_meta_q ;
logic [31:0] frame_gray_sync_q ;

always_ff @(posedge i_pixel_clk, negedge i_rstn) begin : control_synchroniser
    if (!i_rstn) begin
        control_meta_q  <= 2'b00          ;
        control_pixel_q <= 2'b00          ;
    end
    else begin
        control_meta_q  <= control_q      ;
        control_pixel_q <= control_meta_q ;
    end
end

always_ff @(posedge i_pixel_clk, negedge i_rstn) begin : frame_count_register
    if      (!i_rstn           ) frame_count_q <= 32'd0                ;
    else if (timing_frame_start) frame_count_q <= frame_count_q + 1'b1 ;
end

assign frame_gray = (frame_count_q) ^ (frame_count_q >> 1) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : status_synchroniser
    if (!i_rstn) begin
        vblank_meta_q     <= 1'b0              ;
        vblank_sync_q     <= 1'b0              ;
        frame_gray_meta_q <= 32'd0             ;
        frame_gray_sync_q <= 32'd0             ;
    end
    else begin
        vblank_meta_q     <= timing_vblank     ;
        vblank_sync_q     <= vblank_meta_q     ;
        frame_gray_meta_q <= frame_gray        ;
        frame_gray_sync_q <= frame_gray_meta_q ;
    end
end

generate
    for (genvar gray_index = 0; gray_index < 32; gray_index = gray_index + 1) begin : g_gray_to_binary
        assign frame_binary_sync[gray_index] = ^frame_gray_sync_q[31:gray_index] ;
    end
endgenerate

logic [9:0]                  timing_x                    ;
logic [9:0]                  timing_y                    ;
logic                        timing_active               ;
logic                        timing_hsync                ;
logic                        timing_vsync                ;
logic [7:0]                  source_x                    ;
logic [6:0]                  source_y                    ;
logic [14:0]                 source_x_extended           ;
logic [14:0]                 source_pixel_addr           ;
logic [WORD_ADDR_WIDTH -1:0] framebuffer_pixel_word_addr ;
logic [31:0]                 framebuffer_pixel_rdata     ;

vga_timing u_timing (
    .i_clk          (i_pixel_clk        ),
    .i_rstn         (i_rstn             ),
    .o_x            (timing_x           ),
    .o_y            (timing_y           ),
    .o_active_video (timing_active      ),
    .o_hsync        (timing_hsync       ),
    .o_vsync        (timing_vsync       ),
    .o_vblank       (timing_vblank      ),
    .o_frame_start  (timing_frame_start )
);

assign source_x                    = timing_x[9:2]                                                                  ;
assign source_y                    = 7'(timing_y >> 2)                                                              ;
assign source_x_extended           = {7'd0, source_x}                                                               ;
assign source_pixel_addr           = (timing_active) ? ({8'd0, source_y} << 7) + ({8'd0, source_y} << 5) + source_x_extended : 15'd0 ;
assign framebuffer_pixel_word_addr = source_pixel_addr[14:2]                                                        ;

vga_framebuffer #(
    .WORD_COUNT (WORD_COUNT      ),
    .ADDR_WIDTH (WORD_ADDR_WIDTH )
) u_framebuffer (
    .i_cpu_clk         (i_clk                       ),
    .i_cpu_enable      (framebuffer_cpu_enable      ),
    .i_cpu_word_addr   (framebuffer_cpu_word_addr   ),
    .i_cpu_wdata       (i_bus_wdata                 ),
    .i_cpu_bmask       (i_bus_bmask                 ),
    .i_cpu_wren        (i_bus_wren                  ),
    .o_cpu_rdata       (framebuffer_cpu_rdata       ),
    .i_pixel_clk       (i_pixel_clk                 ),
    .i_pixel_word_addr (framebuffer_pixel_word_addr ),
    .o_pixel_rdata     (framebuffer_pixel_rdata     )
);

logic [1:0] pixel_byte_select_q ;
logic [9:0] pixel_x_q           ;
logic       video_active_q      ;
logic       hsync_q             ;
logic       vsync_q             ;
logic [7:0] framebuffer_pixel   ;
logic [7:0] test_pattern_pixel  ;
logic [7:0] selected_pixel      ;
logic       show_pixel          ;

always_ff @(posedge i_pixel_clk, negedge i_rstn) begin : pixel_pipeline_register
    if (!i_rstn) begin
        pixel_byte_select_q <= 2'd0                   ;
        pixel_x_q           <= 10'd0                  ;
        video_active_q      <= 1'b0                   ;
        hsync_q             <= 1'b1                   ;
        vsync_q             <= 1'b1                   ;
    end
    else begin
        pixel_byte_select_q <= source_pixel_addr[1:0] ;
        pixel_x_q           <= timing_x               ;
        video_active_q      <= timing_active          ;
        hsync_q             <= timing_hsync           ;
        vsync_q             <= timing_vsync           ;
    end
end

always_comb begin : framebuffer_byte_select
    case (pixel_byte_select_q)
        2'd0    : framebuffer_pixel = framebuffer_pixel_rdata[ 7: 0] ;
        2'd1    : framebuffer_pixel = framebuffer_pixel_rdata[15: 8] ;
        2'd2    : framebuffer_pixel = framebuffer_pixel_rdata[23:16] ;
        default : framebuffer_pixel = framebuffer_pixel_rdata[31:24] ;
    endcase
end

always_comb begin : test_pattern_select
    if      (pixel_x_q < 10'd80 ) test_pattern_pixel = 8'hFF ;
    else if (pixel_x_q < 10'd160) test_pattern_pixel = 8'hFC ;
    else if (pixel_x_q < 10'd240) test_pattern_pixel = 8'h1F ;
    else if (pixel_x_q < 10'd320) test_pattern_pixel = 8'h1C ;
    else if (pixel_x_q < 10'd400) test_pattern_pixel = 8'hE3 ;
    else if (pixel_x_q < 10'd480) test_pattern_pixel = 8'hE0 ;
    else if (pixel_x_q < 10'd560) test_pattern_pixel = 8'h03 ;
    else                          test_pattern_pixel = 8'h00 ;
end

assign selected_pixel = (control_pixel_q[1]) ? test_pattern_pixel : framebuffer_pixel ;
assign show_pixel     = (control_pixel_q[0]) && (video_active_q)                       ;

assign o_red     = (show_pixel) ? {selected_pixel[7:5], selected_pixel[7:5], selected_pixel[7:6]}                     : 8'd0 ;
assign o_green   = (show_pixel) ? {selected_pixel[4:2], selected_pixel[4:2], selected_pixel[4:3]}                     : 8'd0 ;
assign o_blue    = (show_pixel) ? {selected_pixel[1:0], selected_pixel[1:0], selected_pixel[1:0], selected_pixel[1:0]} : 8'd0 ;
assign o_hsync   = (hsync_q)    ;
assign o_vsync   = (vsync_q)    ;
assign o_blank_n = (show_pixel) ;
assign o_sync_n  = (1'b0)       ;

`ifdef SIM
initial begin : parameter_check
    assert ((FRAME_WIDTH == 160) && (FRAME_HEIGHT == 120))
        else $fatal(1, "vga_peripheral currently requires a 160x120 framebuffer") ;
    assert (PIXEL_COUNT < CONTROL_OFFSET)
        else $fatal(1, "vga_peripheral framebuffer overlaps its CSR region") ;
end
`endif

endmodule
