/*
 * Filename    : gdma_tl_wrapper.sv
 * Module Name : gdma_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : General DMA with a TileLink TL-UH slave port (registers) and a TileLink TL-UH master port (transfers).
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module gdma_tl_wrapper #(
    parameter int unsigned                          NUM_CH        = 4        ,
    parameter int unsigned                          NUM_REQ       = 13       ,
    parameter logic [NUM_REQ-1:0]                   REQ_TX_MASK   = 13'h0555 ,
    parameter logic [NUM_REQ-1:0][1:0]              REQ_MAX_WIDTH = {2'd1, {6{2'd2}}, {6{2'd1}}} ,
    parameter int unsigned                          NUM_WIN       = 1        ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_BASE      = '0       ,
    parameter logic [NUM_WIN-1:0][31:0]             MEM_LAST      = '1       ,
    parameter logic [TL_SOURCE_W-1:0]               SOURCE_ID     = '0       ,
    parameter logic [31:0]                          BASE_ADDR     = 32'h1960_0000 ,
    parameter logic [31:0]                          ADDR_MASK     = 32'h0000_0FFF ,
    parameter logic [31:0]                          ID_VALUE      = 32'h4744_4D01
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,

    input  tl_a_chan_t             i_slv_a        ,
    input  logic                   i_slv_a_valid  ,
    output logic                   o_slv_a_ready  ,

    output tl_d_chan_t             o_slv_d        ,
    output logic                   o_slv_d_valid  ,
    input  logic                   i_slv_d_ready  ,

    output tl_a_chan_t             o_mst_a        ,
    output logic                   o_mst_a_valid  ,
    input  logic                   i_mst_a_ready  ,

    input  tl_d_chan_t             i_mst_d        ,
    input  logic                   i_mst_d_valid  ,
    output logic                   o_mst_d_ready  ,

    input  logic [NUM_REQ -1:0]    i_req          ,
    output logic [NUM_REQ -1:0]    o_req_ack      ,
    output logic [NUM_REQ -1:0]    o_req_owned    ,

    output logic [NUM_CH -1:0]     o_irq_ch       ,
    output logic                   o_irq
);

logic [TL_ADDR_W -1:0] reg_addr  ;
logic [TL_DATA_W -1:0] reg_wdata ;
logic [TL_MASK_W -1:0] reg_bmsk  ;
logic                  reg_wren  ;
logic                  reg_valid ;
logic [31:0]           reg_rdata ;
logic                  reg_err   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_gdma_dev (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_a           (i_slv_a       ),
    .i_a_valid     (i_slv_a_valid ),
    .o_a_ready     (o_slv_a_ready ),
    .o_d           (o_slv_d       ),
    .o_d_valid     (o_slv_d_valid ),
    .i_d_ready     (i_slv_d_ready ),
    .o_mem_addr    (reg_addr      ),
    .o_mem_wdata   (reg_wdata     ),
    .o_mem_bmsk    (reg_bmsk      ),
    .o_mem_wren    (reg_wren      ),
    .o_mem_amo_en  (              ),
    .o_mem_amo_op  (              ),
    .o_mem_valid   (reg_valid     ),
    .i_mem_ready   (1'b1          ),
    .i_mem_rdata   (reg_rdata     ),
    .i_mem_valid   (reg_valid     ),
    .i_mem_err     (reg_err       ),
    .o_mem_ready   (              )
);

logic                      global_en      ;
logic [NUM_CH -1:0]        want           ;
logic [NUM_CH -1:0][1:0]   width          ;
logic [NUM_CH -1:0]        periph         ;
logic [NUM_CH -1:0][4:0]   req_id         ;
logic [NUM_CH -1:0]        fifo_on_read   ;
logic [NUM_CH -1:0][31:0]  src_addr       ;
logic [NUM_CH -1:0][31:0]  dst_addr       ;
logic [NUM_CH -1:0]        active         ;
logic [NUM_CH -1:0]        elem_ok        ;
logic [NUM_CH -1:0]        elem_err       ;
logic                      elem_err_wr    ;

gdma_reg #(
    .NUM_CH         (NUM_CH         ),
    .NUM_REQ        (NUM_REQ        ),
    .REQ_TX_MASK    (REQ_TX_MASK    ),
    .REQ_MAX_WIDTH  (REQ_MAX_WIDTH  ),
    .NUM_WIN        (NUM_WIN        ),
    .MEM_BASE       (MEM_BASE       ),
    .MEM_LAST       (MEM_LAST       ),
    .BASE_ADDR      (BASE_ADDR      ),
    .ADDR_MASK      (ADDR_MASK      ),
    .ID_VALUE       (ID_VALUE       )
) u_gdma_reg (
    .i_clk           (i_clk        ),
    .i_rstn          (i_rstn       ),
    .i_bus_addr      (reg_addr     ),
    .i_bus_wdata     (reg_wdata    ),
    .i_bus_bmask     (reg_bmsk     ),
    .i_bus_wren      (reg_wren     ),
    .i_bus_valid     (reg_valid    ),
    .o_bus_rdata     (reg_rdata    ),
    .o_bus_err       (reg_err      ),
    .o_global_en     (global_en    ),
    .o_want          (want         ),
    .o_width         (width        ),
    .o_periph        (periph       ),
    .o_req_id        (req_id       ),
    .o_fifo_on_read  (fifo_on_read ),
    .o_src_addr      (src_addr     ),
    .o_dst_addr      (dst_addr     ),
    .i_active        (active       ),
    .i_elem_ok       (elem_ok      ),
    .i_elem_err      (elem_err     ),
    .i_elem_err_wr   (elem_err_wr  ),
    .o_req_owned     (o_req_owned  ),
    .o_irq_ch        (o_irq_ch     ),
    .o_irq           (o_irq        )
);

logic [31:0] mem_addr      ;
logic [31:0] mem_wdata     ;
logic [3:0]  mem_bmsk      ;
logic        mem_wren      ;
logic        mem_valid     ;
logic        mem_ready     ;
logic [31:0] mem_rdata     ;
logic        mem_rsp_valid ;
logic        mem_rsp_ready ;
logic        mem_rsp_deny  ;
logic        mem_rsp_error ;

gdma_engine #(
    .NUM_CH   (NUM_CH  ),
    .NUM_REQ  (NUM_REQ )
) u_gdma_engine (
    .i_clk            (i_clk         ),
    .i_rstn           (i_rstn        ),
    .i_global_en      (global_en     ),
    .i_want           (want          ),
    .i_width          (width         ),
    .i_periph         (periph        ),
    .i_req_id         (req_id        ),
    .i_fifo_on_read   (fifo_on_read  ),
    .i_src_addr       (src_addr      ),
    .i_dst_addr       (dst_addr      ),
    .o_active         (active        ),
    .o_elem_ok        (elem_ok       ),
    .o_elem_err       (elem_err      ),
    .o_elem_err_wr    (elem_err_wr   ),
    .i_req            (i_req         ),
    .o_req_ack        (o_req_ack     ),
    .o_mem_addr       (mem_addr      ),
    .o_mem_wdata      (mem_wdata     ),
    .o_mem_bmsk       (mem_bmsk      ),
    .o_mem_wren       (mem_wren      ),
    .o_mem_valid      (mem_valid     ),
    .i_mem_ready      (mem_ready     ),
    .i_mem_rdata      (mem_rdata     ),
    .i_mem_rsp_valid  (mem_rsp_valid ),
    .o_mem_rsp_ready  (mem_rsp_ready ),
    .i_mem_rsp_error  (mem_rsp_error )
);

assign mem_rsp_error = (mem_rsp_deny) | ((i_mst_d_valid) & (i_mst_d.corrupt)) ;

tl_uh_host_adapter #(
    .SOURCE_ID      (SOURCE_ID ),
    .READ_ONLY      (1'b0      ),
    .SUPPORT_ATOMIC (1'b0      )
) u_gdma_host (
    .i_clk        (i_clk          ),
    .i_rstn       (i_rstn         ),
    .i_addr       (mem_addr       ),
    .i_wdata      (mem_wdata      ),
    .i_bmsk       (mem_bmsk       ),
    .i_wren       (mem_wren       ),
    .i_amo_en     (1'b0           ),
    .i_amo_op     (4'h0           ),
    .i_valid      (mem_valid      ),
    .o_ready      (mem_ready      ),
    .o_rdata      (mem_rdata      ),
    .o_valid      (mem_rsp_valid  ),
    .i_ready      (mem_rsp_ready  ),
    .o_err        (mem_rsp_deny   ),
    .o_err_write  (               ),
    .o_a          (o_mst_a        ),
    .o_a_valid    (o_mst_a_valid  ),
    .i_a_ready    (i_mst_a_ready  ),
    .i_d          (i_mst_d        ),
    .i_d_valid    (i_mst_d_valid  ),
    .o_d_ready    (o_mst_d_ready  )
);

endmodule
