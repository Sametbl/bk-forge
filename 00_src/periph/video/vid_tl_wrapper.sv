/*
 * Filename    : vid_tl_wrapper.sv
 * Module Name : vid_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : VID-01 behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"
import tl_uh_pkg::*;

module vid_tl_wrapper #(
    parameter logic [31:0] BASE_ADDR   = 32'h4001_3000 ,
    parameter logic [31:0] ADDR_MASK   = 32'h0000_0FFF ,
    parameter int unsigned FIFO_WORDS  = 1024           ,
    parameter int unsigned BURST_BYTES = 2048           ,
    parameter int unsigned N_BOX       = 4
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,

    input  tl_a_chan_t   i_a                ,
    input  logic         i_a_valid          ,
    output logic         o_a_ready          ,

    output tl_d_chan_t   o_d                ,
    output logic         o_d_valid          ,
    input  logic         i_d_ready          ,

    output logic         o_q0_cs_on         ,
    output logic         o_q0_flush         ,
    output logic         o_q0_tx_valid      ,
    output logic [7:0]   o_q0_tx_byte       ,
    output logic [3:0]   o_q0_tx_tag        ,
    input  logic         i_q0_tx_ready      ,
    input  logic         i_q0_rx_valid      ,
    input  logic [7:0]   i_q0_rx_byte       ,
    output logic         o_q0_rx_ready      ,
    input  logic         i_q0_idle          ,
    input  logic         i_data_ready       ,

    output logic         o_q1_cs_on         ,
    output logic         o_q1_flush         ,
    output logic         o_q1_tx_valid      ,
    output logic [7:0]   o_q1_tx_byte       ,
    output logic [3:0]   o_q1_tx_tag        ,
    input  logic         i_q1_tx_ready      ,
    input  logic         i_q1_rx_valid      ,
    input  logic [7:0]   i_q1_rx_byte       ,
    output logic         o_q1_rx_ready      ,
    input  logic         i_q1_idle          ,
    input  logic         i_te               ,

    output logic [31:0]  o_rx_pix_data      ,
    output logic [3:0]   o_rx_pix_keep      ,
    output logic         o_rx_pix_sof       ,
    output logic         o_rx_pix_eol       ,
    output logic         o_rx_pix_last      ,
    output logic         o_rx_pix_ok        ,
    output logic         o_rx_pix_valid     ,
    input  logic         i_rx_pix_ready     ,
    output logic [31:0]  o_rx_meta_id       ,
    output logic [15:0]  o_rx_meta_x        ,
    output logic [15:0]  o_rx_meta_y        ,
    output logic [15:0]  o_rx_meta_w        ,
    output logic [15:0]  o_rx_meta_h        ,

    input  logic [31:0]  i_tx_pix_data      ,
    input  logic         i_tx_pix_valid     ,
    output logic         o_tx_pix_ready     ,

    input  logic         i_bbox_valid       ,
    input  logic [1:0]   i_bbox_slot        ,
    input  logic [15:0]  i_bbox_x           ,
    input  logic [15:0]  i_bbox_y           ,
    input  logic [15:0]  i_bbox_w           ,
    input  logic [15:0]  i_bbox_h           ,
    input  logic [31:0]  i_bbox_id          ,

    output logic         o_intr             ,

    output logic         o_stream_en
);

logic [TL_ADDR_W -1:0] mem_addr  ;
logic [TL_DATA_W -1:0] mem_wdata ;
logic [TL_MASK_W -1:0] mem_bmsk  ;
logic                  mem_wren  ;
logic                  mem_valid ;
logic [31:0]           mem_rdata ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_vid_dev (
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

vid_top #(
    .BASE_ADDR    (BASE_ADDR   ),
    .ADDR_MASK    (ADDR_MASK   ),
    .FIFO_WORDS   (FIFO_WORDS  ),
    .BURST_BYTES  (BURST_BYTES ),
    .N_BOX        (N_BOX       )
) u_vid (
    .i_clk         (i_clk         ),
    .i_rstn        (i_rstn        ),
    .i_bus_addr    (mem_addr      ),
    .i_bus_wdata   (mem_wdata     ),
    .i_bus_bmask   (mem_bmsk      ),
    .i_bus_wren    (mem_wren      ),
    .i_bus_valid   (mem_valid     ),
    .o_bus_rdata   (mem_rdata     ),
    .o_q0_cs_on       (o_q0_cs_on      ),
    .o_q0_flush       (o_q0_flush      ),
    .o_q0_tx_valid    (o_q0_tx_valid   ),
    .o_q0_tx_byte     (o_q0_tx_byte    ),
    .o_q0_tx_tag      (o_q0_tx_tag     ),
    .i_q0_tx_ready    (i_q0_tx_ready   ),
    .i_q0_rx_valid    (i_q0_rx_valid   ),
    .i_q0_rx_byte     (i_q0_rx_byte    ),
    .o_q0_rx_ready    (o_q0_rx_ready   ),
    .i_q0_idle        (i_q0_idle       ),
    .i_data_ready     (i_data_ready    ),
    .o_q1_cs_on       (o_q1_cs_on      ),
    .o_q1_flush       (o_q1_flush      ),
    .o_q1_tx_valid    (o_q1_tx_valid   ),
    .o_q1_tx_byte     (o_q1_tx_byte    ),
    .o_q1_tx_tag      (o_q1_tx_tag     ),
    .i_q1_tx_ready    (i_q1_tx_ready   ),
    .i_q1_rx_valid    (i_q1_rx_valid   ),
    .i_q1_rx_byte     (i_q1_rx_byte    ),
    .o_q1_rx_ready    (o_q1_rx_ready   ),
    .i_q1_idle        (i_q1_idle       ),
    .i_te             (i_te            ),
    .o_rx_pix_data    (o_rx_pix_data   ),
    .o_rx_pix_keep    (o_rx_pix_keep   ),
    .o_rx_pix_sof     (o_rx_pix_sof    ),
    .o_rx_pix_eol     (o_rx_pix_eol    ),
    .o_rx_pix_last    (o_rx_pix_last   ),
    .o_rx_pix_ok      (o_rx_pix_ok     ),
    .o_rx_pix_valid   (o_rx_pix_valid  ),
    .i_rx_pix_ready   (i_rx_pix_ready  ),
    .o_rx_meta_id     (o_rx_meta_id    ),
    .o_rx_meta_x      (o_rx_meta_x     ),
    .o_rx_meta_y      (o_rx_meta_y     ),
    .o_rx_meta_w      (o_rx_meta_w     ),
    .o_rx_meta_h      (o_rx_meta_h     ),
    .i_tx_pix_data    (i_tx_pix_data   ),
    .i_tx_pix_valid   (i_tx_pix_valid  ),
    .o_tx_pix_ready   (o_tx_pix_ready  ),
    .i_bbox_valid     (i_bbox_valid    ),
    .i_bbox_slot      (i_bbox_slot     ),
    .i_bbox_x         (i_bbox_x        ),
    .i_bbox_y         (i_bbox_y        ),
    .i_bbox_w         (i_bbox_w        ),
    .i_bbox_h         (i_bbox_h        ),
    .i_bbox_id        (i_bbox_id       ),
    .o_intr           (o_intr          ),
    .o_stream_en      (o_stream_en     )
);

endmodule
