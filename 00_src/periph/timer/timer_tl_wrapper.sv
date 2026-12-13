/*
 * Filename    : timer_tl_wrapper.sv
 * Module Name : timer_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The general purpose timer behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;
import timer_pkg::*;

module timer_tl_wrapper #(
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

    input  tl_a_chan_t                  i_a            ,
    input  logic                        i_a_valid      ,
    output logic                        o_a_ready      ,

    output tl_d_chan_t                  o_d            ,
    output logic                        o_d_valid      ,
    input  logic                        i_d_ready      ,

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

logic [TL_ADDR_W -1:0] mem_addr  ;
logic [TL_DATA_W -1:0] mem_wdata ;
logic [TL_MASK_W -1:0] mem_bmsk  ;
logic                  mem_wren  ;
logic                  mem_valid ;
logic [31:0]           mem_rdata ;
logic                  mem_hit   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_timer_dev (
    .i_clk         (i_clk     ),
    .i_rstn        (i_rstn    ),
    .i_a           (i_a       ),
    .i_a_valid     (i_a_valid ),
    .o_a_ready     (o_a_ready ),
    .o_d           (o_d       ),
    .o_d_valid     (o_d_valid ),
    .i_d_ready     (i_d_ready ),
    .o_mem_addr    (mem_addr  ),
    .o_mem_wdata   (mem_wdata ),
    .o_mem_bmsk    (mem_bmsk  ),
    .o_mem_wren    (mem_wren  ),
    .o_mem_amo_en  (          ),
    .o_mem_amo_op  (          ),
    .o_mem_valid   (mem_valid ),
    .i_mem_ready   (1'b1      ),
    .i_mem_rdata   (mem_rdata ),
    .i_mem_valid   (mem_valid ),
    .i_mem_err     (1'b0      ),
    .o_mem_ready   (          )
);

timer #(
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
) u_timer (
    .i_clk        (i_clk      ),
    .i_rstn       (i_rstn     ),
    .i_bus_addr   (mem_addr   ),
    .i_bus_wdata  (mem_wdata  ),
    .i_bus_bmask  (mem_bmsk   ),
    .i_bus_wren   (mem_wren   ),
    .i_bus_valid  (mem_valid  ),
    .o_bus_rdata  (mem_rdata  ),
    .o_bus_hit    (mem_hit    ),
    .i_ti         (i_ti       ),
    .i_etr        (i_etr      ),
    .i_brk        (i_brk      ),
    .i_trgi       (i_trgi     ),
    .o_ch         (o_ch       ),
    .o_chn        (o_chn      ),
    .o_trgo       (o_trgo     ),
    .i_dbg_halt   (i_dbg_halt ),
    .o_intr       (o_intr     ),
    .o_intr_vec   (o_intr_vec )
);

`ifdef SIM

logic        db_timer_hit   ;
logic [31:0] db_timer_addr  ;
logic [31:0] db_timer_rdata ;
logic        db_timer_intr  ;

assign db_timer_hit   = (mem_hit  ) ;
assign db_timer_addr  = (mem_addr ) ;
assign db_timer_rdata = (mem_rdata) ;
assign db_timer_intr  = (o_intr   ) ;
`endif

endmodule
