/*
 * Filename    : timer_reg.sv
 * Module Name : timer_reg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The programmer-visible model of the general purpose timer, on the simple memory bus.
 */

`include "global_defines.svh"
import timer_pkg::*;

module timer_reg #(
    parameter int unsigned NUM_CH    = `TIMER_NUM_CH     ,
    parameter int unsigned WIDTH     = `TIMER_COUNT_W    ,
    parameter int unsigned PSC_W     = `TIMER_PSC_W      ,
    parameter int unsigned PSCF_W    = `TIMER_PSCF_W     ,
    parameter int unsigned RCR_W     = `TIMER_RCR_W      ,
    parameter int unsigned DTG_W     = `TIMER_DTG_W      ,
    parameter logic [31:0] BASE_ADDR = `TIMER0_BASE_ADDR ,
    parameter logic [31:0] ADDR_MASK = `TIMER_ADDR_MASK  ,
    parameter logic [31:0] PERIPH_ID = `TIMER_PERIPH_ID  ,
    parameter logic [31:0] PCELL_ID  = `TIMER_PCELL_ID   ,
    parameter logic [31:0] ARR_RESET = `TIMER_ARR_RESET
)(

    input  logic                        i_clk               ,
    input  logic                        i_rstn              ,

    input  logic [31:0]                 i_bus_addr          ,
    input  logic [31:0]                 i_bus_wdata         ,
    input  logic [3:0]                  i_bus_bmask         ,
    input  logic                        i_bus_wren          ,
    input  logic                        i_bus_valid         ,
    output logic [31:0]                 o_bus_rdata         ,
    output logic                        o_bus_hit           ,

    output timer_cfg_t                  o_cfg               ,
    output timer_ch_cfg_t [NUM_CH -1:0] o_ch_cfg            ,
    output logic [PSC_W -1:0]           o_psc               ,
    output logic [PSCF_W -1:0]          o_pscf              ,
    output logic [WIDTH -1:0]           o_arr_active        ,
    output logic [WIDTH -1:0]           o_arr_next          ,
    output logic [RCR_W -1:0]           o_rcr_active        ,

    output logic                        o_reinit            ,
    output logic                        o_cnt_wr            ,
    output logic [WIDTH -1:0]           o_cnt_wdata         ,
    output logic [NUM_CH -1:0]          o_ccr_wr            ,
    output logic [NUM_CH *WIDTH -1:0]   o_ccr_wdata         ,
    output logic [NUM_CH -1:0]          o_ccg               ,
    output logic [NUM_CH -1:0]          o_cc_pending        ,

    input  logic [WIDTH -1:0]           i_cnt               ,
    input  logic                        i_dir               ,
    input  logic [RCR_W -1:0]           i_rep_cnt           ,
    input  logic                        i_run               ,
    input  logic                        i_tick              ,
    input  logic [NUM_CH *WIDTH -1:0]   i_ccr_read          ,
    input  logic [NUM_CH -1:0]          i_ocref             ,

    input  logic                        i_uev               ,
    input  logic                        i_uev_irq           ,
    input  logic                        i_ovf               ,
    input  logic                        i_unf               ,
    input  logic                        i_trg_event         ,
    input  logic                        i_trigger_start     ,
    input  logic                        i_slave_reinit      ,
    input  logic [NUM_CH -1:0]          i_cc_event          ,
    input  logic [NUM_CH -1:0]          i_cc_overcapture    ,
    input  logic                        i_brk_level         ,

    output logic                        o_intr              ,
    output logic [TIMER_INT_W -1:0]     o_intr_vec
);

localparam int unsigned       IntW          = TIMER_INT_W                                                ;
localparam logic [WIDTH -1:0] CNT_ZERO      = {WIDTH{1'b0}}                                              ;

localparam logic [11:0]       OFF_CR1       = 12'(`TIMER_CR1_OFFSET      )                               ;
localparam logic [11:0]       OFF_CR2       = 12'(`TIMER_CR2_OFFSET      )                               ;
localparam logic [11:0]       OFF_SMCR      = 12'(`TIMER_SMCR_OFFSET     )                               ;
localparam logic [11:0]       OFF_IMSC      = 12'(`TIMER_IMSC_OFFSET     )                               ;
localparam logic [11:0]       OFF_RIS       = 12'(`TIMER_RIS_OFFSET      )                               ;
localparam logic [11:0]       OFF_MIS       = 12'(`TIMER_MIS_OFFSET      )                               ;
localparam logic [11:0]       OFF_ICR       = 12'(`TIMER_ICR_OFFSET      )                               ;
localparam logic [11:0]       OFF_ISR       = 12'(`TIMER_ISR_OFFSET      )                               ;
localparam logic [11:0]       OFF_EGR       = 12'(`TIMER_EGR_OFFSET      )                               ;
localparam logic [11:0]       OFF_CCMR0     = 12'(`TIMER_CCMR0_OFFSET    )                               ;
localparam logic [11:0]       OFF_CCMR1     = 12'(`TIMER_CCMR1_OFFSET    )                               ;
localparam logic [11:0]       OFF_CCER      = 12'(`TIMER_CCER_OFFSET     )                               ;
localparam logic [11:0]       OFF_CNT       = 12'(`TIMER_CNT_OFFSET      )                               ;
localparam logic [11:0]       OFF_PSC       = 12'(`TIMER_PSC_OFFSET      )                               ;
localparam logic [11:0]       OFF_PSCF      = 12'(`TIMER_PSCF_OFFSET     )                               ;
localparam logic [11:0]       OFF_ARR       = 12'(`TIMER_ARR_OFFSET      )                               ;
localparam logic [11:0]       OFF_RCR       = 12'(`TIMER_RCR_OFFSET      )                               ;
localparam logic [11:0]       OFF_CCR0      = 12'(`TIMER_CCR0_OFFSET     )                               ;
localparam logic [11:0]       OFF_CCR1      = 12'(`TIMER_CCR1_OFFSET     )                               ;
localparam logic [11:0]       OFF_CCR2      = 12'(`TIMER_CCR2_OFFSET     )                               ;
localparam logic [11:0]       OFF_CCR3      = 12'(`TIMER_CCR3_OFFSET     )                               ;
localparam logic [11:0]       OFF_BDTR      = 12'(`TIMER_BDTR_OFFSET     )                               ;
localparam logic [11:0]       OFF_STAT      = 12'(`TIMER_STAT_OFFSET     )                               ;
localparam logic [11:0]       OFF_RCNT      = 12'(`TIMER_RCNT_OFFSET     )                               ;
localparam logic [11:0]       OFF_VERSION   = 12'(`TIMER_VERSION_OFFSET  )                               ;
localparam logic [11:0]       OFF_CFG       = 12'(`TIMER_CFG_OFFSET      )                               ;
localparam logic [11:0]       OFF_PERIPHID0 = 12'(`TIMER_PERIPHID0_OFFSET)                               ;
localparam logic [11:0]       OFF_PERIPHID1 = 12'(`TIMER_PERIPHID1_OFFSET)                               ;
localparam logic [11:0]       OFF_PERIPHID2 = 12'(`TIMER_PERIPHID2_OFFSET)                               ;
localparam logic [11:0]       OFF_PERIPHID3 = 12'(`TIMER_PERIPHID3_OFFSET)                               ;
localparam logic [11:0]       OFF_PCELLID0  = 12'(`TIMER_PCELLID0_OFFSET )                               ;
localparam logic [11:0]       OFF_PCELLID1  = 12'(`TIMER_PCELLID1_OFFSET )                               ;
localparam logic [11:0]       OFF_PCELLID2  = 12'(`TIMER_PCELLID2_OFFSET )                               ;
localparam logic [11:0]       OFF_PCELLID3  = 12'(`TIMER_PCELLID3_OFFSET )                               ;

logic        region_hit ;
logic        page_hit   ;
logic        aligned    ;
logic [11:0] offset     ;
logic        bus_write  ;
logic        bus_read   ;
logic [31:0] bus_wmask  ;
logic [31:0] wdata_lane ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                              ;
assign page_hit   = region_hit & (((i_bus_addr & ADDR_MASK) & ~`TIMER_REG_PAGE_MASK) == 32'h0)           ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                           ;
assign offset     = i_bus_addr[11:0] & 12'hFFC                                                           ;
assign bus_write  = i_bus_valid &  i_bus_wren & page_hit & aligned                                       ;
assign bus_read   = i_bus_valid & ~i_bus_wren & page_hit & aligned                                       ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}} ;

assign wdata_lane = (i_bus_wdata) & (bus_wmask)                                                          ;

assign o_bus_hit  = (region_hit) ;

localparam logic [31:0]       CH_ONES       = (32'h1 << NUM_CH) - 32'h1                                  ;

localparam logic [31:0]       MSK_CR1       = 32'h0000_03FF                                              ;
localparam logic [31:0]       MSK_CR2       = 32'h0000_000F | (CH_ONES << 8) | (CH_ONES << 16)           ;
localparam logic [31:0]       MSK_SMCR      = 32'h0000_FFF7                                              ;
localparam logic [31:0]       MSK_CCMR      = 32'h3FFF_3FFF                                              ;
localparam logic [31:0]       MSK_CCER      = (32'h1 << (4*NUM_CH)) - 32'h1                              ;
localparam logic [31:0]       MSK_PSC       = (32'h1 << PSC_W ) - 32'h1                                  ;
localparam logic [31:0]       MSK_PSCF      = (32'h1 << PSCF_W) - 32'h1                                  ;
localparam logic [31:0]       MSK_RCR       = (32'h1 << RCR_W ) - 32'h1                                  ;
localparam logic [31:0]       MSK_ARR       = (WIDTH >= 32) ? 32'hFFFF_FFFF : ((32'h1 << WIDTH) - 32'h1) ;
localparam logic [31:0]       MSK_BDTR      = 32'h000F_FCFF                                              ;
localparam logic [31:0]       MSK_INT       = 32'h0000_001F | (CH_ONES << `TIMER_INT_CC_LSB)
                                                   | (CH_ONES << `TIMER_INT_CCO_LSB);

localparam logic [31:0]       MSK_CCMR0     = MSK_CCMR & ((NUM_CH > 0) ? 32'h0000_FFFF : 32'h0)
                                              | (MSK_CCMR & ((NUM_CH > 1) ? 32'hFFFF_0000 : 32'h0));
localparam logic [31:0]       MSK_CCMR1     = MSK_CCMR & ((NUM_CH > 2) ? 32'h0000_FFFF : 32'h0)
                                              | (MSK_CCMR & ((NUM_CH > 3) ? 32'hFFFF_0000 : 32'h0));

logic wr_cr1   ;
logic wr_cr2   ;
logic wr_smcr  ;
logic wr_imsc  ;
logic wr_icr   ;
logic wr_isr   ;
logic wr_egr   ;
logic wr_ccmr0 ;
logic wr_ccmr1 ;
logic wr_ccer  ;
logic wr_cnt   ;
logic wr_psc   ;
logic wr_pscf  ;
logic wr_arr   ;
logic wr_rcr   ;
logic wr_bdtr  ;
logic wr_ccr0  ;
logic wr_ccr1  ;
logic wr_ccr2  ;
logic wr_ccr3  ;

assign wr_cr1   = bus_write & (offset == OFF_CR1  ) ;
assign wr_cr2   = bus_write & (offset == OFF_CR2  ) ;
assign wr_smcr  = bus_write & (offset == OFF_SMCR ) ;
assign wr_imsc  = bus_write & (offset == OFF_IMSC ) ;
assign wr_icr   = bus_write & (offset == OFF_ICR  ) ;
assign wr_isr   = bus_write & (offset == OFF_ISR  ) ;
assign wr_egr   = bus_write & (offset == OFF_EGR  ) ;
assign wr_ccmr0 = bus_write & (offset == OFF_CCMR0) ;
assign wr_ccmr1 = bus_write & (offset == OFF_CCMR1) ;
assign wr_ccer  = bus_write & (offset == OFF_CCER ) ;
assign wr_cnt   = bus_write & (offset == OFF_CNT  ) ;
assign wr_psc   = bus_write & (offset == OFF_PSC  ) ;
assign wr_pscf  = bus_write & (offset == OFF_PSCF ) ;
assign wr_arr   = bus_write & (offset == OFF_ARR  ) ;
assign wr_rcr   = bus_write & (offset == OFF_RCR  ) ;
assign wr_bdtr  = bus_write & (offset == OFF_BDTR ) ;
assign wr_ccr0  = bus_write & (offset == OFF_CCR0 ) ;
assign wr_ccr1  = bus_write & (offset == OFF_CCR1 ) ;
assign wr_ccr2  = bus_write & (offset == OFF_CCR2 ) ;
assign wr_ccr3  = bus_write & (offset == OFF_CCR3 ) ;

logic [31:0]       cr1_q     ;
logic [31:0]       cr2_q     ;
logic [31:0]       smcr_q    ;
logic [31:0]       ccmr0_q   ;
logic [31:0]       ccmr1_q   ;
logic [31:0]       ccer_q    ;
logic [31:0]       psc_q     ;
logic [31:0]       pscf_q    ;
logic [31:0]       rcr_pre_q ;
logic [31:0]       bdtr_q    ;
logic [IntW -1:0]  imsc_q    ;
logic [IntW -1:0]  ris_q     ;
logic [WIDTH -1:0] arr_pre_q ;
logic [WIDTH -1:0] arr_act_q ;
logic [RCR_W -1:0] rcr_act_q ;
logic              cen_q     ;
logic              moe_q     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : cr1_register
    if      (!i_rstn ) cr1_q <= `TIMER_CR1_RESET & MSK_CR1                       ;
    else if (wr_cr1  ) cr1_q <= ((cr1_q & ~bus_wmask) | wdata_lane) & MSK_CR1    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : cr2_register
    if      (!i_rstn ) cr2_q <= `TIMER_CR2_RESET & MSK_CR2                       ;
    else if (wr_cr2  ) cr2_q <= ((cr2_q & ~bus_wmask) | wdata_lane) & MSK_CR2    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : smcr_register
    if      (!i_rstn ) smcr_q <= 32'h0                                           ;
    else if (wr_smcr ) smcr_q <= ((smcr_q & ~bus_wmask) | wdata_lane) & MSK_SMCR ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ccmr0_register
    if      (!i_rstn ) ccmr0_q <= 32'h0                                             ;
    else if (wr_ccmr0) ccmr0_q <= ((ccmr0_q & ~bus_wmask) | wdata_lane) & MSK_CCMR0 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ccmr1_register
    if      (!i_rstn ) ccmr1_q <= 32'h0                                             ;
    else if (wr_ccmr1) ccmr1_q <= ((ccmr1_q & ~bus_wmask) | wdata_lane) & MSK_CCMR1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : ccer_register
    if      (!i_rstn ) ccer_q <= 32'h0                                           ;
    else if (wr_ccer ) ccer_q <= ((ccer_q & ~bus_wmask) | wdata_lane) & MSK_CCER ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : psc_register
    if      (!i_rstn ) psc_q <= 32'h0                                            ;
    else if (wr_psc  ) psc_q <= ((psc_q & ~bus_wmask) | wdata_lane) & MSK_PSC    ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pscf_register
    if      (!i_rstn ) pscf_q <= 32'h0                                           ;
    else if (wr_pscf ) pscf_q <= ((pscf_q & ~bus_wmask) | wdata_lane) & MSK_PSCF ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : rcr_preload_register
    if      (!i_rstn ) rcr_pre_q <= 32'h0                                             ;
    else if (wr_rcr  ) rcr_pre_q <= ((rcr_pre_q & ~bus_wmask) | wdata_lane) & MSK_RCR ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bdtr_register
    if      (!i_rstn ) bdtr_q <= `TIMER_BDTR_RESET & MSK_BDTR                    ;
    else if (wr_bdtr ) bdtr_q <= ((bdtr_q & ~bus_wmask) | wdata_lane) & MSK_BDTR ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : imsc_register
    if      (!i_rstn ) imsc_q <= '0                                                                                  ;
    else if (wr_imsc ) imsc_q <= IntW'(({{(32-IntW){1'b0}}, imsc_q } & ~bus_wmask) | wdata_lane) & IntW'(MSK_INT)   ;
end

logic cen_sw_write  ;
logic cen_opm_clear ;

assign cen_sw_write  = (wr_cr1 & i_bus_bmask[0])       ;
assign cen_opm_clear = (cr1_q[`TIMER_CR1_OPM] & i_uev) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : cen_register
    if      (!i_rstn        ) cen_q <= 1'b0                        ;
    else if (cen_sw_write   ) cen_q <= i_bus_wdata[`TIMER_CR1_CEN] ;
    else if (i_trigger_start) cen_q <= 1'b1                        ;
    else if (cen_opm_clear  ) cen_q <= 1'b0                        ;
end

logic brk_active    ;
logic brk_active_q  ;
logic brk_assert    ;
logic sw_bg         ;
logic brk_event     ;
logic moe_force_clr ;
logic moe_sw_write  ;
logic moe_auto_set  ;

assign brk_active = (bdtr_q[`TIMER_BDTR_BKE] & i_brk_level) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : break_delay_register
    if (!i_rstn) brk_active_q <= 1'b0       ;
    else         brk_active_q <= brk_active ;
end

assign brk_assert = (brk_active & ~brk_active_q) ;
assign brk_event  = (brk_assert | sw_bg        ) ;

assign moe_force_clr = (brk_active | sw_bg)                              ;
assign moe_sw_write  = (wr_bdtr & i_bus_bmask[1])                        ;
assign moe_auto_set  = (bdtr_q[`TIMER_BDTR_AOE] & i_uev & ~brk_active)   ;

always_ff @(posedge i_clk, negedge i_rstn) begin : moe_register
    if      (!i_rstn      ) moe_q <= 1'b0                         ;
    else if (moe_force_clr) moe_q <= 1'b0                         ;
    else if (moe_sw_write ) moe_q <= i_bus_wdata[`TIMER_BDTR_MOE] ;
    else if (moe_auto_set ) moe_q <= 1'b1                         ;
end

logic               sw_ug  ;
logic               sw_tg  ;
logic [NUM_CH -1:0] sw_ccg ;

assign sw_ug = (wr_egr & i_bus_bmask[0] & i_bus_wdata[`TIMER_EGR_UG]) ;
assign sw_tg = (wr_egr & i_bus_bmask[1] & i_bus_wdata[`TIMER_EGR_TG]) ;
assign sw_bg = (wr_egr & i_bus_bmask[1] & i_bus_wdata[`TIMER_EGR_BG]) ;

assign sw_ccg = (NUM_CH)'(i_bus_wdata >> `TIMER_EGR_CCG_LSB) & {NUM_CH{wr_egr & i_bus_bmask[0]}} ;

logic              arpe       ;
logic [WIDTH -1:0] arr_wdata  ;
logic [RCR_W -1:0] rcr_wdata  ;
logic              arr_act_en ;
logic [WIDTH -1:0] arr_act_d  ;
logic              rcr_act_en ;
logic [RCR_W -1:0] rcr_act_d  ;

assign arpe      = cr1_q[`TIMER_CR1_ARPE]                                                        ;
assign arr_wdata = WIDTH'(((32'(arr_pre_q) & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MSK_ARR) ;
assign rcr_wdata = RCR_W'(((rcr_pre_q      & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MSK_RCR) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : arr_preload_register
    if      (!i_rstn) arr_pre_q <= WIDTH'(ARR_RESET) ;
    else if (wr_arr ) arr_pre_q <= arr_wdata         ;
end

assign arr_act_en = (arpe ? i_uev     : wr_arr   ) ;
assign arr_act_d  = (arpe ? arr_pre_q : arr_wdata) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : arr_active_register
    if      (!i_rstn   ) arr_act_q <= WIDTH'(ARR_RESET) ;
    else if (arr_act_en) arr_act_q <= arr_act_d         ;
end

assign rcr_act_en = (arpe ? i_uev                 : wr_rcr   ) ;
assign rcr_act_d  = (arpe ? RCR_W'(rcr_pre_q)     : rcr_wdata) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : rcr_active_register
    if      (!i_rstn   ) rcr_act_q <= '0        ;
    else if (rcr_act_en) rcr_act_q <= rcr_act_d ;
end

logic [IntW -1:0] ris_set   ;
logic [IntW -1:0] ris_fixed ;
logic [IntW -1:0] ris_cc    ;
logic [IntW -1:0] ris_clr   ;
logic [IntW -1:0] isr_force ;
logic [IntW -1:0] mis       ;

assign isr_force = IntW'(wdata_lane) & {IntW{wr_isr}} ;
assign ris_clr   = IntW'(wdata_lane) & {IntW{wr_icr}} ;

always_comb begin : ris_fixed_sources
    ris_fixed                     = '0                  ;
    ris_fixed[`TIMER_INT_UPDATE]  = i_uev_irq           ;
    ris_fixed[`TIMER_INT_TRIGGER] = i_trg_event | sw_tg ;
    ris_fixed[`TIMER_INT_BREAK]   = brk_event           ;
    ris_fixed[`TIMER_INT_OVF]     = i_ovf               ;
    ris_fixed[`TIMER_INT_UNF]     = i_unf               ;
end

assign ris_cc  = (IntW'(i_cc_event) << `TIMER_INT_CC_LSB) | (IntW'(i_cc_overcapture) << `TIMER_INT_CCO_LSB) ;
assign ris_set = (ris_fixed) | (ris_cc) | (isr_force)                                                    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ris_register
    if (!i_rstn) ris_q <= '0                                                ;
    else         ris_q <= ((ris_q & ~ris_clr) | ris_set) & IntW'(MSK_INT)   ;
end

assign mis    = (ris_q & imsc_q) ;
assign o_intr = (|mis)           ;

always_comb begin : cfg_fields
    o_cfg        = '0                                ;
    o_cfg.cen    = cen_q                             ;
    o_cfg.udis   = cr1_q[`TIMER_CR1_UDIS]            ;
    o_cfg.urs    = cr1_q[`TIMER_CR1_URS]             ;
    o_cfg.opm    = cr1_q[`TIMER_CR1_OPM]             ;
    o_cfg.dir    = cr1_q[`TIMER_CR1_DIR]             ;
    o_cfg.cms    = cr1_q[`TIMER_CR1_CMS_LSB +: 2]    ;
    o_cfg.arpe   = cr1_q[`TIMER_CR1_ARPE]            ;
    o_cfg.dbgfrz = cr1_q[`TIMER_CR1_DBGFRZ]          ;
    o_cfg.ccpe   = cr1_q[`TIMER_CR1_CCPE]            ;
    o_cfg.mms    = cr2_q[`TIMER_CR2_MMS_LSB +: 3]    ;
    o_cfg.ti0s   = cr2_q[`TIMER_CR2_TI0S]            ;
    o_cfg.sms    = smcr_q[`TIMER_SMCR_SMS_LSB +: 3]  ;
    o_cfg.ts     = smcr_q[`TIMER_SMCR_TS_LSB +: 3]   ;
    o_cfg.msm    = smcr_q[`TIMER_SMCR_MSM]           ;
    o_cfg.etf    = smcr_q[`TIMER_SMCR_ETF_LSB +: 4]  ;
    o_cfg.etps   = smcr_q[`TIMER_SMCR_ETPS_LSB +: 2] ;
    o_cfg.etp    = smcr_q[`TIMER_SMCR_ETP]           ;
    o_cfg.ece    = smcr_q[`TIMER_SMCR_ECE]           ;
    o_cfg.dtg    = bdtr_q[`TIMER_BDTR_DTG_LSB +: 8]  ;
    o_cfg.ossi   = bdtr_q[`TIMER_BDTR_OSSI]          ;
    o_cfg.ossr   = bdtr_q[`TIMER_BDTR_OSSR]          ;
    o_cfg.bke    = bdtr_q[`TIMER_BDTR_BKE]           ;
    o_cfg.bkp    = bdtr_q[`TIMER_BDTR_BKP]           ;
    o_cfg.aoe    = bdtr_q[`TIMER_BDTR_AOE]           ;
    o_cfg.moe    = moe_q                             ;
    o_cfg.bkf    = bdtr_q[`TIMER_BDTR_BKF_LSB +: 4]  ;
end

logic [31:0] ccmr_word [TIMER_MAX_CH] ;

generate
    for (genvar g = 0; g < int'(NUM_CH); g = g + 1) begin : gen_ch_cfg
        localparam int unsigned CCMR_LSB = (g % 2) * `TIMER_CCMR_CH_STRIDE ;
        localparam int unsigned CCER_LSB = g * `TIMER_CCER_CH_STRIDE       ;

        assign ccmr_word[g]      = (g < 2) ? ccmr0_q : ccmr1_q                        ;
        assign o_ch_cfg[g].ccs   = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_CCS_LSB +: 2]   ;
        assign o_ch_cfg[g].ocpe  = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_OCPE]           ;
        assign o_ch_cfg[g].ocfe  = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_OCFE]           ;
        assign o_ch_cfg[g].ocm   = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_OCM_LSB +: 3]   ;
        assign o_ch_cfg[g].occe  = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_OCCE]           ;
        assign o_ch_cfg[g].icpsc = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_ICPSC_LSB +: 2] ;
        assign o_ch_cfg[g].icf   = ccmr_word[g][CCMR_LSB +`TIMER_CCMR_ICF_LSB +: 4]   ;
        assign o_ch_cfg[g].cce   = ccer_q[CCER_LSB +`TIMER_CCER_CCE]                  ;
        assign o_ch_cfg[g].ccp   = ccer_q[CCER_LSB +`TIMER_CCER_CCP]                  ;
        assign o_ch_cfg[g].ccne  = ccer_q[CCER_LSB +`TIMER_CCER_CCNE]                 ;
        assign o_ch_cfg[g].ccnp  = ccer_q[CCER_LSB +`TIMER_CCER_CCNP]                 ;
        assign o_ch_cfg[g].ois   = cr2_q[`TIMER_CR2_OIS_LSB +g]                       ;
        assign o_ch_cfg[g].oisn  = cr2_q[`TIMER_CR2_OISN_LSB +g]                      ;
    end
endgenerate

logic [TIMER_MAX_CH -1:0] ccr_wr_all                 ;
logic [WIDTH -1:0]        ccr_read_pad[TIMER_MAX_CH] ;

assign ccr_wr_all = {wr_ccr3, wr_ccr2, wr_ccr1, wr_ccr0} ;

generate
    for (genvar g = 0; g < int'(NUM_CH); g = g + 1) begin : gen_ccr_wr
        assign ccr_read_pad[g] = i_ccr_read[g *WIDTH +: WIDTH] ;
        assign o_ccr_wr[g]     = ccr_wr_all[g]                 ;
        assign o_ccr_wdata[g *WIDTH +: WIDTH] = WIDTH'(((32'(ccr_read_pad[g]) & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MSK_ARR) ;
    end
    for (genvar g = int'(NUM_CH); g < int'(TIMER_MAX_CH); g = g + 1) begin : gen_ccr_pad
        assign ccr_read_pad[g] = CNT_ZERO ;
    end
endgenerate

assign o_cnt_wr    = (wr_cnt)                                                                  ;
assign o_cnt_wdata = WIDTH'(((32'(i_cnt) & ~bus_wmask) | (i_bus_wdata & bus_wmask)) & MSK_ARR) ;
assign o_reinit    = (sw_ug | i_slave_reinit)                                                  ;
assign o_ccg       = (sw_ccg)                                                                  ;

assign o_cc_pending = (NUM_CH)'(ris_q >> `TIMER_INT_CC_LSB) ;

assign o_psc        = PSC_W'(psc_q )      ;
assign o_pscf       = PSCF_W'(pscf_q)     ;
assign o_arr_active = (arr_act_q)         ;
assign o_arr_next   = (arpe) ? arr_pre_q : arr_act_q ;
assign o_rcr_active = (rcr_act_q)         ;
assign o_intr_vec   = (mis)               ;

logic [31:0] cr1_rdata  ;
logic [31:0] stat_rdata ;
logic [31:0] stat_fixed ;
logic [31:0] cfg_rdata  ;

assign cr1_rdata = {cr1_q[31:1], cen_q} ;

always_comb begin : stat_fixed_bits
    stat_fixed                   = 32'h0      ;
    stat_fixed[`TIMER_STAT_RUN]  = i_run      ;
    stat_fixed[`TIMER_STAT_DIR]  = i_dir      ;
    stat_fixed[`TIMER_STAT_MOE]  = moe_q      ;
    stat_fixed[`TIMER_STAT_BRK]  = brk_active ;
    stat_fixed[`TIMER_STAT_TICK] = i_tick     ;
end

assign stat_rdata = (stat_fixed) | (32'(i_ocref) << `TIMER_STAT_OCREF_LSB) ;
assign cfg_rdata  = {8'h0, 8'(DTG_W), 8'(NUM_CH), 8'(WIDTH)}               ;

always_comb begin : read_mux
    if (!bus_read) o_bus_rdata = 32'h0 ;
    else begin
        case (offset)
            OFF_CR1       : o_bus_rdata = cr1_rdata                            ;
            OFF_CR2       : o_bus_rdata = cr2_q                                ;
            OFF_SMCR      : o_bus_rdata = smcr_q                               ;
            OFF_IMSC      : o_bus_rdata = {{(32-IntW){1'b0}}, imsc_q }         ;
            OFF_RIS       : o_bus_rdata = {{(32-IntW){1'b0}}, ris_q  }         ;
            OFF_MIS       : o_bus_rdata = {{(32-IntW){1'b0}}, mis    }         ;
            OFF_CCMR0     : o_bus_rdata = ccmr0_q                              ;
            OFF_CCMR1     : o_bus_rdata = ccmr1_q                              ;
            OFF_CCER      : o_bus_rdata = ccer_q                               ;
            OFF_CNT       : o_bus_rdata = 32'(i_cnt      )                     ;
            OFF_PSC       : o_bus_rdata = psc_q                                ;
            OFF_PSCF      : o_bus_rdata = pscf_q                               ;
            OFF_ARR       : o_bus_rdata = 32'(arr_pre_q  )                     ;
            OFF_RCR       : o_bus_rdata = rcr_pre_q                            ;
            OFF_CCR0      : o_bus_rdata = 32'(ccr_read_pad[0])                 ;
            OFF_CCR1      : o_bus_rdata = 32'(ccr_read_pad[1])                 ;
            OFF_CCR2      : o_bus_rdata = 32'(ccr_read_pad[2])                 ;
            OFF_CCR3      : o_bus_rdata = 32'(ccr_read_pad[3])                 ;
            OFF_BDTR      : o_bus_rdata = {bdtr_q[31:16], moe_q, bdtr_q[14:0]} ;
            OFF_STAT      : o_bus_rdata = stat_rdata                           ;
            OFF_RCNT      : o_bus_rdata = 32'(i_rep_cnt  )                     ;
            OFF_VERSION   : o_bus_rdata = { 8'(NUM_CH)             ,
                                            `TIMER_VERSION_MAJOR   ,
                                            `TIMER_VERSION_MINOR   ,
                                            `TIMER_VERSION_PATCH   };
            OFF_CFG       : o_bus_rdata = cfg_rdata                            ;
            OFF_PERIPHID0 : o_bus_rdata = {24'h0, PERIPH_ID[7: 0]}             ;
            OFF_PERIPHID1 : o_bus_rdata = {24'h0, PERIPH_ID[15: 8]}            ;
            OFF_PERIPHID2 : o_bus_rdata = {24'h0, PERIPH_ID[23:16]}            ;
            OFF_PERIPHID3 : o_bus_rdata = {24'h0, PERIPH_ID[31:24]}            ;
            OFF_PCELLID0  : o_bus_rdata = {24'h0, PCELL_ID [7: 0]}             ;
            OFF_PCELLID1  : o_bus_rdata = {24'h0, PCELL_ID [15: 8]}            ;
            OFF_PCELLID2  : o_bus_rdata = {24'h0, PCELL_ID [23:16]}            ;
            OFF_PCELLID3  : o_bus_rdata = {24'h0, PCELL_ID [31:24]}            ;
            default       : o_bus_rdata = 32'h0                                ;
        endcase
    end
end

`ifdef SIM

localparam int unsigned NUM_OFFSET = 34 ;
localparam logic [11:0] ALL_OFFSET [NUM_OFFSET] = '{
    OFF_CR1, OFF_CR2, OFF_SMCR, OFF_IMSC, OFF_RIS, OFF_MIS, OFF_ICR, OFF_ISR, OFF_EGR, OFF_CCMR0, OFF_CCMR1, OFF_CCER, OFF_CNT,
    OFF_PSC, OFF_PSCF, OFF_ARR, OFF_RCR, OFF_CCR0, OFF_CCR1, OFF_CCR2, OFF_CCR3, OFF_BDTR, OFF_STAT, OFF_RCNT, OFF_VERSION, OFF_CFG,
    OFF_PERIPHID0, OFF_PERIPHID1, OFF_PERIPHID2, OFF_PERIPHID3, OFF_PCELLID0, OFF_PCELLID1, OFF_PCELLID2, OFF_PCELLID3} ;

initial begin : offset_checks
    for (int i = 0; i < NUM_OFFSET; i++) begin
        if (ALL_OFFSET[i][1:0] != 2'b00) $fatal(1, "timer_reg: register offset %0d (0x%03h) is not word aligned", i, ALL_OFFSET[i]) ;
        for (int j = i + 1; j < NUM_OFFSET; j++) begin
            if (ALL_OFFSET[i] == ALL_OFFSET[j]) $fatal(1, "timer_reg: register offsets %0d and %0d collide at 0x%03h", i, j, ALL_OFFSET[i]) ;
        end
    end
end
`endif

`ifdef SIM

logic [31:0]       db_reg_cr1     ;
logic [IntW -1:0]  db_reg_ris     ;
logic [IntW -1:0]  db_reg_mis     ;
logic              db_reg_cen     ;
logic              db_reg_moe     ;
logic              db_reg_brk     ;
logic [WIDTH -1:0] db_reg_arr_act ;

assign db_reg_cr1     = (cr1_rdata ) ;
assign db_reg_ris     = (ris_q     ) ;
assign db_reg_mis     = (mis       ) ;
assign db_reg_cen     = (cen_q     ) ;
assign db_reg_moe     = (moe_q     ) ;
assign db_reg_brk     = (brk_active) ;
assign db_reg_arr_act = (arr_act_q ) ;
`endif

endmodule
