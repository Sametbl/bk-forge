/*
 * Filename    : sysctl.sv
 * Module Name : sysctl
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : System control: reset cause, software reset request and watchdog.
 */

`include "global_defines.svh"
module sysctl #(
    parameter logic [31:0] BASE_ADDR = `SYSCTL_BASE_ADDR ,
    parameter logic [31:0] CLOCK_HZ  = 32'd150_000_000
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,
    input  logic         i_sys_rstn         ,

    input  logic [31:0]  i_bus_addr         ,
    input  logic [31:0]  i_bus_wdata        ,
    input  logic [3:0]   i_bus_bmask        ,
    input  logic         i_bus_wren         ,
    input  logic         i_bus_valid        ,
    output logic [31:0]  o_bus_rdata        ,
    output logic         o_bus_hit          ,

    input  logic         i_hart_halted      ,
    input  logic         i_wdt_tick         ,
    input  logic         i_ndmreset         ,

    output logic         o_watchdog_bark_interrupt ,
    output logic         o_watchdog_bite           ,
    output logic         o_soft_reset
);

localparam int unsigned CAUSE_POR_BIT = 0 ;
localparam int unsigned CAUSE_WIDTH     = 4 ;

localparam logic [31:0] CAUSE_ADDR  = BASE_ADDR + `SYSCTL_RESET_CAUSE_OFFSET ;
localparam logic [31:0] SOFT_ADDR   = BASE_ADDR + `SYSCTL_SOFT_RESET_OFFSET ;
localparam logic [31:0] CTRL_ADDR   = BASE_ADDR + `SYSCTL_WDOG_CTRL_OFFSET ;
localparam logic [31:0] LOCK_ADDR   = BASE_ADDR + `SYSCTL_WDOG_LOCK_OFFSET ;
localparam logic [31:0] BARK_ADDR   = BASE_ADDR + `SYSCTL_WDOG_BARK_OFFSET ;
localparam logic [31:0] BITE_ADDR   = BASE_ADDR + `SYSCTL_WDOG_BITE_OFFSET ;
localparam logic [31:0] PET_ADDR    = BASE_ADDR + `SYSCTL_WDOG_PET_OFFSET ;
localparam logic [31:0] COUNT_ADDR  = BASE_ADDR + `SYSCTL_WDOG_COUNT_OFFSET ;
localparam logic [31:0] STATUS_ADDR = BASE_ADDR + `SYSCTL_WDOG_STATUS_OFFSET ;
localparam logic [31:0] PRESC_ADDR  = BASE_ADDR + `SYSCTL_WDOG_PRESCALE_OFFSET ;
localparam logic [31:0] FREQ_ADDR   = BASE_ADDR + `SYSCTL_CLK_FREQ_OFFSET ;

localparam int unsigned PRESCALE_WIDTH = 16 ;

logic        bus_write       ;
logic        bus_full_word   ;
logic        cause_hit       ;
logic        soft_hit        ;
logic        ctrl_hit        ;
logic        lock_hit        ;
logic        bark_hit        ;
logic        bite_hit        ;
logic        pet_hit         ;
logic        count_hit       ;
logic        status_hit      ;
logic        presc_hit       ;
logic        freq_hit        ;
logic        cause_wren      ;
logic        soft_wren       ;
logic        ctrl_wren       ;
logic        lock_wren       ;
logic        pet_wren        ;
logic        status_wren     ;
logic        presc_wren      ;

assign bus_write     = (i_bus_valid) & (i_bus_wren)                                       ;
assign bus_full_word = (&i_bus_bmask)                                                     ;
assign cause_hit     = (i_bus_addr == CAUSE_ADDR )                                        ;
assign soft_hit      = (i_bus_addr == SOFT_ADDR  )                                        ;
assign ctrl_hit      = (i_bus_addr == CTRL_ADDR  )                                        ;
assign lock_hit      = (i_bus_addr == LOCK_ADDR  )                                        ;
assign bark_hit      = (i_bus_addr == BARK_ADDR  )                                        ;
assign bite_hit      = (i_bus_addr == BITE_ADDR  )                                        ;
assign pet_hit       = (i_bus_addr == PET_ADDR   )                                        ;
assign count_hit     = (i_bus_addr == COUNT_ADDR )                                        ;
assign status_hit    = (i_bus_addr == STATUS_ADDR)                                        ;
assign presc_hit     = (i_bus_addr == PRESC_ADDR )                                        ;
assign freq_hit      = (i_bus_addr == FREQ_ADDR  )                                        ;
assign cause_wren    = (bus_write) & (cause_hit) & (i_bus_bmask[0])                       ;
assign soft_wren     = (bus_write) & (soft_hit ) & (i_bus_bmask[0])                       ;
assign ctrl_wren     = (bus_write) & (ctrl_hit ) & (i_bus_bmask[0])                       ;
assign lock_wren     = (bus_write) & (lock_hit ) & (i_bus_bmask[0])                       ;
assign pet_wren      = (bus_write) & (pet_hit  ) & (bus_full_word)                        ;
assign status_wren   = (bus_write) & (status_hit) & (i_bus_bmask[0])                      ;
assign presc_wren    = (bus_write) & (presc_hit ) & (&i_bus_bmask[1:0])                   ;

logic soft_reset_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : soft_reset_register
    if      (!i_rstn                          ) soft_reset_q <= 1'b0 ;
    else if ((soft_wren) & (i_bus_wdata[0])   ) soft_reset_q <= 1'b1 ;
end

logic        watchdog_enable_q         ;
logic        watchdog_bark_int_en_q    ;
logic        watchdog_debug_freeze_q   ;
logic        watchdog_tick_sel_q       ;
logic [PRESCALE_WIDTH -1:0] watchdog_prescale_q ;
logic        watchdog_lock_q           ;
logic        config_writable           ;
logic        watchdog_enable_rise      ;
logic [3:0]  bark_byte_en              ;
logic [3:0]  bite_byte_en              ;
logic [31:0] watchdog_bark_threshold   ;
logic [31:0] watchdog_bite_threshold   ;

assign config_writable      = (~watchdog_lock_q)                                                                    ;
assign watchdog_enable_rise = (ctrl_wren) & (config_writable) & (i_bus_wdata[0]) & (~watchdog_enable_q)            ;
assign bark_byte_en         = {(4){(bus_write) & (bark_hit) & (config_writable)}} & i_bus_bmask                     ;
assign bite_byte_en         = {(4){(bus_write) & (bite_hit) & (config_writable)}} & i_bus_bmask                     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : watchdog_config_register
    if (!i_rstn) begin
        watchdog_enable_q      <= 1'b0 ;
        watchdog_bark_int_en_q <= 1'b0 ;
        watchdog_debug_freeze_q <= 1'b0 ;
        watchdog_tick_sel_q    <= 1'b0 ;
        watchdog_prescale_q    <= '0   ;
        watchdog_lock_q        <= 1'b0 ;
    end
    else begin
        if ((ctrl_wren) & (config_writable)) begin
            watchdog_enable_q      <= i_bus_wdata[0] ;
            watchdog_bark_int_en_q <= i_bus_wdata[1] ;
            watchdog_debug_freeze_q <= i_bus_wdata[2] ;
            watchdog_tick_sel_q    <= i_bus_wdata[3] ;
        end
        if ((presc_wren) & (config_writable)) watchdog_prescale_q <= i_bus_wdata[PRESCALE_WIDTH -1:0] ;
        if ((lock_wren) & (i_bus_wdata[0])) watchdog_lock_q <= 1'b1 ;
    end
end

prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_watchdog_bark_reg (
    .i_clk      (i_clk                    ),
    .i_rstn     (i_rstn                   ),
    .i_byte_en  (bark_byte_en             ),
    .i_d        (i_bus_wdata              ),
    .o_q        (watchdog_bark_threshold  )
);

prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_watchdog_bite_reg (
    .i_clk      (i_clk                    ),
    .i_rstn     (i_rstn                   ),
    .i_byte_en  (bite_byte_en             ),
    .i_d        (i_bus_wdata              ),
    .o_q        (watchdog_bite_threshold  )
);

logic                       watchdog_tick         ;
logic                       watchdog_frozen       ;
logic                       watchdog_tick_en      ;
logic                       watchdog_prescale_end ;
logic                       watchdog_count_en     ;
logic                       watchdog_pet          ;
logic                       watchdog_restart      ;
logic [PRESCALE_WIDTH -1:0] watchdog_phase_q      ;
logic [31:0]                watchdog_count        ;

assign watchdog_tick         = (watchdog_tick_sel_q) ? (i_wdt_tick) : (1'b1)                      ;
assign watchdog_frozen       = (watchdog_debug_freeze_q) & (i_hart_halted)                        ;
assign watchdog_tick_en      = (watchdog_enable_q) & (~watchdog_frozen) & (watchdog_tick)         ;
assign watchdog_prescale_end = (watchdog_phase_q >= watchdog_prescale_q)                          ;
assign watchdog_count_en     = (watchdog_tick_en) & (watchdog_prescale_end)                       ;
assign watchdog_pet          = (pet_wren) & (i_bus_wdata == `SYSCTL_WDOG_PET_KEY)                 ;
assign watchdog_restart      = (watchdog_pet) | (watchdog_enable_rise)                            ;

always_ff @(posedge i_clk, negedge i_rstn) begin : watchdog_prescaler_register
    if      (!i_rstn                ) watchdog_phase_q <= '0                         ;
    else if (watchdog_restart       ) watchdog_phase_q <= '0                         ;
    else if (watchdog_count_en      ) watchdog_phase_q <= '0                         ;
    else if (watchdog_tick_en       ) watchdog_phase_q <= watchdog_phase_q + 1'b1    ;
end

prim_up_counter #(.WIDTH(32)) u_watchdog_counter (
    .i_clk        (i_clk              ),
    .i_rstn       (i_rstn             ),
    .i_en         (watchdog_count_en  ),
    .i_load       (watchdog_restart   ),
    .i_load_data  (32'h0000_0000      ),
    .o_count      (watchdog_count     )
);

logic watchdog_bark_now    ;
logic watchdog_bite_now    ;
logic watchdog_bark_flag_q ;
logic watchdog_bite_flag_q ;

assign watchdog_bark_now = (watchdog_enable_q) & (watchdog_count >= watchdog_bark_threshold) ;
assign watchdog_bite_now = (watchdog_enable_q) & (watchdog_count >= watchdog_bite_threshold) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : watchdog_flag_register
    if (!i_rstn) begin
        watchdog_bark_flag_q <= 1'b0 ;
        watchdog_bite_flag_q <= 1'b0 ;
    end
    else begin
        if      (watchdog_bark_now                       ) watchdog_bark_flag_q <= 1'b1 ;
        else if ((status_wren) & (i_bus_wdata[0])        ) watchdog_bark_flag_q <= 1'b0 ;
        if      (watchdog_bite_now                       ) watchdog_bite_flag_q <= 1'b1 ;
    end
end

logic                    cause_rstn ;
logic [CAUSE_WIDTH -1:0] cause_set  ;
logic [CAUSE_WIDTH -1:0] cause_clr  ;
logic [CAUSE_WIDTH -1:0] cause_q    ;

assign cause_rstn = i_sys_rstn ;
assign cause_set  = {soft_reset_q, i_ndmreset, watchdog_bite_flag_q, 1'b0}                    ;
assign cause_clr  = {CAUSE_WIDTH{cause_wren}} & i_bus_wdata[CAUSE_WIDTH -1:0]                 ;

always_ff @(posedge i_clk, negedge cause_rstn) begin : reset_cause_register
    if (!cause_rstn) cause_q <= CAUSE_WIDTH'(1 << CAUSE_POR_BIT)       ;
    else             cause_q <= (cause_q & ~cause_clr) | cause_set     ;
end

logic [31:0] sysctl_rdata  ;
logic [31:0] clock_hz_read ;

assign clock_hz_read = CLOCK_HZ      ;

assign sysctl_rdata = ({(32){cause_hit }} & {28'h0, cause_q}                                         ) |
                      ({(32){ctrl_hit  }} & {28'h0, watchdog_tick_sel_q, watchdog_debug_freeze_q, watchdog_bark_int_en_q, watchdog_enable_q}) |
                      ({(32){lock_hit  }} & {31'h0, watchdog_lock_q}                                 ) |
                      ({(32){bark_hit  }} & watchdog_bark_threshold                                  ) |
                      ({(32){bite_hit  }} & watchdog_bite_threshold                                  ) |
                      ({(32){count_hit }} & watchdog_count                                           ) |
                      ({(32){status_hit}} & {31'h0, watchdog_bark_flag_q}                            ) |
                      ({(32){presc_hit }} & {16'h0, watchdog_prescale_q}                             ) |
                      ({(32){freq_hit  }} & clock_hz_read                                            ) ;

assign o_bus_rdata               = (i_bus_valid) ? sysctl_rdata : 32'h0000_0000                                                                        ;
assign o_bus_hit                 = (cause_hit) | (soft_hit) | (ctrl_hit) | (lock_hit) | (bark_hit) | (bite_hit) | (pet_hit) | (count_hit) | (status_hit) | (presc_hit) | (freq_hit) ;
assign o_watchdog_bark_interrupt = (watchdog_bark_flag_q) & (watchdog_bark_int_en_q)                                                                   ;
assign o_watchdog_bite           = (watchdog_bite_flag_q)                                                                                              ;
assign o_soft_reset              = (soft_reset_q)                                                                                                      ;

endmodule
