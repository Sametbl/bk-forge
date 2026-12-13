/*
 * Filename    : lcd_model.sv
 * Module Name : lcd_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Generic quad SPI LCD (write only, internal GRAM) with protocol and timing checks, for benches only.
 */

`timescale 1ns/1ps

module lcd_model #(
    parameter int unsigned LCD_W = 64 ,
    parameter int unsigned LCD_H = 48
)(

    input  logic         i_sck         ,
    input  logic         i_cs_n        ,
    input  logic [3:0]   i_io          ,
    output logic         o_te          ,

    input  logic [3:0]   i_master_o    ,
    input  logic [3:0]   i_master_oe
);

typedef enum int {
    P_IDLE   ,
    P_OPCODE ,
    P_ADDR   ,
    P_DATA   ,
    P_IGNORE
} phase_t ;

logic [15:0] gram [LCD_W*LCD_H] ;

real period_min_ns = 12.5 ;
real half_min_ns   = 6.0  ;
real css_ns        = 5.0  ;
real csh_ns        = 5.0  ;
real shsl_ns       = 40.0 ;
real te_period_ns  = 200000.0 ;
real te_high_ns    = 2000.0   ;

int err_proto      = 0 ;
int err_overrun    = 0 ;
int err_oe         = 0 ;
int err_x          = 0 ;
int err_timing     = 0 ;
int err_contention = 0 ;
int transactions   = 0 ;
int pixels_written = 0 ;
int pictures       = 0 ;
int te_pulses      = 0 ;
int ramwr_count    = 0 ;
realtime last_te_rise = -1.0e9 ;
realtime last_ramwr   = -1.0e9 ;
realtime ramwr_after_te = -1.0 ;

int unsigned xs = 0 ;
int unsigned xe = LCD_W - 1 ;
int unsigned ys = 0 ;
int unsigned ye = LCD_H - 1 ;
int unsigned px = 0 ;
int unsigned py = 0 ;
int unsigned pix_since_ramwr = 0 ;
logic [7:0]  colmod    = 8'h66 ;
logic [7:0]  madctl    = 8'h00 ;
bit          sleeping  = 1'b1  ;
bit          display_on= 1'b0  ;
bit          te_on     = 1'b0  ;

phase_t      phase = P_IDLE ;
int          cyc_left       ;
int          lines          ;
logic [7:0]  opcode         ;
logic [7:0]  addr [3]       ;
int          addr_count     ;
logic [7:0]  cmd            ;
logic [7:0]  params [$]     ;
logic [7:0]  shift_byte     ;
int          bits_in_byte   ;
bit          have_hi        ;
logic [7:0]  hi_byte        ;
int          edges_in_frame ;
realtime     t_cs_rise = -1.0e9 ;
realtime     t_cs_fall      ;
realtime     t_last_rise    ;
realtime     t_last_fall    ;
realtime     t_last_edge    ;

initial begin : gram_init
    for (int index = 0; index < LCD_W*LCD_H; index++) gram[index] = 16'h0000 ;
    o_te = 1'b0 ;
end

task automatic clear_counts();
    err_proto = 0 ; err_overrun = 0 ; err_oe = 0 ; err_x = 0 ; err_timing = 0 ; err_contention = 0 ;
    transactions = 0 ; pixels_written = 0 ; pictures = 0 ; te_pulses = 0 ; ramwr_count = 0 ;
endtask

function automatic int errors_total();
    return err_proto + err_overrun + err_oe + err_x + err_timing + err_contention ;
endfunction

task automatic clear_gram(input logic [15:0] value);
    for (int index = 0; index < LCD_W*LCD_H; index++) gram[index] = value ;
endtask

always @(negedge i_cs_n) begin : frame_start
    if (($realtime - t_cs_rise) < shsl_ns) err_timing++ ;
    t_cs_fall      = $realtime ;
    t_last_rise    = -1.0e9 ;
    t_last_fall    = -1.0e9 ;
    t_last_edge    = -1.0e9 ;
    edges_in_frame = 0 ;
    phase          = P_OPCODE ;
    cyc_left       = 8 ;
    lines          = 1 ;
    shift_byte     = 8'h00 ;
    bits_in_byte   = 0 ;
    addr_count     = 0 ;
    have_hi        = 1'b0 ;
    params.delete() ;
end

always @(posedge i_cs_n) begin : frame_end
    phase_t end_phase ;
    end_phase = phase ;
    if ((edges_in_frame > 0) && (($realtime - t_last_edge) < csh_ns)) err_timing++ ;
    t_cs_rise = $realtime ;
    phase     = P_IDLE ;
    if (end_phase != P_IDLE) transactions++ ;
    if ((edges_in_frame > 0) && ((end_phase == P_OPCODE) || (end_phase == P_ADDR))) err_proto++ ;
    if (end_phase == P_DATA) begin
        if (bits_in_byte != 0) err_proto++ ;
        if (have_hi) err_proto++ ;
        if (((cmd == 8'h2A) || (cmd == 8'h2B)) && (opcode == 8'h02)) set_window() ;
    end
end

task automatic set_window();
    int unsigned start_v ;
    int unsigned end_v   ;
    if (params.size() != 4) begin err_proto++ ; return ; end
    start_v = {params[0], params[1]} ;
    end_v   = {params[2], params[3]} ;
    if (cmd == 8'h2A) begin
        if ((start_v > end_v) || (end_v >= LCD_W)) begin err_proto++ ; return ; end
        xs = start_v ; xe = end_v ;
    end
    else begin
        if ((start_v > end_v) || (end_v >= LCD_H)) begin err_proto++ ; return ; end
        ys = start_v ; ye = end_v ;
    end
endtask

task automatic store_pixel(input logic [15:0] value);
    gram[py*LCD_W + px] = value ;
    pixels_written++ ;
    pix_since_ramwr++ ;
    if (pix_since_ramwr > ((xe - xs + 1) * (ye - ys + 1))) err_overrun++ ;
    if (pix_since_ramwr == ((xe - xs + 1) * (ye - ys + 1))) pictures++ ;
    if (px >= xe) begin
        px = xs ;
        py = (py >= ye) ? ys : (py + 1) ;
    end
    else px = px + 1 ;
endtask

task automatic data_byte(input logic [7:0] value);
    if ((cmd == 8'h2C) || (cmd == 8'h3C)) begin
        if (colmod != 8'h55) begin
            if (!have_hi) err_proto++ ;
            have_hi = ~have_hi ;
            return ;
        end
        if (!have_hi) begin hi_byte = value ; have_hi = 1'b1 ; end
        else begin store_pixel({hi_byte, value}) ; have_hi = 1'b0 ; end
    end
    else params.push_back(value) ;
endtask

task automatic command_start();
    cmd = addr[1] ;
    if ((addr[0] != 8'h00) || (addr[2] != 8'h00)) err_proto++ ;
    if ((opcode == 8'h32) && (cmd != 8'h2C) && (cmd != 8'h3C)) begin err_proto++ ; phase = P_IGNORE ; return ; end
    case (cmd)
        8'h2C : begin px = xs ; py = ys ; pix_since_ramwr = 0 ; ramwr_count++ ; last_ramwr = $realtime ; ramwr_after_te = last_ramwr - last_te_rise ; end
        8'h3C : ;
        8'h2A, 8'h2B, 8'h36, 8'h3A : ;
        8'h01 : begin xs = 0 ; xe = LCD_W - 1 ; ys = 0 ; ye = LCD_H - 1 ; colmod = 8'h66 ; madctl = 8'h00 ; sleeping = 1'b1 ; display_on = 1'b0 ; te_on = 1'b0 ; end
        8'h11 : sleeping = 1'b0 ;
        8'h29 : display_on = 1'b1 ;
        8'h35 : te_on = 1'b1 ;
        8'h34 : te_on = 1'b0 ;
        default : begin err_proto++ ; phase = P_IGNORE ; return ; end
    endcase
    lines = (opcode == 8'h32) ? 4 : 1 ;
    phase = P_DATA ;
endtask

task automatic param_check();
    if (params.size() == 0) return ;
    if ((cmd == 8'h3A) && (params.size() == 1)) begin
        colmod = params[0] ;
        if (params[0] != 8'h55) err_proto++ ;
    end
    if ((cmd == 8'h36) && (params.size() == 1)) begin
        madctl = params[0] ;
        if (params[0] != 8'h00) err_proto++ ;
    end
    if ((cmd == 8'h35) && (params.size() == 1) && (params[0] != 8'h00)) err_proto++ ;
    if ((cmd != 8'h2A) && (cmd != 8'h2B) && (cmd != 8'h3A) && (cmd != 8'h36) && (cmd != 8'h35)) err_proto++ ;
    if (((cmd == 8'h2A) || (cmd == 8'h2B)) && (params.size() > 4)) err_proto++ ;
    if (((cmd == 8'h3A) || (cmd == 8'h36) || (cmd == 8'h35)) && (params.size() > 1)) err_proto++ ;
endtask

always @(posedge i_sck) begin : rising_edge
    logic [3:0] symbol ;
    if (!i_cs_n) begin
        if ((edges_in_frame == 0) && (($realtime - t_cs_fall) < css_ns)) err_timing++ ;
        if (($realtime - t_last_rise) < period_min_ns) err_timing++ ;
        if (($realtime - t_last_fall) < half_min_ns) err_timing++ ;
        t_last_rise = $realtime ;
        t_last_edge = $realtime ;
        edges_in_frame++ ;
        for (int line = 0; line < 4; line++) begin
            if ((i_master_oe[line] === 1'b1) && (i_master_o[line] !== 1'b0) && (i_master_o[line] !== 1'b1)) err_x++ ;
        end
        if ((phase == P_DATA) && (lines == 4) && (i_master_oe !== 4'b1111)) err_oe++ ;
        if ((phase != P_IGNORE) && (phase != P_IDLE)) begin
            symbol = (lines == 4) ? i_io : {3'b000, i_io[0]} ;
            shift_byte   = (shift_byte << lines) | 8'(symbol) ;
            bits_in_byte = bits_in_byte + lines ;
            if (bits_in_byte == 8) begin
                bits_in_byte = 0 ;
                case (phase)
                    P_OPCODE : begin
                        opcode = shift_byte ;
                        if ((opcode != 8'h02) && (opcode != 8'h32)) begin err_proto++ ; phase = P_IGNORE ; end
                        else phase = P_ADDR ;
                    end
                    P_ADDR   : begin
                        addr[addr_count] = shift_byte ;
                        addr_count++ ;
                        if (addr_count == 3) command_start() ;
                    end
                    P_DATA   : begin
                        data_byte(shift_byte) ;
                        param_check() ;
                    end
                    default  : ;
                endcase
            end
        end
    end
end

always @(negedge i_sck) begin : falling_edge
    if (!i_cs_n) begin
        if ((edges_in_frame == 0) && (($realtime - t_cs_fall) < css_ns)) err_timing++ ;
        if (($realtime - t_last_rise) < half_min_ns) err_timing++ ;
        t_last_fall = $realtime ;
        t_last_edge = $realtime ;
        edges_in_frame++ ;
    end
end

initial begin : te_generator
    forever begin
        #(te_period_ns - te_high_ns) ;
        if (te_on) begin
            o_te         = 1'b1 ;
            last_te_rise = $realtime ;
            te_pulses++ ;
            #(te_high_ns) ;
            o_te         = 1'b0 ;
        end
        else #(te_high_ns) ;
    end
end

task automatic compare_image(input logic [15:0] expected [$], output int mismatches, output int first_x, output int first_y);
    mismatches = 0 ;
    first_x    = -1 ;
    first_y    = -1 ;
    if (expected.size() != (LCD_W*LCD_H)) begin
        mismatches = LCD_W*LCD_H + 1 ;
        return ;
    end
    for (int index = 0; index < LCD_W*LCD_H; index++) begin
        if (gram[index] !== expected[index]) begin
            if (mismatches == 0) begin first_x = index % LCD_W ; first_y = index / LCD_W ; end
            mismatches++ ;
        end
    end
endtask

endmodule
