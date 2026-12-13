/*
 * Filename    : debug_dmi_arbiter.sv
 * Module Name : debug_dmi_arbiter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Two-host arbiter for one Debug Module Interface target.
 */

import debug_pkg::*;

module debug_dmi_arbiter (

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  dmi_req_t     i_direct_req        ,
    input  logic         i_direct_req_valid  ,
    output logic         o_direct_req_ready  ,
    output dmi_rsp_t     o_direct_rsp        ,
    output logic         o_direct_rsp_valid  ,
    input  logic         i_direct_rsp_ready  ,

    input  dmi_req_t     i_jtag_req          ,
    input  logic         i_jtag_req_valid    ,
    output logic         o_jtag_req_ready    ,
    output dmi_rsp_t     o_jtag_rsp          ,
    output logic         o_jtag_rsp_valid    ,
    input  logic         i_jtag_rsp_ready    ,

    output dmi_req_t     o_dm_req            ,
    output logic         o_dm_req_valid      ,
    input  logic         i_dm_req_ready      ,
    input  dmi_rsp_t     i_dm_rsp            ,
    input  logic         i_dm_rsp_valid      ,
    output logic         o_dm_rsp_ready
);

typedef enum logic [1:0] {
    DMI_OWNER_NONE   ,
    DMI_OWNER_DIRECT ,
    DMI_OWNER_JTAG
} dmi_owner_e ;

dmi_owner_e owner_q         ;
logic       NONE_st         ;
logic       DIRECT_st       ;
logic       JTAG_st         ;

logic       select_direct   ;
logic       select_jtag     ;
logic       dm_req_accept   ;
logic       dm_rsp_accept   ;

assign NONE_st   = (owner_q == DMI_OWNER_NONE  ) ;
assign DIRECT_st = (owner_q == DMI_OWNER_DIRECT) ;
assign JTAG_st   = (owner_q == DMI_OWNER_JTAG  ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : dmi_owner_register
    if      (!i_rstn                      ) owner_q <= DMI_OWNER_NONE   ;
    else if (dm_rsp_accept                ) owner_q <= DMI_OWNER_NONE   ;
    else if (dm_req_accept & select_direct) owner_q <= DMI_OWNER_DIRECT ;
    else if (dm_req_accept & select_jtag  ) owner_q <= DMI_OWNER_JTAG   ;
end

assign select_direct = (NONE_st) & (i_direct_req_valid)                       ;
assign select_jtag   = (NONE_st) & (~i_direct_req_valid) & (i_jtag_req_valid) ;
assign dm_req_accept = (o_dm_req_valid) & (i_dm_req_ready)                    ;
assign dm_rsp_accept = (i_dm_rsp_valid) & (o_dm_rsp_ready)                    ;

always_comb begin : dmi_request_mux
    if      (select_direct) begin o_dm_req = i_direct_req ; o_dm_req_valid = i_direct_req_valid ; end
    else if (select_jtag  ) begin o_dm_req = i_jtag_req   ; o_dm_req_valid = i_jtag_req_valid   ; end
    else                    begin o_dm_req = '0           ; o_dm_req_valid = 1'b0               ; end
end

always_comb begin : dmi_response_ready_mux
    if      (DIRECT_st) o_dm_rsp_ready = i_direct_rsp_ready ;
    else if (JTAG_st  ) o_dm_rsp_ready = i_jtag_rsp_ready   ;
    else                o_dm_rsp_ready = 1'b0               ;
end

assign o_direct_req_ready = (select_direct) & (i_dm_req_ready) ;
assign o_jtag_req_ready   = (select_jtag  ) & (i_dm_req_ready) ;
assign o_direct_rsp       = i_dm_rsp                           ;
assign o_jtag_rsp         = i_dm_rsp                           ;
assign o_direct_rsp_valid = (i_dm_rsp_valid) & (DIRECT_st)     ;
assign o_jtag_rsp_valid   = (i_dm_rsp_valid) & (JTAG_st  )     ;

`ifdef SIM
a_owner_has_response: assert property (@(posedge i_clk) disable iff (!i_rstn)
    i_dm_rsp_valid |-> (owner_q != DMI_OWNER_NONE))
  else $error("debug_dmi_arbiter: target response has no owner");
`endif

endmodule
