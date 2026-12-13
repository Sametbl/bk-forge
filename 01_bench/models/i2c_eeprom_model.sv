/*
 * Filename    : i2c_eeprom_model.sv
 * Module Name : i2c_eeprom_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Behavioural I2C slave that acts like a 24Cxx EEPROM (24C02 by default), for benches only.
 */

`timescale 1ns/1ps

module i2c_eeprom_model #(
    parameter logic [6:0] I2C_ADDR       = 7'h50 ,
    parameter int unsigned MEM_BYTES     = 256   ,
    parameter int unsigned PAGE_SIZE     = 8     ,
    parameter int unsigned ADDR_BYTES    = 1
)(

    input  logic i_scl     ,
    input  logic i_sda     ,
    output logic o_scl_oe  ,
    output logic o_sda_oe
);

typedef enum int {
    WAIT_START ,
    RX_ADDR    ,
    RX_WORD    ,
    RX_WORD_LOW,
    RX_DATA    ,
    TX_DATA
} phase_t ;

logic [7:0]  mem [MEM_BYTES] ;
int unsigned stretch_ns      ;
int          stretch_bit     ;
int unsigned stretch_bit_ns  ;
int unsigned stretch_bit_hit ;
int unsigned write_cycle_ns  ;
bit          ignore_all      ;
int unsigned start_count     ;
int unsigned stop_count      ;
int unsigned write_count     ;
int unsigned read_count      ;
int unsigned nack_count      ;

phase_t      phase           ;
int unsigned bit_count       ;
logic [7:0]  shift_in        ;
logic [7:0]  tx_byte         ;
logic        master_nack     ;
logic [31:0] pointer         ;
bit          wrote_in_frame  ;
time         busy_until      ;

initial begin
    string image_path ;
    o_scl_oe       = 1'b0       ;
    o_sda_oe       = 1'b0       ;
    stretch_ns     = 0          ;
    stretch_bit    = -1         ;
    stretch_bit_ns = 0          ;
    stretch_bit_hit = 0         ;
    write_cycle_ns = 0          ;
    ignore_all     = 1'b0       ;
    start_count    = 0          ;
    stop_count     = 0          ;
    write_count    = 0          ;
    read_count     = 0          ;
    nack_count     = 0          ;
    phase          = WAIT_START ;
    bit_count      = 0          ;
    pointer        = 0          ;
    busy_until     = 0          ;
    wrote_in_frame = 1'b0       ;
    foreach (mem[index]) mem[index] = 8'hFF;
    if ($value$plusargs("EEPROM_BUSY_NS=%d", busy_until)) $display("[EEPROM] busy (no acknowledge) until %0d ns", busy_until) ;
    if ($test$plusargs("EEPROM_ABSENT")) ignore_all = 1'b1 ;
    if ($value$plusargs("EEPROM_IMAGE=%s", image_path)) begin
        $readmemh(image_path, mem) ;
        $display("[EEPROM] preloaded from %s", image_path) ;
    end
end

always @(negedge i_sda) begin : start_detect
    if (i_scl === 1'b1 && !ignore_all) begin
        start_count = start_count + 1 ;
        phase       = RX_ADDR         ;
        bit_count   = 0               ;
        o_sda_oe    = 1'b0            ;
    end
end

always @(posedge i_sda) begin : stop_detect
    if (i_scl === 1'b1) begin
        stop_count = stop_count + 1 ;
        if (wrote_in_frame && write_cycle_ns > 0) busy_until = $time + write_cycle_ns ;
        wrote_in_frame = 1'b0       ;
        phase          = WAIT_START ;
        o_sda_oe       = 1'b0       ;
    end
end

always @(posedge i_scl) begin : sample_bit
    if (phase != WAIT_START && !ignore_all) begin
        if (bit_count < 8) begin
            if (phase != TX_DATA) shift_in = {shift_in[6:0], i_sda} ;
        end
        else if (bit_count == 8 && phase == TX_DATA) begin
            master_nack = i_sda ;
        end
        bit_count = bit_count + 1 ;
    end
end

function automatic logic [31:0] next_pointer(input logic [31:0] current, input bit page_wrap);
    if (page_wrap) next_pointer = (current & ~(PAGE_SIZE - 1)) | ((current + 1) & (PAGE_SIZE - 1)) ;
    else           next_pointer = (current + 1) % MEM_BYTES ;
endfunction

task automatic load_read_byte();
    tx_byte    = mem[pointer % MEM_BYTES] ;
    pointer    = next_pointer(pointer, 1'b0) ;
    read_count = read_count + 1 ;
    bit_count  = 0 ;
    o_sda_oe   = ~tx_byte[7] ;
endtask

always @(negedge i_scl) begin : drive_bit
    if (phase != WAIT_START && !ignore_all) begin
        if (bit_count == 8 && phase != TX_DATA) begin

            case (phase)
                RX_ADDR : begin
                    if (shift_in[7:1] == I2C_ADDR && $time >= busy_until) begin
                        o_sda_oe = 1'b1 ;
                        phase    = (shift_in[0]) ? TX_DATA : RX_WORD ;
                    end
                    else begin
                        nack_count = nack_count + 1 ;
                        phase      = WAIT_START     ;
                    end
                end
                RX_WORD : begin
                    pointer  = (ADDR_BYTES == 2) ? {16'h0, shift_in, 8'h0} : {24'h0, shift_in} ;
                    o_sda_oe = 1'b1                                                           ;
                    phase    = (ADDR_BYTES == 2) ? RX_WORD_LOW : RX_DATA                      ;
                end
                RX_WORD_LOW : begin
                    pointer  = {pointer[31:8], shift_in} ;
                    o_sda_oe = 1'b1                      ;
                    phase    = RX_DATA                   ;
                end
                RX_DATA : begin
                    mem[pointer % MEM_BYTES] = shift_in ;
                    pointer        = next_pointer(pointer, 1'b1) ;
                    write_count    = write_count + 1 ;
                    wrote_in_frame = 1'b1 ;
                    o_sda_oe       = 1'b1 ;
                end
                default : ;
            endcase
            if (o_sda_oe && stretch_ns > 0) begin
                o_scl_oe = 1'b1 ;
                #(stretch_ns) ;
                o_scl_oe = 1'b0 ;
            end
        end
        else if (bit_count == 9) begin

            o_sda_oe = 1'b0 ;
            if (phase == TX_DATA) begin
                if (master_nack) phase = WAIT_START ;
                else             load_read_byte()   ;
                bit_count = (master_nack) ? 0 : bit_count ;
            end
            else begin
                bit_count = 0 ;
            end
        end
        else if (phase == TX_DATA && bit_count == 0) begin

            load_read_byte() ;
        end
        else if (phase == TX_DATA && bit_count < 8) begin
            o_sda_oe = ~tx_byte[7 - bit_count] ;
        end
        else if (phase == TX_DATA && bit_count == 8) begin
            o_sda_oe = 1'b0 ;
            if (stretch_ns > 0) begin
                o_scl_oe = 1'b1 ;
                #(stretch_ns) ;
                o_scl_oe = 1'b0 ;
            end
        end
    end
end

always @(negedge i_scl) begin : stretch_one_bit
    #1 ;
    if (stretch_bit >= 0 && phase != WAIT_START && !ignore_all && int'(bit_count) == stretch_bit) begin
        o_scl_oe        = 1'b1 ;
        stretch_bit_hit = stretch_bit_hit + 1 ;
        #(stretch_bit_ns) ;
        o_scl_oe        = 1'b0 ;
    end
end

endmodule
