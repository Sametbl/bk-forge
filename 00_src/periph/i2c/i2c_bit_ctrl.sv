/*
 * Filename    : i2c_bit_ctrl.sv
 * Module Name : i2c_bit_ctrl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : I2C bit engine: START, STOP and one data bit, with clock stretching and arbitration.
 */

module i2c_bit_ctrl
    import i2c_pkg::* ;
#(
    parameter bit          MULTI_MASTER  = 1'b0      ,
    parameter int unsigned BUSY_LIMIT    = 16000000  ,
    parameter int unsigned STRETCH_LIMIT = 16000000 ,
    parameter int unsigned TIMEOUT_PRESCALE = 10
)(

    input  logic        i_clk        ,
    input  logic        i_rstn       ,
    input  logic        i_abort      ,

    input  logic [15:0] i_scl_low    ,
    input  logic [15:0] i_scl_high   ,
    input  logic [4:0]  i_filter_stages ,
    input  logic [15:0] i_timeout_ticks ,

    input  logic        i_op_valid   ,
    input  logic [1:0]  i_op         ,
    input  logic        i_op_bit     ,
    output logic        o_op_done    ,
    output logic        o_rx_bit     ,
    output logic        o_arb_lost   ,
    output logic        o_timeout    ,
    output logic        o_stuck_event ,
    output logic        o_bus_error  ,

    output logic        o_bus_busy   ,
    output logic        o_own        ,

    output logic        o_scl_oe     ,
    output logic        o_sda_oe     ,
    input  logic        i_scl        ,
    input  logic        i_sda        ,
    output logic        o_scl_level  ,
    output logic        o_sda_level
);

localparam int unsigned BUSY_W    = $clog2(BUSY_LIMIT    + 1) ;
localparam int unsigned STRETCH_W = $clog2(STRETCH_LIMIT + 1) ;

`ifdef SIM
initial begin : parameter_checks
    if ((STRETCH_LIMIT < 1) || (BUSY_LIMIT < 1)) $fatal(1, "i2c_bit_ctrl: STRETCH_LIMIT and BUSY_LIMIT must be at least 1") ;
    if ((MULTI_MASTER) && (BUSY_LIMIT < STRETCH_LIMIT)) $fatal(1, "i2c_bit_ctrl: BUSY_LIMIT must be at least STRETCH_LIMIT when MULTI_MASTER = 1") ;
end
`endif

logic scl_clean ;
logic sda_clean ;

i2c_input_filter #(
    .MAX_STAGES (16 )
) u_scl_filter (
    .i_clk    (i_clk           ),
    .i_rstn   (i_rstn          ),
    .i_stages (i_filter_stages ),
    .i_pin   (i_scl     ),
    .o_clean (scl_clean )
);

i2c_input_filter #(
    .MAX_STAGES (16 )
) u_sda_filter (
    .i_clk    (i_clk           ),
    .i_rstn   (i_rstn          ),
    .i_stages (i_filter_stages ),
    .i_pin   (i_sda     ),
    .o_clean (sda_clean )
);

typedef enum logic [3:0] {
    IDLE        ,
    START_REL_SDA ,
    START_REL_SCL ,
    START_SDA_LOW ,
    START_SCL_LOW ,
    STOP_SDA_LOW  ,
    STOP_REL_SCL  ,
    STOP_REL_SDA  ,
    BIT_LOW_A     ,
    BIT_LOW_B     ,
    BIT_HIGH      ,
    CLEAR_LOW     ,
    CLEAR_HIGH    ,
    ABORT_HOLD
} state_t ;

state_t curr_state ;
state_t next_state ;
logic   IDLE_st          ;
logic   START_REL_SCL_st ;
logic   START_SCL_LOW_st ;
logic   STOP_REL_SCL_st  ;
logic   STOP_REL_SDA_st  ;
logic   BIT_HIGH_st      ;
logic   CLEAR_HIGH_st    ;
logic   ABORT_HOLD_st    ;

logic        step_done     ;
logic        state_change  ;
logic        start_blocked ;
logic        op_accept     ;
logic        arb_lost_now  ;
logic        stretch_expired ;
logic        drop_now      ;
logic        bus_held      ;
logic        bus_stuck     ;
logic        clear_done    ;
logic [3:0]  clear_cnt     ;
logic        scl_oe_q      ;
logic        sda_oe_q      ;
logic        scl_oe_d      ;
logic        sda_oe_d      ;
logic        busy_q        ;
logic        own_q         ;

assign IDLE_st          = (curr_state == IDLE         ) ;
assign START_REL_SCL_st = (curr_state == START_REL_SCL) ;
assign START_SCL_LOW_st = (curr_state == START_SCL_LOW) ;
assign STOP_REL_SCL_st  = (curr_state == STOP_REL_SCL ) ;
assign STOP_REL_SDA_st  = (curr_state == STOP_REL_SDA ) ;
assign BIT_HIGH_st      = (curr_state == BIT_HIGH     ) ;
assign CLEAR_HIGH_st    = (curr_state == CLEAR_HIGH   ) ;
assign ABORT_HOLD_st    = (curr_state == ABORT_HOLD   ) ;

assign start_blocked = (MULTI_MASTER) & (i_op == OP_START) & (busy_q) & ~(own_q) ;
assign op_accept     = (IDLE_st) & (i_op_valid) & ~(start_blocked) ;
assign bus_held      = (MULTI_MASTER) ? (busy_q) : (own_q) ;
assign bus_stuck     = (i_op == OP_START) & ~(bus_held) & ~(sda_clean) ;
assign clear_done    = (sda_clean) | (clear_cnt == 4'd8)           ;
assign state_change  = (next_state != curr_state) ;
assign drop_now      = (arb_lost_now) | (stretch_expired) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_select
    next_state = curr_state ;
    if (drop_now) next_state = IDLE ;
    else if (ABORT_HOLD_st) next_state = (step_done) ? IDLE : ABORT_HOLD ;
    else if (i_abort) next_state = (sda_oe_q & scl_oe_q) ? ABORT_HOLD : IDLE ;
    else begin
        case (curr_state)
            IDLE          : if (op_accept) begin
                                case (i_op)
                                    OP_START : next_state = (bus_stuck) ? CLEAR_LOW : START_REL_SDA ;
                                    OP_STOP  : next_state = STOP_SDA_LOW  ;
                                    default  : next_state = BIT_LOW_A     ;
                                endcase
                            end
            START_REL_SDA : if (step_done) next_state = START_REL_SCL ;
            START_REL_SCL : if (step_done) next_state = START_SDA_LOW ;
            START_SDA_LOW : if (step_done) next_state = START_SCL_LOW ;
            START_SCL_LOW : if (step_done) next_state = IDLE          ;
            STOP_SDA_LOW  : if (step_done) next_state = STOP_REL_SCL  ;
            STOP_REL_SCL  : if (step_done) next_state = STOP_REL_SDA  ;
            STOP_REL_SDA  : if (step_done) next_state = IDLE          ;
            BIT_LOW_A     : if (step_done) next_state = BIT_LOW_B     ;
            BIT_LOW_B     : if (step_done) next_state = BIT_HIGH      ;
            BIT_HIGH      : if (step_done) next_state = IDLE          ;
            CLEAR_LOW     : if (step_done) next_state = CLEAR_HIGH    ;
            CLEAR_HIGH    : if (step_done) next_state = (clear_done) ? START_REL_SDA : CLEAR_LOW ;
            default       :                next_state = IDLE          ;
        endcase
    end
end

logic [1:0] op_q  ;
logic       bit_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : operation_register
    if (!i_rstn) begin
        op_q  <= OP_START ;
        bit_q <= 1'b1     ;
    end
    else if (op_accept) begin
        op_q  <= i_op     ;
        bit_q <= i_op_bit ;
    end
end

logic [4:0]  stages_c   ;
logic [15:0] low_min    ;
logic [15:0] high_min   ;
logic [15:0] scl_low_c  ;
logic [15:0] scl_high_c ;
logic [15:0] low_half   ;
logic [15:0] low_rest   ;
logic [15:0] delay_next ;
logic [15:0] timer_q    ;
logic        timer_zero ;
logic        stretching ;

assign stages_c   = (i_filter_stages < 5'd2) ? 5'd2 : ((i_filter_stages > 5'd16) ? 5'd16 : i_filter_stages) ;
assign low_min    = ((16'd13 + 16'(stages_c)) < 16'd16) ? 16'd16 : (16'd13 + 16'(stages_c)) ;
assign high_min   = ((16'd5  + 16'(stages_c)) < 16'd8 ) ? 16'd8  : (16'd5  + 16'(stages_c)) ;
assign scl_low_c  = (i_scl_low  < low_min ) ? low_min  : i_scl_low  ;
assign scl_high_c = (i_scl_high < high_min) ? high_min : i_scl_high ;
assign low_half   = {1'b0, scl_low_c[15:1]}        ;
assign low_rest   = scl_low_c - low_half           ;
assign timer_zero = (timer_q == 16'h0)             ;
assign stretching = (START_REL_SCL_st | STOP_REL_SCL_st | BIT_HIGH_st | CLEAR_HIGH_st) & ~(scl_clean) ;
assign step_done  = ~(IDLE_st) & (timer_zero) & ~(stretching)                         ;

always_comb begin : delay_select
    case (next_state)
        START_REL_SDA : delay_next = scl_low_c   ;
        START_REL_SCL : delay_next = scl_high_c  ;
        START_SDA_LOW : delay_next = scl_high_c  ;
        START_SCL_LOW : delay_next = low_half    ;
        STOP_SDA_LOW  : delay_next = scl_low_c   ;
        STOP_REL_SCL  : delay_next = scl_high_c  ;
        STOP_REL_SDA  : delay_next = scl_high_c  ;
        BIT_LOW_A     : delay_next = low_half    ;
        BIT_LOW_B     : delay_next = low_rest    ;
        BIT_HIGH      : delay_next = scl_high_c  ;
        CLEAR_LOW     : delay_next = scl_low_c   ;
        CLEAR_HIGH    : delay_next = scl_high_c  ;
        ABORT_HOLD    : delay_next = low_rest    ;
        default       : delay_next = 16'h0       ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timer_register
    if      (!i_rstn                        ) timer_q <= 16'h0           ;
    else if (state_change                   ) timer_q <= delay_next      ;
    else if (~timer_zero & ~stretching      ) timer_q <= timer_q - 16'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : clear_counter
    if      (!i_rstn                      ) clear_cnt <= 4'd0               ;
    else if (IDLE_st                      ) clear_cnt <= 4'd0               ;
    else if (CLEAR_HIGH_st & step_done    ) clear_cnt <= clear_cnt + 4'd1   ;
end

logic bit_check_arb ;
logic sda_taken     ;

assign bit_check_arb = (op_q == OP_WRITE) & (bit_q) ;
assign sda_taken     = ~(sda_clean)                 ;
assign arb_lost_now  = (step_done) & (sda_taken) &
                       ((BIT_HIGH_st & bit_check_arb) | START_REL_SCL_st | STOP_REL_SDA_st) ;

always_comb begin : scl_driver_select
    scl_oe_d = scl_oe_q ;
    if (drop_now) scl_oe_d = 1'b0 ;
    else if (ABORT_HOLD_st) scl_oe_d = ~(step_done) ;
    else if (i_abort) scl_oe_d = (sda_oe_q) & (scl_oe_q) ;
    else if (state_change) begin
        case (next_state)
            START_REL_SCL, STOP_REL_SCL, BIT_HIGH, CLEAR_HIGH           : scl_oe_d = 1'b0     ;
            START_SCL_LOW, STOP_SDA_LOW, BIT_LOW_A, BIT_LOW_B, CLEAR_LOW : scl_oe_d = 1'b1     ;
            IDLE                                                         : scl_oe_d = (BIT_HIGH_st) ? 1'b1 : scl_oe_q ;
            default                                                      : scl_oe_d = scl_oe_q ;
        endcase
    end
end

always_comb begin : sda_driver_select
    sda_oe_d = sda_oe_q ;
    if (i_abort | drop_now) sda_oe_d = 1'b0 ;
    else if (state_change) begin
        case (next_state)
            START_REL_SDA, STOP_REL_SDA : sda_oe_d = 1'b0     ;
            START_SDA_LOW, STOP_SDA_LOW : sda_oe_d = 1'b1     ;
            BIT_LOW_B                   : sda_oe_d = ~(bit_q) ;
            default                     : sda_oe_d = sda_oe_q ;
        endcase
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : scl_driver_register
    if (!i_rstn) scl_oe_q <= 1'b0     ;
    else         scl_oe_q <= scl_oe_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sda_driver_register
    if (!i_rstn) sda_oe_q <= 1'b0     ;
    else         sda_oe_q <= sda_oe_d ;
end

logic        scl_prev_q   ;
logic        sda_prev_q   ;
logic        start_seen   ;
logic        stop_seen    ;
logic        start_done   ;
logic        stop_done    ;
logic        line_changed ;
logic        foreign_busy ;
logic        busy_expired ;
logic [BUSY_W -1:0] busy_idle_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : line_history_register
    if (!i_rstn) begin
        scl_prev_q <= 1'b1      ;
        sda_prev_q <= 1'b1      ;
    end
    else begin
        scl_prev_q <= scl_clean ;
        sda_prev_q <= sda_clean ;
    end
end

assign start_seen   = (scl_clean) &  (sda_prev_q) & ~(sda_clean) ;
assign stop_seen    = (scl_clean) & ~(sda_prev_q) &  (sda_clean) ;
assign start_done   = (START_SCL_LOW_st) & (step_done)           ;
assign stop_done    = (STOP_REL_SDA_st ) & (step_done)           ;
assign line_changed = (scl_clean != scl_prev_q) | (sda_clean != sda_prev_q) ;
assign foreign_busy = (busy_q) & ~(own_q)                        ;

generate
    if (MULTI_MASTER) begin : g_busy_idle
        always_ff @(posedge i_clk, negedge i_rstn) begin : busy_idle_register
            if      (!i_rstn                                    ) busy_idle_q <= '0                         ;
            else if (i_abort | ~(foreign_busy) | (line_changed) ) busy_idle_q <= '0                         ;
            else if (~(busy_expired)                            ) busy_idle_q <= busy_idle_q + BUSY_W'(1)   ;
        end
        assign busy_expired = (busy_idle_q == BUSY_W'(BUSY_LIMIT)) ;
    end
    else begin : g_no_busy_idle
        assign busy_idle_q  = '0    ;
        assign busy_expired = 1'b0  ;
    end
endgenerate

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_register
    if      (!i_rstn      ) busy_q <= MULTI_MASTER ;
    else if (i_abort      ) busy_q <= MULTI_MASTER ;
    else if (start_seen   ) busy_q <= 1'b1         ;
    else if (stop_seen    ) busy_q <= 1'b0         ;
    else if (busy_expired ) busy_q <= 1'b0         ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : own_register
    if      (!i_rstn                     ) own_q <= 1'b0 ;
    else if (i_abort | drop_now          ) own_q <= 1'b0 ;
    else if (start_done                  ) own_q <= 1'b1 ;
    else if (stop_done                   ) own_q <= 1'b0 ;
end

logic [STRETCH_W -1:0]        stretch_cnt_q ;
logic [TIMEOUT_PRESCALE -1:0] tick_q        ;
logic [15:0]                  units_q       ;
logic                         timeout_on    ;
logic                         sda_stuck     ;
logic                         watch_fault   ;
logic                         unit_end      ;
logic                         timeout_reached ;
logic                         fixed_expired ;

assign timeout_on      = (|i_timeout_ticks)                                              ;
assign sda_stuck       = (IDLE_st) & ~(sda_clean) & (scl_clean) & ~(sda_oe_q)            ;
assign watch_fault     = (timeout_on) & ((stretching) | (sda_stuck))                     ;
assign unit_end        = (&tick_q)                                                       ;
assign timeout_reached = (watch_fault) & (unit_end) & ((17'(units_q) + 17'd1) >= 17'(i_timeout_ticks)) ;
assign fixed_expired   = (stretching) & ~(timeout_on) & (stretch_cnt_q == STRETCH_W'(STRETCH_LIMIT)) ;
assign stretch_expired = (fixed_expired) | ((timeout_reached) & (stretching))            ;

always_ff @(posedge i_clk, negedge i_rstn) begin : stretch_register
    if      (!i_rstn           ) stretch_cnt_q <= '0                           ;
    else if (~(stretching)     ) stretch_cnt_q <= '0                           ;
    else if (stretch_cnt_q != STRETCH_W'(STRETCH_LIMIT)) stretch_cnt_q <= stretch_cnt_q + STRETCH_W'(1) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timeout_register
    if (!i_rstn) begin
        tick_q  <= '0 ;
        units_q <= 16'h0 ;
    end
    else if ((~(watch_fault)) | (timeout_reached)) begin
        tick_q  <= '0 ;
        units_q <= 16'h0 ;
    end
    else begin
        tick_q <= tick_q + TIMEOUT_PRESCALE'(1) ;
        if (unit_end) units_q <= units_q + 16'd1 ;
    end
end

logic stop_expected_q ;
logic illegal_start   ;
logic illegal_stop    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : stop_expected_register
    if      (!i_rstn                                          ) stop_expected_q <= 1'b0 ;
    else if (i_abort | drop_now                               ) stop_expected_q <= 1'b0 ;
    else if (stop_seen                                        ) stop_expected_q <= 1'b0 ;
    else if ((state_change) & (next_state == STOP_SDA_LOW)    ) stop_expected_q <= 1'b1 ;
end

assign illegal_start = (start_seen) & (own_q) & ~(sda_oe_q)         ;
assign illegal_stop  = (stop_seen ) & (own_q) & ~(stop_expected_q)  ;

assign o_op_done   = (step_done & (START_SCL_LOW_st | STOP_REL_SDA_st | BIT_HIGH_st)) | (drop_now) ;
assign o_rx_bit    = (sda_clean)  ;
assign o_arb_lost  = (arb_lost_now) ;
assign o_timeout   = (stretch_expired) ;
assign o_stuck_event = (timeout_reached) & (sda_stuck) ;
assign o_bus_error = (illegal_start) | (illegal_stop) ;
assign o_bus_busy  = (busy_q)     ;
assign o_own       = (own_q)      ;
assign o_scl_oe    = (scl_oe_q)   ;
assign o_sda_oe    = (sda_oe_q)   ;
assign o_scl_level = (scl_clean)  ;
assign o_sda_level = (sda_clean)  ;

endmodule
