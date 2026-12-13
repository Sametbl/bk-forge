/*
 * Filename    : sd_card_model.sv
 * Module Name : sd_card_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Behavioural microSD card in SPI mode (boot ROM microSD boot, media programmer), for benches only.
 */

`timescale 1ns/1ps

module sd_card_model #(
    parameter int unsigned MEM_BYTES    = 131072 ,
    parameter int unsigned ACMD41_TRIES = 3      ,
    parameter int unsigned TOKEN_GAP    = 4      ,
    parameter int unsigned BUSY_BYTES   = 8
)(

    input  logic i_sck      ,
    input  logic i_mosi     ,
    input  logic i_cs_n     ,
    output logic o_miso     ,
    output logic o_miso_oe
);

logic [7:0]  mem [MEM_BYTES] ;
byte         tx_queue [$]    ;
logic [7:0]  rx_shift        ;
int unsigned rx_bits         ;
logic [7:0]  tx_shift        ;
int unsigned tx_bits         ;
logic [7:0]  frame [6]       ;
int unsigned frame_bytes     ;
bit          idle            ;
bit          app_next        ;
bit          high_capacity   ;
bit          absent          ;
int unsigned acmd41_count    ;
int unsigned write_state     ;
int unsigned write_count     ;
int unsigned write_address   ;

int unsigned cmd_count       = 0 ;
int unsigned crc_errors      = 0 ;
int unsigned read_blocks     = 0 ;
int unsigned write_blocks    = 0 ;
int unsigned address_errors  = 0 ;
int unsigned illegal_count   = 0 ;

string image_path ;

initial begin : load
    foreach (mem[index]) mem[index] = 8'hFF ;
    absent        = $test$plusargs("SD_ABSENT") || !($test$plusargs("SD_IMAGE=") || $test$plusargs("SD_FULL=") || $test$plusargs("SD_PRESENT")) ;
    high_capacity = !$test$plusargs("SD_SDSC") ;
    if ($value$plusargs("SD_IMAGE=%s", image_path)) begin
        $readmemh(image_path, mem, 512) ;
        $display("[SD] image %s at byte 512, %s", image_path, high_capacity ? "SDHC" : "SDSC") ;
    end
    if ($value$plusargs("SD_FULL=%s", image_path)) begin
        $readmemh(image_path, mem) ;
        $display("[SD] card dump %s from byte 0, %s", image_path, high_capacity ? "SDHC" : "SDSC") ;
    end
    idle         = 1'b1 ;
    app_next     = 1'b0 ;
    acmd41_count = 0 ;
    write_state  = 0 ;
    rx_bits      = 0 ;
    tx_bits      = 0 ;
    tx_shift     = 8'hFF ;
    frame_bytes  = 0 ;
end

function automatic logic [7:0] crc7(input logic [7:0] bytes [6]) ;
    logic [6:0] crc = '0 ;
    for (int index = 0; index < 5; index++) begin
        for (int bit_index = 7; bit_index >= 0; bit_index--) begin
            logic feedback = crc[6] ^ bytes[index][bit_index] ;
            crc = {crc[5:0], 1'b0} ;
            if (feedback) crc = crc ^ 7'h09 ;
        end
    end
    return {crc, 1'b1} ;
endfunction

function automatic logic [15:0] crc16_block(input int unsigned address) ;
    logic [15:0] crc = '0 ;
    for (int index = 0; index < 512; index++) begin
        for (int bit_index = 7; bit_index >= 0; bit_index--) begin
            logic feedback = crc[15] ^ mem[address + index][bit_index] ;
            crc = {crc[14:0], 1'b0} ;
            if (feedback) crc = crc ^ 16'h1021 ;
        end
    end
    return crc ;
endfunction

assign o_miso_oe = !i_cs_n && !absent ;

always @(negedge i_cs_n) begin : frame_start
    rx_bits     = 0 ;
    tx_bits     = 0 ;
    frame_bytes = 0 ;
    tx_shift    = 8'hFF ;
    o_miso      = 1'b1 ;
end

always @(posedge i_cs_n) begin : frame_end
    tx_queue.delete() ;
    write_state = 0 ;
end

task automatic decode_command() ;
    logic [7:0]  command  = frame[0] & 8'h3F ;
    logic [31:0] argument = {frame[1], frame[2], frame[3], frame[4]} ;
    logic [7:0]  r1       ;
    bit          app      = app_next ;
    int unsigned address  ;

    cmd_count++ ;
    app_next = 1'b0 ;
    r1       = {7'd0, idle} ;
    tx_queue.push_back(8'hFF) ;
    if (((command == 0) || (command == 8)) && (frame[5] !== crc7(frame))) begin
        crc_errors++ ;
        tx_queue.push_back(r1 | 8'h08) ;
        return ;
    end
    if (app && (command == 41)) begin
        acmd41_count++ ;
        if (acmd41_count >= ACMD41_TRIES) idle = 1'b0 ;
        tx_queue.push_back({7'd0, idle}) ;
        return ;
    end
    case (command)
        0  : begin
            idle         = 1'b1 ;
            acmd41_count = 0 ;
            tx_queue.push_back(8'h01) ;
        end
        8  : begin
            tx_queue.push_back(r1) ;
            tx_queue.push_back(8'h00) ;
            tx_queue.push_back(8'h00) ;
            tx_queue.push_back({4'd0, argument[11:8]}) ;
            tx_queue.push_back(argument[7:0]) ;
        end
        55 : begin
            app_next = 1'b1 ;
            tx_queue.push_back(r1) ;
        end
        58 : begin
            tx_queue.push_back(r1) ;
            tx_queue.push_back({!idle, high_capacity, 6'd0}) ;
            tx_queue.push_back(8'hFF) ;
            tx_queue.push_back(8'h80) ;
            tx_queue.push_back(8'h00) ;
        end
        16 : tx_queue.push_back((argument == 512) ? r1 : (r1 | 8'h40)) ;
        17, 24 : begin
            address = high_capacity ? argument * 512 : argument ;
            if (idle) begin
                illegal_count++ ;
                tx_queue.push_back(r1 | 8'h04) ;
            end else if (((address % 512) != 0) || (address + 512 > MEM_BYTES)) begin
                address_errors++ ;
                tx_queue.push_back(8'h40) ;
            end else if (command == 17) begin
                logic [15:0] crc = crc16_block(address) ;
                read_blocks++ ;
                tx_queue.push_back(8'h00) ;
                repeat (TOKEN_GAP) tx_queue.push_back(8'hFF) ;
                tx_queue.push_back(8'hFE) ;
                for (int index = 0; index < 512; index++) tx_queue.push_back(mem[address + index]) ;
                tx_queue.push_back(crc[15:8]) ;
                tx_queue.push_back(crc[7:0]) ;
            end else begin
                tx_queue.push_back(8'h00) ;
                write_state   = 1 ;
                write_address = address ;
            end
        end
        default : begin
            illegal_count++ ;
            tx_queue.push_back(r1 | 8'h04) ;
        end
    endcase
endtask

task automatic take_byte(input logic [7:0] value) ;
    if (write_state == 1) begin
        if (value == 8'hFE) begin
            write_state = 2 ;
            write_count = 0 ;
        end
    end else if (write_state == 2) begin
        if (write_count < 512) mem[write_address + write_count] = value ;
        write_count++ ;
        if (write_count == 514) begin
            write_blocks++ ;
            write_state = 0 ;
            tx_queue.push_back(8'h05) ;
            repeat (BUSY_BYTES) tx_queue.push_back(8'h00) ;
        end
    end else if (frame_bytes == 0) begin
        if (value[7:6] == 2'b01) begin
            frame[0]    = value ;
            frame_bytes = 1 ;
        end
    end else begin
        frame[frame_bytes] = value ;
        frame_bytes++ ;
        if (frame_bytes == 6) begin
            frame_bytes = 0 ;
            tx_queue.delete() ;
            decode_command() ;
        end
    end
endtask

always @(posedge i_sck) begin : receive
    if ((!i_cs_n) && (!absent)) begin
        rx_shift = {rx_shift[6:0], i_mosi} ;
        rx_bits++ ;
        if (rx_bits == 8) begin
            rx_bits = 0 ;
            take_byte(rx_shift) ;
        end
    end
end

always @(negedge i_sck) begin : send
    if (!i_cs_n) begin
        if (rx_bits == 0) begin
            tx_shift = (tx_queue.size() != 0) ? tx_queue.pop_front() : 8'hFF ;
        end else begin
            tx_shift = {tx_shift[6:0], 1'b1} ;
        end
        o_miso = tx_shift[7] ;
    end
end

endmodule
