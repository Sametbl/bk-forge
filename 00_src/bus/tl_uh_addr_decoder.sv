/*
 * Filename    : tl_uh_addr_decoder.sv
 * Module Name : tl_uh_addr_decoder
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Memory map decoder of the TileLink bus.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_addr_decoder #(
    parameter  int                               NUM_SLAVE  = 4     ,
    parameter  logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_BASE = '0    ,
    parameter  logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_MASK = '0
)(
    input  logic [TL_ADDR_W -1:0]  i_address      ,
    output logic [NUM_SLAVE -1:0]  o_select       ,
    output logic [NUM_SLAVE -1:0]  o_region_hit   ,
    output logic                   o_error
);

logic [NUM_SLAVE -1:0] region_hit ;

genvar region_idx ;
generate
    for (region_idx = 0; region_idx < NUM_SLAVE; region_idx++) begin : gen_region_hit
        localparam logic [TL_ADDR_W -1:0] REGION_BASE = SLAVE_BASE[region_idx *TL_ADDR_W +: TL_ADDR_W] ;
        localparam logic [TL_ADDR_W -1:0] REGION_MASK = SLAVE_MASK[region_idx *TL_ADDR_W +: TL_ADDR_W] ;

        assign region_hit[region_idx] = ((i_address & ~REGION_MASK) == (REGION_BASE & ~REGION_MASK)) ;
    end
endgenerate

assign o_select     = (region_hit & (~region_hit + {{(NUM_SLAVE-1){1'b0}}, 1'b1})) ;
assign o_region_hit = (region_hit )                                                ;
assign o_error      = (~|region_hit)                                               ;

`ifdef SIM

localparam int         DB_SIDX_W = $clog2(NUM_SLAVE + 1) ;

logic [TL_ADDR_W -1:0] db_dec_address    ;
logic [NUM_SLAVE -1:0] db_dec_region_hit ;
logic [NUM_SLAVE -1:0] db_dec_select     ;
logic [DB_SIDX_W -1:0] db_dec_slave_idx  ;
logic                  db_dec_error      ;

assign db_dec_address    = (i_address ) ;
assign db_dec_region_hit = (region_hit) ;
assign db_dec_select     = (o_select  ) ;
assign db_dec_error      = (o_error   ) ;

always_comb begin : db_decoded_index
    db_dec_slave_idx = DB_SIDX_W'(NUM_SLAVE) ;
    for (int slave = 0; slave < NUM_SLAVE; slave++)    if (o_select[slave])    db_dec_slave_idx = DB_SIDX_W'(slave) ;
end

genvar db_region_idx ;
generate
    for (db_region_idx = 0; db_region_idx < NUM_SLAVE; db_region_idx++) begin : gen_db_region
        logic db_hit ;

        assign db_hit = (region_hit[db_region_idx]) ;
    end
endgenerate

`endif

endmodule
