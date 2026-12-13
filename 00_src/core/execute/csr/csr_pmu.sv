/*
 * Filename    : csr_pmu.sv
 * Module Name : csr_pmu
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] Performance monitoring unit: Zihpm counters, Sscofpmf overflow / mode filter, Smcntrpmf.
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_pmu #(
    parameter int unsigned XLEN               = 32               ,
    parameter int unsigned NUM_CNT            = PMU_NUM_CNT      ,
    parameter bit          SKIP_WRITER_RETIRE = 1'b0
)(

    input  logic                         i_clk               ,
    input  logic                         i_rstn              ,

    input  logic [11:0]                  i_csr_addr          ,
    input  logic [XLEN -1:0]             i_csr_wdata         ,
    input  logic                         i_csr_wren          ,

    input  logic [PMU_EVT_NUM -1:0][1:0] i_events            ,
    input  priviledge_t                  i_curr_priv         ,
    input  logic [28:0]                  i_mcountinhibit_hpm ,
    input  logic                         i_freeze            ,

    output logic                         o_hit               ,
    output logic [XLEN -1:0]             o_rdata             ,
    output logic                         o_cycle_inhibit     ,
    output logic                         o_instret_inhibit   ,
    output logic                         o_lcofi_set
);

localparam bit IS_RV64 = (XLEN == 64) ;

logic [28:0][63:0] hpm_count        ;
logic [28:0][63:0] hpm_event        ;
logic [28:0]       hpm_overflow_new ;

genvar g ;
generate
    for (g = 0; g < 29; g++) begin : g_hpm
        if (g < NUM_CNT) begin : g_real
            csr_hpm_counter #(
                .XLEN                (XLEN               ),
                .INDEX               (g + 3              ),
                .SKIP_WRITER_RETIRE  (SKIP_WRITER_RETIRE )
            ) u_hpm_counter (
                .i_clk           (i_clk                                ),
                .i_rstn          (i_rstn                               ),
                .i_csr_waddr     (i_csr_addr                           ),
                .i_csr_wdata     (i_csr_wdata                          ),
                .i_csr_wren      (i_csr_wren                           ),
                .i_events        (i_events                             ),
                .i_curr_priv     (i_curr_priv                          ),
                .i_inhibit       ((i_mcountinhibit_hpm[g]) | (i_freeze)),
                .o_count         (hpm_count[g]                         ),
                .o_event         (hpm_event[g]                         ),
                .o_overflow_new  (hpm_overflow_new[g]                  )
            );
        end
        else begin : g_absent
            assign hpm_count[g]        = 64'h0 ;
            assign hpm_event[g]        = 64'h0 ;
            assign hpm_overflow_new[g] = 1'b0  ;
        end
    end
endgenerate

logic       cfg_wren_cycle   ;
logic       cfg_wren_instret ;
logic       cfg_wbit         ;
logic       cyclecfg_q       ;
logic       instretcfg_q     ;
logic       cycle_mode_inh   ;
logic       instret_mode_inh ;

assign cfg_wren_cycle   = (i_csr_wren) & (i_csr_addr == ((IS_RV64) ? CSR_ADDR_MCYCLECFG   : CSR_ADDR_MCYCLECFGH  )) ;
assign cfg_wren_instret = (i_csr_wren) & (i_csr_addr == ((IS_RV64) ? CSR_ADDR_MINSTRETCFG : CSR_ADDR_MINSTRETCFGH)) ;
assign cfg_wbit         = i_csr_wdata[XLEN -2] ;

prim_register #(.WIDTH(1)) u_cyclecfg_reg (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (cfg_wren_cycle ),
    .i_d     (cfg_wbit       ),
    .o_q     (cyclecfg_q     )
);

prim_register #(.WIDTH(1)) u_instretcfg_reg (
    .i_clk   (i_clk            ),
    .i_rstn  (i_rstn           ),
    .i_en    (cfg_wren_instret ),
    .i_d     (cfg_wbit         ),
    .o_q     (instretcfg_q     )
);

assign cycle_mode_inh   = (i_curr_priv == MACHINE) & (cyclecfg_q  ) ;
assign instret_mode_inh = (i_curr_priv == MACHINE) & (instretcfg_q) ;

logic [4:0]  addr_index  ;
logic [4:0]  slot        ;
logic        index_hpm   ;
logic        hit_cnt     ;
logic        hit_cnth    ;
logic        hit_evt     ;
logic        hit_evth    ;
logic        hit_cfg     ;
logic        hit_cfgh    ;
logic [63:0] cfg_read64  ;
logic [63:0] sel_count   ;
logic [63:0] sel_event   ;

assign addr_index = i_csr_addr[4:0]                                                                              ;
assign slot       = addr_index - 5'd3                                                                            ;
assign index_hpm  = (addr_index >= 5'd3)                                                                         ;
assign hit_cnt    = (index_hpm) & ((i_csr_addr[11:5] == 7'b1011_000) | (i_csr_addr[11:5] == 7'b1100_000))        ;
assign hit_cnth   = (index_hpm) & ((i_csr_addr[11:5] == 7'b1011_100) | (i_csr_addr[11:5] == 7'b1100_100)) & (~IS_RV64) ;
assign hit_evt    = (index_hpm) & (i_csr_addr[11:5] == 7'b0011_001)                                              ;
assign hit_evth   = (index_hpm) & (i_csr_addr[11:5] == 7'b0111_001) & (~IS_RV64)                                 ;
assign hit_cfg    = (i_csr_addr == CSR_ADDR_MCYCLECFG ) | (i_csr_addr == CSR_ADDR_MINSTRETCFG )                  ;
assign hit_cfgh   = ((i_csr_addr == CSR_ADDR_MCYCLECFGH) | (i_csr_addr == CSR_ADDR_MINSTRETCFGH)) & (~IS_RV64)   ;
assign sel_count  = hpm_count[slot]                                                                              ;
assign sel_event  = hpm_event[slot]                                                                              ;

always_comb begin : cfg_read_value
    if      (i_csr_addr[0]) cfg_read64 = {1'b0, cyclecfg_q,   62'h0} ;
    else                    cfg_read64 = {1'b0, instretcfg_q, 62'h0} ;
end

always_comb begin : pmu_read_multiplexer
    if      (hit_cnt ) o_rdata = XLEN'(sel_count)                     ;
    else if (hit_cnth) o_rdata = XLEN'(sel_count[63:32])              ;
    else if (hit_evt ) o_rdata = XLEN'(sel_event)                     ;
    else if (hit_evth) o_rdata = XLEN'(sel_event[63:32])              ;
    else if (hit_cfg ) o_rdata = (IS_RV64) ? XLEN'(cfg_read64) : '0   ;
    else if (hit_cfgh) o_rdata = XLEN'(cfg_read64[63:32])             ;
    else               o_rdata = '0                                   ;
end

assign o_hit             = (hit_cnt) | (hit_cnth) | (hit_evt) | (hit_evth) | (hit_cfg) | (hit_cfgh) ;
assign o_cycle_inhibit   = (cycle_mode_inh  ) | (i_freeze)                                                   ;
assign o_instret_inhibit = (instret_mode_inh) | (i_freeze)                                                   ;
assign o_lcofi_set       = (|hpm_overflow_new)                                                               ;

endmodule
