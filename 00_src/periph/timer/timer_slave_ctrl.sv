/*
 * Filename    : timer_slave_ctrl.sv
 * Module Name : timer_slave_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Trigger selection, the quadrature encoder decoder, and the slave mode.
 */

`include "global_defines.svh"
import timer_pkg::*;

module timer_slave_ctrl #(
    parameter int unsigned NUM_CH = `TIMER_NUM_CH
)(

    input  logic                   i_clk               ,
    input  logic                   i_rstn              ,
    input  timer_cfg_t             i_cfg               ,

    input  logic [NUM_CH -1:0]     i_ti_level          ,
    input  logic [NUM_CH -1:0]     i_ti_rise           ,
    input  logic [NUM_CH -1:0]     i_ti_fall           ,

    input  logic                   i_etr_level         ,
    input  logic                   i_etr_rise          ,

    input  logic                   i_trgi_level        ,
    input  logic                   i_trgi_rise         ,
    input  logic                   i_trgi_fall         ,

    input  logic                   i_cen               ,

    output logic                   o_run               ,
    output logic                   o_clk_event         ,
    output logic                   o_reinit            ,
    output logic                   o_dir_ext_en        ,
    output logic                   o_dir_ext           ,

    output logic                   o_trg_event         ,
    output logic                   o_trigger_start     ,
    output logic                   o_trgi_out
);

logic [2:0] etr_div_q   ;
logic [2:0] etr_div_msk ;
logic       etr_event   ;

assign etr_div_msk = 3'((1 << int'(i_cfg.etps)) - 1)                           ;
assign etr_event   = (i_etr_rise & ((etr_div_q & etr_div_msk) == etr_div_msk)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : etr_divider_register
    if      (!i_rstn   ) etr_div_q <= 3'd0             ;
    else if (i_etr_rise) etr_div_q <= etr_div_q + 3'd1 ;
end

logic [TIMER_MAX_CH -1:0] ti_level_pad   ;
logic [TIMER_MAX_CH -1:0] ti_rise_pad    ;
logic [TIMER_MAX_CH -1:0] ti_fall_pad    ;
logic                     trgi_sel_level ;
logic                     trgi_sel_rise  ;
logic                     trgi_sel_fall  ;

generate
    for (genvar ch = 0; ch < int'(TIMER_MAX_CH); ch = ch + 1) begin : g_ti_pad
        if (ch < int'(NUM_CH)) begin : g_real
            assign ti_level_pad[ch] = i_ti_level[ch] ;
            assign ti_rise_pad [ch] = i_ti_rise [ch] ;
            assign ti_fall_pad [ch] = i_ti_fall [ch] ;
        end
        else begin : g_absent
            assign ti_level_pad[ch] = 1'b0 ;
            assign ti_rise_pad [ch] = 1'b0 ;
            assign ti_fall_pad [ch] = 1'b0 ;
        end
    end
endgenerate

always_comb begin : trgi_level_select
    case (i_cfg.ts)
        `TIMER_TS_TI0F     : trgi_sel_level = ti_level_pad[0] ;
        `TIMER_TS_TI1F     : trgi_sel_level = ti_level_pad[1] ;
        `TIMER_TS_TI2F     : trgi_sel_level = ti_level_pad[2] ;
        `TIMER_TS_TI3F     : trgi_sel_level = ti_level_pad[3] ;
        `TIMER_TS_ETRF     : trgi_sel_level = i_etr_level     ;
        `TIMER_TS_TRGI_PIN : trgi_sel_level = i_trgi_level    ;
        default            : trgi_sel_level = 1'b0            ;
    endcase
end

always_comb begin : trgi_rise_select
    case (i_cfg.ts)
        `TIMER_TS_TI0F     : trgi_sel_rise = ti_rise_pad[0] ;
        `TIMER_TS_TI1F     : trgi_sel_rise = ti_rise_pad[1] ;
        `TIMER_TS_TI2F     : trgi_sel_rise = ti_rise_pad[2] ;
        `TIMER_TS_TI3F     : trgi_sel_rise = ti_rise_pad[3] ;
        `TIMER_TS_ETRF     : trgi_sel_rise = etr_event      ;
        `TIMER_TS_TRGI_PIN : trgi_sel_rise = i_trgi_rise    ;
        default            : trgi_sel_rise = 1'b0           ;
    endcase
end

always_comb begin : trgi_fall_select
    case (i_cfg.ts)
        `TIMER_TS_TI0F     : trgi_sel_fall = ti_fall_pad[0] ;
        `TIMER_TS_TI1F     : trgi_sel_fall = ti_fall_pad[1] ;
        `TIMER_TS_TI2F     : trgi_sel_fall = ti_fall_pad[2] ;
        `TIMER_TS_TI3F     : trgi_sel_fall = ti_fall_pad[3] ;
        `TIMER_TS_ETRF     : trgi_sel_fall = 1'b0           ;
        `TIMER_TS_TRGI_PIN : trgi_sel_fall = i_trgi_fall    ;
        default            : trgi_sel_fall = 1'b0           ;
    endcase
end

logic trgi_level_q ;
logic trgi_rise_q  ;
logic trgi_fall_q  ;
logic trgi_level   ;
logic trgi_rise    ;
logic trgi_fall    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : msm_delay_register
    if (!i_rstn) begin
        trgi_level_q <= 1'b0           ;
        trgi_rise_q  <= 1'b0           ;
        trgi_fall_q  <= 1'b0           ;
    end
    else begin
        trgi_level_q <= trgi_sel_level ;
        trgi_rise_q  <= trgi_sel_rise  ;
        trgi_fall_q  <= trgi_sel_fall  ;
    end
end

assign trgi_level = (i_cfg.msm) ? trgi_level_q : trgi_sel_level ;
assign trgi_rise  = (i_cfg.msm) ? trgi_rise_q  : trgi_sel_rise  ;
assign trgi_fall  = (i_cfg.msm) ? trgi_fall_q  : trgi_sel_fall  ;

logic enc_a      ;
logic enc_b      ;
logic enc_a_rise ;
logic enc_a_fall ;
logic enc_b_rise ;
logic enc_b_fall ;

assign enc_a      = ti_level_pad[0] ;
assign enc_b      = ti_level_pad[1] ;
assign enc_a_rise = ti_rise_pad [0] ;
assign enc_a_fall = ti_fall_pad [0] ;
assign enc_b_rise = ti_rise_pad [1] ;
assign enc_b_fall = ti_fall_pad [1] ;

logic enc_mode_x2_a ;
logic enc_mode_x2_b ;
logic enc_mode_x4   ;
logic enc_mode      ;
logic enc_tick      ;
logic enc_down      ;
logic enc_dir_q     ;
logic enc_dir_now   ;

assign enc_mode_x2_a = (i_cfg.sms == `TIMER_SMS_ENC_X2_TI0)          ;
assign enc_mode_x2_b = (i_cfg.sms == `TIMER_SMS_ENC_X2_TI1)          ;
assign enc_mode_x4   = (i_cfg.sms == `TIMER_SMS_ENC_X4    )          ;
assign enc_mode      = (enc_mode_x2_a | enc_mode_x2_b | enc_mode_x4) ;

always_comb begin : encoder_tick_select
    if      (enc_mode_x2_a) enc_tick = (enc_a_rise | enc_a_fall)                           ;
    else if (enc_mode_x2_b) enc_tick = (enc_b_rise | enc_b_fall)                           ;
    else if (enc_mode_x4  ) enc_tick = (enc_a_rise | enc_a_fall | enc_b_rise | enc_b_fall) ;
    else                    enc_tick = 1'b0                                                ;
end

assign enc_down = ((enc_a_rise &  enc_b) | (enc_a_fall & ~enc_b) | (enc_b_rise & ~enc_a) | (enc_b_fall &  enc_a)) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : encoder_direction_register
    if      (!i_rstn ) enc_dir_q <= 1'b0     ;
    else if (enc_tick) enc_dir_q <= enc_down ;
end

assign enc_dir_now = (enc_tick) ? enc_down : enc_dir_q ;

logic sms_reset   ;
logic sms_gated   ;
logic sms_trigger ;
logic sms_extclk1 ;

assign sms_reset   = (i_cfg.sms == `TIMER_SMS_RESET   ) ;
assign sms_gated   = (i_cfg.sms == `TIMER_SMS_GATED   ) ;
assign sms_trigger = (i_cfg.sms == `TIMER_SMS_TRIGGER ) ;
assign sms_extclk1 = (i_cfg.sms == `TIMER_SMS_EXT_CLK1) ;

logic clk_from_encoder ;
logic clk_from_etr     ;
logic clk_from_trgi    ;

assign clk_from_encoder = (enc_mode                              ) ;
assign clk_from_etr     = (~enc_mode &  i_cfg.ece                ) ;
assign clk_from_trgi    = (~enc_mode & ~i_cfg.ece & sms_extclk1  ) ;

always_comb begin : clock_event_select
    if      (clk_from_encoder) o_clk_event = enc_tick  ;
    else if (clk_from_etr    ) o_clk_event = etr_event ;
    else if (clk_from_trgi   ) o_clk_event = trgi_rise ;
    else                       o_clk_event = 1'b1      ;
end

assign o_run           = (i_cen & (sms_gated ? trgi_level : 1'b1))                                                                     ;
assign o_reinit        = (sms_reset & trgi_rise)                                                                                       ;
assign o_dir_ext_en    = (enc_mode  )                                                                                                  ;
assign o_dir_ext       = (enc_dir_now)                                                                                                 ;
assign o_trigger_start = (sms_trigger & trgi_rise)                                                                                     ;
assign o_trg_event     = ((sms_reset | sms_trigger | sms_extclk1) & trgi_rise) | ( sms_gated & (trgi_rise | trgi_fall)               ) ;
assign o_trgi_out      = (trgi_level)                                                                                                  ;

`ifdef SIM

logic db_sl_trgi      ;
logic db_sl_run       ;
logic db_sl_clk_event ;
logic db_sl_enc_tick  ;
logic db_sl_enc_dir   ;

assign db_sl_trgi      = (trgi_level  ) ;
assign db_sl_run       = (o_run       ) ;
assign db_sl_clk_event = (o_clk_event ) ;
assign db_sl_enc_tick  = (enc_tick    ) ;
assign db_sl_enc_dir   = (enc_dir_q   ) ;
`endif

endmodule
