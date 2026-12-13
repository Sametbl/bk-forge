/*
 * Filename    : debug_abstract_command.sv
 * Module Name : debug_abstract_command
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : External Debug abstract-command execution engine.
 */

import debug_pkg::*;

module debug_abstract_command #(
    parameter logic HAS_FPR64 = 1'b0
)(

    input  logic              i_clk                    ,
    input  logic              i_rstn                   ,

    input  logic              i_command_valid          ,
    output logic              o_command_ready          ,
    input  debug_command_t    i_command                ,
    output logic              o_command_done           ,
    output logic              o_command_error_valid    ,
    output debug_cmderr_e     o_command_error          ,

    input  logic              i_exec_done              ,
    input  logic              i_exec_error             ,
    output logic              o_exec_req               ,

    input  debug_data_t       i_abstract_data          ,
    output debug_data_t       o_abstract_data          ,
    output logic              o_abstract_data_valid    ,

    output logic [4:0]        o_gpr_addr               ,
    output logic              o_gpr_wren               ,
    output logic [31:0]       o_gpr_wdata              ,
    input  logic [31:0]       i_gpr_rdata              ,

    output logic [11:0]       o_debug_csr_addr         ,
    output logic              o_debug_csr_wren         ,
    output logic [31:0]       o_debug_csr_wdata        ,
    input  logic              i_debug_csr_valid        ,
    input  logic [31:0]       i_debug_csr_rdata        ,

    output logic [4:0]        o_fpr_addr               ,
    output logic              o_fpr_wren               ,
    output logic [63:0]       o_fpr_wdata              ,
    input  logic [63:0]       i_fpr_rdata
);

access_register_command_t access_command             ;
logic                     gpr_selected               ;
logic                     fpr_selected               ;
logic                     csr_selected               ;
logic                     csr_write_supported        ;
logic                     csr_access_supported       ;
logic                     gpr_csr_transfer_supported ;
logic                     fpr_transfer_supported     ;
logic                     transfer_supported         ;
logic                     operation_supported        ;
logic                     command_accept             ;
logic                     accept_ok                  ;
logic                     accept_read                ;
logic                     accept_write               ;

assign access_command             = access_register_command_t'({i_command.cmdtype, i_command.control})                                                      ;
assign gpr_selected               = ((access_command.regno & 16'hFFE0) == 16'h1000)                                                                         ;
assign fpr_selected               = ((access_command.regno & 16'hFFE0) == 16'h1020)                                                                         ;
assign csr_selected               = (access_command.regno[15:12] == 4'h0)                                                                                   ;
assign csr_write_supported        = (access_command.regno[11:10] != 2'b11)                                                                                  ;
assign csr_access_supported       = (csr_selected) & (i_debug_csr_valid) & ((~access_command.write) | (csr_write_supported))                                ;
assign gpr_csr_transfer_supported = (access_command.aarsize == 3'd2) & ((gpr_selected) | (csr_access_supported))                                            ;
assign fpr_transfer_supported     = ((access_command.aarsize == 3'd2) | ((access_command.aarsize == 3'd3) & HAS_FPR64)) & (fpr_selected)                    ;
assign transfer_supported         = (~access_command.transfer) | (gpr_csr_transfer_supported) | (fpr_transfer_supported)                                    ;
assign operation_supported        = (access_command.cmdtype == 8'h00) & (~access_command.zero1) & (~access_command.aarpostincrement) & (transfer_supported) ;

assign command_accept = (i_command_valid) & (o_command_ready)                             ;
assign accept_ok      = (command_accept) & (operation_supported)                          ;
assign accept_read    = (accept_ok) & (access_command.transfer) & (~access_command.write) ;
assign accept_write   = (accept_ok) & (access_command.transfer) & (access_command.write)  ;

typedef enum logic [1:0] {
    ABSTRACT_IDLE      ,
    ABSTRACT_EXEC_WAIT ,
    ABSTRACT_COMPLETE
} abstract_state_e ;

abstract_state_e curr_state   ;
abstract_state_e next_state   ;
logic            IDLE_st      ;
logic            EXEC_WAIT_st ;
logic            COMPLETE_st  ;
logic            exec_finish  ;

assign IDLE_st      = (curr_state == ABSTRACT_IDLE     ) ;
assign EXEC_WAIT_st = (curr_state == ABSTRACT_EXEC_WAIT) ;
assign COMPLETE_st  = (curr_state == ABSTRACT_COMPLETE ) ;
assign exec_finish  = (EXEC_WAIT_st) & (i_exec_done)     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= ABSTRACT_IDLE ;
    else              curr_state <= next_state    ;
end

always_comb begin : next_state_logic
    case (curr_state)
        ABSTRACT_IDLE      : if      (o_exec_req    ) next_state = ABSTRACT_EXEC_WAIT ;
                             else if (command_accept) next_state = ABSTRACT_COMPLETE  ;
                             else                     next_state = ABSTRACT_IDLE      ;

        ABSTRACT_EXEC_WAIT : if      (i_exec_done   ) next_state = ABSTRACT_COMPLETE  ;
                             else                     next_state = ABSTRACT_EXEC_WAIT ;

        ABSTRACT_COMPLETE  :                          next_state = ABSTRACT_IDLE      ;

        default            :                          next_state = ABSTRACT_IDLE      ;
    endcase
end

logic          completion_read_q        ;
logic          completion_error_valid_q ;
debug_cmderr_e completion_error_q       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : completion_read_register
    if      (!i_rstn       ) completion_read_q <= 1'b0        ;
    else if (command_accept) completion_read_q <= accept_read ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : completion_error_valid_register
    if      (!i_rstn       ) completion_error_valid_q <= 1'b0                 ;
    else if (command_accept) completion_error_valid_q <= ~operation_supported ;
    else if (exec_finish   ) completion_error_valid_q <= i_exec_error         ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : completion_error_register
    if      (!i_rstn                              ) completion_error_q <= CMDERR_NONE          ;
    else if (command_accept & ~operation_supported) completion_error_q <= CMDERR_NOT_SUPPORTED ;
    else if (command_accept                       ) completion_error_q <= CMDERR_NONE          ;
    else if (exec_finish & i_exec_error           ) completion_error_q <= CMDERR_EXCEPTION     ;
    else if (exec_finish                          ) completion_error_q <= CMDERR_NONE          ;
end

logic [63:0] abstract_read_data ;
debug_data_t abstract_data_q    ;

always_comb begin : read_data_mux
    if      (gpr_selected                         ) abstract_read_data = {i_abstract_data[1], i_gpr_rdata        } ;
    else if (csr_selected                         ) abstract_read_data = {i_abstract_data[1], i_debug_csr_rdata  } ;
    else if (access_command.aarsize == 3'd3       ) abstract_read_data = i_fpr_rdata                               ;
    else                                            abstract_read_data = {i_abstract_data[1], i_fpr_rdata[31:0]  } ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abstract_read_data_register
    if      (!i_rstn    ) abstract_data_q <= '0                 ;
    else if (accept_read) abstract_data_q <= abstract_read_data ;
end

assign o_gpr_addr        = access_command.regno[4:0]                ;
assign o_gpr_wren        = (accept_write) & (gpr_selected)          ;
assign o_gpr_wdata       = i_abstract_data[0]                       ;
assign o_debug_csr_addr  = access_command.regno[11:0]               ;
assign o_debug_csr_wren  = (accept_write) & (csr_selected)          ;
assign o_debug_csr_wdata = i_abstract_data[0]                       ;
assign o_fpr_addr        = access_command.regno[4:0]                ;
assign o_fpr_wren        = (accept_write) & (fpr_selected)          ;
assign o_fpr_wdata       = {i_abstract_data[1], i_abstract_data[0]} ;

assign o_command_ready       = IDLE_st                                                              ;
assign o_command_done        = COMPLETE_st                                                          ;
assign o_command_error_valid = (o_command_done) & (completion_error_valid_q)                        ;
assign o_command_error       = completion_error_q                                                   ;
assign o_exec_req            = (accept_ok) & (access_command.postexec)                              ;
assign o_abstract_data       = abstract_data_q                                                      ;
assign o_abstract_data_valid = (o_command_done) & (completion_read_q)                                ;

`ifdef SIM
a_write_only_on_accept: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_gpr_wren | o_debug_csr_wren | o_fpr_wren) |-> command_accept)
  else $error("debug_abstract_command: register write occurred without an accepted command");

a_postexec_waits_for_hart: assert property (@(posedge i_clk) disable iff (!i_rstn)
    EXEC_WAIT_st && !i_exec_done |=> EXEC_WAIT_st)
  else $error("debug_abstract_command: postexec completed without a hart completion");
`endif

endmodule
