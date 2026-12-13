/*
 * Filename    : spi_flash_model.sv
 * Module Name : spi_flash_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Behavioural SPI NOR flash (read only) with timing checks, for benches only.
 */

`timescale 1ns/1ps

module spi_flash_model #(
    parameter int unsigned MEM_BYTES          = 65536 ,
    parameter int unsigned MIN_SCK_PERIOD_NS  = 10    ,
    parameter int unsigned MOSI_SETUP_NS      = 2     ,
    parameter int unsigned MOSI_HOLD_NS       = 2     ,
    parameter int unsigned CS_SETUP_NS        = 5     ,
    parameter int unsigned CS_HOLD_NS         = 5     ,
    parameter int unsigned CS_DESELECT_NS     = 20    ,
    parameter int unsigned MISO_DELAY_NS      = 6     ,
    parameter logic [23:0] JEDEC_ID           = 24'hEF4018
)(

    input  logic i_sck      ,
    input  logic i_mosi     ,
    input  logic i_cs_n     ,
    output logic o_miso     ,
    output logic o_miso_oe
);

typedef enum int {
    IDLE_st    ,
    COMMAND_st ,
    ADDRESS_st ,
    READ_st    ,
    ID_st      ,
    IGNORE_st
} phase_t ;

logic [7:0]  mem [MEM_BYTES] ;

int unsigned frame_count        ;
int unsigned read_frame_count   ;
int unsigned bytes_sent         ;
int unsigned data_clocks        ;
int unsigned unknown_command    ;
int unsigned short_frame        ;
int unsigned period_violation   ;
int unsigned setup_violation    ;
int unsigned hold_violation     ;
int unsigned cs_setup_violation ;
int unsigned cs_hold_violation  ;
int unsigned cs_deselect_violation ;
int unsigned sck_level_violation;
int unsigned wake_count         ;
int unsigned ignored_frames     ;
time         ready_time         ;
time         first_frame_ns     ;
bit          deep_pd            ;
time         tres_ns            ;
bit          wake_pending       ;
logic [23:0] last_address       ;
logic [7:0]  last_command       ;

phase_t      phase              ;
int unsigned bit_count          ;
logic [31:0] shift_in           ;
logic [23:0] read_pointer       ;
logic [7:0]  tx_byte            ;
time         last_rise_time     ;
time         last_mosi_time     ;
time         cs_fall_time       ;
time         cs_rise_time       ;

initial begin : flash_init
    string image_path ;
    foreach (mem[index]) mem[index] = 8'hFF ;
    wake_count     = 0 ;
    ignored_frames = 0 ;
    first_frame_ns = 0 ;
    ready_time     = 0 ;
    tres_ns        = 750 ;
    wake_pending   = 1'b0 ;
    deep_pd        = $test$plusargs("FLASH_DEEP_PD") ;
    if ($value$plusargs("FLASH_NOT_READY_NS=%d", ready_time)) $display("[FLASH] not ready until %0d ns", ready_time) ;
    if ($value$plusargs("FLASH_TRES_NS=%d", tres_ns)) ;
    if (deep_pd) $display("[FLASH] starts in deep power-down, tRES %0d ns", tres_ns) ;
    if ($value$plusargs("FLASH_IMAGE=%s", image_path)) begin
        $readmemh(image_path, mem) ;
        $display("[FLASH] preloaded from %s", image_path) ;
    end
    o_miso             = 1'b0 ;
    o_miso_oe          = 1'b0 ;
    phase              = IDLE_st ;
    frame_count        = 0 ;
    read_frame_count   = 0 ;
    bytes_sent         = 0 ;
    data_clocks        = 0 ;
    unknown_command    = 0 ;
    short_frame        = 0 ;
    period_violation   = 0 ;
    setup_violation    = 0 ;
    hold_violation     = 0 ;
    cs_setup_violation = 0 ;
    cs_hold_violation  = 0 ;
    cs_deselect_violation = 0 ;
    sck_level_violation   = 0 ;
    last_rise_time     = 0 ;
    last_mosi_time     = 0 ;
    cs_fall_time       = 0 ;
    cs_rise_time       = 0 ;
end

always @(negedge i_cs_n) begin : frame_start
    frame_count = frame_count + 1 ;
    if (i_sck !== 1'b0) sck_level_violation = sck_level_violation + 1 ;
    if (cs_rise_time != 0 && ($time - cs_rise_time) < CS_DESELECT_NS) cs_deselect_violation = cs_deselect_violation + 1 ;
    cs_fall_time = $time ;
    last_rise_time = 0   ;
    bit_count    = 0     ;
    shift_in     = 32'h0 ;
    phase        = COMMAND_st ;
end

always @(posedge i_cs_n) begin : frame_end
    if (i_sck !== 1'b0) sck_level_violation = sck_level_violation + 1 ;
    if (last_rise_time != 0 && ($time - last_rise_time) < CS_HOLD_NS) cs_hold_violation = cs_hold_violation + 1 ;
    if ((phase == COMMAND_st || phase == ADDRESS_st) && bit_count != 0) short_frame = short_frame + 1 ;
    if (wake_pending) begin
        deep_pd    = 1'b0 ;
        ready_time = $time + tres_ns ;
        wake_pending = 1'b0 ;
    end
    cs_rise_time = $time ;
    phase        = IDLE_st ;
    o_miso       <= 1'b0   ;
    o_miso_oe    <= 1'b0   ;
end

always @(posedge i_sck) begin : sample_mosi
    if (i_cs_n === 1'b0) begin
        if (last_rise_time == 0) begin
            if (($time - cs_fall_time) < CS_SETUP_NS) cs_setup_violation = cs_setup_violation + 1 ;
        end
        else if (($time - last_rise_time) < MIN_SCK_PERIOD_NS) begin
            period_violation = period_violation + 1 ;
        end
        if (($time - last_mosi_time) < MOSI_SETUP_NS && last_mosi_time != 0) setup_violation = setup_violation + 1 ;
        last_rise_time = $time ;
        bit_count      = bit_count + 1 ;
        shift_in       = {shift_in[30:0], i_mosi} ;

        if (phase == COMMAND_st && bit_count == 8) begin
            last_command = shift_in[7:0] ;
            if (first_frame_ns == 0) first_frame_ns = $time ;
            if ($time < ready_time || (deep_pd && shift_in[7:0] != 8'hAB)) begin
                phase = IGNORE_st ;
                ignored_frames = ignored_frames + 1 ;
            end
            else case (shift_in[7:0])
                8'hAB   : begin phase = IGNORE_st ; wake_count = wake_count + 1 ; wake_pending = 1'b1 ; end
                8'h03   : phase = ADDRESS_st ;
                8'h9F   : begin phase = ID_st ; read_pointer = 24'h0 ; end
                default : begin phase = IGNORE_st ; unknown_command = unknown_command + 1 ; end
            endcase
        end
        else if (phase == ADDRESS_st && bit_count == 32) begin
            read_pointer = shift_in[23:0] ;
            last_address = shift_in[23:0] ;
            phase        = READ_st        ;
        end
        else if (phase == READ_st) begin
            data_clocks  = data_clocks + 1 ;
        end
    end
end

function automatic logic [7:0] id_byte(input int unsigned index);
    case (index)
        0       : id_byte = JEDEC_ID[23:16] ;
        1       : id_byte = JEDEC_ID[15:8]  ;
        2       : id_byte = JEDEC_ID[7:0]   ;
        default : id_byte = 8'h00           ;
    endcase
endfunction

always @(negedge i_sck) begin : drive_miso
    int unsigned data_bits ;
    if (i_cs_n === 1'b0) begin
        if (phase == READ_st || phase == ID_st) begin
            data_bits = (phase == READ_st) ? (bit_count - 32) : (bit_count - 8) ;
            if (data_bits % 8 == 0) begin
                if (phase == READ_st) begin
                    if (data_bits == 0) read_frame_count = read_frame_count + 1 ;
                    tx_byte      = mem[read_pointer % MEM_BYTES] ;
                    read_pointer = read_pointer + 1 ;
                    bytes_sent   = bytes_sent + 1 ;
                end
                else begin
                    tx_byte = id_byte(data_bits / 8) ;
                end
            end
            o_miso_oe <= #(MISO_DELAY_NS) 1'b1 ;
            o_miso    <= #(MISO_DELAY_NS) tx_byte[7 - (data_bits % 8)] ;
        end
        else begin
            o_miso_oe <= #(MISO_DELAY_NS) 1'b0 ;
        end
    end
end

always @(i_mosi) begin : mosi_change
    if (i_cs_n === 1'b0 && last_rise_time != 0 && ($time - last_rise_time) < MOSI_HOLD_NS) hold_violation = hold_violation + 1 ;
    last_mosi_time = $time ;
end

endmodule
