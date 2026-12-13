/*
 * Filename    : plic_interrupt_gateway.sv
 * Module Name : plic_interrupt_gateway
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Interrupt gateway of one PLIC source, plus the interrupt pending bit.
 */

`include "global_defines.svh"
module plic_interrupt_gateway (

    input  logic    i_clk               ,
    input  logic    i_rstn              ,
    input  logic    i_irq               ,

    input  logic    i_cfg_edge          ,
    input  logic    i_cfg_active_low    ,

    input  logic    i_claim             ,
    input  logic    i_complete          ,
    input  logic    i_test              ,

    output logic    o_ip                ,
    output logic    o_in_service        ,
    output logic    o_ready
);

logic forward      ;
logic ip_q         ;
logic in_service_q ;

logic irq_normalized ;
logic irq_sync1_q    ;
logic irq_sync2_q    ;
logic irq_level      ;
logic irq_level_q    ;
logic irq_rise       ;

assign irq_normalized = i_cfg_active_low ? ~i_irq : i_irq ;

always_ff @(posedge i_clk, negedge i_rstn) begin : irq_sync_register
    if (!i_rstn) begin
        irq_sync1_q <= 1'b0           ;
        irq_sync2_q <= 1'b0           ;
        irq_level_q <= 1'b0           ;
    end
    else begin
        irq_sync1_q <= irq_normalized ;
        irq_sync2_q <= irq_sync1_q    ;
        irq_level_q <= irq_level      ;
    end
end

assign irq_level = (irq_sync2_q             ) ;
assign irq_rise  = (irq_level & ~irq_level_q) ;

logic edge_pend_d ;
logic edge_pend_q ;
logic test_pend_d ;
logic test_pend_q ;
logic request     ;

assign edge_pend_d = (edge_pend_q | irq_rise) & ~forward ;
assign test_pend_d = (test_pend_q | i_test  ) & ~forward ;

always_ff @(posedge i_clk, negedge i_rstn) begin : edge_pend_register
    if (!i_rstn) edge_pend_q <= 1'b0        ;
    else         edge_pend_q <= edge_pend_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : test_pend_register
    if (!i_rstn) test_pend_q <= 1'b0        ;
    else         test_pend_q <= test_pend_d ;
end

assign request = (i_cfg_edge ? (irq_rise | edge_pend_q) : irq_level) | test_pend_q ;

logic ip_d         ;
logic in_service_d ;

assign forward      = (request & ~ip_q & ~in_service_q)      ;
assign ip_d         = (ip_q         | forward) & ~i_claim    ;
assign in_service_d = (in_service_q | i_claim) & ~i_complete ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ip_register
    if (!i_rstn) ip_q <= 1'b0 ;
    else         ip_q <= ip_d ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : in_service_register
    if (!i_rstn) in_service_q <= 1'b0         ;
    else         in_service_q <= in_service_d ;
end

assign o_ip         =  (ip_q               ) ;
assign o_in_service =  (in_service_q       ) ;
assign o_ready      = ~(ip_q | in_service_q) ;

`ifdef SIM
logic db_gw_level      ;
logic db_gw_rise       ;
logic db_gw_request    ;
logic db_gw_forward    ;
logic db_gw_edge_pend  ;
logic db_gw_ip         ;
logic db_gw_in_service ;

assign db_gw_level      = (irq_level   ) ;
assign db_gw_rise       = (irq_rise    ) ;
assign db_gw_request    = (request     ) ;
assign db_gw_forward    = (forward     ) ;
assign db_gw_edge_pend  = (edge_pend_q ) ;
assign db_gw_ip         = (ip_q        ) ;
assign db_gw_in_service = (in_service_q) ;
`endif

endmodule
