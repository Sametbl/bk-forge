/*
 * Filename    : clint.sv
 * Module Name : clint
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Core Local Interruptor.
 */

`include "global_defines.svh"
module clint #(
    parameter int          NUM_HART  = 1                ,
    parameter logic [31:0] BASE_ADDR = `CLINT_BASE_ADDR
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,
    input  logic                   i_mtime_tick   ,

    input  logic [31:0]            i_bus_addr     ,
    input  logic [31:0]            i_bus_wdata    ,
    input  logic [3:0]             i_bus_bmask    ,
    input  logic                   i_bus_wren     ,
    input  logic                   i_bus_valid    ,

    input  logic [NUM_HART -1:0]   i_ssip_clear   ,

    output logic [31:0]            o_bus_rdata    ,
    output logic                   o_bus_hit      ,
    output logic [NUM_HART -1:0]   o_msip         ,
    output logic [NUM_HART -1:0]   o_mtip         ,
    output logic [NUM_HART -1:0]   o_ssip         ,
    output logic [NUM_HART -1:0]   o_ssip_set     ,
    output logic [63:0]            o_mtime
);

logic [31:0] mswi_rdata   ;
logic        mswi_hit     ;

clint_mswi #(
    .NUM_HART   (NUM_HART                            ),
    .BASE_ADDR  (BASE_ADDR + `CLINT_MSWI_BASE_OFFSET )
) u_mswi (
    .i_clk        (i_clk       ),
    .i_rstn       (i_rstn      ),
    .i_bus_addr   (i_bus_addr  ),
    .i_bus_wdata  (i_bus_wdata ),
    .i_bus_bmask  (i_bus_bmask ),
    .i_bus_wren   (i_bus_wren  ),
    .i_bus_valid  (i_bus_valid ),
    .o_bus_rdata  (mswi_rdata  ),
    .o_bus_hit    (mswi_hit    ),
    .o_msip       (o_msip      )
);

logic [31:0] mtimer_rdata ;
logic        mtimer_hit   ;

clint_mtimer #(
    .NUM_HART            (NUM_HART                                ),
    .MTIMECMP_BASE_ADDR  (BASE_ADDR + `CLINT_MTIMECMP_BASE_OFFSET ),
    .MTIME_BASE_ADDR     (BASE_ADDR + `CLINT_MTIME_OFFSET         )
) u_mtimer (
    .i_clk         (i_clk        ),
    .i_rstn        (i_rstn       ),
    .i_mtime_tick  (i_mtime_tick ),
    .i_bus_addr    (i_bus_addr   ),
    .i_bus_wdata   (i_bus_wdata  ),
    .i_bus_bmask   (i_bus_bmask  ),
    .i_bus_wren    (i_bus_wren   ),
    .i_bus_valid   (i_bus_valid  ),
    .o_bus_rdata   (mtimer_rdata ),
    .o_bus_hit     (mtimer_hit   ),
    .o_mtip        (o_mtip       ),
    .o_mtime       (o_mtime      )
);

logic [31:0] sswi_rdata   ;
logic        sswi_hit     ;

clint_sswi #(
    .NUM_HART   (NUM_HART                            ),
    .BASE_ADDR  (BASE_ADDR + `CLINT_SSWI_BASE_OFFSET )
) u_sswi (
    .i_clk         (i_clk        ),
    .i_rstn        (i_rstn       ),
    .i_bus_addr    (i_bus_addr   ),
    .i_bus_wdata   (i_bus_wdata  ),
    .i_bus_bmask   (i_bus_bmask  ),
    .i_bus_wren    (i_bus_wren   ),
    .i_bus_valid   (i_bus_valid  ),
    .i_ssip_clear  (i_ssip_clear ),
    .o_bus_rdata   (sswi_rdata   ),
    .o_bus_hit     (sswi_hit     ),
    .o_ssip_set    (o_ssip_set   ),
    .o_ssip        (o_ssip       )
);

assign o_bus_rdata = (mswi_rdata) | (mtimer_rdata) | (sswi_rdata) ;
assign o_bus_hit   = (mswi_hit  ) | (mtimer_hit  ) | (sswi_hit  ) ;

endmodule
