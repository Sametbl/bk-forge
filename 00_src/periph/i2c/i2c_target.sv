/*
 * Filename    : i2c_target.sv
 * Module Name : i2c_target
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : I2C target (slave) engine with a 7-bit address, clock stretching and two byte queues.
 */

module i2c_target #(
    parameter int unsigned SETUP_CLKS = 16
)(

    input  logic       i_clk           ,
    input  logic       i_rstn          ,

    input  logic       i_en            ,
    input  logic       i_clear         ,
    input  logic [6:0] i_addr          ,
    input  logic       i_own           ,

    input  logic       i_scl           ,
    input  logic       i_sda           ,

    output logic       o_rx_push       ,
    output logic [7:0] o_rx_data       ,
    input  logic       i_rx_full       ,
    output logic       o_tx_pop        ,
    input  logic [7:0] i_tx_data       ,
    input  logic       i_tx_empty      ,

    output logic       o_addressed     ,
    output logic       o_host_read     ,
    output logic       o_stretching    ,
    output logic       o_tx_need       ,
    output logic       o_start_event   ,
    output logic       o_stop_event    ,
    output logic       o_rx_ovf_event  ,

    output logic       o_scl_oe        ,
    output logic       o_sda_oe
);

logic scl_prev_q ;
logic sda_prev_q ;
logic start_det  ;
logic stop_det   ;
logic scl_rise   ;
logic scl_fall   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : line_history_register
    if (!i_rstn) begin
        scl_prev_q <= 1'b1  ;
        sda_prev_q <= 1'b1  ;
    end
    else begin
        scl_prev_q <= i_scl ;
        sda_prev_q <= i_sda ;
    end
end

assign start_det = (i_scl) &  (sda_prev_q) & ~(i_sda) ;
assign stop_det  = (i_scl) & ~(sda_prev_q) &  (i_sda) ;
assign scl_rise  = (i_scl) & ~(scl_prev_q)            ;
assign scl_fall  = ~(i_scl) & (scl_prev_q)            ;

typedef enum logic [2:0] {
    IDLE    ,
    ADDR    ,
    WR      ,
    WR_PUSH ,
    ACK     ,
    RD_LOAD ,
    RD      ,
    RD_ACK
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st    ;
logic   ADDR_st    ;
logic   WR_st      ;
logic   WR_PUSH_st ;
logic   ACK_st     ;
logic   RD_LOAD_st ;
logic   RD_st      ;
logic   RD_ACK_st  ;

logic [3:0] bit_cnt_q    ;
logic [7:0] shift_q      ;
logic       read_q       ;
logic       nack_q       ;
logic       taken_q      ;
logic       stretch_q    ;
logic [4:0] settle_q     ;
logic       abort        ;
logic       byte_done    ;
logic       addr_hit     ;
logic       wait_ready   ;
logic       rx_blocked   ;
logic       tx_blocked   ;

assign IDLE_st    = (curr_state == IDLE   ) ;
assign ADDR_st    = (curr_state == ADDR   ) ;
assign WR_st      = (curr_state == WR     ) ;
assign WR_PUSH_st = (curr_state == WR_PUSH) ;
assign ACK_st     = (curr_state == ACK    ) ;
assign RD_LOAD_st = (curr_state == RD_LOAD) ;
assign RD_st      = (curr_state == RD     ) ;
assign RD_ACK_st  = (curr_state == RD_ACK ) ;

assign abort      = ~(i_en) | (i_clear)                                    ;
assign byte_done  = (scl_fall) & (bit_cnt_q == 4'd8)                       ;
assign addr_hit   = (shift_q[7:1] == i_addr) & (shift_q[7:1] != 7'h0) & ~(i_own) ;
assign wait_ready = (taken_q) & (~(stretch_q) | (settle_q == 5'd0))        ;
assign rx_blocked = (WR_PUSH_st) & ~(taken_q) & (i_rx_full)                ;
assign tx_blocked = (RD_LOAD_st) & ~(taken_q) & (i_tx_empty)               ;

always_comb begin : next_state_select
    next_state = curr_state ;
    if      (abort   ) next_state = IDLE ;
    else if (start_det) next_state = ADDR ;
    else if (stop_det ) next_state = IDLE ;
    else begin
        case (curr_state)
            ADDR    : if (byte_done ) next_state = (addr_hit) ? ACK : IDLE ;
            WR      : if (byte_done ) next_state = WR_PUSH ;
            WR_PUSH : if (wait_ready) next_state = ACK     ;
            ACK     : if (scl_fall  ) next_state = (read_q) ? RD_LOAD : WR ;
            RD_LOAD : if (wait_ready) next_state = RD      ;
            RD      : if (byte_done ) next_state = RD_ACK  ;
            RD_ACK  : if (scl_fall  ) next_state = (nack_q) ? IDLE : RD_LOAD ;
            default :                 next_state = IDLE    ;
        endcase
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if (!i_rstn) curr_state <= IDLE       ;
    else         curr_state <= next_state ;
end

logic state_change ;
logic bits_st      ;
logic rx_push_now  ;
logic tx_pop_now   ;

assign state_change = (next_state != curr_state) | (start_det) ;
assign bits_st      = (ADDR_st) | (WR_st) | (RD_st)            ;
assign rx_push_now  = (WR_PUSH_st) & ~(taken_q) & ~(i_rx_full) ;
assign tx_pop_now   = (RD_LOAD_st) & ~(taken_q) & ~(i_tx_empty) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : bit_counter_register
    if      (!i_rstn                  ) bit_cnt_q <= 4'd0              ;
    else if (state_change             ) bit_cnt_q <= 4'd0              ;
    else if ((scl_rise) & (bits_st) & (bit_cnt_q != 4'd8)) bit_cnt_q <= bit_cnt_q + 4'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : shift_register
    if      (!i_rstn                        ) shift_q <= 8'h0                    ;
    else if ((scl_rise) & (ADDR_st | WR_st) ) shift_q <= {shift_q[6:0], i_sda}   ;
    else if (tx_pop_now                     ) shift_q <= i_tx_data               ;
    else if ((scl_fall) & (RD_st)           ) shift_q <= {shift_q[6:0], 1'b0}    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : direction_register
    if      (!i_rstn                          ) read_q <= 1'b0       ;
    else if ((ADDR_st) & (byte_done) & addr_hit) read_q <= shift_q[0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : host_nack_register
    if      (!i_rstn                    ) nack_q <= 1'b0  ;
    else if ((RD_ACK_st) & (scl_rise)   ) nack_q <= i_sda ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : taken_register
    if      (!i_rstn                        ) taken_q <= 1'b0 ;
    else if (state_change | abort           ) taken_q <= 1'b0 ;
    else if (rx_push_now | tx_pop_now       ) taken_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : stretch_register
    if      (!i_rstn                        ) stretch_q <= 1'b0 ;
    else if (state_change | abort           ) stretch_q <= 1'b0 ;
    else if (rx_blocked | tx_blocked        ) stretch_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : settle_register
    if      (!i_rstn                        ) settle_q <= 5'd0                    ;
    else if (rx_push_now | tx_pop_now       ) settle_q <= 5'(SETUP_CLKS)          ;
    else if (settle_q != 5'd0               ) settle_q <= settle_q - 5'd1         ;
end

assign o_rx_push = (rx_push_now) & ~(abort) ;
assign o_rx_data = (shift_q)                ;
assign o_tx_pop  = (tx_pop_now ) & ~(abort) ;

logic addressed_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : addressed_register
    if      (!i_rstn                                   ) addressed_q <= 1'b0 ;
    else if (abort | start_det | stop_det              ) addressed_q <= 1'b0 ;
    else if ((ADDR_st) & (byte_done) & (addr_hit)      ) addressed_q <= 1'b1 ;
end

assign o_addressed    = (addressed_q)                                                  ;
assign o_host_read    = (read_q)                                                       ;
assign o_stretching   = (stretch_q)                                                    ;
assign o_tx_need      = (stretch_q) & (RD_LOAD_st)                                     ;
assign o_start_event  = (ADDR_st) & (byte_done) & (addr_hit) & ~(abort) & ~(start_det) & ~(stop_det) ;
assign o_stop_event   = (addressed_q) & (start_det | stop_det) & ~(abort)              ;
assign o_rx_ovf_event = (abort) & (WR_PUSH_st) & ~(taken_q)                            ;

logic sda_drive  ;
logic sda_hold_q ;
logic sda_oe_q   ;
logic scl_oe_q   ;

assign sda_drive = (ACK_st) | ((WR_PUSH_st) & (taken_q)) | (((RD_st) | ((RD_LOAD_st) & (taken_q))) & ~(shift_q[7])) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sda_hold_register
    if (!i_rstn) sda_hold_q <= 1'b0 ;
    else         sda_hold_q <= ((abort) | (sda_hold_q)) & (i_scl) & (sda_oe_q) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pin_driver_register
    if (!i_rstn) begin
        sda_oe_q <= 1'b0                          ;
        scl_oe_q <= 1'b0                          ;
    end
    else begin
        sda_oe_q <= ((sda_drive) & ~(abort)) | (sda_hold_q) | ((abort) & (i_scl) & (sda_oe_q)) ;
        scl_oe_q <= (stretch_q) & ~(abort)        ;
    end
end

assign o_sda_oe = (sda_oe_q) ;
assign o_scl_oe = (scl_oe_q) ;

endmodule
