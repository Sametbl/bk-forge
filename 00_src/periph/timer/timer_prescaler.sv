/*
 * Filename    : timer_prescaler.sv
 * Module Name : timer_prescaler
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Fractional clock divider that produces the counting tick of the timer.
 */

`include "global_defines.svh"

module timer_prescaler #(
    parameter int unsigned PSC_W  = `TIMER_PSC_W  ,
    parameter int unsigned FRAC_W = `TIMER_PSCF_W
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  logic                   i_en           ,
    input  logic                   i_reload       ,
    input  logic [PSC_W -1:0]      i_div_int      ,
    input  logic [FRAC_W -1:0]     i_div_frac     ,

    output logic                   o_tick
);

localparam int unsigned ACC_W = PSC_W + FRAC_W + 1 ;

logic [ACC_W -1:0] step        ;
logic [ACC_W -1:0] div_int_ext ;
logic [ACC_W -1:0] period      ;
logic [ACC_W :0]   acc_next    ;
logic [ACC_W :0]   acc_wrapped ;
logic [ACC_W -1:0] acc_q       ;
logic              period_hit  ;
logic              acc_advance ;

assign step        = ACC_W'(1) << FRAC_W                          ;
assign div_int_ext = ACC_W'(i_div_int) + ACC_W'(1)                ;
assign period      = (div_int_ext << FRAC_W) | ACC_W'(i_div_frac) ;
assign acc_next    = {1'b0, acc_q   } + {1'b0, step}              ;
assign acc_wrapped = acc_next - {1'b0, period}                    ;
assign period_hit  = (acc_next >= {1'b0, period})                 ;
assign acc_advance = (i_en & ~i_reload)                           ;

always_ff @(posedge i_clk, negedge i_rstn) begin : accumulator_register
    if      (!i_rstn     ) acc_q <= {ACC_W{1'b0}}           ;
    else if (i_reload    ) acc_q <= {ACC_W{1'b0}}           ;
    else if (!acc_advance) acc_q <= acc_q                   ;
    else if (period_hit  ) acc_q <= acc_wrapped[ACC_W -1:0] ;
    else                   acc_q <= acc_next   [ACC_W -1:0] ;
end

assign o_tick = (acc_advance & period_hit) ;

`ifdef SIM

logic [ACC_W -1:0] db_psc_acc    ;
logic [ACC_W -1:0] db_psc_period ;
logic              db_psc_tick   ;

assign db_psc_acc    = (acc_q  ) ;
assign db_psc_period = (period ) ;
assign db_psc_tick   = (o_tick ) ;
`endif

endmodule
