/*
 * Filename    : qspi_flash_model.sv
 * Module Name : qspi_flash_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Behavioural quad SPI NOR flash with timing and protocol checks, for benches only.
 */

`timescale 1ns/1ps

module qspi_flash_model #(
    parameter int unsigned MEM_BYTES = 65536 ,
    parameter logic [23:0] JEDEC_ID  = 24'hEF4017
)(

    input  logic         i_sck         ,
    input  logic         i_cs_n        ,
    input  logic [3:0]   i_io          ,
    output logic [3:0]   o_io          ,
    output logic [3:0]   o_io_oe       ,

    input  logic [3:0]   i_master_o    ,
    input  logic [3:0]   i_master_oe
);

typedef enum int {
    P_IDLE   ,
    P_CMD    ,
    P_ADDR   ,
    P_MODE   ,
    P_DUMMY  ,
    P_DIN    ,
    P_DOUT   ,
    P_WAIT   ,
    P_IGNORE
} phase_t ;

logic [7:0] mem [MEM_BYTES] ;

real dout_delay_ns  = 6.0  ;
real period_min_ns  = 19.0 ;
real half_min_ns    = 9.0  ;
real css_ns         = 8.0  ;
real csh_ns         = 8.0  ;
real shsl_ns        = 30.0 ;

int err_contention   = 0 ;
int err_x            = 0 ;
int err_timing       = 0 ;
int err_proto        = 0 ;
int wp_hold_floating = 0 ;
int frames           = 0 ;
int bytes_out        = 0 ;
int bytes_in         = 0 ;
int prog_ignored     = 0 ;
logic [7:0]  last_cmd  = 8'h00 ;
logic [7:0]  last_mode = 8'h00 ;
logic [23:0] last_addr = 24'h0 ;
logic        wel       = 1'b0  ;
logic        qe        = 1'b0  ;

phase_t      phase = P_IDLE ;
int          cyc_left       ;
int          lines          ;
logic [7:0]  cmd_sh         ;
logic [23:0] addr_sh        ;
logic [7:0]  din_sh         ;
int          din_bits       ;
logic [7:0]  prog_buf [256] ;
int          prog_count     ;
logic [23:0] addr           ;
int          addr_cycles    ;
int          addr_lines     ;
int          mode_cycles    ;
int          dummy_cycles   ;
int          din_lines      ;
int          dout_lines     ;
logic        has_address    ;
logic        cmd_known      ;
logic        cmd_needs_qe   ;
logic        cmd_reads      ;
logic        cmd_writes     ;
logic [7:0]  out_byte       ;
int          out_symbol     ;
int          id_index       ;
int          frame_gen = 0  ;
int          edges_in_frame ;
realtime     t_cs_rise = -1.0e9 ;
realtime     t_cs_fall      ;
realtime     t_last_rise    ;
realtime     t_last_fall    ;
realtime     t_last_edge    ;

initial begin : array_init
    for (int index = 0; index < MEM_BYTES; index++) begin
        mem[index] = 8'(((index * 40503) >> 3) ^ (index >> 8) ^ 32'h5A) ;
    end
    o_io    = 4'h0 ;
    o_io_oe = 4'h0 ;
end

task automatic clear_counts();
    err_contention = 0 ; err_x = 0 ; err_timing = 0 ; err_proto = 0 ; wp_hold_floating = 0 ;
    frames = 0 ; bytes_out = 0 ; bytes_in = 0 ; prog_ignored = 0 ;
endtask

function automatic int errors_total();
    return err_contention + err_x + err_timing + err_proto ;
endfunction

function automatic logic [3:0] sample_symbol(input int symbol_lines);
    case (symbol_lines)
        1       : return {3'b000, i_io[0]} ;
        2       : return {2'b00 , i_io[1:0]} ;
        default : return i_io ;
    endcase
endfunction

always @(negedge i_cs_n) begin : frame_start
    if (($realtime - t_cs_rise) < shsl_ns) err_timing++ ;
    t_cs_fall      = $realtime ;
    t_last_rise    = -1.0e9 ;
    t_last_fall    = -1.0e9 ;
    t_last_edge    = -1.0e9 ;
    edges_in_frame = 0 ;
    frame_gen++ ;
    phase          = P_CMD ;
    cyc_left       = 8 ;
    lines          = 1 ;
    cmd_sh         = 8'h00 ;
    din_bits       = 0 ;
    prog_count     = 0 ;
    out_symbol     = 0 ;
    id_index       = 0 ;
    last_mode      = 8'h00 ;
    last_cmd       = 8'h00 ;
end

always @(posedge i_cs_n) begin : frame_end
    phase_t end_phase ;
    end_phase = phase ;
    if ((edges_in_frame > 0) && (($realtime - t_last_edge) < csh_ns)) err_timing++ ;
    t_cs_rise = $realtime ;
    frame_gen++ ;
    o_io_oe   = 4'h0 ;
    o_io      = 4'h0 ;
    phase     = P_IDLE ;
    if (end_phase != P_IDLE) frames++ ;
    if ((end_phase == P_CMD) && (edges_in_frame > 0)) err_proto++ ;
    if (((end_phase == P_ADDR) || (end_phase == P_MODE)) && cmd_writes) err_proto++ ;
    if ((end_phase == P_DIN) && (din_bits != 0)) err_proto++ ;
    case (last_cmd)
        8'h06   : if (end_phase == P_WAIT) wel = 1'b1 ;
        8'h02, 8'h32 : if (end_phase == P_DIN) begin
            if (wel) begin
                for (int index = 0; index < prog_count; index++) begin
                    mem[{addr[23:8], 8'(addr[7:0] + 8'(index))} % MEM_BYTES] &= prog_buf[index] ;
                end
                wel = 1'b0 ;
            end
            else prog_ignored++ ;
        end
        8'h20   : if (end_phase == P_WAIT) begin
            if (wel) begin
                for (int index = 0; index < 4096; index++) mem[{addr[23:12], 12'(index)} % MEM_BYTES] = 8'hFF ;
                wel = 1'b0 ;
            end
            else prog_ignored++ ;
        end
        8'h31   : if (end_phase == P_DIN) begin
            if (wel) begin
                qe  = din_sh[1] ;
                wel = 1'b0 ;
            end
            else prog_ignored++ ;
        end
        default : ;
    endcase
end

task automatic decode_command();
    last_cmd      = cmd_sh ;
    cmd_known     = 1'b1 ;
    cmd_needs_qe  = 1'b0 ;
    cmd_reads     = 1'b0 ;
    cmd_writes    = 1'b0 ;
    has_address   = 1'b0 ;
    addr_cycles   = 24 ;
    addr_lines    = 1 ;
    mode_cycles   = 0 ;
    dummy_cycles  = 0 ;
    din_lines     = 1 ;
    dout_lines    = 1 ;
    case (cmd_sh)
        8'h03   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; end
        8'h0B   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; dummy_cycles = 8 ; end
        8'h3B   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; dummy_cycles = 8 ; dout_lines = 2 ; end
        8'h6B   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; dummy_cycles = 8 ; dout_lines = 4 ; cmd_needs_qe = 1'b1 ; end
        8'hBB   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; addr_lines = 2 ; addr_cycles = 12 ; mode_cycles = 4 ; dout_lines = 2 ; end
        8'hEB   : begin has_address = 1'b1 ; cmd_reads = 1'b1 ; addr_lines = 4 ; addr_cycles = 6 ; mode_cycles = 2 ; dummy_cycles = 4 ; dout_lines = 4 ; cmd_needs_qe = 1'b1 ; end
        8'h02   : begin has_address = 1'b1 ; cmd_writes = 1'b1 ; end
        8'h32   : begin has_address = 1'b1 ; cmd_writes = 1'b1 ; din_lines = 4 ; cmd_needs_qe = 1'b1 ; end
        8'h20   : begin has_address = 1'b1 ; end
        8'h9F, 8'h05, 8'h35 : cmd_reads  = 1'b1 ;
        8'h31   : cmd_writes = 1'b1 ;
        8'h06   : ;
        default : cmd_known = 1'b0 ;
    endcase
    if (!cmd_known)                       err_proto++ ;
    if ((cmd_needs_qe) && (!qe))          err_proto++ ;
endtask

task automatic next_phase(input phase_t done);
    phase_t candidate ;
    candidate = done ;
    forever begin
        case (candidate)
            P_CMD   : begin candidate = P_ADDR  ; if (has_address)        begin phase = P_ADDR  ; cyc_left = addr_cycles  ; lines = addr_lines ; return ; end end
            P_ADDR  : begin candidate = P_MODE  ; if (mode_cycles  > 0)   begin phase = P_MODE  ; cyc_left = mode_cycles  ; lines = addr_lines ; return ; end end
            P_MODE  : begin candidate = P_DUMMY ; if (dummy_cycles > 0)   begin phase = P_DUMMY ; cyc_left = dummy_cycles ; lines = 1          ; return ; end end
            default : begin
                if      (cmd_reads ) begin phase = P_DOUT ; lines = dout_lines ; addr = addr_sh ; last_addr = addr_sh ; out_symbol = 0 ; out_byte = 8'h00 ; end
                else if (cmd_writes) begin phase = P_DIN  ; lines = din_lines  ; addr = addr_sh ; last_addr = addr_sh ; din_bits = 0 ; end
                else                 begin phase = P_WAIT ; addr = addr_sh ; last_addr = addr_sh ; end
                return ;
            end
        endcase
    end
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

        if ((phase != P_IGNORE) && (phase != P_WAIT) && (lines < 4) && (i_io[3:2] !== 2'b11)) wp_hold_floating++ ;

        for (int line = 0; line < 4; line++) begin
            if ((i_master_oe[line] === 1'b1) && (i_master_o[line] !== 1'b0) && (i_master_o[line] !== 1'b1)) err_x++ ;
        end
        symbol = sample_symbol(lines) ;
        case (phase)
            P_CMD   : begin
                cmd_sh = {cmd_sh[6:0], i_io[0]} ;
                cyc_left-- ;
                if (cyc_left == 0) begin
                    decode_command() ;
                    addr_sh = 24'h0 ;
                    if ((!cmd_known) || ((cmd_needs_qe) && (!qe))) phase = P_IGNORE ;
                    else next_phase(P_CMD) ;
                end
            end
            P_ADDR  : begin
                addr_sh = (addr_sh << lines) | 24'(symbol) ;
                cyc_left-- ;
                if (cyc_left == 0) next_phase(P_ADDR) ;
            end
            P_MODE  : begin
                last_mode = (last_mode << lines) | 8'(symbol) ;
                cyc_left-- ;
                if (cyc_left == 0) next_phase(P_MODE) ;
            end
            P_DUMMY : begin
                cyc_left-- ;
                if (cyc_left == 0) next_phase(P_DUMMY) ;
            end
            P_DIN   : begin
                din_sh   = (din_sh << lines) | 8'(symbol) ;
                din_bits = din_bits + lines ;
                if (din_bits == 8) begin
                    din_bits = 0 ;
                    bytes_in++ ;
                    if (last_cmd != 8'h31) begin
                        if (prog_count < 256) prog_buf[prog_count] = din_sh ;
                        prog_count++ ;
                    end
                end
            end
            default : ;
        endcase
    end
end

task automatic launch(input logic [3:0] levels, input logic [3:0] enables);
    int generation ;
    generation = frame_gen ;
    fork
        begin
            #(dout_delay_ns) ;
            if (generation == frame_gen) begin
                o_io    = levels ;
                o_io_oe = enables ;
            end
        end
    join_none
endtask

function automatic logic [7:0] next_out_byte();
    logic [7:0] value ;
    case (last_cmd)
        8'h9F   : begin value = JEDEC_ID[23 - 8*(id_index % 3) -: 8] ; id_index++ ; end
        8'h05   : value = {6'h0, wel, 1'b0} ;
        8'h35   : value = {6'h0, qe, 1'b0} ;
        default : begin value = mem[addr % MEM_BYTES] ; addr = addr + 24'd1 ; end
    endcase
    bytes_out++ ;
    return value ;
endfunction

always @(negedge i_sck) begin : falling_edge
    logic [3:0] symbol ;
    if (!i_cs_n) begin
        if ((edges_in_frame == 0) && (($realtime - t_cs_fall) < css_ns)) err_timing++ ;
        if (($realtime - t_last_rise) < half_min_ns) err_timing++ ;
        t_last_fall = $realtime ;
        t_last_edge = $realtime ;
        edges_in_frame++ ;
        if (phase == P_DOUT) begin
            if (out_symbol == 0) out_byte = next_out_byte() ;
            case (lines)
                1       : symbol = {2'b00, out_byte[7 - out_symbol], 1'b0} ;
                2       : symbol = {2'b00, out_byte[7 - 2*out_symbol -: 2]} ;
                default : symbol = out_byte[7 - 4*out_symbol -: 4] ;
            endcase
            launch(symbol, (lines == 1) ? 4'b0010 : ((lines == 2) ? 4'b0011 : 4'b1111)) ;
            out_symbol = (out_symbol + 1) % (8 / lines) ;
        end
    end
end

always @(o_io_oe or i_master_oe) begin : contention_check
    #0.5 ;
    if ((o_io_oe & i_master_oe) !== 4'b0000) err_contention++ ;
end

endmodule
