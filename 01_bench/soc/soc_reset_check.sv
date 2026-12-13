/*
 * Filename    : soc_reset_check.sv
 * Module Name : soc_reset_check
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Order of the SoC resets, bound to soc (C2-001, C2-013).
 */

module soc_reset_check (
    input logic i_clk              ,
    input logic i_rstn             ,
    input logic i_scan_mode        ,
    input logic sys_rstn           ,
    input logic core_rstn          ,
    input logic soc_rstn           ,
    input logic command_rstn       ,
    input logic dm_ndmreset        ,
    input logic hart_reset_active
);

localparam int EXP_RELEASE_LATENCY = 3 ;
localparam int EXP_SYS_RELEASE_LATENCY = 34 ;
int unsigned n_assert   ;
int unsigned n_release  ;
int unsigned n_violate  ;
int unsigned clk_since_i;
int unsigned clk_since_s;
logic        armed_i    ;
logic        armed_s    ;
logic        debug_seen ;
logic        core_up    ;
logic        scan_window;
logic        soc_up     ;

initial begin scan_window = 0 ; n_assert = 0 ; n_release = 0 ; n_violate = 0 ; clk_since_i = 0 ; clk_since_s = 0 ; armed_i = 0 ; armed_s = 0 ; debug_seen = 0 ; core_up = 0 ; soc_up = 0 ; end

task automatic fail(input string what);
    n_violate++ ;
    $error("SOC-RESET-CHECK: %s (time %0t)", what, $time);
endtask

always @(negedge i_rstn) begin
    n_assert++ ;
    armed_i = 1'b0 ; armed_s = 1'b0 ;
    #1;
    if (sys_rstn | core_rstn | soc_rstn | command_rstn)
        fail($sformatf("i_rstn fell but sys/core/soc/command = %b%b%b%b one time unit later", sys_rstn, core_rstn, soc_rstn, command_rstn));
end

always @(posedge i_clk) begin
    if (!i_rstn && (sys_rstn | core_rstn | soc_rstn | command_rstn))
        fail($sformatf("i_rstn is low but sys/core/soc/command = %b%b%b%b at a clock edge", sys_rstn, core_rstn, soc_rstn, command_rstn));
end

always @(posedge sys_rstn)     if (!i_rstn)   fail("sys_rstn rose while i_rstn is low");
always @(posedge core_rstn)    if (!sys_rstn) fail("core_rstn rose while sys_rstn is low");
always @(posedge soc_rstn)     if (!sys_rstn) fail("soc_rstn rose while sys_rstn is low");
always @(posedge command_rstn) if (!sys_rstn) fail("command_rstn rose while sys_rstn is low");

always @(posedge i_rstn) begin scan_window = i_scan_mode ; clk_since_i = 0 ; armed_i = 1'b1 ; debug_seen = 1'b0 ; core_up = 1'b0 ; soc_up = 1'b0 ; end
always @(posedge i_clk) if (armed_i) clk_since_i++ ;
always @(posedge sys_rstn) begin
    if (armed_i) begin
        if (!scan_window && clk_since_i != EXP_SYS_RELEASE_LATENCY) fail($sformatf("sys_rstn rose %0d clock edges after i_rstn, expected %0d", clk_since_i, EXP_SYS_RELEASE_LATENCY));
        armed_i = 1'b0 ;
        clk_since_s = 0 ; armed_s = 1'b1 ;
    end
end
always @(posedge i_clk) begin
    if (armed_s) begin
        clk_since_s++ ;
        if (dm_ndmreset | hart_reset_active) debug_seen = 1'b1 ;
    end
end
always @(posedge core_rstn) if (armed_s) begin core_up = 1'b1 ; if (!scan_window && !debug_seen && clk_since_s != EXP_RELEASE_LATENCY) fail($sformatf("core_rstn rose %0d clock edges after sys_rstn, expected %0d", clk_since_s, EXP_RELEASE_LATENCY)); end
always @(posedge soc_rstn)  if (armed_s) begin soc_up  = 1'b1 ; if (!scan_window && !debug_seen && clk_since_s != EXP_RELEASE_LATENCY) fail($sformatf("soc_rstn rose %0d clock edges after sys_rstn, expected %0d", clk_since_s, EXP_RELEASE_LATENCY)); end
always @(posedge i_clk) begin
    if (armed_s && core_up && soc_up) begin armed_s = 1'b0 ; n_release++ ; end
end

always @(posedge i_clk) begin
    if (core_rstn && !soc_rstn) fail("core_rstn is high while soc_rstn is low");
end
always @(negedge soc_rstn) begin
    #1;
    if (core_rstn && !soc_rstn) fail("soc_rstn fell and core_rstn is still high one time unit later");
end

final begin
    if (n_assert == 0)        $display("SOC-RESET-CHECK : no reset assertion was seen (only the power-on reset)");
    if (n_violate == 0)       $display("SOC-RESET-CHECK PASS - %0d i_rstn assertions, %0d complete releases, 0 violations", n_assert, n_release);
    else                      $display("SOC-RESET-CHECK FAILED - %0d violations (%0d assertions, %0d releases)", n_violate, n_assert, n_release);
end

endmodule

bind soc soc_reset_check u_soc_reset_check (
    .i_clk             (i_clk            ),
    .i_rstn            (i_rstn           ),
    .i_scan_mode       (i_scan_mode      ),
    .sys_rstn          (sys_rstn         ),
    .core_rstn         (core_rstn        ),
    .soc_rstn          (soc_rstn         ),
    .command_rstn      (command_rstn     ),
    .dm_ndmreset       (dm_ndmreset      ),
    .hart_reset_active (hart_reset_active)
);
