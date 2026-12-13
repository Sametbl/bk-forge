/*
 * Filename    : tl_uh_beat_tracker.sv
 * Module Name : tl_uh_beat_tracker
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Beat position tracker of a single TileLink channel stream.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_beat_tracker #(
    parameter bit D_CHANNEL = 1'b0
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,
    input  logic                   i_clear        ,

    input  logic [2:0]             i_opcode       ,
    input  logic [TL_SIZE_W -1:0]  i_size         ,
    input  logic                   i_valid        ,
    input  logic                   i_ready        ,

    output logic                   o_first        ,
    output logic                   o_last         ,
    output logic [TL_BCNT_W -1:0]  o_beat_idx     ,
    output logic [TL_BNUM_W -1:0]  o_num_beat     ,
    output logic                   o_busy
);

logic op_acess_ack_data ;
logic op_grant_data     ;
logic op_put_full_data  ;
logic op_put_part_data  ;
logic op_arithmetic     ;
logic op_logical        ;
logic has_data          ;

assign op_acess_ack_data = (i_opcode == TL_ACCESS_ACK_DATA) ;
assign op_grant_data     = (i_opcode == TL_GRANT_DATA     ) ;
assign op_put_full_data  = (i_opcode == TL_PUT_FULL_DATA  ) ;
assign op_put_part_data  = (i_opcode == TL_PUT_PART_DATA  ) ;
assign op_arithmetic     = (i_opcode == TL_ARITHMETIC     ) ;
assign op_logical        = (i_opcode == TL_LOGICAL        ) ;

always_comb begin : has_data_select
    if (D_CHANNEL) has_data = (op_acess_ack_data | op_grant_data)                                ;
    else           has_data = (op_put_full_data  | op_put_part_data | op_arithmetic | op_logical) ;
end

logic                  under_1beat ;
logic                  single_beat ;
logic [7:0]            num_beats   ;

assign under_1beat = (i_size <= TL_BEAT_SIZE ) ;
assign single_beat = (~has_data | under_1beat) ;

always_comb begin : num_beats_select
    if (under_1beat) num_beats = TL_BNUM_W'(1)                            ;
    else             num_beats = TL_BNUM_W'(1) << (i_size - TL_BEAT_SIZE) ;
end

logic [TL_BCNT_W -1:0] beat_cnt_q ;
logic                  handshake  ;
logic                  last_beat  ;

assign handshake = (i_valid & i_ready) ;
assign last_beat = (single_beat) ? (beat_cnt_q == {TL_BCNT_W{1'b0}})
                                 : (beat_cnt_q == (num_beats - TL_BNUM_W'(1))) ;

prim_up_counter #(
    .WIDTH (TL_BCNT_W)
) u_beat_cnt_reg (
    .i_clk       (i_clk                            ),
    .i_rstn      (i_rstn                           ),
    .i_load      (i_clear | (handshake & last_beat)),
    .i_load_data ({TL_BCNT_W{1'b0}}                ),
    .i_en        (handshake                        ),
    .o_count     (beat_cnt_q                       )
);

always_comb begin : num_beat_output
    if (single_beat) o_num_beat = TL_BNUM_W'(1) ;
    else             o_num_beat = num_beats     ;
end

assign o_beat_idx =  (beat_cnt_q)                       ;
assign o_busy     = ~(beat_cnt_q == {TL_BCNT_W{1'b0}})  ;
assign o_first    =  (beat_cnt_q == {TL_BCNT_W{1'b0}})  ;
assign o_last     =  (last_beat )                       ;

`ifdef SIM

logic [TL_DBG_NAME_W -1:0] db_bt_opcode_name ;
logic [2:0]                db_bt_opcode      ;
logic [TL_SIZE_W -1:0]     db_bt_size        ;
logic [TL_BCNT_W -1:0]     db_bt_beat_idx    ;
logic [TL_BNUM_W -1:0]     db_bt_num_beat    ;
logic                      db_bt_first       ;
logic                      db_bt_last        ;
logic                      db_bt_busy        ;
logic                      db_bt_handshake   ;

assign db_bt_opcode_name = (D_CHANNEL) ? tl_dbg_d_opcode_name(i_opcode) : tl_dbg_a_opcode_name(i_opcode) ;
assign db_bt_opcode      = (i_opcode  ) ;
assign db_bt_size        = (i_size    ) ;
assign db_bt_beat_idx    = (beat_cnt_q) ;
assign db_bt_num_beat    = (o_num_beat) ;
assign db_bt_first       = (o_first   ) ;
assign db_bt_last        = (o_last    ) ;
assign db_bt_busy        = (o_busy    ) ;
assign db_bt_handshake   = (handshake ) ;

`endif

endmodule
