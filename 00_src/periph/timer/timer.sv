/*
 * Filename    : timer.sv
 * Module Name : timer
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : General purpose / advanced control timer, on the simple memory bus.
 */

`include "global_defines.svh"
import timer_pkg::*;

module timer #(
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

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,

    input  logic [31:0]                 i_bus_addr     ,
    input  logic [31:0]                 i_bus_wdata    ,
    input  logic [3:0]                  i_bus_bmask    ,
    input  logic                        i_bus_wren     ,
    input  logic                        i_bus_valid    ,
    output logic [31:0]                 o_bus_rdata    ,
    output logic                        o_bus_hit      ,

    input  logic [NUM_CH -1:0]          i_ti           ,
    input  logic                        i_etr          ,
    input  logic                        i_brk          ,
    input  logic                        i_trgi         ,
    output logic [NUM_CH -1:0]          o_ch           ,
    output logic [NUM_CH -1:0]          o_chn          ,
    output logic                        o_trgo         ,

    input  logic                        i_dbg_halt     ,

    output logic                        o_intr         ,
    output logic [TIMER_INT_W -1:0]     o_intr_vec
);

timer_cfg_t                         cfg            ;
timer_ch_cfg_t [NUM_CH -1:0]        ch_cfg         ;
logic          [PSC_W -1:0]         psc            ;
logic          [PSCF_W -1:0]        pscf           ;
logic          [WIDTH -1:0]         arr_active     ;
logic          [WIDTH -1:0]         arr_next       ;
logic          [RCR_W -1:0]         rcr_active     ;
logic                               reinit         ;
logic                               cnt_wr         ;
logic          [WIDTH -1:0]         cnt_wdata      ;
logic          [NUM_CH -1:0]        ccr_wr         ;
logic          [NUM_CH *WIDTH -1:0] ccr_wdata      ;
logic          [NUM_CH -1:0]        ccg            ;
logic          [NUM_CH -1:0]        cc_pending     ;
logic          [WIDTH -1:0]         cnt            ;
logic                               dir            ;
logic          [RCR_W -1:0]         rep_cnt        ;
logic                               uev            ;
logic                               uev_irq        ;
logic                               ovf            ;
logic                               unf            ;
logic                               run            ;
logic                               clk_event      ;
logic                               psc_en         ;
logic                               tick           ;
logic                               slave_reinit   ;
logic                               dir_ext_en     ;
logic                               dir_ext        ;
logic                               trg_event      ;
logic                               trigger_start  ;
logic                               trgi_sel       ;
logic          [NUM_CH *WIDTH -1:0] ccr_read       ;
logic          [NUM_CH -1:0]        cc_event       ;
logic          [NUM_CH -1:0]        cc_overcapture ;
logic          [NUM_CH -1:0]        ocref          ;
logic          [NUM_CH -1:0]        ti_level       ;
logic          [NUM_CH -1:0]        ti_rise        ;
logic          [NUM_CH -1:0]        ti_fall        ;
logic          [NUM_CH -1:0]        ch_rise        ;
logic          [NUM_CH -1:0]        ch_fall        ;
logic                               etr_level      ;
logic                               etr_rise       ;
logic                               trgi_level     ;
logic                               trgi_rise      ;
logic                               trgi_fall      ;
logic                               brk_level      ;
logic                               brk_level_f    ;
logic                               bkp_q          ;
logic [TIMER_FILT_W +1:0]           brk_hold       ;
logic                               cen_eff        ;

logic [NUM_CH -1:0] ti_raw ;

generate
    if (NUM_CH > 1) begin : gen_ti0s

        logic [NUM_CH -1:0] ti_meta_q ;
        logic [NUM_CH -1:0] ti_sync_q ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : hall_input_synchroniser
            if (!i_rstn) {ti_sync_q, ti_meta_q} <= {(2*NUM_CH){1'b0}}   ;
            else         {ti_sync_q, ti_meta_q} <= {ti_meta_q, i_ti}    ;
        end

        assign ti_raw[0] = (cfg.ti0s) ? (^ti_sync_q) : i_ti[0] ;
    end
    else begin : gen_no_ti0s
        assign ti_raw[0] = i_ti[0] ;
    end

    for (genvar g = 1; g < int'(NUM_CH); g = g + 1) begin : gen_ti_raw
        assign ti_raw[g] = i_ti[g] ;
    end

    for (genvar g = 0; g < int'(NUM_CH); g = g + 1) begin : gen_ti_filter
        timer_edge_filter u_ti_filter (
            .i_clk       (i_clk          ),
            .i_rstn      (i_rstn         ),
            .i_pin       (ti_raw     [g] ),
            .i_polarity  (1'b0           ),
            .i_code      (ch_cfg[g].icf  ),
            .o_level     (ti_level   [g] ),
            .o_rise      (ti_rise    [g] ),
            .o_fall      (ti_fall    [g] )
        );
    end
endgenerate

timer_edge_filter u_etr_filter (
    .i_clk       (i_clk     ),
    .i_rstn      (i_rstn    ),
    .i_pin       (i_etr     ),
    .i_polarity  (cfg.etp   ),
    .i_code      (cfg.etf   ),
    .o_level     (etr_level ),
    .o_rise      (etr_rise  ),
    .o_fall      (          )
);

timer_edge_filter u_brk_filter (
    .i_clk       (i_clk     ),
    .i_rstn      (i_rstn    ),
    .i_pin       (i_brk     ),
    .i_polarity  (~cfg.bkp  ),
    .i_code      (cfg.bkf   ),
    .o_level     (brk_level_f),
    .o_rise      (          ),
    .o_fall      (          )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : brk_hold_register
    if      (!i_rstn                  ) brk_hold <= '0                                        ;
    else if (cfg.bkp != bkp_q         ) brk_hold <= (TIMER_FILT_W+2)'(3) + ((cfg.bkf == 4'd0) ? (TIMER_FILT_W+2)'(1) : ((TIMER_FILT_W+2)'(1) << cfg.bkf)) ;
    else if (brk_hold != '0           ) brk_hold <= brk_hold - 1'b1                           ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : bkp_delay_register
    if (!i_rstn) bkp_q <= 1'b0    ;
    else         bkp_q <= cfg.bkp ;
end

assign brk_level = (brk_level_f) & (brk_hold == '0) & (cfg.bkp == bkp_q) ;

timer_edge_filter u_trgi_filter (
    .i_clk       (i_clk      ),
    .i_rstn      (i_rstn     ),
    .i_pin       (i_trgi     ),
    .i_polarity  (1'b0       ),
    .i_code      (4'd0       ),
    .o_level     (trgi_level ),
    .o_rise      (trgi_rise  ),
    .o_fall      (trgi_fall  )
);

assign cen_eff = (cfg.cen & ~(cfg.dbgfrz & i_dbg_halt)) ;

timer_slave_ctrl #(
    .NUM_CH  (NUM_CH )
) u_slave_ctrl (
    .i_clk            (i_clk         ),
    .i_rstn           (i_rstn        ),
    .i_cfg            (cfg           ),
    .i_ti_level       (ti_level      ),
    .i_ti_rise        (ti_rise       ),
    .i_ti_fall        (ti_fall       ),
    .i_etr_level      (etr_level     ),
    .i_etr_rise       (etr_rise      ),
    .i_trgi_level     (trgi_level    ),
    .i_trgi_rise      (trgi_rise     ),
    .i_trgi_fall      (trgi_fall     ),
    .i_cen            (cen_eff       ),
    .o_run            (run           ),
    .o_clk_event      (clk_event     ),
    .o_reinit         (slave_reinit  ),
    .o_dir_ext_en     (dir_ext_en    ),
    .o_dir_ext        (dir_ext       ),
    .o_trg_event      (trg_event     ),
    .o_trigger_start  (trigger_start ),
    .o_trgi_out       (trgi_sel      )
);

assign psc_en = (run & clk_event) ;

timer_prescaler #(
    .PSC_W   (PSC_W  ),
    .FRAC_W  (PSCF_W )
) u_prescaler (
    .i_clk       (i_clk  ),
    .i_rstn      (i_rstn ),
    .i_en        (psc_en ),
    .i_reload    (reinit ),
    .i_div_int   (psc    ),
    .i_div_frac  (pscf   ),
    .o_tick      (tick   )
);

timer_counter #(
    .WIDTH  (WIDTH ),
    .RCR_W  (RCR_W )
) u_counter (
    .i_clk         (i_clk      ),
    .i_rstn        (i_rstn     ),
    .i_tick        (tick       ),
    .i_dir_cfg     (cfg.dir    ),
    .i_cms         (cfg.cms    ),
    .i_dir_ext_en  (dir_ext_en ),
    .i_dir_ext     (dir_ext    ),
    .i_arr         (arr_active ),
    .i_arr_next    (arr_next   ),
    .i_rcr         (rcr_active ),
    .i_udis        (cfg.udis   ),
    .i_urs         (cfg.urs    ),
    .i_reinit      (reinit     ),
    .i_cnt_wr      (cnt_wr     ),
    .i_cnt_wdata   (cnt_wdata  ),
    .o_cnt         (cnt        ),
    .o_dir         (dir        ),
    .o_rep_cnt     (rep_cnt    ),
    .o_ovf         (ovf        ),
    .o_unf         (unf        ),
    .o_uev         (uev        ),
    .o_uev_irq     (uev_irq    )
);

logic trc_level_q ;
logic trc_rise    ;
logic trc_fall    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : trc_delay_register
    if (!i_rstn) trc_level_q <= 1'b0     ;
    else         trc_level_q <= trgi_sel ;
end

assign trc_rise = ( trgi_sel & ~trc_level_q) ;
assign trc_fall = (~trgi_sel &  trc_level_q) ;

generate
    for (genvar g = 0; g < int'(NUM_CH); g = g + 1) begin : gen_channel
        localparam int unsigned PAIR = (g ^ 1) ;
        logic pair_rise ;
        logic pair_fall ;

        if (PAIR < NUM_CH) begin : gen_pair_exists
            assign pair_rise = ti_rise[PAIR] ;
            assign pair_fall = ti_fall[PAIR] ;
        end
        else begin : gen_pair_absent
            assign pair_rise = 1'b0 ;
            assign pair_fall = 1'b0 ;
        end

        always_comb begin : channel_edge_select
            case (ch_cfg[g].ccs)
                `TIMER_CCS_INPUT_PAIR : begin
                    ch_rise[g] = pair_rise ;
                    ch_fall[g] = pair_fall ;
                end
                `TIMER_CCS_INPUT_TRC  : begin
                    ch_rise[g] = trc_rise ;
                    ch_fall[g] = trc_fall ;
                end
                default               : begin
                    ch_rise[g] = ti_rise[g] ;
                    ch_fall[g] = ti_fall[g] ;
                end
            endcase
        end

        timer_channel #(
            .WIDTH  (WIDTH ),
            .DTG_W  (DTG_W )
        ) u_channel (
            .i_clk             (i_clk                                ),
            .i_rstn            (i_rstn                               ),
            .i_cnt             (cnt                                  ),
            .i_tick            (tick                                 ),
            .i_uev             (uev                                  ),
            .i_cfg             (ch_cfg           [g]                 ),
            .i_ccpe_glb        (cfg.ccpe                             ),
            .i_moe             (cfg.moe                              ),
            .i_ossr            (cfg.ossr                             ),
            .i_ossi            (cfg.ossi                             ),
            .i_dtg             (cfg.dtg                              ),
            .i_etrf            (etr_level                            ),
            .i_ccr_wr          (ccr_wr           [g]                 ),
            .i_ccr_wdata       (ccr_wdata        [g *WIDTH +: WIDTH] ),
            .i_ccg             (ccg              [g]                 ),
            .i_cc_pending      (cc_pending       [g]                 ),
            .i_ti_rise         (ch_rise          [g]                 ),
            .i_ti_fall         (ch_fall          [g]                 ),
            .o_ccr_read        (ccr_read         [g *WIDTH +: WIDTH] ),
            .o_ccr_active      (                                     ),
            .o_cc_event        (cc_event         [g]                 ),
            .o_cc_overcapture  (cc_overcapture   [g]                 ),
            .o_ocref           (ocref            [g]                 ),
            .o_ch              (o_ch             [g]                 ),
            .o_chn             (o_chn            [g]                 )
        );
    end
endgenerate

logic                     ocref_sel ;
logic                     cmp_pulse ;
logic [TIMER_MAX_CH -1:0] ocref_pad ;
logic                     trgo_d    ;

assign cmp_pulse = (|cc_event)                       ;
assign ocref_pad = (TIMER_MAX_CH)'(ocref)            ;

always_comb begin : ocref_select
    case (cfg.mms)
        `TIMER_MMS_OC0REF : ocref_sel = ocref_pad[0] ;
        `TIMER_MMS_OC1REF : ocref_sel = ocref_pad[1] ;
        `TIMER_MMS_OC2REF : ocref_sel = ocref_pad[2] ;
        `TIMER_MMS_OC3REF : ocref_sel = ocref_pad[3] ;
        default           : ocref_sel = 1'b0         ;
    endcase
end

always_comb begin : trgo_select
    case (cfg.mms)
        `TIMER_MMS_RESET     : trgo_d = reinit    ;
        `TIMER_MMS_ENABLE    : trgo_d = run       ;
        `TIMER_MMS_UPDATE    : trgo_d = uev       ;
        `TIMER_MMS_CMP_PULSE : trgo_d = cmp_pulse ;
        default              : trgo_d = ocref_sel ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : trgo_register
    if (!i_rstn) o_trgo <= 1'b0   ;
    else         o_trgo <= trgo_d ;
end

timer_reg #(
    .NUM_CH     (NUM_CH    ),
    .WIDTH      (WIDTH     ),
    .PSC_W      (PSC_W     ),
    .PSCF_W     (PSCF_W    ),
    .RCR_W      (RCR_W     ),
    .DTG_W      (DTG_W     ),
    .BASE_ADDR  (BASE_ADDR ),
    .ADDR_MASK  (ADDR_MASK ),
    .PERIPH_ID  (PERIPH_ID ),
    .PCELL_ID   (PCELL_ID  ),
    .ARR_RESET  (ARR_RESET )
) u_reg (
    .i_clk             (i_clk          ),
    .i_rstn            (i_rstn         ),
    .i_bus_addr        (i_bus_addr     ),
    .i_bus_wdata       (i_bus_wdata    ),
    .i_bus_bmask       (i_bus_bmask    ),
    .i_bus_wren        (i_bus_wren     ),
    .i_bus_valid       (i_bus_valid    ),
    .o_bus_rdata       (o_bus_rdata    ),
    .o_bus_hit         (o_bus_hit      ),
    .o_cfg             (cfg            ),
    .o_ch_cfg          (ch_cfg         ),
    .o_psc             (psc            ),
    .o_pscf            (pscf           ),
    .o_arr_active      (arr_active     ),
    .o_arr_next        (arr_next       ),
    .o_rcr_active      (rcr_active     ),
    .o_reinit          (reinit         ),
    .o_cnt_wr          (cnt_wr         ),
    .o_cnt_wdata       (cnt_wdata      ),
    .o_ccr_wr          (ccr_wr         ),
    .o_ccr_wdata       (ccr_wdata      ),
    .o_ccg             (ccg            ),
    .o_cc_pending      (cc_pending     ),
    .i_cnt             (cnt            ),
    .i_dir             (dir            ),
    .i_rep_cnt         (rep_cnt        ),
    .i_run             (run            ),
    .i_tick            (tick           ),
    .i_ccr_read        (ccr_read       ),
    .i_ocref           (ocref          ),
    .i_uev             (uev            ),
    .i_uev_irq         (uev_irq        ),
    .i_ovf             (ovf            ),
    .i_unf             (unf            ),
    .i_trg_event       (trg_event      ),
    .i_trigger_start   (trigger_start  ),
    .i_slave_reinit    (slave_reinit   ),
    .i_cc_event        (cc_event       ),
    .i_cc_overcapture  (cc_overcapture ),
    .i_brk_level       (brk_level      ),
    .o_intr            (o_intr         ),
    .o_intr_vec        (o_intr_vec     )
);

`ifdef SIM

logic [WIDTH -1:0]  db_tmr_cnt  ;
logic               db_tmr_tick ;
logic               db_tmr_run  ;
logic               db_tmr_uev  ;
logic               db_tmr_intr ;
logic [NUM_CH -1:0] db_tmr_ch   ;
logic [NUM_CH -1:0] db_tmr_chn  ;

assign db_tmr_cnt  = (cnt    ) ;
assign db_tmr_tick = (tick   ) ;
assign db_tmr_run  = (run    ) ;
assign db_tmr_uev  = (uev    ) ;
assign db_tmr_intr = (o_intr ) ;
assign db_tmr_ch   = (o_ch   ) ;
assign db_tmr_chn  = (o_chn  ) ;
`endif

endmodule
