/*
 * Filename    : tl_uh_host_adapter.sv
 * Module Name : tl_uh_host_adapter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bridge from the simple memory interface (SMI) of a master to a TileLink TL-UH port.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_host_adapter #(
    parameter logic [TL_SOURCE_W -1:0] SOURCE_ID      = {TL_SOURCE_W{1'b0}} ,
    parameter bit                      READ_ONLY      = 1'b0                ,
    parameter bit                      SUPPORT_ATOMIC = 1'b0
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  logic [TL_ADDR_W -1:0]  i_addr         ,
    input  logic [TL_DATA_W -1:0]  i_wdata        ,
    input  logic [TL_MASK_W -1:0]  i_bmsk         ,
    input  logic                   i_wren         ,
    input  logic                   i_amo_en       ,
    input  logic [3:0]             i_amo_op       ,
    input  logic                   i_valid        ,
    output logic                   o_ready        ,

    output logic [TL_DATA_W -1:0]  o_rdata        ,
    output logic                   o_valid        ,
    input  logic                   i_ready        ,
    output logic                   o_err          ,
    output logic                   o_err_write    ,

    output tl_a_chan_t             o_a            ,
    output logic                   o_a_valid      ,
    input  logic                   i_a_ready      ,

    input  tl_d_chan_t             i_d            ,
    input  logic                   i_d_valid      ,
    output logic                   o_d_ready
);

logic       req_is_amo    ;
logic       req_is_read   ;
logic       req_full_lane ;
logic [2:0] a_opcode      ;
logic [2:0] a_param       ;

assign req_is_amo    = (SUPPORT_ATOMIC) & (~READ_ONLY) & (i_amo_en) ;
assign req_is_read   = (READ_ONLY) | ((~i_wren) & (~req_is_amo))    ;
assign req_full_lane = (&i_bmsk)                                    ;

always_comb begin : request_opcode_select
    if      (req_is_amo   ) a_opcode = (i_amo_op[3]) ? TL_LOGICAL : TL_ARITHMETIC ;
    else if (req_is_read  ) a_opcode = TL_GET                                     ;
    else if (req_full_lane) a_opcode = TL_PUT_FULL_DATA                           ;
    else                    a_opcode = TL_PUT_PART_DATA                           ;
end

assign a_param = (req_is_amo) ? i_amo_op[2:0] : 3'd0 ;

logic [TL_MASK_W -1:0] a_mask    ;
logic [TL_ADDR_W -1:0] a_address ;

assign a_mask      = (a_opcode == TL_PUT_PART_DATA) ? i_bmsk : {TL_MASK_W{1'b1}} ;
assign a_address   = {i_addr[TL_ADDR_W -1:TL_BEAT_LSB], {TL_BEAT_LSB{1'b0}}}     ;

assign o_a.opcode  = (a_opcode    ) ;
assign o_a.param   = (a_param     ) ;
assign o_a.size    = (TL_BEAT_SIZE) ;
assign o_a.source  = (SOURCE_ID   ) ;
assign o_a.address = (a_address   ) ;
assign o_a.mask    = (a_mask      ) ;
assign o_a.data    = (i_wdata     ) ;
assign o_a.corrupt = (1'b0        ) ;

logic a_hs           ;
logic d_hs           ;
logic req_slot_ready ;
logic busy_d         ;
logic busy_q         ;

assign d_hs           = (i_d_valid) & (o_d_ready     ) ;
assign req_slot_ready = (~busy_q  ) | (d_hs          ) ;
assign o_a_valid      = (i_valid  ) & (req_slot_ready) ;
assign o_ready        = (i_a_ready) & (req_slot_ready) ;
assign a_hs           = (o_a_valid) & (i_a_ready     ) ;
assign busy_d         = (a_hs) | (busy_q & (~d_hs))    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_register
    if      (!i_rstn) busy_q <= 1'b0   ;
    else              busy_q <= busy_d ;
end

logic wren_d ;
logic wren_q ;

assign wren_d = (~req_is_read) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : wren_register
    if      (!i_rstn) wren_q <= 1'b0   ;
    else if (a_hs   ) wren_q <= wren_d ;
end

assign o_d_ready   = (i_ready               ) ;
assign o_valid     = (i_d_valid             ) ;
assign o_rdata     = (i_d.data              ) ;

assign o_err       = (i_d_valid & i_d.denied) ;
assign o_err_write = (wren_q                ) ;

`ifdef SIM

logic                  chk_pending_q ;
logic [TL_ADDR_W -1:0] chk_addr_q    ;
logic [TL_DATA_W -1:0] chk_wdata_q   ;
logic [TL_MASK_W -1:0] chk_bmsk_q    ;
logic                  chk_wren_q    ;
logic                  chk_amo_en_q  ;
logic [3:0]            chk_amo_op_q  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : check_request_is_frozen
    if (!i_rstn) begin
        chk_pending_q <= 1'b0 ;
    end
    else begin
        if (chk_pending_q & ~i_valid)
            $error("[%0t] tl_uh_host_adapter: i_valid was withdrawn before the request was accepted",
                    $time);
        else if (chk_pending_q & (({i_addr    , i_wdata    , i_bmsk    , i_wren    , i_amo_en    , i_amo_op    }) !==
                                  ({chk_addr_q, chk_wdata_q, chk_bmsk_q, chk_wren_q, chk_amo_en_q, chk_amo_op_q})))
            $error("[%0t] tl_uh_host_adapter: the request payload changed before it was accepted",
                    $time);

        chk_pending_q <= (i_valid & ~o_ready) ;
        chk_addr_q    <= i_addr               ;
        chk_wdata_q   <= i_wdata              ;
        chk_bmsk_q    <= i_bmsk               ;
        chk_wren_q    <= i_wren               ;
        chk_amo_en_q  <= i_amo_en             ;
        chk_amo_op_q  <= i_amo_op             ;
    end
end

always_ff @(posedge i_clk) begin : check_single_outstanding
    if (busy_q & a_hs & ~d_hs)
        $error("[%0t] tl_uh_host_adapter: a second request was issued while one was outstanding",
                $time);
end

`endif

`ifdef SIM

logic [TL_DBG_NAME_W -1:0] db_hst_a_opcode_name ;
logic [TL_DBG_NAME_W -1:0] db_hst_a_param_name  ;
logic [TL_DBG_NAME_W -1:0] db_hst_a_kind_name   ;
logic [TL_DBG_NAME_W -1:0] db_hst_d_opcode_name ;
logic [TL_DBG_NAME_W -1:0] db_hst_busy_name     ;
logic [TL_DBG_NAME_W -1:0] db_hst_err_name      ;
logic [TL_ADDR_W -1:0]     db_hst_addr          ;
logic [TL_DATA_W -1:0]     db_hst_wdata         ;
logic [TL_DATA_W -1:0]     db_hst_rdata         ;
logic [TL_MASK_W -1:0]     db_hst_bmsk          ;
logic                      db_hst_wren          ;
logic                      db_hst_amo_en        ;
logic [3:0]                db_hst_amo_op        ;
logic                      db_hst_req_hs        ;
logic                      db_hst_rsp_hs        ;
logic                      db_hst_a_hs          ;
logic                      db_hst_d_hs          ;

assign db_hst_a_opcode_name = tl_dbg_a_opcode_name(a_opcode          ) ;
assign db_hst_a_param_name  = tl_dbg_a_param_name (a_opcode, a_param ) ;
assign db_hst_a_kind_name   = tl_dbg_a_kind_name  (a_opcode          ) ;
assign db_hst_d_opcode_name = tl_dbg_d_opcode_name(i_d.opcode        ) ;
assign db_hst_busy_name     = tl_dbg_yes_no       (busy_q            ) ;
assign db_hst_err_name      = tl_dbg_yes_no       (o_err             ) ;
assign db_hst_addr          = (i_addr             )                    ;
assign db_hst_wdata         = (i_wdata            )                    ;
assign db_hst_rdata         = (o_rdata            )                    ;
assign db_hst_bmsk          = (i_bmsk             )                    ;
assign db_hst_wren          = (i_wren             )                    ;
assign db_hst_amo_en        = (i_amo_en           )                    ;
assign db_hst_amo_op        = (i_amo_op           )                    ;
assign db_hst_req_hs        = (i_valid & o_ready  )                    ;
assign db_hst_rsp_hs        = (o_valid & i_ready  )                    ;
assign db_hst_a_hs          = (a_hs               )                    ;
assign db_hst_d_hs          = (d_hs               )                    ;

`endif

endmodule
