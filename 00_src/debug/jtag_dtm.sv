/*
 * Filename    : jtag_dtm.sv
 * Module Name : jtag_dtm
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : IEEE 1149.1 TAP and RISC-V External Debug 1.0 JTAG DTM.
 */

import debug_pkg::*;

module jtag_dtm #(
    parameter logic [31:0] IDCODE      = 32'h1000_0001 ,
    parameter logic [2:0]  IDLE_CYCLES = 3'd7
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic         i_scan_mode         ,
    input  logic         i_scan_rstn         ,

    input  logic         i_jtag_tck          ,
    input  logic         i_jtag_trstn        ,
    input  logic         i_jtag_tms          ,
    input  logic         i_jtag_tdi          ,
    output logic         o_jtag_tdo          ,

    output dmi_req_t     o_dmi_req           ,
    output logic         o_dmi_req_valid     ,
    input  logic         i_dmi_req_ready     ,
    input  dmi_rsp_t     i_dmi_rsp           ,
    input  logic         i_dmi_rsp_valid     ,
    output logic         o_dmi_rsp_ready     ,
    output logic         o_dmihardreset
);

localparam logic [4:0]  JTAG_IR_IDCODE = 5'h01                     ;
localparam logic [4:0]  JTAG_IR_DTMCS  = 5'h10                     ;
localparam logic [4:0]  JTAG_IR_DMI    = 5'h11                     ;
localparam logic [4:0]  JTAG_IR_BYPASS = 5'h1F                     ;
localparam int unsigned DMI_DR_WIDTH   = DEBUG_DMI_ADDR_WIDTH + 34 ;

typedef enum logic [3:0] {
    TAP_TEST_LOGIC_RESET ,
    TAP_RUN_TEST_IDLE    ,
    TAP_SELECT_DR_SCAN   ,
    TAP_CAPTURE_DR       ,
    TAP_SHIFT_DR         ,
    TAP_EXIT1_DR         ,
    TAP_PAUSE_DR         ,
    TAP_EXIT2_DR         ,
    TAP_UPDATE_DR        ,
    TAP_SELECT_IR_SCAN   ,
    TAP_CAPTURE_IR       ,
    TAP_SHIFT_IR         ,
    TAP_EXIT1_IR         ,
    TAP_PAUSE_IR         ,
    TAP_EXIT2_IR         ,
    TAP_UPDATE_IR
} tap_state_e ;

tap_state_e tap_curr_state       ;
tap_state_e tap_next_state       ;
logic       TEST_LOGIC_RESET_st  ;
logic       CAPTURE_DR_st        ;
logic       SHIFT_DR_st          ;
logic       UPDATE_DR_st         ;
logic       CAPTURE_IR_st        ;
logic       SHIFT_IR_st          ;
logic       UPDATE_IR_st         ;

assign TEST_LOGIC_RESET_st = (tap_curr_state == TAP_TEST_LOGIC_RESET) ;
assign CAPTURE_DR_st       = (tap_curr_state == TAP_CAPTURE_DR      ) ;
assign SHIFT_DR_st         = (tap_curr_state == TAP_SHIFT_DR        ) ;
assign UPDATE_DR_st        = (tap_curr_state == TAP_UPDATE_DR       ) ;
assign CAPTURE_IR_st       = (tap_curr_state == TAP_CAPTURE_IR      ) ;
assign SHIFT_IR_st         = (tap_curr_state == TAP_SHIFT_IR        ) ;
assign UPDATE_IR_st        = (tap_curr_state == TAP_UPDATE_IR       ) ;

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : tap_state_register
    if (!i_jtag_trstn) tap_curr_state <= TAP_TEST_LOGIC_RESET ;
    else               tap_curr_state <= tap_next_state       ;
end

always_comb begin : tap_next_state_logic
    case (tap_curr_state)
        TAP_TEST_LOGIC_RESET : tap_next_state = (i_jtag_tms) ? TAP_TEST_LOGIC_RESET : TAP_RUN_TEST_IDLE ;
        TAP_RUN_TEST_IDLE    : tap_next_state = (i_jtag_tms) ? TAP_SELECT_DR_SCAN   : TAP_RUN_TEST_IDLE ;
        TAP_SELECT_DR_SCAN   : tap_next_state = (i_jtag_tms) ? TAP_SELECT_IR_SCAN   : TAP_CAPTURE_DR    ;
        TAP_CAPTURE_DR       : tap_next_state = (i_jtag_tms) ? TAP_EXIT1_DR         : TAP_SHIFT_DR      ;
        TAP_SHIFT_DR         : tap_next_state = (i_jtag_tms) ? TAP_EXIT1_DR         : TAP_SHIFT_DR      ;
        TAP_EXIT1_DR         : tap_next_state = (i_jtag_tms) ? TAP_UPDATE_DR        : TAP_PAUSE_DR      ;
        TAP_PAUSE_DR         : tap_next_state = (i_jtag_tms) ? TAP_EXIT2_DR         : TAP_PAUSE_DR      ;
        TAP_EXIT2_DR         : tap_next_state = (i_jtag_tms) ? TAP_UPDATE_DR        : TAP_SHIFT_DR      ;
        TAP_UPDATE_DR        : tap_next_state = (i_jtag_tms) ? TAP_SELECT_DR_SCAN   : TAP_RUN_TEST_IDLE ;
        TAP_SELECT_IR_SCAN   : tap_next_state = (i_jtag_tms) ? TAP_TEST_LOGIC_RESET : TAP_CAPTURE_IR    ;
        TAP_CAPTURE_IR       : tap_next_state = (i_jtag_tms) ? TAP_EXIT1_IR         : TAP_SHIFT_IR      ;
        TAP_SHIFT_IR         : tap_next_state = (i_jtag_tms) ? TAP_EXIT1_IR         : TAP_SHIFT_IR      ;
        TAP_EXIT1_IR         : tap_next_state = (i_jtag_tms) ? TAP_UPDATE_IR        : TAP_PAUSE_IR      ;
        TAP_PAUSE_IR         : tap_next_state = (i_jtag_tms) ? TAP_EXIT2_IR         : TAP_PAUSE_IR      ;
        TAP_EXIT2_IR         : tap_next_state = (i_jtag_tms) ? TAP_UPDATE_IR        : TAP_SHIFT_IR      ;
        TAP_UPDATE_IR        : tap_next_state = (i_jtag_tms) ? TAP_SELECT_DR_SCAN   : TAP_RUN_TEST_IDLE ;
        default              : tap_next_state = TAP_TEST_LOGIC_RESET                                    ;
    endcase
end

logic [4:0]               ir_shift_q             ;
logic [4:0]               ir_active_q            ;
logic [DMI_DR_WIDTH -1:0] dr_shift_q             ;
logic [1:0]               dmistat_q              ;
logic                     req_outstanding_q      ;
logic                     rsp_captured_q         ;
logic [6:0]               last_addr_q            ;
dmi_rsp_t                 rsp_payload_tck_q      ;
dmi_req_t                 req_payload_tck_q      ;
logic                     req_toggle_tck_q       ;
logic                     hardreset_toggle_tck_q ;
logic                     rsp_toggle_tck_meta_q  ;
logic                     rsp_toggle_tck_sync_q  ;
logic                     rsp_toggle_tck_seen_q  ;
logic                     rsp_toggle_clk_q       ;
dmi_rsp_t                 rsp_payload_clk_q      ;
logic                     cdc_arstn              ;
logic                     cdc_rstn_tck_meta_q    ;
logic                     cdc_rstn_tck_q         ;
logic                     cdc_rstn_tck           ;
logic                     cdc_rstn_clk_meta_q    ;
logic                     cdc_rstn_clk_q         ;
logic                     cdc_rstn_clk           ;
logic                     hardreset_clear_q      ;
logic                     xing_arstn             ;
logic                     xing_rstn_tck_meta_q   ;
logic                     xing_rstn_tck_q        ;
logic                     xing_rstn_tck          ;
logic                     xing_rstn_clk_meta_q   ;
logic                     xing_rstn_clk_q        ;
logic                     xing_rstn_clk          ;

logic                     rsp_arrived_tck        ;
logic                     dmi_update             ;
logic                     dtmcs_update           ;
logic                     dmi_op_requested       ;
logic                     dmi_launch             ;
logic                     dmi_busy_update        ;
logic                     dtmcs_clear_status     ;
logic                     dtmcs_hardreset        ;

assign rsp_arrived_tck     = (rsp_toggle_tck_sync_q != rsp_toggle_tck_seen_q)                                                ;
assign dmi_update          = (UPDATE_DR_st) & (ir_active_q == JTAG_IR_DMI  )                                                 ;
assign dtmcs_update        = (UPDATE_DR_st) & (ir_active_q == JTAG_IR_DTMCS)                                                 ;
assign dmi_op_requested    = (dr_shift_q[1:0] != DMI_OP_NOP)                                                                 ;
assign dmi_launch          = (dmi_update) & (dmi_op_requested) & (dmistat_q == DMI_RSP_SUCCESS) & (~req_outstanding_q)       ;
assign dmi_busy_update     = (dmi_update) & (req_outstanding_q) & (dmi_op_requested)                                         ;
assign dtmcs_clear_status  = (dtmcs_update) & ((dr_shift_q[16]) | (dr_shift_q[17]))                                          ;
assign dtmcs_hardreset     = (dtmcs_update) & (dr_shift_q[17])                                                               ;

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : ir_shift_register
    if      (!i_jtag_trstn ) ir_shift_q <= JTAG_IR_IDCODE                ;
    else if (CAPTURE_IR_st ) ir_shift_q <= 5'b00001                      ;
    else if (SHIFT_IR_st   ) ir_shift_q <= {i_jtag_tdi, ir_shift_q[4:1]} ;
end

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : ir_active_register
    if      (!i_jtag_trstn      ) ir_active_q <= JTAG_IR_IDCODE ;
    else if (TEST_LOGIC_RESET_st) ir_active_q <= JTAG_IR_IDCODE ;
    else if (UPDATE_IR_st       ) ir_active_q <= ir_shift_q     ;
end

logic [31:0]              dtmcs_read   ;
logic [DMI_DR_WIDTH -1:0] dmi_capture  ;

always_comb begin : dtmcs_readback_logic
    dtmcs_read        = 32'h0000_0000            ;
    dtmcs_read[14:12] = IDLE_CYCLES              ;
    dtmcs_read[11:10] = dmistat_q                ;
    dtmcs_read[9: 4]  = 6'(DEBUG_DMI_ADDR_WIDTH) ;
    dtmcs_read[3: 0]  = 4'd1                     ;
end

always_comb begin : dmi_capture_logic
    dmi_capture[DMI_DR_WIDTH -1:34] = last_addr_q            ;
    dmi_capture[33:2]               = rsp_payload_tck_q.data ;
    if      (dmistat_q != DMI_RSP_SUCCESS) dmi_capture[1:0] = dmistat_q       ;
    else if (req_outstanding_q           ) dmi_capture[1:0] = DMI_RSP_BUSY    ;
    else                                   dmi_capture[1:0] = DMI_RSP_SUCCESS ;
end

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : dr_shift_register
    if (!i_jtag_trstn) begin
        dr_shift_q <= '0 ;
    end
    else if (CAPTURE_DR_st) begin
        case (ir_active_q)
            JTAG_IR_IDCODE : dr_shift_q <= {{(DMI_DR_WIDTH-32){1'b0}}, IDCODE    } ;
            JTAG_IR_DTMCS  : dr_shift_q <= {{(DMI_DR_WIDTH-32){1'b0}}, dtmcs_read} ;
            JTAG_IR_DMI    : dr_shift_q <= dmi_capture                             ;
            default        : dr_shift_q <= '0                                      ;
        endcase
    end
    else if (SHIFT_DR_st) begin
        case (ir_active_q)
            JTAG_IR_DMI    : dr_shift_q       <= {i_jtag_tdi, dr_shift_q[DMI_DR_WIDTH -1:1]} ;
            JTAG_IR_IDCODE ,
            JTAG_IR_DTMCS  : dr_shift_q[31:0] <= {i_jtag_tdi, dr_shift_q[31:1]}              ;
            default        : dr_shift_q[0]    <= i_jtag_tdi                                  ;
        endcase
    end
end

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : dmi_status_register
    if      (!i_jtag_trstn                                                ) dmistat_q <= DMI_RSP_SUCCESS        ;
    else if (dtmcs_clear_status                                           ) dmistat_q <= DMI_RSP_SUCCESS        ;
    else if (dmistat_q != DMI_RSP_SUCCESS                                 ) dmistat_q <= dmistat_q              ;
    else if (dmi_busy_update                                              ) dmistat_q <= DMI_RSP_BUSY           ;
    else if (rsp_captured_q & (rsp_payload_tck_q.resp != DMI_RSP_SUCCESS) ) dmistat_q <= rsp_payload_tck_q.resp ;
end

always_ff @(posedge i_jtag_tck, negedge xing_rstn_tck) begin : request_outstanding_register
    if      (!xing_rstn_tck) req_outstanding_q <= 1'b0 ;
    else if (dmi_launch    ) req_outstanding_q <= 1'b1 ;
    else if (rsp_captured_q) req_outstanding_q <= 1'b0 ;
end

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : last_address_register
    if      (!i_jtag_trstn  ) last_addr_q <= 7'h00                          ;
    else if (dtmcs_hardreset) last_addr_q <= 7'h00                          ;
    else if (dmi_launch     ) last_addr_q <= dr_shift_q[DMI_DR_WIDTH -1:34] ;
end

assign cdc_arstn     = (i_scan_mode) ? (i_scan_rstn) : ((i_jtag_trstn) & (i_rstn))                          ;
assign xing_arstn    = (i_scan_mode) ? (i_scan_rstn) : ((i_jtag_trstn) & (i_rstn) & (~hardreset_clear_q)) ;
assign cdc_rstn_tck  = (i_scan_mode) ? (i_scan_rstn) : (cdc_rstn_tck_q)                                     ;
assign xing_rstn_tck = (i_scan_mode) ? (i_scan_rstn) : (xing_rstn_tck_q)                                    ;

always_ff @(posedge i_jtag_tck, negedge i_jtag_trstn) begin : hardreset_clear_register
    if (!i_jtag_trstn) hardreset_clear_q <= 1'b0            ;
    else               hardreset_clear_q <= dtmcs_hardreset ;
end

always_ff @(posedge i_jtag_tck, negedge xing_arstn) begin : xing_reset_synchronizer_tck
    if (!xing_arstn) begin
        xing_rstn_tck_meta_q <= 1'b0 ;
        xing_rstn_tck_q      <= 1'b0 ;
    end
    else begin
        xing_rstn_tck_meta_q <= 1'b1                 ;
        xing_rstn_tck_q      <= xing_rstn_tck_meta_q ;
    end
end

always_ff @(posedge i_jtag_tck, negedge cdc_arstn) begin : crossing_reset_synchronizer_tck
    if (!cdc_arstn) begin
        cdc_rstn_tck_meta_q <= 1'b0 ;
        cdc_rstn_tck_q      <= 1'b0 ;
    end
    else begin
        cdc_rstn_tck_meta_q <= 1'b1                ;
        cdc_rstn_tck_q      <= cdc_rstn_tck_meta_q ;
    end
end

always_ff @(posedge i_jtag_tck, negedge xing_rstn_tck) begin : request_payload_tck_register
    if (!xing_rstn_tck) begin
        req_payload_tck_q <= '0 ;
    end
    else if (dmi_launch) begin
        req_payload_tck_q.addr <= dr_shift_q[DMI_DR_WIDTH -1:34] ;
        req_payload_tck_q.data <= dr_shift_q[33:2]               ;
        req_payload_tck_q.op   <= dmi_op_e'(dr_shift_q[1:0])     ;
    end
end

always_ff @(posedge i_jtag_tck, negedge xing_rstn_tck) begin : request_toggle_tck_register
    if      (!xing_rstn_tck) req_toggle_tck_q <= 1'b0              ;
    else if (dmi_launch     ) req_toggle_tck_q <= ~req_toggle_tck_q ;
end

always_ff @(posedge i_jtag_tck, negedge cdc_rstn_tck) begin : hardreset_toggle_tck_register
    if      (!cdc_rstn_tck) hardreset_toggle_tck_q <= 1'b0                    ;
    else if (dtmcs_hardreset) hardreset_toggle_tck_q <= ~hardreset_toggle_tck_q ;
end

always_ff @(posedge i_jtag_tck, negedge xing_rstn_tck) begin : response_synchronizer_tck
    if (!xing_rstn_tck) begin
        rsp_toggle_tck_meta_q <= 1'b0 ;
        rsp_toggle_tck_sync_q <= 1'b0 ;
    end
    else begin
        rsp_toggle_tck_meta_q <= rsp_toggle_clk_q      ;
        rsp_toggle_tck_sync_q <= rsp_toggle_tck_meta_q ;
    end
end

always_ff @(posedge i_jtag_tck, negedge xing_rstn_tck) begin : response_capture_tck
    if (!xing_rstn_tck) begin
        rsp_toggle_tck_seen_q <= 1'b0 ;
        rsp_payload_tck_q     <= '0   ;
        rsp_captured_q        <= 1'b0 ;
    end
    else begin
        rsp_captured_q        <= rsp_arrived_tck ;
        if (rsp_arrived_tck) begin
            rsp_toggle_tck_seen_q <= rsp_toggle_tck_sync_q ;
            rsp_payload_tck_q     <= rsp_payload_clk_q     ;
        end
    end
end

logic     req_toggle_clk_meta_q ;
logic     req_toggle_clk_sync_q ;
logic     req_toggle_clk_seen_q ;
dmi_req_t req_payload_clk_q     ;
logic     req_valid_clk_q       ;
logic     rsp_owed_clk_q        ;
logic     hardreset_clk_meta_q  ;
logic     hardreset_clk_sync_q  ;
logic     hardreset_clk_seen_q  ;
logic     hardreset_clk_pulse_q ;
logic     req_arrived_clk       ;
logic     req_take_clk          ;
logic     hardreset_arrived_clk ;

assign req_arrived_clk       = (req_toggle_clk_sync_q != req_toggle_clk_seen_q) ;
assign req_take_clk          = (req_arrived_clk) & (~req_valid_clk_q)           ;
assign hardreset_arrived_clk = (hardreset_clk_sync_q != hardreset_clk_seen_q)   ;

assign cdc_rstn_clk  = (i_scan_mode) ? (i_scan_rstn) : (cdc_rstn_clk_q)  ;
assign xing_rstn_clk = (i_scan_mode) ? (i_scan_rstn) : (xing_rstn_clk_q) ;

always_ff @(posedge i_clk, negedge xing_arstn) begin : xing_reset_synchronizer_clk
    if (!xing_arstn) begin
        xing_rstn_clk_meta_q <= 1'b0 ;
        xing_rstn_clk_q      <= 1'b0 ;
    end
    else begin
        xing_rstn_clk_meta_q <= 1'b1                 ;
        xing_rstn_clk_q      <= xing_rstn_clk_meta_q ;
    end
end

always_ff @(posedge i_clk, negedge cdc_arstn) begin : crossing_reset_synchronizer_clk
    if (!cdc_arstn) begin
        cdc_rstn_clk_meta_q <= 1'b0 ;
        cdc_rstn_clk_q      <= 1'b0 ;
    end
    else begin
        cdc_rstn_clk_meta_q <= 1'b1                ;
        cdc_rstn_clk_q      <= cdc_rstn_clk_meta_q ;
    end
end

always_ff @(posedge i_clk, negedge xing_rstn_clk) begin : request_synchronizer_clk
    if (!xing_rstn_clk) begin
        req_toggle_clk_meta_q <= 1'b0 ;
        req_toggle_clk_sync_q <= 1'b0 ;
    end
    else begin
        req_toggle_clk_meta_q <= req_toggle_tck_q       ;
        req_toggle_clk_sync_q <= req_toggle_clk_meta_q  ;
    end
end

always_ff @(posedge i_clk, negedge cdc_rstn_clk) begin : hardreset_synchronizer_clk
    if (!cdc_rstn_clk) begin
        hardreset_clk_meta_q  <= 1'b0 ;
        hardreset_clk_sync_q  <= 1'b0 ;
    end
    else begin
        hardreset_clk_meta_q  <= hardreset_toggle_tck_q ;
        hardreset_clk_sync_q  <= hardreset_clk_meta_q   ;
    end
end

always_ff @(posedge i_clk, negedge xing_rstn_clk) begin : request_capture_clk
    if (!xing_rstn_clk) begin
        req_toggle_clk_seen_q <= 1'b0 ;
        req_payload_clk_q     <= '0   ;
    end
    else if (req_take_clk) begin
        req_toggle_clk_seen_q <= req_toggle_clk_sync_q ;
        req_payload_clk_q     <= req_payload_tck_q     ;
    end
end

always_ff @(posedge i_clk, negedge xing_rstn_clk) begin : request_valid_clk
    if      (!xing_rstn_clk                   ) req_valid_clk_q <= 1'b0 ;
    else if (req_take_clk                     ) req_valid_clk_q <= 1'b1 ;
    else if (req_valid_clk_q & i_dmi_req_ready) req_valid_clk_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge xing_rstn_clk) begin : response_owed_clk
    if      (!xing_rstn_clk                   ) rsp_owed_clk_q <= 1'b0 ;
    else if (req_valid_clk_q & i_dmi_req_ready) rsp_owed_clk_q <= 1'b1 ;
    else if (i_dmi_rsp_valid                  ) rsp_owed_clk_q <= 1'b0 ;
end

always_ff @(posedge i_clk, negedge xing_rstn_clk) begin : response_capture_clk
    if (!xing_rstn_clk) begin
        rsp_payload_clk_q <= '0   ;
        rsp_toggle_clk_q  <= 1'b0 ;
    end
    else if (i_dmi_rsp_valid & rsp_owed_clk_q) begin
        rsp_payload_clk_q <= i_dmi_rsp         ;
        rsp_toggle_clk_q  <= ~rsp_toggle_clk_q ;
    end
end

always_ff @(posedge i_clk, negedge cdc_rstn_clk) begin : hardreset_clk
    if (!cdc_rstn_clk) begin
        hardreset_clk_seen_q  <= 1'b0 ;
        hardreset_clk_pulse_q <= 1'b0 ;
    end
    else begin
        hardreset_clk_pulse_q <= hardreset_arrived_clk ;
        if (hardreset_arrived_clk) hardreset_clk_seen_q <= hardreset_clk_sync_q ;
    end
end

logic tdo_next ;

always_comb begin : tdo_mux
    if      (SHIFT_IR_st) tdo_next = ir_shift_q[0] ;
    else if (SHIFT_DR_st) tdo_next = dr_shift_q[0] ;
    else                  tdo_next = 1'b0          ;
end

always_ff @(negedge i_jtag_tck, negedge i_jtag_trstn) begin : tdo_register
    if      (!i_jtag_trstn) o_jtag_tdo <= 1'b0     ;
    else                    o_jtag_tdo <= tdo_next ;
end

assign o_dmi_req       = req_payload_clk_q     ;
assign o_dmi_req_valid = req_valid_clk_q       ;
assign o_dmi_rsp_ready = 1'b1                  ;
assign o_dmihardreset  = hardreset_clk_pulse_q ;

`ifdef SIM
a_no_request_overwrite: assert property (@(posedge i_clk) disable iff (!i_rstn)
    req_arrived_clk |-> (~req_valid_clk_q))
  else $error("jtag_dtm: new JTAG DMI request arrived before the old request was accepted");
`endif

endmodule
