/*
 * Filename    : vid_top.sv
 * Module Name : vid_top
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : VID-01, SPI video transport and overlay: source frames in over QSPI0, pixels to a DMA, pixels back with a box on top to the LCD over QSPI1.
 */

module vid_top #(
    parameter logic [31:0] BASE_ADDR   = 32'h4001_3000 ,
    parameter logic [31:0] ADDR_MASK   = 32'h0000_0FFF ,
    parameter int unsigned FIFO_WORDS  = 1024           ,
    parameter int unsigned BURST_BYTES = 2048           ,
    parameter int unsigned N_BOX       = 4
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,

    input  logic [31:0]  i_bus_addr         ,
    input  logic [31:0]  i_bus_wdata        ,
    input  logic [3:0]   i_bus_bmask        ,
    input  logic         i_bus_wren         ,
    input  logic         i_bus_valid        ,
    output logic [31:0]  o_bus_rdata        ,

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

localparam int unsigned FIFO_BITS = $clog2(FIFO_WORDS) ;

logic                    enable        ;
logic                    abort_pulse   ;
logic                    start_pulse   ;
logic                    tx_start_pulse ;
logic                    auto          ;
logic                    tx_id_from_rx ;
logic [2:0]              retry_max     ;
logic [31:0]             expect_len    ;
logic [31:0]             timeout       ;
logic [31:0]             req_id        ;
logic [15:0]             req_x         ;
logic [15:0]             req_y         ;
logic [15:0]             req_w         ;
logic [15:0]             req_h         ;
logic [7:0]              req_format    ;
logic [1:0]              req_mode      ;
logic [15:0]             req_tag       ;
logic                    te_wait       ;
logic                    swap          ;
logic [31:0]             tx_frame_id   ;
logic [15:0]             tx_w          ;
logic [15:0]             tx_h          ;
logic [15:0]             tx_org_x      ;
logic [15:0]             tx_org_y      ;
logic [N_BOX-1:0]        box_on        ;
logic [N_BOX-1:0][15:0]  box_x         ;
logic [N_BOX-1:0][15:0]  box_y         ;
logic [N_BOX-1:0][15:0]  box_w         ;
logic [N_BOX-1:0][15:0]  box_h         ;
logic [N_BOX-1:0][3:0]   box_thick     ;
logic [N_BOX-1:0][15:0]  box_color     ;
logic [N_BOX-1:0][31:0]  box_id        ;
logic                    rx_busy       ;
logic                    tx_busy       ;
logic [3:0]              rx_state      ;
logic [3:0]              tx_state      ;
logic [31:0]             frame_id      ;
logic [31:0]             hdr_frame_id  ;
logic [15:0]             hdr_x         ;
logic [15:0]             hdr_y         ;
logic [15:0]             hdr_w         ;
logic [15:0]             hdr_h         ;
logic                    pay_crc_ok    ;
logic                    hdr_ok        ;
logic                    len_ok        ;
logic                    id_ok         ;
logic [3:0]              result        ;
logic [7:0]              retries       ;
logic [31:0]             drawn_count   ;
logic                    rx_end        ;
logic [3:0]              rx_cause      ;
logic                    tx_done       ;
logic                    tx_aborted    ;
logic                    tx_bad_size   ;
logic                    te_late       ;
logic                    bbox_stale    ;
logic                    te_level      ;
logic                    fifo_empty    ;
logic [FIFO_BITS:0]      fifo_free     ;
logic                    tx_snapshot   ;

vid_reg #(
    .BASE_ADDR  (BASE_ADDR ),
    .ADDR_MASK  (ADDR_MASK ),
    .N_BOX      (N_BOX     ),
    .FIFO_BITS  (FIFO_BITS )
) u_reg (
    .i_clk            (i_clk          ),
    .i_rstn           (i_rstn         ),
    .i_bus_addr       (i_bus_addr     ),
    .i_bus_wdata      (i_bus_wdata    ),
    .i_bus_bmask      (i_bus_bmask    ),
    .i_bus_wren       (i_bus_wren     ),
    .i_bus_valid      (i_bus_valid    ),
    .o_bus_rdata      (o_bus_rdata    ),
    .o_enable         (enable         ),
    .o_abort          (abort_pulse    ),
    .o_start          (start_pulse    ),
    .o_tx_start       (tx_start_pulse ),
    .o_auto           (auto           ),
    .o_tx_id_from_rx  (tx_id_from_rx  ),
    .o_retry_max      (retry_max      ),
    .o_expect_len     (expect_len     ),
    .o_timeout        (timeout        ),
    .o_req_id         (req_id         ),
    .o_req_x          (req_x          ),
    .o_req_y          (req_y          ),
    .o_req_w          (req_w          ),
    .o_req_h          (req_h          ),
    .o_req_format     (req_format     ),
    .o_req_mode       (req_mode       ),
    .o_req_tag        (req_tag        ),
    .o_te_wait        (te_wait        ),
    .o_swap           (swap           ),
    .o_tx_frame_id    (tx_frame_id    ),
    .o_tx_w           (tx_w           ),
    .o_tx_h           (tx_h           ),
    .o_tx_org_x       (tx_org_x       ),
    .o_tx_org_y       (tx_org_y       ),
    .o_box_on         (box_on         ),
    .o_box_x          (box_x          ),
    .o_box_y          (box_y          ),
    .o_box_w          (box_w          ),
    .o_box_h          (box_h          ),
    .o_box_thick      (box_thick      ),
    .o_box_color      (box_color      ),
    .o_box_id         (box_id         ),
    .i_bbox_valid     (i_bbox_valid   ),
    .i_bbox_slot      (i_bbox_slot    ),
    .i_bbox_x         (i_bbox_x       ),
    .i_bbox_y         (i_bbox_y       ),
    .i_bbox_w         (i_bbox_w       ),
    .i_bbox_h         (i_bbox_h       ),
    .i_bbox_id        (i_bbox_id      ),
    .i_rx_busy        (rx_busy        ),
    .i_tx_busy        (tx_busy        ),
    .i_rx_state       (rx_state       ),
    .i_tx_state       (tx_state       ),
    .i_data_ready     (i_data_ready   ),
    .i_te             (te_level       ),
    .i_fifo_empty     (fifo_empty     ),
    .i_fifo_level     ((FIFO_BITS + 1)'(FIFO_WORDS) - fifo_free),
    .i_frame_id       (frame_id       ),
    .i_hdr_x          (hdr_x          ),
    .i_hdr_y          (hdr_y          ),
    .i_hdr_w          (hdr_w          ),
    .i_hdr_h          (hdr_h          ),
    .i_pay_crc_ok     (pay_crc_ok     ),
    .i_hdr_ok         (hdr_ok         ),
    .i_len_ok         (len_ok         ),
    .i_id_ok          (id_ok          ),
    .i_result         (result         ),
    .i_retries        (retries        ),
    .i_drawn_count    (drawn_count    ),
    .i_rx_end         (rx_end         ),
    .i_rx_cause       (rx_cause       ),
    .i_tx_done        (tx_done        ),
    .i_tx_aborted     (tx_aborted     ),
    .i_tx_bad_size    (tx_bad_size    ),
    .i_te_late        (te_late        ),
    .i_bbox_stale     (bbox_stale     ),
    .o_intr           (o_intr         )
);

logic        txn_start     ;
logic        txn_abort     ;
logic [5:0]  txn_head_count ;
logic [2:0]  txn_dummy     ;
logic [23:0] txn_data_count ;
logic        txn_done      ;
logic [5:0]  head_index    ;
logic [7:0]  head_byte     ;
logic [3:0]  head_tag      ;
logic        head_take     ;
logic        rx_valid      ;
logic [7:0]  rx_byte       ;
logic [23:0] rx_index      ;
logic        rx_ready      ;
logic        pay_valid     ;
logic [7:0]  pay_byte      ;
logic        pay_first     ;
logic        pay_last      ;
logic        pay_ok        ;
logic        pay_term      ;
logic        pay_ready     ;
logic [17:0] row_bytes     ;
logic        room          ;

assign room = (fifo_free >= (FIFO_BITS + 1)'((BURST_BYTES / 4) + 8)) ;

vid_link_seq #(
    .BURST_BYTES  (BURST_BYTES )
) u_seq (
    .i_clk             (i_clk          ),
    .i_rstn            (i_rstn         ),
    .i_enable          (enable         ),
    .i_start           (start_pulse    ),
    .i_abort           (abort_pulse    ),
    .i_auto            (auto           ),
    .i_retry_max       (retry_max      ),
    .i_timeout         (timeout        ),
    .i_expect_len      (expect_len     ),
    .i_req_id          (req_id         ),
    .i_req_x           (req_x          ),
    .i_req_y           (req_y          ),
    .i_req_w           (req_w          ),
    .i_req_h           (req_h          ),
    .i_req_format      (req_format     ),
    .i_req_mode        (req_mode       ),
    .i_req_tag         (req_tag        ),
    .i_data_ready      (i_data_ready   ),
    .i_room            (room           ),
    .i_fifo_empty      (fifo_empty     ),
    .o_txn_start       (txn_start      ),
    .o_txn_abort       (txn_abort      ),
    .o_txn_head_count  (txn_head_count ),
    .o_txn_dummy       (txn_dummy      ),
    .o_txn_data_count  (txn_data_count ),
    .i_txn_done        (txn_done       ),
    .i_head_index      (head_index     ),
    .o_head_byte       (head_byte      ),
    .o_head_tag        (head_tag       ),
    .i_head_take       (head_take      ),
    .i_rx_valid        (rx_valid       ),
    .i_rx_byte         (rx_byte        ),
    .i_rx_index        (rx_index       ),
    .o_rx_ready        (rx_ready       ),
    .o_pay_valid       (pay_valid      ),
    .o_pay_byte        (pay_byte       ),
    .o_pay_first       (pay_first      ),
    .o_pay_last        (pay_last       ),
    .o_pay_ok          (pay_ok         ),
    .o_pay_term        (pay_term       ),
    .i_pay_ready       (pay_ready      ),
    .o_row_bytes       (row_bytes      ),
    .o_busy            (rx_busy        ),
    .o_state           (rx_state       ),
    .o_frame_id        (frame_id       ),
    .o_hdr_frame_id    (hdr_frame_id   ),
    .o_hdr_x           (hdr_x          ),
    .o_hdr_y           (hdr_y          ),
    .o_hdr_w           (hdr_w          ),
    .o_hdr_h           (hdr_h          ),
    .o_pay_crc_ok      (pay_crc_ok     ),
    .o_hdr_ok          (hdr_ok         ),
    .o_len_ok          (len_ok         ),
    .o_id_ok           (id_ok          ),
    .o_result          (result         ),
    .o_retries         (retries        ),
    .o_end             (rx_end         ),
    .o_cause           (rx_cause       )
);

vid_txn u_rx_txn (
    .i_clk          (i_clk          ),
    .i_rstn         (i_rstn         ),
    .i_start        (txn_start      ),
    .i_abort        (txn_abort      ),
    .i_head_count   (txn_head_count ),
    .i_dummy_count  (txn_dummy      ),
    .i_data_count   (txn_data_count ),
    .i_data_write   (1'b0           ),
    .o_busy         (               ),
    .o_done         (txn_done       ),
    .o_head_index   (head_index     ),
    .i_head_byte    (head_byte      ),
    .i_head_tag     (head_tag       ),
    .o_head_take    (head_take      ),
    .i_tx_valid     (1'b0           ),
    .i_tx_byte      (8'h00          ),
    .o_tx_ready     (               ),
    .o_rx_valid     (rx_valid       ),
    .o_rx_byte      (rx_byte        ),
    .o_rx_index     (rx_index       ),
    .i_rx_ready     (rx_ready       ),
    .o_q_cs_on      (o_q0_cs_on     ),
    .o_q_flush      (o_q0_flush     ),
    .o_q_tx_valid   (o_q0_tx_valid  ),
    .o_q_tx_byte    (o_q0_tx_byte   ),
    .o_q_tx_tag     (o_q0_tx_tag    ),
    .i_q_tx_ready   (i_q0_tx_ready  ),
    .i_q_rx_valid   (i_q0_rx_valid  ),
    .i_q_rx_byte    (i_q0_rx_byte   ),
    .o_q_rx_ready   (o_q0_rx_ready  ),
    .i_q_idle       (i_q0_idle      )
);

vid_rx_pack #(
    .FIFO_WORDS  (FIFO_WORDS )
) u_pack (
    .i_clk       (i_clk          ),
    .i_rstn      (i_rstn         ),
    .i_valid     (pay_valid      ),
    .i_byte      (pay_byte       ),
    .i_first     (pay_first      ),
    .i_last      (pay_last       ),
    .i_ok        (pay_ok         ),
    .i_term      (pay_term       ),
    .i_row_bytes (row_bytes      ),
    .o_ready     (pay_ready      ),
    .o_free      (fifo_free      ),
    .o_empty     (fifo_empty     ),
    .o_data      (o_rx_pix_data  ),
    .o_keep      (o_rx_pix_keep  ),
    .o_sof       (o_rx_pix_sof   ),
    .o_eol       (o_rx_pix_eol   ),
    .o_last      (o_rx_pix_last  ),
    .o_ok        (o_rx_pix_ok    ),
    .o_valid     (o_rx_pix_valid ),
    .i_ready     (i_rx_pix_ready )
);

assign o_rx_meta_id = hdr_frame_id ;
assign o_rx_meta_x  = hdr_x        ;
assign o_rx_meta_y  = hdr_y        ;
assign o_rx_meta_w  = hdr_w        ;
assign o_rx_meta_h  = hdr_h        ;

logic [31:0]       pic_id       ;
logic [N_BOX-1:0]  id_match     ;
logic [N_BOX-1:0]  active_q     ;

assign o_stream_en = (enable)                                                        ;
assign tx_snapshot = (tx_start_pulse) & (enable) & ~(tx_busy)                        ;
assign pic_id      = (tx_id_from_rx) ? frame_id : tx_frame_id                        ;
assign bbox_stale  = (tx_snapshot) & (|(box_on & ~id_match))                         ;

generate
    for (genvar box = 0; box < N_BOX; box = box + 1) begin : g_match
        assign id_match[box] = (box_id[box] == pic_id) ;
    end
endgenerate

always_ff @(posedge i_clk, negedge i_rstn) begin : active_register
    if      (!i_rstn      ) active_q <= '0                  ;
    else if (tx_snapshot  ) active_q <= box_on & id_match   ;
end

logic te_sync1 ;
logic te_sync2 ;
logic te_sync3 ;
logic te_rise  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : te_synchronizer
    if (!i_rstn) begin
        te_sync1 <= 1'b0 ;
        te_sync2 <= 1'b0 ;
        te_sync3 <= 1'b0 ;
    end
    else begin
        te_sync1 <= i_te     ;
        te_sync2 <= te_sync1 ;
        te_sync3 <= te_sync2 ;
    end
end

assign te_level = te_sync2                      ;
assign te_rise  = (te_sync2) & ~(te_sync3)      ;

vid_tx #(
    .N_BOX  (N_BOX )
) u_tx (
    .i_clk          (i_clk          ),
    .i_rstn         (i_rstn         ),
    .i_start        (tx_snapshot    ),
    .i_abort        (abort_pulse    ),
    .i_te_wait      (te_wait        ),
    .i_te_rise      (te_rise        ),
    .i_timeout      (timeout        ),
    .i_org_x        (tx_org_x       ),
    .i_org_y        (tx_org_y       ),
    .i_size_w       (tx_w           ),
    .i_size_h       (tx_h           ),
    .i_swap         (swap           ),
    .o_busy         (tx_busy        ),
    .o_state        (tx_state       ),
    .o_ev_done      (tx_done        ),
    .o_ev_aborted   (tx_aborted     ),
    .o_ev_bad_size  (tx_bad_size    ),
    .o_ev_te_late   (te_late        ),
    .o_drawn_count  (drawn_count    ),
    .i_pix_valid    (i_tx_pix_valid ),
    .i_pix_data     (i_tx_pix_data  ),
    .o_pix_ready    (o_tx_pix_ready ),
    .i_active       (active_q       ),
    .i_box_x        (box_x          ),
    .i_box_y        (box_y          ),
    .i_box_w        (box_w          ),
    .i_box_h        (box_h          ),
    .i_box_thick    (box_thick      ),
    .i_box_color    (box_color      ),
    .o_q_cs_on      (o_q1_cs_on     ),
    .o_q_flush      (o_q1_flush     ),
    .o_q_tx_valid   (o_q1_tx_valid  ),
    .o_q_tx_byte    (o_q1_tx_byte   ),
    .o_q_tx_tag     (o_q1_tx_tag    ),
    .i_q_tx_ready   (i_q1_tx_ready  ),
    .i_q_rx_valid   (i_q1_rx_valid  ),
    .i_q_rx_byte    (i_q1_rx_byte   ),
    .o_q_rx_ready   (o_q1_rx_ready  ),
    .i_q_idle       (i_q1_idle      )
);

endmodule
