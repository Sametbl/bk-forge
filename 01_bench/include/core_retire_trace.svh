/*
 * Filename    : core_retire_trace.svh
 * Module Name : core_retire_trace
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Optional retirement-event trace, +RETIRE_TRACE, written to retire_trace.txt.
 */

`ifdef SIM
int              rt_fd    ;
bit              rt_on    ;
longint unsigned rt_cycle ;

initial begin : retire_trace_open
    rt_fd = 0 ;
    rt_on = $test$plusargs("RETIRE_TRACE") ;
    if (rt_on) begin
        rt_fd = $fopen("retire_trace.txt", "w") ;
        if (rt_fd == 0) begin
            $display("[RETIRE] cannot open retire_trace.txt - trace disabled");
            rt_on = 1'b0 ;
        end
        else begin
            $fwrite(rt_fd, "# cycle RET  slot pc\n");
            $fwrite(rt_fd, "# cycle WB   port rd value (f = float register)\n");
            $fwrite(rt_fd, "# cycle MEM  pc kind vaddr paddr bytemask store_data\n");
            $fwrite(rt_fd, "# cycle TRAP mcause mepc mtval\n");
        end
    end
end

always @(posedge clk) begin : retire_trace_cycle
    if (!rstn) rt_cycle <= 0            ;
    else       rt_cycle <= rt_cycle + 1 ;
end

always @(posedge clk) begin : retire_trace_ret
    if (rt_on && rstn) begin
        if (u_soc.u_core.instr_retired     ) $fwrite(rt_fd, "%0d RET 0 %08h\n", rt_cycle, u_soc.u_core.u_core_decode.dcd_abt_pkg.pc);
    end
end

always @(posedge clk) begin : retire_trace_wb
    if (rt_on && rstn) begin
        if (u_soc.u_core.wb_rf_pkg.valid && u_soc.u_core.wb_rf_pkg.rd_wren &&
            (u_soc.u_core.wb_rf_pkg.rd_is_float || (u_soc.u_core.wb_rf_pkg.rd_addr != 5'd0)))
            $fwrite(rt_fd, "%0d WB A %s%0d %h\n", rt_cycle,
                    (u_soc.u_core.wb_rf_pkg.rd_is_float) ? "f" : "x",
                    u_soc.u_core.wb_rf_pkg.rd_addr, u_soc.u_core.wb_rf_pkg.rd_data);
    end
end

always @(posedge clk) begin : retire_trace_mem
    if (rt_on && rstn && u_soc.u_core.u_core_execute.u_load_store_queue.input_accept)
        $fwrite(rt_fd, "%0d MEM %08h %s %08h %08h %b %h\n", rt_cycle,
                u_soc.u_core.u_core_execute.u_load_store_queue.i_lsu_pkg.pc,
                (u_soc.u_core.u_core_execute.u_load_store_queue.i_lsu_pkg.amo_en ) ? "AMO"   :
                (u_soc.u_core.u_core_execute.u_load_store_queue.i_lsu_pkg.store_en) ? "STORE" : "LOAD",
                u_soc.u_core.u_core_execute.u_load_store_queue.o_trap_pkg.addr,
                u_soc.u_core.u_core_execute.u_load_store_queue.i_pre_paddr,
                u_soc.u_core.u_core_execute.u_load_store_queue.i_lsu_pkg.lsu_bytemask,
                u_soc.u_core.u_core_execute.u_load_store_queue.i_lsu_pkg.store_data);
end

always @(posedge clk) begin : retire_trace_trap
    if (rt_on && rstn && u_soc.u_core.trap_taken)
        $fwrite(rt_fd, "%0d TRAP %08h %08h %08h\n", rt_cycle,
                u_soc.u_core.trap_cause, u_soc.u_core.trap_epc, u_soc.u_core.trap_value);
end

final begin : retire_trace_close
    if (rt_fd != 0) $fclose(rt_fd);
end
`endif
