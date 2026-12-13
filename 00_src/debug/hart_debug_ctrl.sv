/*
 * Filename    : hart_debug_ctrl.sv
 * Module Name : hart_debug_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single-hart External Debug run-control adapter.
 */

module hart_debug_ctrl #(
    parameter bit PRIV_M_ONLY       = 1'b0 ,
    parameter bit LOADSTORE_TRIGGER = 1'b0 ,
    parameter bit STOPCOUNT_EN      = 1'b0
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic         i_haltreq           ,
    input  logic         i_resethaltreq      ,
    input  logic         i_resumereq         ,
    input  logic         i_clear_resumeack   ,
    input  logic         i_exec_req          ,

    input  logic         i_core_quiescent    ,
    input  logic         i_instr_retired     ,
    input  logic [31:0]  i_next_pc           ,
    input  logic         i_next_pc_valid     ,
    input  logic [1:0]   i_current_privilege ,
    input  logic         i_ebreak_taken      ,
    input  logic [31:0]  i_ebreak_pc         ,
    input  logic         i_exec_ebreak       ,
    input  logic         i_exec_exception    ,
    input  logic         i_dret_taken        ,
    input  logic         i_instr_issue       ,
    input  logic [31:0]  i_instr_pc          ,
    input  logic         i_access_accept     ,
    input  logic         i_access_load       ,
    input  logic         i_access_store      ,
    input  logic [31:0]  i_access_addr       ,

    input  logic [11:0]  i_debug_csr_addr    ,
    input  logic         i_debug_csr_wren    ,
    input  logic [31:0]  i_debug_csr_wdata   ,
    output logic [31:0]  o_debug_csr_rdata   ,

    output logic         o_decode_stop       ,
    output logic         o_fetch_stop        ,
    output logic         o_reservation_kill  ,
    output logic         o_resume_redirect   ,
    output logic [31:0]  o_resume_pc         ,
    output logic         o_ebreak_enabled    ,
    output logic         o_exec_active       ,
    output logic         o_exec_done         ,
    output logic         o_exec_error        ,
    output logic         o_trigger_hit       ,
    output logic         o_step_enabled      ,
    output logic         o_trigger_armed     ,
    output logic         o_halted            ,
    output logic         o_running           ,
    output logic         o_resumeack         ,

    output logic [31:0]  o_dpc               ,
    output logic [2:0]   o_dcsr_cause        ,
    output logic [1:0]   o_dcsr_prv          ,
    output logic         o_stop_count
);

typedef enum logic [3:0] {
    DEBUG_RUNNING              ,
    DEBUG_HALT_PENDING         ,
    DEBUG_HALTED               ,
    DEBUG_STEP_RUNNING         ,
    DEBUG_STEP_HALT_PENDING    ,
    DEBUG_EBREAK_HALT_PENDING  ,
    DEBUG_TRIGGER_HALT_PENDING ,
    DEBUG_ACCESS_HALT_PENDING  ,
    DEBUG_EXEC_RUNNING         ,
    DEBUG_EXEC_HALT_PENDING    ,
    DEBUG_EXEC_RESUME_PENDING  ,
    DEBUG_EXEC_REDIRECT
} debug_state_e ;

localparam logic [2:0] DCSR_CAUSE_EBREAK  = 3'd1 ;
localparam logic [2:0] DCSR_CAUSE_TRIGGER = 3'd2 ;
localparam logic [2:0] DCSR_CAUSE_HALTREQ = 3'd3 ;
localparam logic [2:0] DCSR_CAUSE_STEP    = 3'd4 ;
localparam logic [2:0] DCSR_CAUSE_RESET   = 3'd5 ;

debug_state_e debug_state_q            ;
debug_state_e debug_state_d            ;
logic         RUNNING_st               ;
logic         HALT_PENDING_st          ;
logic         HALTED_st                ;
logic         STEP_RUNNING_st          ;
logic         STEP_HALT_PENDING_st     ;
logic         EBREAK_HALT_PENDING_st   ;
logic         TRIGGER_HALT_PENDING_st  ;
logic         ACCESS_HALT_PENDING_st   ;
logic         EXEC_RUNNING_st          ;
logic         EXEC_HALT_PENDING_st     ;
logic         EXEC_RESUME_PENDING_st   ;
logic         EXEC_REDIRECT_st         ;

assign RUNNING_st              = (debug_state_q == DEBUG_RUNNING             ) ;
assign HALT_PENDING_st         = (debug_state_q == DEBUG_HALT_PENDING        ) ;
assign HALTED_st               = (debug_state_q == DEBUG_HALTED              ) ;
assign STEP_RUNNING_st         = (debug_state_q == DEBUG_STEP_RUNNING        ) ;
assign STEP_HALT_PENDING_st    = (debug_state_q == DEBUG_STEP_HALT_PENDING   ) ;
assign EBREAK_HALT_PENDING_st  = (debug_state_q == DEBUG_EBREAK_HALT_PENDING ) ;
assign TRIGGER_HALT_PENDING_st = (debug_state_q == DEBUG_TRIGGER_HALT_PENDING) ;
assign ACCESS_HALT_PENDING_st  = (debug_state_q == DEBUG_ACCESS_HALT_PENDING )  ;
assign EXEC_RUNNING_st         = (debug_state_q == DEBUG_EXEC_RUNNING        ) ;
assign EXEC_HALT_PENDING_st    = (debug_state_q == DEBUG_EXEC_HALT_PENDING   ) ;
assign EXEC_RESUME_PENDING_st  = (debug_state_q == DEBUG_EXEC_RESUME_PENDING ) ;
assign EXEC_REDIRECT_st        = (debug_state_q == DEBUG_EXEC_REDIRECT       ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : debug_state_register
    if      (!i_rstn) debug_state_q <= DEBUG_RUNNING ;
    else              debug_state_q <= debug_state_d ;
end

logic         dcsr_step_q          ;
logic         access_hit           ;

logic         halt_pending         ;
logic         entry_pc_known       ;
logic         debug_entry          ;
logic         debug_resume         ;
logic         exec_start           ;
logic         exec_halt_complete   ;
logic         exec_resume_complete ;
logic         debug_csr_write      ;

assign halt_pending         = (HALT_PENDING_st) | (STEP_HALT_PENDING_st) | (EBREAK_HALT_PENDING_st) | (TRIGGER_HALT_PENDING_st) | (ACCESS_HALT_PENDING_st) ;
assign entry_pc_known       = (EBREAK_HALT_PENDING_st) | (TRIGGER_HALT_PENDING_st) | (i_next_pc_valid)                          ;

assign debug_entry          = (halt_pending) & (i_core_quiescent) & (entry_pc_known) & ((~HALT_PENDING_st) | (i_haltreq))        ;
assign debug_resume         = (HALTED_st) & (i_resumereq) & (~i_haltreq) & (~i_clear_resumeack)                                 ;
assign exec_start           = (HALTED_st) & (i_exec_req)                                                                        ;
assign exec_halt_complete   = (EXEC_HALT_PENDING_st) & (i_core_quiescent)                                                       ;
assign exec_resume_complete = (EXEC_RESUME_PENDING_st) & (i_core_quiescent)                                                     ;
assign debug_csr_write      = ((HALTED_st) | (EXEC_RUNNING_st)) & (i_debug_csr_wren)                                            ;

logic         trigger_can_fire  ;
logic [31:0]  trigger_rdata     ;

assign trigger_can_fire = (RUNNING_st) | (STEP_RUNNING_st) ;

debug_trigger #(
    .LOADSTORE_TRIGGER   (LOADSTORE_TRIGGER )
) u_debug_trigger (
    .i_clk                (i_clk               ),
    .i_rstn               (i_rstn              ),
    .i_csr_addr           (i_debug_csr_addr    ),
    .i_csr_wren           (debug_csr_write     ),
    .i_csr_wdata          (i_debug_csr_wdata   ),
    .o_csr_rdata          (trigger_rdata       ),
    .i_current_privilege  (i_current_privilege ),
    .i_fire_enable        (trigger_can_fire    ),
    .i_instr_issue        (i_instr_issue       ),
    .i_instr_pc           (i_instr_pc          ),
    .i_access_accept      (i_access_accept     ),
    .i_access_load        (i_access_load       ),
    .i_access_store       (i_access_store      ),
    .i_access_addr        (i_access_addr       ),
    .o_exec_hit           (o_trigger_hit       ),
    .o_access_hit         (access_hit          ),
    .o_exec_armed         (o_trigger_armed     )
);

always_comb begin : debug_state_next
    case (debug_state_q)
        DEBUG_RUNNING              : if      (o_trigger_hit                    ) debug_state_d = DEBUG_TRIGGER_HALT_PENDING;
                                     else if (access_hit                       ) debug_state_d = DEBUG_ACCESS_HALT_PENDING ;
                                     else if (i_ebreak_taken                   ) debug_state_d = DEBUG_EBREAK_HALT_PENDING ;
                                     else if (i_haltreq                        ) debug_state_d = DEBUG_HALT_PENDING        ;
                                     else                                        debug_state_d = DEBUG_RUNNING             ;

        DEBUG_HALT_PENDING         : if      (!i_haltreq                       ) debug_state_d = DEBUG_RUNNING             ;
                                     else if (debug_entry                      ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_HALT_PENDING        ;

        DEBUG_HALTED               : if      (exec_start                       ) debug_state_d = DEBUG_EXEC_RUNNING        ;
                                     else if (debug_resume & dcsr_step_q       ) debug_state_d = DEBUG_STEP_RUNNING        ;
                                     else if (debug_resume                     ) debug_state_d = DEBUG_RUNNING             ;
                                     else                                        debug_state_d = DEBUG_HALTED              ;

        DEBUG_STEP_RUNNING         : if      (o_trigger_hit                    ) debug_state_d = DEBUG_TRIGGER_HALT_PENDING;
                                     else if (access_hit                       ) debug_state_d = DEBUG_ACCESS_HALT_PENDING ;
                                     else if (i_ebreak_taken                   ) debug_state_d = DEBUG_EBREAK_HALT_PENDING ;
                                     else if (i_haltreq                        ) debug_state_d = DEBUG_HALT_PENDING        ;
                                     else if (i_instr_retired                  ) debug_state_d = DEBUG_STEP_HALT_PENDING   ;
                                     else                                        debug_state_d = DEBUG_STEP_RUNNING        ;

        DEBUG_STEP_HALT_PENDING    : if      (debug_entry                      ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_STEP_HALT_PENDING   ;

        DEBUG_EBREAK_HALT_PENDING  : if      (debug_entry                      ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_EBREAK_HALT_PENDING ;

        DEBUG_TRIGGER_HALT_PENDING : if      (debug_entry                      ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_TRIGGER_HALT_PENDING;

        DEBUG_ACCESS_HALT_PENDING  : if      (debug_entry                      ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_ACCESS_HALT_PENDING ;

        DEBUG_EXEC_RUNNING         : if      (i_exec_exception                 ) debug_state_d = DEBUG_EXEC_HALT_PENDING   ;
                                     else if (i_exec_ebreak                    ) debug_state_d = DEBUG_EXEC_HALT_PENDING   ;
                                     else if (i_dret_taken                     ) debug_state_d = DEBUG_EXEC_RESUME_PENDING ;
                                     else                                        debug_state_d = DEBUG_EXEC_RUNNING        ;

        DEBUG_EXEC_HALT_PENDING    : if      (exec_halt_complete               ) debug_state_d = DEBUG_HALTED              ;
                                     else                                        debug_state_d = DEBUG_EXEC_HALT_PENDING   ;

        DEBUG_EXEC_RESUME_PENDING  : if      (exec_resume_complete & i_haltreq ) debug_state_d = DEBUG_HALTED              ;
                                     else if (exec_resume_complete             ) debug_state_d = DEBUG_EXEC_REDIRECT       ;
                                     else                                        debug_state_d = DEBUG_EXEC_RESUME_PENDING ;

        DEBUG_EXEC_REDIRECT        :                                             debug_state_d = DEBUG_RUNNING             ;

        default                    :                                             debug_state_d = DEBUG_RUNNING             ;
    endcase
end

logic [31:0]  dpc_q          ;
logic [2:0]   dcsr_cause_q   ;
logic [1:0]   dcsr_prv_q     ;
logic [31:0]  ebreak_pc_q    ;
logic [1:0]   ebreak_prv_q   ;
logic [31:0]  trigger_pc_q   ;
logic         exec_error_q   ;
logic         dpc_write      ;
logic         dcsr_write     ;

assign dpc_write  = (debug_csr_write) & (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DPC ) ;
assign dcsr_write = (debug_csr_write) & (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DCSR) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : dpc_register
    if      (!i_rstn                              ) dpc_q <= 32'h0000_0000                   ;
    else if (debug_entry & EBREAK_HALT_PENDING_st ) dpc_q <= ebreak_pc_q                     ;
    else if (debug_entry & TRIGGER_HALT_PENDING_st) dpc_q <= trigger_pc_q                    ;
    else if (debug_entry                          ) dpc_q <= i_next_pc                       ;
    else if (dpc_write                            ) dpc_q <= {i_debug_csr_wdata[31:1], 1'b0} ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dcsr_cause_register
    if      (!i_rstn                              ) dcsr_cause_q <= 3'h0               ;
    else if (debug_entry & STEP_HALT_PENDING_st   ) dcsr_cause_q <= DCSR_CAUSE_STEP    ;
    else if (debug_entry & EBREAK_HALT_PENDING_st ) dcsr_cause_q <= DCSR_CAUSE_EBREAK  ;
    else if (debug_entry & TRIGGER_HALT_PENDING_st) dcsr_cause_q <= DCSR_CAUSE_TRIGGER ;
    else if (debug_entry & ACCESS_HALT_PENDING_st ) dcsr_cause_q <= DCSR_CAUSE_TRIGGER ;
    else if (debug_entry & i_resethaltreq         ) dcsr_cause_q <= DCSR_CAUSE_RESET   ;
    else if (debug_entry                          ) dcsr_cause_q <= DCSR_CAUSE_HALTREQ ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dcsr_privilege_register
    if      (!i_rstn                                         ) dcsr_prv_q <= 2'b11               ;
    else if (debug_entry & EBREAK_HALT_PENDING_st            ) dcsr_prv_q <= ebreak_prv_q        ;
    else if (debug_entry                                     ) dcsr_prv_q <= i_current_privilege ;
    else if (dcsr_write & (PRIV_M_ONLY)                      ) dcsr_prv_q <= 2'b11               ;
    else if (dcsr_write & (i_debug_csr_wdata[1:0] == 2'b00)  ) dcsr_prv_q <= 2'b00               ;
    else if (dcsr_write & (i_debug_csr_wdata[1:0] == 2'b01)  ) dcsr_prv_q <= 2'b01               ;
    else if (dcsr_write                                      ) dcsr_prv_q <= 2'b11               ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ebreak_pc_register
    if      (!i_rstn       ) ebreak_pc_q <= 32'h0000_0000 ;
    else if (i_ebreak_taken) ebreak_pc_q <= i_ebreak_pc   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ebreak_privilege_register
    if      (!i_rstn       ) ebreak_prv_q <= 2'b11               ;
    else if (i_ebreak_taken) ebreak_prv_q <= i_current_privilege ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : trigger_pc_register
    if      (!i_rstn      ) trigger_pc_q <= 32'h0000_0000 ;
    else if (o_trigger_hit) trigger_pc_q <= i_instr_pc    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : program_execution_status_register
    if      (!i_rstn         ) exec_error_q <= 1'b0 ;
    else if (exec_start      ) exec_error_q <= 1'b0 ;
    else if (i_exec_exception) exec_error_q <= 1'b1 ;
end

logic         dcsr_ebreakm_q   ;
logic         dcsr_ebreaks_q   ;
logic         dcsr_ebreaku_q   ;
logic         dcsr_stopcount_q ;
logic [31:0]  dscratch0_q      ;
logic [31:0]  dscratch1_q      ;
logic         dscratch0_write  ;
logic         dscratch1_write  ;

assign dscratch0_write = (debug_csr_write) & (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DSCRATCH0) ;
assign dscratch1_write = (debug_csr_write) & (i_debug_csr_addr == debug_pkg::DEBUG_CSR_DSCRATCH1) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : dcsr_control_registers
    if (!i_rstn) begin
        dcsr_ebreakm_q <= 1'b0 ;
        dcsr_ebreaks_q <= 1'b0 ;
        dcsr_ebreaku_q <= 1'b0 ;
        dcsr_step_q    <= 1'b0 ;
    end
    else if (dcsr_write) begin
        dcsr_ebreakm_q <= i_debug_csr_wdata[15] ;
        dcsr_ebreaks_q <= i_debug_csr_wdata[13] ;
        dcsr_ebreaku_q <= i_debug_csr_wdata[12] ;
        dcsr_step_q    <= i_debug_csr_wdata[2]  ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dcsr_stopcount_register
    if      (!i_rstn   ) dcsr_stopcount_q <= 1'b0                                     ;
    else if (dcsr_write) dcsr_stopcount_q <= (STOPCOUNT_EN) & (i_debug_csr_wdata[10]) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : debug_scratch0_register
    if      (!i_rstn        ) dscratch0_q <= 32'h0000_0000     ;
    else if (dscratch0_write) dscratch0_q <= i_debug_csr_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : debug_scratch1_register
    if      (!i_rstn        ) dscratch1_q <= 32'h0000_0000     ;
    else if (dscratch1_write) dscratch1_q <= i_debug_csr_wdata ;
end

logic [31:0] dcsr_read           ;

always_comb begin : dcsr_readback
    dcsr_read        = 32'h0000_0000                   ;
    dcsr_read[31:28] = debug_pkg::DEBUG_DCSR_XDEBUGVER ;
    dcsr_read[15]    = dcsr_ebreakm_q                  ;
    dcsr_read[13]    = dcsr_ebreaks_q                  ;
    dcsr_read[12]    = dcsr_ebreaku_q                  ;
    dcsr_read[10]    = dcsr_stopcount_q                ;
    dcsr_read[9]     = 1'b1                            ;
    dcsr_read[8:6]   = dcsr_cause_q                    ;
    dcsr_read[2]     = dcsr_step_q                     ;
    dcsr_read[1:0]   = dcsr_prv_q                      ;
end

always_comb begin : debug_csr_read_mux
    case (i_debug_csr_addr)
        debug_pkg::DEBUG_CSR_DCSR      : o_debug_csr_rdata = dcsr_read           ;
        debug_pkg::DEBUG_CSR_DPC       : o_debug_csr_rdata = dpc_q               ;
        debug_pkg::DEBUG_CSR_DSCRATCH0 : o_debug_csr_rdata = dscratch0_q         ;
        debug_pkg::DEBUG_CSR_DSCRATCH1 : o_debug_csr_rdata = dscratch1_q         ;
        debug_pkg::DEBUG_CSR_TSELECT   : o_debug_csr_rdata = trigger_rdata       ;
        debug_pkg::DEBUG_CSR_TDATA1    : o_debug_csr_rdata = trigger_rdata       ;
        debug_pkg::DEBUG_CSR_TDATA2    : o_debug_csr_rdata = trigger_rdata       ;
        debug_pkg::DEBUG_CSR_TINFO     : o_debug_csr_rdata = trigger_rdata       ;
        default                        : o_debug_csr_rdata = 32'h0000_0000       ;
    endcase
end

logic resumeack_q   ;
logic run_state     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : resume_acknowledge_register
    if      (!i_rstn          ) resumeack_q <= 1'b0 ;
    else if (i_clear_resumeack) resumeack_q <= 1'b0 ;
    else if (debug_resume     ) resumeack_q <= 1'b1 ;
end

always_comb begin : ebreak_enable_mux
    case (i_current_privilege)
        2'b11   : o_ebreak_enabled = dcsr_ebreakm_q ;
        2'b01   : o_ebreak_enabled = dcsr_ebreaks_q ;
        2'b00   : o_ebreak_enabled = dcsr_ebreaku_q ;
        default : o_ebreak_enabled = 1'b0           ;
    endcase
end

assign run_state          = (RUNNING_st) | (STEP_RUNNING_st) | (EXEC_RUNNING_st)                                       ;
assign o_exec_active      = (EXEC_RUNNING_st) | (EXEC_HALT_PENDING_st) | (EXEC_RESUME_PENDING_st) | (EXEC_REDIRECT_st) ;
assign o_exec_done        = (exec_halt_complete) | (exec_resume_complete)                                              ;
assign o_exec_error       = (o_exec_done) & (exec_error_q)                                                             ;
assign o_decode_stop      = ((i_haltreq) & (~o_exec_active)) | (~run_state)                                            ;
assign o_fetch_stop       = o_decode_stop                                                                              ;
assign o_reservation_kill = (debug_entry) | (exec_halt_complete) | (exec_resume_complete)                              ;
assign o_resume_redirect  = (debug_resume) | (exec_start) | (EXEC_REDIRECT_st)                                         ;
assign o_resume_pc        = (exec_start) ? debug_pkg::DEBUG_PROGBUF_BASE : dpc_q                                       ;

assign o_step_enabled  = dcsr_step_q                                                                         ;
assign o_halted        = (HALTED_st) | (EXEC_RUNNING_st) | (EXEC_HALT_PENDING_st) | (EXEC_RESUME_PENDING_st) ;

assign o_running    = (RUNNING_st) | (halt_pending) | (STEP_RUNNING_st) | (EXEC_REDIRECT_st) ;
assign o_resumeack  = resumeack_q                                                            ;
assign o_dpc        = dpc_q                                                                  ;
assign o_dcsr_cause = dcsr_cause_q                                                           ;
assign o_dcsr_prv   = dcsr_prv_q                                                             ;
assign o_stop_count = (dcsr_stopcount_q) & (o_halted)                                        ;

`ifdef SIM
a_halted_stops_pipeline: assert property (@(posedge i_clk) disable iff (!i_rstn)
    HALTED_st |-> (o_decode_stop && o_fetch_stop))
  else $error("hart_debug_ctrl: stopped Debug Mode did not stop Fetch and Decode");

a_trigger_has_issue: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_trigger_hit |-> i_instr_issue)
  else $error("hart_debug_ctrl: execute trigger fired without an issuing instruction");

a_exec_request_only_halted: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_exec_req |-> HALTED_st)
  else $error("hart_debug_ctrl: Program Buffer start requested outside HALTED, the request is lost");

a_program_completion_is_quiescent: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_exec_done |-> i_core_quiescent)
  else $error("hart_debug_ctrl: Program Buffer completed before older work drained");
`endif

endmodule
