/*
 * Filename    : boot_uart_bfm.sv
 * Module Name : boot_uart_bfm
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bench partner of the boot ROM on UART0: reads its text, can send a packet, checks the log.
 */

`timescale 1ns/1ps

module boot_uart_bfm #(
    parameter int unsigned BIT_CLKS = 16
)(
    input  logic        i_clk          ,
    input  logic        i_rstn         ,
    input  logic        i_uart_tx      ,
    output logic        o_uart_rx      ,
    input  logic [31:0] i_fetch_addr   ,
    input  logic [31:0] i_retired      ,
    input  int unsigned i_model_errors
);

longint unsigned cycle_count = 0 ;
string           line_text   = "" ;
string           log_lines [$]    ;
longint unsigned log_cycles [$]   ;
int unsigned     char_count  = 0  ;
int unsigned     ready_count = 0  ;
int unsigned     command_count = 0 ;
int              log_fd           ;

always @(posedge i_clk) if (i_rstn) cycle_count <= cycle_count + 1 ;

task automatic receive_character(output byte unsigned value);
    value = 8'h00 ;
    repeat (BIT_CLKS / 2) @(posedge i_clk) ;
    for (int bit_index = 0; bit_index < 8; bit_index++) begin
        repeat (BIT_CLKS) @(posedge i_clk) ;
        value[bit_index] = i_uart_tx ;
    end
    repeat (BIT_CLKS) @(posedge i_clk) ;
endtask

initial begin : uart_receiver
    byte unsigned value ;
    log_fd = $fopen("uart0_log.txt", "w") ;
    forever begin
        @(negedge i_uart_tx) ;
        if (i_rstn === 1'b1) begin
            receive_character(value) ;
            char_count = char_count + 1 ;
            if (log_fd != 0) $fwrite(log_fd, "%c", value) ;
            if (value == 8'h0A) begin
                log_lines.push_back(line_text) ;
                log_cycles.push_back(cycle_count) ;
                $display("[UART0 @%0d] %s", cycle_count, line_text) ;
                if (str_contains(line_text, "ready: send 20-byte header")) ready_count = ready_count + 1 ;
                if (str_contains(line_text, "command: type execute or verify")) command_count = command_count + 1 ;
                line_text = "" ;
            end
            else if (value != 8'h0D) begin
                line_text = {line_text, string'(value)} ;
            end
        end
    end
end

function automatic bit str_contains(input string haystack, input string needle);
    if (needle.len() == 0) return 1'b1 ;
    for (int start = 0; start + needle.len() <= haystack.len(); start++)
        if (haystack.substr(start, start + needle.len() - 1) == needle) return 1'b1 ;
    return 1'b0 ;
endfunction

logic [7:0] packet_bytes [0:65535] ;
int unsigned packet_length = 0 ;
int unsigned send_on_ready = 1 ;
int unsigned byte_gap      = 700 ;
string       packet_path   ;
string       command_text  = "execute\n" ;
bit          sending_enabled = 1'b0 ;

task automatic send_character(input byte unsigned value);
    o_uart_rx = 1'b0 ;
    repeat (BIT_CLKS) @(posedge i_clk) ;
    for (int bit_index = 0; bit_index < 8; bit_index++) begin
        o_uart_rx = value[bit_index] ;
        repeat (BIT_CLKS) @(posedge i_clk) ;
    end
    o_uart_rx = 1'b1 ;
    repeat (BIT_CLKS) @(posedge i_clk) ;
endtask

initial begin : uart_sender
    o_uart_rx = 1'b1 ;
    foreach (packet_bytes[index]) packet_bytes[index] = 8'hxx ;
    if ($value$plusargs("UART0_SEND=%s", packet_path)) begin
        sending_enabled = 1'b1 ;
        $readmemh(packet_path, packet_bytes) ;
        while (packet_length < 65536 && packet_bytes[packet_length] !== 8'hxx) packet_length++ ;
        void'($value$plusargs("UART0_SEND_ON_READY=%d", send_on_ready)) ;
        void'($value$plusargs("UART0_BYTE_GAP=%d", byte_gap)) ;
        if ($value$plusargs("UART0_COMMAND=%s", command_text)) command_text = {command_text, "\n"} ;
        $display("[BFM] will send %0d bytes of %s on ready line %0d", packet_length, packet_path, send_on_ready) ;

        wait (ready_count >= send_on_ready) ;
        repeat (200) @(posedge i_clk) ;
        for (int index = 0; index < packet_length; index++) begin
            send_character(packet_bytes[index]) ;
            repeat (byte_gap) @(posedge i_clk) ;
        end
        wait (command_count >= 1) ;
        repeat (200) @(posedge i_clk) ;
        for (int index = 0; index < command_text.len(); index++) begin
            send_character(command_text[index]) ;
            repeat (byte_gap) @(posedge i_clk) ;
        end
    end
end

int unsigned stop_after_ready = 0 ;
longint unsigned stop_cycle   = 0 ;
logic [31:0] park_lo = 32'h0 ;
logic [31:0] park_hi = 32'h0 ;
bit          park_enabled = 1'b0 ;
int unsigned park_span    = 64 ;
logic [31:0] fetch_min = 32'hFFFF_FFFF ;
logic [31:0] fetch_max = 32'h0 ;
int unsigned fetch_outside = 0 ;

initial begin : read_plusargs
    void'($value$plusargs("STOP_AFTER_READY=%d", stop_after_ready)) ;
    void'($value$plusargs("STOP_CYCLE=%d", stop_cycle)) ;
    void'($value$plusargs("PARK_SPAN=%d", park_span)) ;
    if ($value$plusargs("PARK_LO=%h", park_lo) && $value$plusargs("PARK_HI=%h", park_hi)) park_enabled = 1'b1 ;
    fork
        if (stop_after_ready != 0) begin : stop_after_ready_request
            wait (ready_count >= stop_after_ready) ;
            repeat (3000) @(posedge i_clk) ;
            $display("[BFM] stop: ready line %0d seen, clock %0d", stop_after_ready, cycle_count) ;
            $finish ;
        end
        if (stop_cycle != 0) begin : stop_cycle_request
            wait (cycle_count >= stop_cycle) ;
            $display("[BFM] stop: clock %0d reached", cycle_count) ;
            $finish ;
        end
    join_none
end

always @(posedge i_clk) begin : fetch_window
    if (i_rstn && park_enabled && cycle_count > 3000) begin
        if (i_fetch_addr < fetch_min) fetch_min = i_fetch_addr ;
        if (i_fetch_addr > fetch_max) fetch_max = i_fetch_addr ;
        if (i_fetch_addr < park_lo || i_fetch_addr > park_hi) fetch_outside = fetch_outside + 1 ;
    end
end

int unsigned check_count = 0 ;
int unsigned fail_count  = 0 ;

function automatic void report_check(input bit passed, input string what);
    check_count = check_count + 1 ;
    if (!passed) fail_count = fail_count + 1 ;
    $display("[BOOT-CHECK] %s %s", passed ? "ok  " : "FAIL", what) ;
endfunction

final begin : verdict
    string       expect_path ;
    int          expect_fd   ;
    string       expect_line ;
    int          search_from ;
    bit          found       ;
    string       needle      ;

    search_from = 0 ;

    $display("[BOOT] clocks=%0d retired=%0d uart0_chars=%0d lines=%0d ready_lines=%0d", cycle_count, i_retired, char_count, log_lines.size(), ready_count) ;
    if (log_fd != 0) $fclose(log_fd) ;

    if ($value$plusargs("BOOT_EXPECT=%s", expect_path)) begin
        expect_fd = $fopen(expect_path, "r") ;
        if (expect_fd == 0) report_check(1'b0, {"cannot open ", expect_path}) ;
        else begin
            while (!$feof(expect_fd)) begin
                expect_line = "" ;
                void'($fgets(expect_line, expect_fd)) ;
                while (expect_line.len() > 0 && (expect_line[expect_line.len() - 1] == 8'h0A || expect_line[expect_line.len() - 1] == 8'h0D))
                    expect_line = expect_line.substr(0, expect_line.len() - 2) ;
                if (expect_line.len() > 2 && expect_line[0] == "+") begin
                    found  = 1'b0 ;
                    needle = expect_line.substr(2, expect_line.len() - 1) ;
                    for (int index = search_from; index < log_lines.size() && !found; index++) begin
                        if (str_contains(log_lines[index], needle)) begin
                            found = 1'b1 ;
                            search_from = index + 1 ;
                            report_check(1'b1, $sformatf("found, in order, at clock %0d : %s", log_cycles[index], needle)) ;
                        end
                    end
                    if (!found) report_check(1'b0, {"missing or out of order : ", needle}) ;
                end
                else if (expect_line.len() > 2 && expect_line[0] == "!") begin
                    found  = 1'b0 ;
                    needle = expect_line.substr(2, expect_line.len() - 1) ;
                    foreach (log_lines[index]) if (str_contains(log_lines[index], needle)) found = 1'b1 ;
                    report_check(!found, {"must not appear : ", needle}) ;
                end
            end
            $fclose(expect_fd) ;
        end
    end

    if (park_enabled) begin
        report_check(fetch_outside == 0, $sformatf("every fetch after clock 3000 inside [0x%08h, 0x%08h] (seen 0x%08h .. 0x%08h)", park_lo, park_hi, fetch_min, fetch_max)) ;
        report_check((fetch_max - fetch_min) <= park_span, $sformatf("fetch span %0d bytes <= %0d (a parked loop)", fetch_max - fetch_min, park_span)) ;
        report_check(char_count == 0, $sformatf("no UART0 character while parked (%0d seen)", char_count)) ;
    end
    report_check(i_model_errors == 0, $sformatf("bench models report %0d timing or protocol errors", i_model_errors)) ;

    if (fail_count == 0) $display("BOOT-CHECK PASSED  -  %0d checks", check_count) ;
    else                 $display("BOOT-CHECK FAILED  -  %0d of %0d checks failed", fail_count, check_count) ;
end

endmodule
