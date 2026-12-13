/*
 * Filename    : core_pc_trace.svh
 * Module Name : core_pc_trace
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Optional Fetch, Decode and BRU text trace shared by tb_core and tb_soc.
 */

`ifdef SIM
    string pc_trace_name ;
    int              pc_trace_fd    = 0;
    longint unsigned pc_trace_from  = 0;
    longint unsigned pc_trace_to    = 64'hFFFF_FFFF_FFFF_FFFF;
    longint unsigned pc_trace_cycle = 0;

    initial begin : proc_pc_trace_open
        if ($value$plusargs("PC_TRACE=%s", pc_trace_name)) begin
            pc_trace_fd = $fopen(pc_trace_name, "w") ;
            if (pc_trace_fd == 0) begin
                $display("[PCTRACE] cannot open %s", pc_trace_name);
            end
            else begin
                void'($value$plusargs("PC_TRACE_FROM=%d", pc_trace_from));
                void'($value$plusargs("PC_TRACE_TO=%d",   pc_trace_to  ));
                $display("[PCTRACE] writing %s, cycles %0d..%0d",
                         pc_trace_name, pc_trace_from, pc_trace_to);
                $fwrite(pc_trace_fd,
                        {"# D cycle pc instr prd_valid prd_own prd_target | ",
                         "B cycle pc taken target prd_valid prd_target miss redirect | ",
                         "F cycle pc push prd_taken prd_target flush\n"});
            end
        end
    end

    always @(posedge clk) begin : proc_pc_trace
        if (rstn) begin
            pc_trace_cycle <= pc_trace_cycle + 1 ;

            if (pc_trace_fd != 0
                && pc_trace_cycle >= pc_trace_from
                && pc_trace_cycle <= pc_trace_to) begin
                if (`TRACE_CORE_PATH.u_core_fetch.fetch_buff_en) begin
                    $fwrite(pc_trace_fd, "F %0d %08h %0b %0b %08h %0b\n",
                            pc_trace_cycle,
                            `TRACE_CORE_PATH.u_core_fetch.curr_pc,
                            `TRACE_CORE_PATH.u_core_fetch.fetch_buff_en,
                            `TRACE_CORE_PATH.u_core_fetch.prd_taken,
                            `TRACE_CORE_PATH.u_core_fetch.prd_target,
                            `TRACE_CORE_PATH.u_core_fetch.fetch_flush);
                end

                if (`TRACE_CORE_PATH.u_core_decode.instr_consume) begin
                    $fwrite(pc_trace_fd, "D %0d %08h %08h %0b %0b %08h\n",
                            pc_trace_cycle,
                            `TRACE_CORE_PATH.u_core_decode.dcd_abt_pkg.pc,
                            `TRACE_CORE_PATH.u_core_decode.instr,
                            `TRACE_CORE_PATH.u_core_decode.dcd_abt_pkg.predicted_valid,
                            `TRACE_CORE_PATH.u_core_decode.dcd_abt_pkg.predicted_own,
                            `TRACE_CORE_PATH.u_core_decode.dcd_abt_pkg.predicted_target);
                end

                if (`TRACE_CORE_PATH.u_core_execute.u_execute_bru.valid) begin
                    $fwrite(pc_trace_fd, "B %0d %08h %0b %08h %0b %08h %0b %08h\n",
                            pc_trace_cycle,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.pc,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.br_taken,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.target,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.predicted_valid,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.predicted_target,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.branch_misprediction,
                            `TRACE_CORE_PATH.u_core_execute.u_execute_bru.redirected_pc);
                end

                $fflush(pc_trace_fd);
            end
        end
    end

    final begin : proc_pc_trace_close
        if (pc_trace_fd != 0) begin
            $fflush(pc_trace_fd);
            $fclose(pc_trace_fd);
        end
    end
`endif
