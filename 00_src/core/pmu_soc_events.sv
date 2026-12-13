/*
 * Filename    : pmu_soc_events.sv
 * Module Name : pmu_soc_events
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : SoC events for the core's performance counters, read off the L1 cache TileLink ports.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module pmu_soc_events #(
    parameter int LINE_SIZE_BYTE = 16
)(

    input  tl_a_chan_t  i_icache_a        ,
    input  logic        i_icache_a_valid  ,
    input  logic        i_icache_a_ready  ,

    input  tl_a_chan_t  i_dcache_a        ,
    input  logic        i_dcache_a_valid  ,
    input  logic        i_dcache_a_ready  ,
    input  tl_d_chan_t  i_dcache_d        ,
    input  logic        i_dcache_d_valid  ,
    input  logic        i_dcache_d_ready  ,

    output logic [3:0]  o_events
);

localparam logic [TL_SIZE_W -1:0] LINE_SIZE = TL_SIZE_W'($clog2(LINE_SIZE_BYTE)) ;

logic icache_a_fire ;
logic dcache_a_fire ;
logic dcache_d_fire ;

assign icache_a_fire = (i_icache_a_valid) & (i_icache_a_ready) ;
assign dcache_a_fire = (i_dcache_a_valid) & (i_dcache_a_ready) ;
assign dcache_d_fire = (i_dcache_d_valid) & (i_dcache_d_ready) ;

assign o_events[0] = (icache_a_fire) & (i_icache_a.opcode == TL_GET       ) & (i_icache_a.size == LINE_SIZE) ;
assign o_events[1] = (dcache_a_fire) & (i_dcache_a.opcode == TL_GET       ) & (i_dcache_a.size == LINE_SIZE) ;
assign o_events[2] = (dcache_d_fire) & (i_dcache_d.opcode == TL_ACCESS_ACK) & (i_dcache_d.size == LINE_SIZE) ;
assign o_events[3] = (dcache_a_fire) & (i_dcache_a.size <  LINE_SIZE)                                        ;

endmodule
