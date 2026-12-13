/*
 * Filename    : csr_hpm_counter.sv
 * Module Name : csr_hpm_counter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] One hardware performance monitor: mhpmcounterN and mhpmeventN (Zihpm + Sscofpmf).
 */

`include "global_defines.svh"
import riscv_csr_pkg::*;

module csr_hpm_counter #(
    parameter int unsigned XLEN               = 32   ,
    parameter int unsigned INDEX              = 3    ,
    parameter bit          SKIP_WRITER_RETIRE = 1'b0
)(

    input  logic                         i_clk          ,
    input  logic                         i_rstn         ,

    input  logic [11:0]                  i_csr_waddr    ,
    input  logic [XLEN -1:0]             i_csr_wdata    ,
    input  logic                         i_csr_wren     ,

    input  logic [PMU_EVT_NUM -1:0][1:0] i_events       ,
    input  priviledge_t                  i_curr_priv    ,
    input  logic                         i_inhibit      ,

    output logic [63:0]                  o_count        ,
    output logic [63:0]                  o_event        ,
    output logic                         o_overflow_new
);

localparam logic [11:0] CNT_ADDR  = 12'hB00 + 12'(INDEX) ;
localparam logic [11:0] CNTH_ADDR = 12'hB80 + 12'(INDEX) ;
localparam logic [11:0] EVT_ADDR  = 12'h320 + 12'(INDEX) ;
localparam logic [11:0] EVTH_ADDR = 12'h720 + 12'(INDEX) ;
localparam int unsigned EVT_SEL_W = $clog2(PMU_EVT_NUM)  ;
localparam bit          IS_RV64   = (XLEN == 64)         ;

logic [63:0]           wdata64     ;
logic                  cnt_lo_wren ;
logic                  cnt_hi_wren ;
logic                  cnt_wren    ;
logic                  evt_lo_wren ;
logic                  evt_hi_wren ;
logic [5:0]            evt_hi_bits ;

assign wdata64     = 64'(i_csr_wdata)                                            ;
assign cnt_lo_wren = (i_csr_wren) & (i_csr_waddr == CNT_ADDR )                   ;
assign cnt_hi_wren = (i_csr_wren) & (i_csr_waddr == CNTH_ADDR) & (~IS_RV64)      ;
assign cnt_wren    = (cnt_lo_wren) | (cnt_hi_wren)                               ;
assign evt_lo_wren = (i_csr_wren) & (i_csr_waddr == EVT_ADDR )                   ;
assign evt_hi_wren = (IS_RV64) ? (evt_lo_wren) : ((i_csr_wren) & (i_csr_waddr == EVTH_ADDR)) ;
assign evt_hi_bits = i_csr_wdata[XLEN -1 -: 6]                                   ;

logic [7:0] evt_id_d ;
logic [7:0] evt_id_q ;
logic       minh_d   ;
logic       minh_q   ;

always_comb begin : event_id_legalize
    if      (wdata64[7:0] < 8'(PMU_EVT_NUM)) evt_id_d = wdata64[7:0] ;
    else                                     evt_id_d = 8'h00        ;
end

assign minh_d = (evt_hi_bits[4]) ;

prim_register #(.WIDTH(8)) u_evt_id_reg (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (evt_lo_wren ),
    .i_d     (evt_id_d    ),
    .o_q     (evt_id_q    )
);

prim_register #(.WIDTH(1)) u_evt_inh_reg (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (evt_hi_wren ),
    .i_d     (minh_d      ),
    .o_q     (minh_q      )
);

logic [1:0]  evt_count    ;
logic        mode_inhibit ;
logic        counting     ;
logic        retire_now   ;
logic        skip_q       ;
logic        skip_now     ;
logic [63:0] cnt_step     ;
logic [63:0] cnt_sum      ;
logic        cnt_carry    ;
logic [63:0] cnt_d        ;
logic [63:0] cnt_q        ;
logic        cnt_update   ;
logic        overflow_now ;

assign evt_count    = i_events[evt_id_q[EVT_SEL_W -1:0]]                                                           ;
assign mode_inhibit = (i_curr_priv == MACHINE) & (minh_q)                                                          ;
assign counting     = (evt_count != 2'd0) & (~i_inhibit) & (~mode_inhibit)                                         ;
assign retire_now   = (i_events[PMU_EVT_INSTRET] != 2'd0)                                                          ;
assign skip_now     = (SKIP_WRITER_RETIRE) & (skip_q) & (counting) & (~cnt_wren) & (evt_id_q == PMU_EVT_INSTRET) ;
assign cnt_step     = {62'h0, evt_count - {1'b0, skip_now}}                                                        ;
assign cnt_update   = (cnt_wren) | (counting)                                                                      ;
assign overflow_now = (counting) & (cnt_carry) & (~cnt_wren)                                                       ;

always_ff @(posedge i_clk, negedge i_rstn) begin : writer_skip_register
    if      (!i_rstn   ) skip_q <= 1'b0 ;
    else if (cnt_wren  ) skip_q <= 1'b1 ;
    else if (retire_now) skip_q <= 1'b0 ;
end

prim_adder_64bit u_cnt_incrementer (
    .i_a     (cnt_q     ),
    .i_b     (cnt_step  ),
    .i_sub   (1'b0      ),
    .o_sum   (cnt_sum   ),
    .o_cout  (cnt_carry )
);

always_comb begin : counter_next_value
    if      (cnt_lo_wren & IS_RV64) cnt_d = wdata64                         ;
    else if (cnt_lo_wren          ) cnt_d = {cnt_q[63:32], wdata64[31:0]}   ;
    else if (cnt_hi_wren          ) cnt_d = {wdata64[31:0], cnt_q[31:0]}    ;
    else                            cnt_d = cnt_sum                         ;
end

prim_register #(.WIDTH(64)) u_cnt_reg (
    .i_clk   (i_clk      ),
    .i_rstn  (i_rstn     ),
    .i_en    (cnt_update ),
    .i_d     (cnt_d      ),
    .o_q     (cnt_q      )
);

logic of_d ;
logic of_q ;

always_comb begin : overflow_flag_next
    if      (evt_hi_wren) of_d = (evt_hi_bits[5]) | (overflow_now) ;
    else                  of_d = (of_q          ) | (overflow_now) ;
end

prim_register #(.WIDTH(1)) u_of_reg (
    .i_clk   (i_clk  ),
    .i_rstn  (i_rstn ),
    .i_en    (1'b1   ),
    .i_d     (of_d   ),
    .o_q     (of_q   )
);

assign o_count        = cnt_q                                                    ;
assign o_event        = {of_q, minh_q, 4'b0000, 50'h0, evt_id_q}   ;
assign o_overflow_new = (overflow_now) & (~of_q)                                 ;

`ifdef SIM
    logic [7:0] db_evt_id ;
    logic       db_of     ;
    logic       db_minh   ;

    always_comb begin
        db_evt_id = evt_id_q ;
        db_of     = of_q     ;
        db_minh   = minh_q   ;
    end
`endif

endmodule
