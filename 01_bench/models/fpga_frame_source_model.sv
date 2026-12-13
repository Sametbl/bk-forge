/*
 * Filename    : fpga_frame_source_model.sv
 * Module Name : fpga_frame_source_model
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Behavioural frame source (QSPI device on chip select 1) of the video link, with fault injection, for benches only.
 */

`timescale 1ns/1ps

module fpga_frame_source_model #(
    parameter int unsigned FRAME_W  = 64 ,
    parameter int unsigned FRAME_H  = 48 ,
    parameter int unsigned RETAIN   = 3  ,
    parameter int unsigned FIRST_ID = 100
)(

    input  logic         i_sck         ,
    input  logic         i_cs_n        ,
    input  logic [3:0]   i_io          ,
    output logic [3:0]   o_io          ,
    output logic [3:0]   o_io_oe       ,
    output logic         o_data_ready  ,

    input  logic [3:0]   i_master_o    ,
    input  logic [3:0]   i_master_oe
);

localparam logic [7:0] OP_STATUS  = 8'hA0 ;
localparam logic [7:0] OP_REQUEST = 8'hA1 ;
localparam logic [7:0] OP_HEADER  = 8'hA2 ;
localparam logic [7:0] OP_PAYLOAD = 8'hA3 ;
localparam logic [7:0] OP_ABORT   = 8'hA4 ;
localparam logic [7:0] OP_ID      = 8'hA6 ;

localparam logic [7:0] F_BAD_REQ_CRC = 8'h01 ;
localparam logic [7:0] F_STALE       = 8'h02 ;
localparam logic [7:0] F_BAD_ARG     = 8'h04 ;
localparam logic [7:0] F_BUSY_REJECT = 8'h08 ;
localparam logic [7:0] F_OVERREAD    = 8'h10 ;
localparam logic [7:0] F_FRAME_LOST  = 8'h20 ;
localparam logic [7:0] F_PROTOCOL    = 8'h40 ;
localparam logic [7:0] F_NOT_READY   = 8'h80 ;

typedef enum int {
    P_IDLE   ,
    P_CMD    ,
    P_ARGS   ,
    P_DUMMY  ,
    P_DOUT   ,
    P_WAIT   ,
    P_IGNORE
} phase_t ;

logic [15:0]  store   [RETAIN][FRAME_W*FRAME_H] ;
int unsigned  slot_id [RETAIN]                  ;
int unsigned  newest_id = 0                     ;
int           pin_slot  = -1                    ;
event         new_frame_ev                      ;

real dout_delay_ns  = 6.0    ;
real period_min_ns  = 12.5   ;
real half_min_ns    = 6.0    ;
real css_ns         = 5.0    ;
real csh_ns         = 5.0    ;
real shsl_ns        = 50.0   ;
real busy_ns        = 2000.0 ;
real dr_fall_ns     = 20.0   ;
real dr_low_ns      = 200.0  ;

int  fault_bad_header_crc  = 0 ;
int  fault_bad_payload_crc = 0 ;
int  fault_corrupt_payload = 0 ;
int  fault_wrong_id        = 0 ;
int  fault_short_bytes     = 0 ;
int  fault_never_ready     = 0 ;
int  fault_no_data_ready   = 0 ;
real extra_busy_ns         = 0.0 ;

int err_contention = 0 ;
int err_x          = 0 ;
int err_timing     = 0 ;
int err_proto      = 0 ;
int transactions   = 0 ;
int requests       = 0 ;
int busy_rejects   = 0 ;
int bytes_out      = 0 ;
int not_ready_reads= 0 ;
int overread_bytes = 0 ;

int          state     = 0 ;
logic [7:0]  err_flags = 8'h0 ;
logic [15:0] last_tag  = 16'h0 ;
int          req_gen   = 0 ;

logic [31:0] req_id ;
logic [15:0] req_x, req_y, req_w, req_h, req_tag ;
logic [7:0]  req_fmt, req_mode ;
logic        req_crc_ok ;

logic [7:0]  resp_header  [32] ;
logic [7:0]  resp_payload [$]  ;
logic [7:0]  resp_result       ;
logic [31:0] resp_payload_crc  ;

phase_t      phase = P_IDLE ;
int          cyc_left       ;
int          lines          ;
logic [7:0]  cmd_sh         ;
logic [7:0]  last_cmd = 8'h00 ;
logic [7:0]  args [$]       ;
logic [3:0]  hi_nibble      ;
bit          half_done      ;
int          args_n         ;
int          dummy_n        ;
int          dout_n         ;
logic [7:0]  out_buf [$]    ;
int          out_index      ;
int          pay_addr       ;
logic [7:0]  out_byte       ;
int          out_symbol     ;
bit          over_pending   ;
int          frame_gen = 0  ;
int          edges_in_frame ;
realtime     t_cs_rise = -1.0e9 ;
realtime     t_cs_fall      ;
realtime     t_last_rise    ;
realtime     t_last_fall    ;
realtime     t_last_edge    ;

logic dr = 1'b0 ;
assign o_data_ready = dr ;

initial begin : init_pins
    o_io    = 4'h0 ;
    o_io_oe = 4'h0 ;
    for (int slot = 0; slot < RETAIN; slot++) slot_id[slot] = 0 ;
end

task automatic clear_counts();
    err_contention = 0 ; err_x = 0 ; err_timing = 0 ; err_proto = 0 ;
    transactions = 0 ; requests = 0 ; busy_rejects = 0 ; bytes_out = 0 ; not_ready_reads = 0 ; overread_bytes = 0 ;
endtask

task automatic clear_faults();
    fault_bad_header_crc = 0 ; fault_bad_payload_crc = 0 ; fault_corrupt_payload = 0 ; fault_wrong_id = 0 ;
    fault_short_bytes = 0 ; fault_never_ready = 0 ; fault_no_data_ready = 0 ; extra_busy_ns = 0.0 ;
    dout_delay_ns = 6.0 ; busy_ns = 2000.0 ;
endtask

function automatic int errors_total();
    return err_contention + err_x + err_timing + err_proto ;
endfunction

function automatic logic [31:0] crc32_byte(input logic [31:0] crc, input logic [7:0] value);
    logic [31:0] reg_v ;
    reg_v = crc ^ {24'h0, value} ;
    for (int bit_index = 0; bit_index < 8; bit_index++) begin
        reg_v = (reg_v[0]) ? ((reg_v >> 1) ^ 32'hEDB88320) : (reg_v >> 1) ;
    end
    return reg_v ;
endfunction

function automatic logic [15:0] gen_pixel(input int kind, input int unsigned seed, input int x, input int y);
    logic [31:0] h ;
    logic [5:0]  xs ;
    logic [5:0]  ys ;
    xs = 6'(x) ;
    ys = 6'(y) ;
    case (kind)
        0       : return {xs[5:1], ys[5:0], 5'((x + y) >> 1)} ;
        1       : return (((x >> 3) ^ (y >> 3)) & 1) ? 16'hFFFF : 16'h2104 ;
        default : begin
            h = seed ^ (32'(y) << 16) ^ 32'(x) ;
            for (int round = 0; round < 2; round++) begin
                h = h ^ (h << 13) ;
                h = h ^ (h >> 17) ;
                h = h ^ (h << 5)  ;
            end
            return h[15:0] ;
        end
    endcase
endfunction

task automatic publish_frame(input int kind, input int unsigned seed, output int unsigned id);
    int          victim ;
    int unsigned best   ;
    victim = -1 ;
    best   = 32'hFFFF_FFFF ;
    for (int slot = 0; slot < RETAIN; slot++) begin
        if ((slot != pin_slot) && (slot_id[slot] < best)) begin
            best   = slot_id[slot] ;
            victim = slot ;
        end
    end
    newest_id = (newest_id == 0) ? FIRST_ID : (newest_id + 1) ;
    for (int y = 0; y < FRAME_H; y++) begin
        for (int x = 0; x < FRAME_W; x++) store[victim][y*FRAME_W + x] = gen_pixel(kind, seed, x, y) ;
    end
    slot_id[victim] = newest_id ;
    id              = newest_id ;
    -> new_frame_ev ;
endtask

function automatic int slot_of(input int unsigned id);
    for (int slot = 0; slot < RETAIN; slot++) begin
        if ((id != 0) && (slot_id[slot] == id)) return slot ;
    end
    return -1 ;
endfunction

function automatic logic [15:0] frame_pixel(input int unsigned id, input int x, input int y);
    int slot ;
    slot = slot_of(id) ;
    return (slot < 0) ? 16'hDEAD : store[slot][y*FRAME_W + x] ;
endfunction

function automatic int unsigned oldest_id();
    int unsigned best ;
    best = 32'hFFFF_FFFF ;
    for (int slot = 0; slot < RETAIN; slot++) begin
        if ((slot_id[slot] != 0) && (slot_id[slot] < best)) best = slot_id[slot] ;
    end
    return (best == 32'hFFFF_FFFF) ? 0 : best ;
endfunction

function automatic logic [31:0] crc32_of(input logic [7:0] bytes [$]);
    logic [31:0] crc ;
    crc = 32'hFFFF_FFFF ;
    foreach (bytes[index]) crc = crc32_byte(crc, bytes[index]) ;
    return ~crc ;
endfunction

task automatic put_le(ref logic [7:0] bytes [$], input logic [31:0] value, input int count);
    for (int index = 0; index < count; index++) bytes.push_back(value[8*index +: 8]) ;
endtask

task automatic build_response();
    int          slot ;
    int          x0, y0, w0, h0 ;
    logic [7:0]  head [$] ;
    logic [31:0] head_crc ;
    logic [31:0] id_out ;
    resp_payload.delete() ;
    resp_result = 8'h00 ;
    pin_slot    = -1 ;
    slot        = -1 ;
    x0 = req_x ; y0 = req_y ; w0 = req_w ; h0 = req_h ;
    id_out = req_id ;
    if (!req_crc_ok) begin
        resp_result = 8'h02 ; err_flags = err_flags | F_BAD_REQ_CRC ;
        x0 = 0 ; y0 = 0 ; w0 = 0 ; h0 = 0 ; id_out = 32'h0 ;
    end
    else begin
        slot = (req_mode == 8'h00) ? slot_of(req_id) : slot_of(newest_id) ;
        if (slot < 0) begin
            resp_result = 8'h01 ; err_flags = err_flags | F_STALE ; id_out = newest_id ;
        end
        else if (req_fmt != 8'h01) begin
            resp_result = 8'h04 ; err_flags = err_flags | F_BAD_ARG ; id_out = slot_id[slot] ; slot = -1 ;
        end
        else begin
            id_out = slot_id[slot] ;
            if ((w0 == 0) && (h0 == 0)) begin x0 = 0 ; y0 = 0 ; w0 = FRAME_W ; h0 = FRAME_H ; end
            if ((x0 >= FRAME_W) || (y0 >= FRAME_H) || (w0 == 0) || (h0 == 0)) begin
                resp_result = 8'h03 ; err_flags = err_flags | F_BAD_ARG ; slot = -1 ;
            end
            else begin
                if ((x0 + w0) > FRAME_W) w0 = FRAME_W - x0 ;
                if ((y0 + h0) > FRAME_H) h0 = FRAME_H - y0 ;
            end
        end
    end
    if (slot >= 0) begin
        pin_slot = slot ;
        for (int y = y0; y < (y0 + h0); y++) begin
            for (int x = x0; x < (x0 + w0); x++) begin
                resp_payload.push_back(store[slot][y*FRAME_W + x][7:0]) ;
                resp_payload.push_back(store[slot][y*FRAME_W + x][15:8]) ;
            end
        end
        for (int cut = 0; cut < fault_short_bytes; cut++) if (resp_payload.size() > 0) void'(resp_payload.pop_back()) ;
    end
    resp_payload_crc = crc32_of(resp_payload) ;
    if (fault_bad_payload_crc != 0) resp_payload_crc = resp_payload_crc ^ 32'h0000_0100 ;
    head.push_back(8'h42) ; head.push_back(8'h46) ; head.push_back(8'h56) ; head.push_back(8'h31) ;
    put_le(head, id_out + 32'(fault_wrong_id), 4) ;
    put_le(head, 32'(x0), 2) ; put_le(head, 32'(y0), 2) ; put_le(head, 32'(w0), 2) ; put_le(head, 32'(h0), 2) ;
    head.push_back(req_fmt) ;
    head.push_back(resp_result) ;
    put_le(head, (req_crc_ok) ? 32'(req_tag) : 32'hFFFF, 2) ;
    put_le(head, 32'(resp_payload.size()), 4) ;
    put_le(head, resp_payload_crc, 4) ;
    head_crc = crc32_of(head) ;
    put_le(head, head_crc, 4) ;
    for (int index = 0; index < 32; index++) resp_header[index] = head[index] ;
endtask

task automatic respond(input int generation, input real delay_ns);
    fork
        begin
            #(delay_ns) ;
            if ((req_crc_ok) && (req_mode == 8'h02)) wait ((newest_id > req_id) || (generation != req_gen)) ;
            if ((generation == req_gen) && (fault_never_ready == 0)) begin
                build_response() ;
                state = 2 ;
                if (fault_no_data_ready == 0) dr = 1'b1 ;
            end
        end
    join_none
endtask

task automatic accept_request();
    logic [7:0]  body [$] ;
    logic [31:0] crc_got ;
    if (state == 1) begin
        err_flags = err_flags | F_BUSY_REJECT ;
        busy_rejects++ ;
        return ;
    end
    requests++ ;
    req_gen++ ;
    err_flags = 8'h00 ;
    req_id   = {args[3], args[2], args[1], args[0]} ;
    req_x    = {args[5], args[4]}   ;
    req_y    = {args[7], args[6]}   ;
    req_w    = {args[9], args[8]}   ;
    req_h    = {args[11], args[10]} ;
    req_fmt  = args[12] ;
    req_mode = args[13] ;
    req_tag  = {args[15], args[14]} ;
    crc_got  = {args[19], args[18], args[17], args[16]} ;
    for (int index = 0; index < 16; index++) body.push_back(args[index]) ;
    req_crc_ok = (crc32_of(body) == crc_got) ;
    if (req_crc_ok) last_tag = req_tag ;
    state    = 1 ;
    pin_slot = -1 ;
    begin
        int generation ;
        generation = req_gen ;
        fork
            begin
                #(dr_fall_ns) ;
                if (generation == req_gen) dr = 1'b0 ;
            end
        join_none
        respond(generation, ((req_crc_ok) ? busy_ns : 0.0) + extra_busy_ns + dr_fall_ns + dr_low_ns) ;
    end
endtask

task automatic do_abort();
    int generation ;
    req_gen++ ;
    generation = req_gen ;
    state      = 0 ;
    err_flags  = 8'h00 ;
    pin_slot   = -1 ;
    fork
        begin
            #(dr_fall_ns) ;
            if (generation == req_gen) dr = 1'b0 ;
        end
    join_none
endtask

task automatic build_status(ref logic [7:0] bytes [$]);
    logic [7:0] body [$] ;
    body.push_back(8'(state)) ;
    body.push_back(err_flags) ;
    put_le(body, 32'(last_tag), 2) ;
    put_le(body, 32'(newest_id), 4) ;
    put_le(body, 32'(oldest_id()), 4) ;
    bytes = body ;
    put_le(bytes, crc32_of(body), 4) ;
endtask

task automatic build_id(ref logic [7:0] bytes [$]);
    logic [7:0] body [$] ;
    body.push_back(8'h42) ; body.push_back(8'h46) ; body.push_back(8'h56) ; body.push_back(8'h31) ;
    body.push_back(8'h01) ; body.push_back(8'd80) ; body.push_back(8'h00) ; body.push_back(8'h00) ;
    put_le(body, 32'(FRAME_W), 2) ;
    put_le(body, 32'(FRAME_H), 2) ;
    bytes = body ;
    put_le(bytes, crc32_of(body), 4) ;
endtask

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
    last_cmd       = 8'h00 ;
    args.delete() ;
    out_buf.delete() ;
    half_done      = 1'b0 ;
    out_symbol     = 0 ;
    out_index      = 0 ;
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
    if (end_phase != P_IDLE) transactions++ ;
    if ((edges_in_frame > 0) && ((end_phase == P_CMD) || (end_phase == P_ARGS) || (end_phase == P_DUMMY))) begin
        err_proto++ ;
        err_flags = err_flags | F_PROTOCOL ;
    end
    else if (end_phase == P_WAIT) begin
        case (last_cmd)
            OP_REQUEST : accept_request() ;
            OP_ABORT   : do_abort() ;
            default    : ;
        endcase
    end
end

task automatic decode_command();
    last_cmd = cmd_sh ;
    args_n   = 0 ; dummy_n = 0 ; dout_n = 0 ;
    case (cmd_sh)
        OP_STATUS  : begin dummy_n = 8 ; dout_n = 16 ; end
        OP_REQUEST : args_n = 20 ;
        OP_HEADER  : begin dummy_n = 8 ; dout_n = 32 ; end
        OP_PAYLOAD : begin args_n = 3 ; dummy_n = 8 ; dout_n = -1 ; end
        OP_ABORT   : ;
        OP_ID      : begin dummy_n = 8 ; dout_n = 16 ; end
        default    : begin
            phase = P_IGNORE ;
            err_proto++ ;
            err_flags = err_flags | F_PROTOCOL ;
        end
    endcase
endtask

task automatic start_data();
    pay_addr = 0 ;
    over_pending = 1'b0 ;
    out_buf.delete() ;
    case (last_cmd)
        OP_STATUS  : build_status(out_buf) ;
        OP_ID      : build_id(out_buf) ;
        OP_HEADER  : begin
            if (state != 2) begin
                not_ready_reads++ ; err_flags = err_flags | F_NOT_READY ;
                for (int index = 0; index < 32; index++) out_buf.push_back(8'h00) ;
            end
            else for (int index = 0; index < 32; index++) out_buf.push_back(resp_header[index]) ;
        end
        OP_PAYLOAD : begin
            pay_addr = {args[2], args[1], args[0]} ;
            if (state != 2) begin not_ready_reads++ ; err_flags = err_flags | F_NOT_READY ; end
        end
        default    : ;
    endcase
endtask

task automatic next_phase(input phase_t done);
    if ((done == P_CMD) && (args_n > 0)) begin phase = P_ARGS ; cyc_left = 2 * args_n ; lines = 4 ; return ; end
    if ((done != P_DUMMY) && (dummy_n > 0)) begin phase = P_DUMMY ; cyc_left = dummy_n ; lines = 4 ; return ; end
    if (dout_n != 0) begin phase = P_DOUT ; lines = 4 ; start_data() ; return ; end
    phase = P_WAIT ;
endtask

always @(posedge i_sck) begin : rising_edge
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
        case (phase)
            P_CMD   : begin
                cmd_sh = {cmd_sh[6:0], i_io[0]} ;
                cyc_left-- ;
                if (cyc_left == 0) begin
                    decode_command() ;
                    if (phase != P_IGNORE) next_phase(P_CMD) ;
                end
            end
            P_ARGS  : begin
                if (!half_done) begin hi_nibble = i_io ; half_done = 1'b1 ; end
                else begin args.push_back({hi_nibble, i_io}) ; half_done = 1'b0 ; end
                cyc_left-- ;
                if (cyc_left == 0) next_phase(P_ARGS) ;
            end
            P_DUMMY : begin
                cyc_left-- ;
                if (cyc_left == 0) next_phase(P_DUMMY) ;
            end
            P_DOUT  : begin
                if (over_pending) begin
                    over_pending = 1'b0 ;
                    overread_bytes++ ;
                    err_flags = err_flags | F_OVERREAD ;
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
    if (last_cmd == OP_PAYLOAD) begin
        if ((state == 2) && (pay_addr < resp_payload.size())) value = resp_payload[pay_addr] ;
        else begin
            value = 8'h00 ;
            if (state == 2) over_pending = 1'b1 ;
        end
        if ((state == 2) && (pay_addr == (resp_payload.size() / 2)) && (fault_corrupt_payload != 0)) value = value ^ 8'h01 ;
        pay_addr++ ;
    end
    else begin
        value = (out_index < out_buf.size()) ? out_buf[out_index] : 8'h00 ;
        if ((last_cmd == OP_HEADER) && (out_index == 28) && (fault_bad_header_crc != 0)) value = value ^ 8'h01 ;
        out_index++ ;
    end
    bytes_out++ ;
    return value ;
endfunction

always @(negedge i_sck) begin : falling_edge
    if (!i_cs_n) begin
        if ((edges_in_frame == 0) && (($realtime - t_cs_fall) < css_ns)) err_timing++ ;
        if (($realtime - t_last_rise) < half_min_ns) err_timing++ ;
        t_last_fall = $realtime ;
        t_last_edge = $realtime ;
        edges_in_frame++ ;
        if (phase == P_DOUT) begin
            if (out_symbol == 0) out_byte = next_out_byte() ;
            launch((out_symbol == 0) ? out_byte[7:4] : out_byte[3:0], 4'b1111) ;
            out_symbol = (out_symbol + 1) % 2 ;
        end
    end
end

always @(o_io_oe or i_master_oe) begin : contention_check
    #0.5 ;
    if ((o_io_oe & i_master_oe) !== 4'b0000) err_contention++ ;
end

endmodule
