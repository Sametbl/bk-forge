/*
 * Filename    : debug_module.sv
 * Module Name : debug_module
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single-hart RISC-V External Debug 1.0 Debug Module register block.
 */

import debug_pkg::*;

module debug_module #(
    parameter logic [31:0] NEXT_DM_ADDR       = 32'h0000_0000 ,
    parameter logic        HAS_RESET_HALT_REQ = 1'b0          ,
    parameter int unsigned BUSY_LIMIT         = 200000        ,
    parameter logic        HAS_FPR64          = 1'b0
)(

    input  logic              i_clk                    ,
    input  logic              i_rstn                   ,
    input  logic              i_dmi_hardreset          ,

    input  dmi_req_t          i_dmi_req                ,
    input  logic              i_dmi_req_valid          ,
    output logic              o_dmi_req_ready          ,
    output dmi_rsp_t          o_dmi_rsp                ,
    output logic              o_dmi_rsp_valid          ,
    input  logic              i_dmi_rsp_ready          ,

    input  logic              i_hart_halted            ,
    input  logic              i_hart_running           ,
    input  logic              i_hart_unavailable       ,
    input  logic              i_hart_resumeack         ,
    input  logic              i_hart_havereset         ,
    input  logic              i_ndmreset_pending       ,

    output logic              o_haltreq                ,
    output logic              o_resumereq              ,
    output logic              o_clear_resumeack        ,
    output logic              o_hartreset              ,
    output logic              o_ackhavereset           ,
    output logic              o_resethaltreq           ,
    output logic              o_ndmreset               ,
    output logic              o_dmactive               ,

    output logic              o_command_valid          ,
    input  logic              i_command_ready          ,
    input  logic              i_command_engine_rstn    ,
    output debug_command_t    o_command                ,
    input  logic              i_command_done           ,
    input  logic              i_command_error_valid    ,
    input  debug_cmderr_e     i_command_error          ,

    output debug_data_t       o_abstract_data          ,
    input  debug_data_t       i_abstract_data          ,
    input  logic              i_abstract_data_valid    ,
    output debug_progbuf_t    o_program_buffer         ,

    output dmi_req_t          o_sba_dmi_req            ,
    output logic              o_sba_dmi_req_valid      ,
    input  logic [31:0]       i_sba_dmi_rdata
);

logic        sba_dmi_access  ;

dmi_rsp_t    dmi_rsp_q       ;
logic        dmi_rsp_valid_q ;
logic        dmi_rsp_slot    ;
dmi_rsp_e    dmi_rsp_status  ;
logic        dmi_rsp_consume ;

logic        dmi_req_rw      ;
logic        dmi_req_read    ;
logic        dmi_req_write   ;
logic        dmi_req_accept  ;
logic [31:0] dmi_read_data   ;

assign dmi_rsp_consume = ( dmi_rsp_valid_q) & (i_dmi_rsp_ready) ;
assign dmi_rsp_slot    = (~dmi_rsp_valid_q) | (dmi_rsp_consume) ;
assign dmi_req_accept  = (i_dmi_req_valid ) & (dmi_rsp_slot   ) ;

assign dmi_req_rw      = (dmi_req_read) | (dmi_req_write) ;
assign dmi_req_read    = (dmi_req_accept) & (i_dmi_req.op == DMI_OP_READ ) ;
assign dmi_req_write   = (dmi_req_accept) & (i_dmi_req.op == DMI_OP_WRITE) ;

assign sba_dmi_access  = (i_dmi_req.addr == DMI_ADDR_SBCS      ) |
                         (i_dmi_req.addr == DMI_ADDR_SBADDRESS0) |
                         (i_dmi_req.addr == DMI_ADDR_SBDATA0   ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : dmi_response_valid_register
    if      (!i_rstn        ) dmi_rsp_valid_q <= 1'b0 ;
    else if (dmi_req_accept ) dmi_rsp_valid_q <= 1'b1 ;
    else if (dmi_rsp_consume) dmi_rsp_valid_q <= 1'b0 ;
end

always_comb begin : dmi_response_status_logic
    if      (i_dmi_req.op == DMI_OP_RESERVED) dmi_rsp_status = DMI_RSP_FAILED  ;
    else                                      dmi_rsp_status = DMI_RSP_SUCCESS ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dmi_response_register
    if (!i_rstn) begin
        dmi_rsp_q.data <= 32'h0000_0000   ;
        dmi_rsp_q.resp <= DMI_RSP_SUCCESS ;
    end
    else if (dmi_req_accept) begin
        dmi_rsp_q.data <= (dmi_req_read) ? dmi_read_data : 32'h0000_0000 ;
        dmi_rsp_q.resp <= dmi_rsp_status                                 ;
    end
end

logic [19:0] hartsel_q       ;
logic hart_exists            ;
logic dmactive_q             ;
logic haltreq_q              ;
logic resumereq_q            ;
logic hartreset_q            ;
logic ndmreset_q             ;
logic dmcontrol_write        ;
logic dmcontrol_active_write ;
logic dmcontrol_hart_write   ;
logic dmcontrol_action_write ;

logic havereset_q            ;
logic resethaltreq_q         ;
logic cmd_busy_q             ;
logic ackhavereset_q         ;
logic clear_resumeack_q      ;
logic resume_request_write   ;
logic havereset_ack_write    ;
logic hart_resumeack_seen    ;

assign dmcontrol_write        = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_DMCONTROL)                                                          ;
assign dmcontrol_active_write = (dmcontrol_write) & (dmactive_q)                                                                                  ;
assign hart_exists            = (hartsel_q == 20'h0)                                                                                              ;
assign dmcontrol_hart_write   = (dmcontrol_active_write) & (i_dmi_req.data[25:6] == 20'h0)                                                        ;
assign dmcontrol_action_write = (dmcontrol_hart_write) & (~cmd_busy_q)                                                                            ;
assign resume_request_write   = (dmcontrol_action_write) & (i_dmi_req.data[30]) & (~i_dmi_req.data[31]) & (i_hart_halted) & (~i_hart_unavailable) ;
assign havereset_ack_write    = (dmcontrol_action_write) & (i_dmi_req.data[28])                                                                   ;
assign hart_resumeack_seen    = (i_hart_resumeack) & (~clear_resumeack_q)                                                                         ;

always_ff @(posedge i_clk, negedge i_rstn) begin : hart_select_register
    if      (!i_rstn        ) hartsel_q <= 20'h0                                                                                ;
    else if (dmcontrol_write) hartsel_q <= (i_dmi_req.data[0]) ? {i_dmi_req.data[15:6], i_dmi_req.data[25:16]} : 20'h0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : dmactive_register
    if      (!i_rstn        ) dmactive_q <= 1'b0              ;
    else if (dmcontrol_write) dmactive_q <= i_dmi_req.data[0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : halt_request_register
    if      (!i_rstn               ) haltreq_q <= 1'b0               ;
    else if (!dmactive_q           ) haltreq_q <= 1'b0               ;
    else if (dmcontrol_action_write) haltreq_q <= i_dmi_req.data[31] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : resume_request_register
    if      (!i_rstn             ) resumereq_q <= 1'b0 ;
    else if (!dmactive_q         ) resumereq_q <= 1'b0 ;
    else if (hartreset_q | ndmreset_q) resumereq_q <= 1'b0 ;
    else if (dmcontrol_action_write & i_dmi_req.data[31]) resumereq_q <= 1'b0 ;
    else if (resume_request_write) resumereq_q <= 1'b1 ;

    else if (i_hart_resumeack & (~clear_resumeack_q))
                                      resumereq_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : hart_reset_register
    if      (!i_rstn               ) hartreset_q <= 1'b0               ;
    else if (!dmactive_q           ) hartreset_q <= 1'b0               ;
    else if (dmcontrol_hart_write  ) hartreset_q <= i_dmi_req.data[29] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : non_debug_reset_register
    if      (!i_rstn               ) ndmreset_q <= 1'b0              ;
    else if (!dmactive_q           ) ndmreset_q <= 1'b0              ;
    else if (dmcontrol_active_write) ndmreset_q <= i_dmi_req.data[1] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : reset_halt_request_register
    if      (!i_rstn                                   ) resethaltreq_q <= 1'b0 ;
    else if (!dmactive_q                               ) resethaltreq_q <= 1'b0 ;
    else if (dmcontrol_action_write & i_dmi_req.data[2]) resethaltreq_q <= 1'b0 ;
    else if (dmcontrol_action_write & i_dmi_req.data[3]) resethaltreq_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : hart_have_reset_register
    if      (!i_rstn            ) havereset_q <= 1'b1 ;
    else if (i_hart_havereset   ) havereset_q <= 1'b1 ;
    else if (havereset_ack_write) havereset_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : clear_resume_ack_register
    if      (!i_rstn             ) clear_resumeack_q <= 1'b0 ;
    else if (resume_request_write) clear_resumeack_q <= 1'b1 ;
    else                           clear_resumeack_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : acknowledge_have_reset_register
    if      (!i_rstn            ) ackhavereset_q <= 1'b0 ;
    else if (havereset_ack_write) ackhavereset_q <= 1'b1 ;
    else                          ackhavereset_q <= 1'b0 ;
end

debug_command_t command_q               ;
logic [7:0]     command_type            ;
logic           command_zero            ;
logic [2:0]     command_aarsize         ;
logic           command_transfer        ;
logic           command_valid_q         ;
logic           busy_violation_q        ;
logic           busy_violation_now      ;
logic           busy_violation_complete ;
logic           data_access             ;
logic           progbuf_access          ;
logic           abstractcs_write        ;
logic           abstractauto_write      ;
logic           command_write           ;
logic           abstract_busy_access    ;
logic           autoexec_data_hit       ;
logic           autoexec_progbuf_hit    ;
logic           autoexec_trigger        ;
logic           command_attempt         ;
logic           command_supported       ;
logic           command_hart_ready      ;
logic           command_start           ;
logic           command_reject_support  ;
logic           command_reject_hart     ;
logic           command_slot_free       ;
logic           command_abort           ;
logic           command_drain_q         ;
logic           command_done_own        ;
logic           command_reject_drain    ;
logic           command_taken_ok        ;
debug_cmderr_e  cmderr_q                ;
abstractauto_t  abstractauto_q          ;

assign data_access        = (i_dmi_req.addr == DMI_ADDR_DATA0   ) | (i_dmi_req.addr == DMI_ADDR_DATA1   ) ;
assign progbuf_access     = (i_dmi_req.addr >= DMI_ADDR_PROGBUF0) & (i_dmi_req.addr <= DMI_ADDR_PROGBUF7) ;
assign abstractcs_write   = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_ABSTRACTCS  )                   ;
assign abstractauto_write = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_ABSTRACTAUTO)                   ;
assign command_write      = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_COMMAND     )                   ;

assign abstract_busy_access = (cmd_busy_q) & (
                              ((dmi_req_rw   ) & (data_access | progbuf_access)) |
                              (abstractcs_write  ) |
                              (abstractauto_write) |
                              (command_write     ));

assign autoexec_data_hit       = (dmi_req_rw) & ( ((i_dmi_req.addr == DMI_ADDR_DATA0) & abstractauto_q.autoexecdata[0]) | ((i_dmi_req.addr == DMI_ADDR_DATA1) & abstractauto_q.autoexecdata[1])) ;
assign autoexec_progbuf_hit    = (dmi_req_rw) & (progbuf_access) & (abstractauto_q.autoexecprogbuf[i_dmi_req.addr[3:0]])                                                                         ;
assign autoexec_trigger        = (autoexec_data_hit) | (autoexec_progbuf_hit)                                                                                                                    ;
assign command_attempt         = (command_write) | (autoexec_trigger)                                                                                                                            ;
assign command_type            = (command_write) ? i_dmi_req.data[31:24] : command_q.cmdtype                                                                                                     ;
assign command_zero            = (command_write) ? i_dmi_req.data[23]    : command_q.control[23]                                                                                                 ;
assign command_aarsize         = (command_write) ? i_dmi_req.data[22:20] : command_q.control[22:20]                                                                                              ;
assign command_transfer        = (command_write) ? i_dmi_req.data[17]    : command_q.control[17]                                                                                                 ;
assign command_supported       = (command_type == 8'h00) & (~command_zero) & ((~command_transfer) | (command_aarsize == 3'd2) | ((command_aarsize == 3'd3) & HAS_FPR64))                                     ;
assign command_hart_ready      = (hart_exists) & (i_hart_halted) & (~i_hart_unavailable) & (~resumereq_q)                                                                                        ;
assign command_slot_free       = (dmactive_q) & (~cmd_busy_q) & (cmderr_q == CMDERR_NONE) & (~command_drain_q)                                                                                   ;
assign command_taken_ok        = (i_command_ready) & (i_command_engine_rstn)                                                                                                                      ;
assign command_done_own        = (i_command_done) & (cmd_busy_q)                                                                                                                                 ;
assign command_reject_drain    = (command_attempt) & (dmactive_q) & (~cmd_busy_q) & (cmderr_q == CMDERR_NONE) & (command_drain_q)                                                                ;
assign command_abort           = (~dmactive_q) | (hartreset_q) | (ndmreset_q)                                                                                                                    ;
assign command_start           = (command_attempt) & (command_slot_free) & (command_supported) & (command_hart_ready)                                                                            ;
assign command_reject_support  = (command_attempt) & (command_slot_free) & (~command_supported)                                                                                                  ;
assign command_reject_hart     = (command_attempt) & (command_slot_free) & (command_supported) & (~command_hart_ready)                                                                           ;
assign busy_violation_now      = (dmi_req_accept) & (abstract_busy_access)                                                                                                                       ;
assign busy_violation_complete = (busy_violation_q) | (busy_violation_now)                                                                                                                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_command_register
    if      (!i_rstn    ) command_q <= '0 ;
    else if (!dmactive_q) command_q <= '0 ;
    else if (command_write & (~cmd_busy_q) & (cmderr_q == CMDERR_NONE))
                                      command_q <= debug_command_t'(i_dmi_req.data) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : command_drain_register
    if      (!i_rstn                                                           ) command_drain_q <= 1'b0 ;
    else if (command_abort & cmd_busy_q & (~command_valid_q | command_taken_ok)) command_drain_q <= 1'b1 ;
    else if (i_command_done | i_command_ready                                  ) command_drain_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_command_busy_register
    if      (!i_rstn       ) cmd_busy_q <= 1'b0 ;
    else if (command_abort ) cmd_busy_q <= 1'b0 ;
    else if (command_start ) cmd_busy_q <= 1'b1 ;
    else if (i_command_done) cmd_busy_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_command_valid_register
    if      (!i_rstn                          ) command_valid_q <= 1'b0 ;
    else if (command_abort                    ) command_valid_q <= 1'b0 ;
    else if (command_start                    ) command_valid_q <= 1'b1 ;
    else if (command_valid_q & command_taken_ok) command_valid_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_violation_register
    if      (!i_rstn           ) busy_violation_q <= 1'b0 ;
    else if (command_abort     ) busy_violation_q <= 1'b0 ;
    else if (i_command_done    ) busy_violation_q <= 1'b0 ;
    else if (busy_violation_now) busy_violation_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_command_error_register
    if      (!i_rstn    ) cmderr_q <= CMDERR_NONE ;
    else if (!dmactive_q) cmderr_q <= CMDERR_NONE ;
    else if (command_done_own & busy_violation_complete)
                                          cmderr_q <= CMDERR_BUSY ;
    else if (command_done_own & i_command_error_valid)
                                          cmderr_q <= i_command_error ;
    else if (command_reject_drain    )   cmderr_q <= CMDERR_BUSY;
    else if (command_reject_support  )   cmderr_q <= CMDERR_NOT_SUPPORTED;
    else if (command_reject_hart     )   cmderr_q <= CMDERR_HALT_RESUME;
    else if (abstractcs_write & (~cmd_busy_q))
                                          cmderr_q <= debug_cmderr_e'(cmderr_q & (~i_dmi_req.data[10:8])) ;
end

logic [31:0]    data0_q       ;
logic [31:0]    data1_q       ;
debug_progbuf_t progbuf_q     ;
logic           data0_write   ;
logic           data1_write   ;
logic           progbuf_write ;

assign data0_write   = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_DATA0) & (~cmd_busy_q) ;
assign data1_write   = (dmi_req_write) & (i_dmi_req.addr == DMI_ADDR_DATA1) & (~cmd_busy_q) ;
assign progbuf_write = (dmi_req_write) & (progbuf_access) & (~cmd_busy_q)                   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_data0_register
    if      (!i_rstn              ) data0_q <= 32'h0000_0000      ;
    else if (!dmactive_q          ) data0_q <= 32'h0000_0000      ;
    else if (i_abstract_data_valid & command_done_own) data0_q <= i_abstract_data[0] ;
    else if (data0_write          ) data0_q <= i_dmi_req.data     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_data1_register
    if      (!i_rstn              ) data1_q <= 32'h0000_0000      ;
    else if (!dmactive_q          ) data1_q <= 32'h0000_0000      ;
    else if (i_abstract_data_valid & command_done_own) data1_q <= i_abstract_data[1] ;
    else if (data1_write          ) data1_q <= i_dmi_req.data     ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : program_buffer_register
    if      (!i_rstn    ) progbuf_q <= '0 ;
    else if (!dmactive_q) progbuf_q <= '0 ;
    else if (progbuf_write) begin
        case (i_dmi_req.addr)
            DMI_ADDR_PROGBUF0 : progbuf_q[0] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF1 : progbuf_q[1] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF2 : progbuf_q[2] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF3 : progbuf_q[3] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF4 : progbuf_q[4] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF5 : progbuf_q[5] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF6 : progbuf_q[6] <= i_dmi_req.data ;
            DMI_ADDR_PROGBUF7 : progbuf_q[7] <= i_dmi_req.data ;
            default           : progbuf_q    <= progbuf_q      ;
        endcase
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_autoexec_register
    if      (!i_rstn    ) abstractauto_q <= '0 ;
    else if (!dmactive_q) abstractauto_q <= '0 ;
    else if (abstractauto_write & (~cmd_busy_q)) begin
        abstractauto_q.autoexecprogbuf <= {8'h00, i_dmi_req.data[23:16]} ;
        abstractauto_q.zero1           <= 4'h0                           ;
        abstractauto_q.autoexecdata    <= {10'h000, i_dmi_req.data[1:0]} ;
    end
end

debug_readback #(
    .NEXT_DM_ADDR        (NEXT_DM_ADDR       ),
    .HAS_RESET_HALT_REQ  (HAS_RESET_HALT_REQ )
) u_debug_readback (
    .i_addr              (i_dmi_req.addr     ),
    .i_dmactive          (dmactive_q         ),
    .i_hartreset         (hartreset_q        ),
    .i_ndmreset          (ndmreset_q         ),
    .i_hartsel           (hartsel_q          ),
    .i_hart_exists       (hart_exists        ),
    .i_hart_halted       (i_hart_halted      ),
    .i_hart_running      (i_hart_running     ),
    .i_hart_unavailable  (i_hart_unavailable ),
    .i_hart_resumeack    (hart_resumeack_seen),
    .i_havereset         (havereset_q        ),
    .i_ndmreset_pending  (i_ndmreset_pending ),
    .i_cmd_busy          (cmd_busy_q         ),
    .i_cmderr            (cmderr_q           ),
    .i_abstractauto      (abstractauto_q     ),
    .i_data              ({data1_q, data0_q} ),
    .i_progbuf           (progbuf_q          ),
    .i_sba_dmi_rdata     (i_sba_dmi_rdata    ),
    .o_read_data         (dmi_read_data      )
);

assign o_dmi_req_ready     = dmi_rsp_slot                                        ;
assign o_dmi_rsp           = dmi_rsp_q                                           ;
assign o_dmi_rsp_valid     = dmi_rsp_valid_q                                     ;
assign o_haltreq           = (haltreq_q      ) & (dmactive_q)                    ;
assign o_resumereq         = (resumereq_q    ) & (dmactive_q)                    ;
assign o_clear_resumeack   = (clear_resumeack_q)                                 ;
assign o_hartreset         = (hartreset_q    ) & (dmactive_q)                    ;
assign o_ackhavereset      = (ackhavereset_q )                                   ;
assign o_resethaltreq      = (resethaltreq_q ) & (dmactive_q)                    ;
assign o_ndmreset          = (ndmreset_q     ) & (dmactive_q)                    ;
assign o_dmactive          = (dmactive_q     )                                   ;
assign o_command_valid     = (command_valid_q)                                   ;
assign o_command           = (command_q      )                                   ;
assign o_abstract_data[0]  = (data0_q        )                                   ;
assign o_abstract_data[1]  = (data1_q        )                                   ;
assign o_program_buffer    = (progbuf_q      )                                   ;
assign o_sba_dmi_req       = (i_dmi_req      )                                   ;
assign o_sba_dmi_req_valid = (dmi_req_rw     ) & (dmactive_q) & (sba_dmi_access) ;

`ifdef SIM
    a_dmi_response_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
        o_dmi_rsp_valid & (~i_dmi_rsp_ready) |=> $stable(o_dmi_rsp))
      else $error("debug_module: DMI response changed while backpressured");

    a_dmi_request_gets_response: assert property (@(posedge i_clk) disable iff (!i_rstn)
        dmi_req_accept |=> o_dmi_rsp_valid)
      else $error("debug_module: accepted DMI request did not produce a response");

    a_command_done_is_expected: assert property (@(posedge i_clk) disable iff (!i_rstn)
        i_command_done |-> (cmd_busy_q | command_drain_q))
      else $error("debug_module: command engine completed while no command was busy or draining");

    a_hart_state_exclusive: assert property (@(posedge i_clk) disable iff (!i_rstn)
        ~((i_hart_halted & i_hart_running) & (~i_hart_unavailable)))
      else $error("debug_module: hart reported running and halted simultaneously");

    a_inactive_has_no_requests: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (~o_dmactive) |-> ((~o_haltreq) & (~o_resumereq) & (~o_hartreset) & (~o_ndmreset)))
      else $error("debug_module: inactive DM drove a hart/platform request");

    a_command_starts_only_halted: assert property (@(posedge i_clk) disable iff (!i_rstn)
        command_start |-> ((i_hart_halted) & (~i_hart_unavailable) & (~resumereq_q)))
      else $error("debug_module: command started while the hart is not halted or a resume is pending");

    a_cmderr_sticky_until_written: assert property (@(posedge i_clk) disable iff (!i_rstn)
        (cmderr_q != CMDERR_NONE) & (dmactive_q) & (~abstractcs_write) |=> $stable(cmderr_q))
      else $error("debug_module: cmderr changed without a write to abstractcs");

    int unsigned            busy_clocks_q       ;

    always_ff @(posedge i_clk, negedge i_rstn) begin : busy_age_counter
        if      (!i_rstn   ) busy_clocks_q <= 0                  ;
        else if (cmd_busy_q) busy_clocks_q <= busy_clocks_q + 1  ;
        else                 busy_clocks_q <= 0                  ;
    end

    a_busy_falls_in_time: assert property (@(posedge i_clk) disable iff (!i_rstn)
        busy_clocks_q < BUSY_LIMIT)
      else $error("debug_module: abstractcs.busy stayed high for %0d clocks", BUSY_LIMIT);
`endif

endmodule
