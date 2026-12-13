/*
 * Filename    : vid_tx.sv
 * Module Name : vid_tx
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Sends one picture to the quad-SPI LCD: optional wait for TE, window commands, then the pixels with the overlay.
 */

module vid_tx #(
    parameter int unsigned N_BOX = 4
)(

    input  logic                      i_clk         ,
    input  logic                      i_rstn        ,

    input  logic                      i_start       ,
    input  logic                      i_abort       ,
    input  logic                      i_te_wait     ,
    input  logic                      i_te_rise     ,
    input  logic [31:0]               i_timeout     ,
    input  logic [15:0]               i_org_x       ,
    input  logic [15:0]               i_org_y       ,
    input  logic [15:0]               i_size_w      ,
    input  logic [15:0]               i_size_h      ,
    input  logic                      i_swap        ,

    output logic                      o_busy        ,
    output logic [3:0]                o_state       ,
    output logic                      o_ev_done     ,
    output logic                      o_ev_aborted  ,
    output logic                      o_ev_bad_size ,
    output logic                      o_ev_te_late  ,
    output logic [31:0]               o_drawn_count ,

    input  logic                      i_pix_valid   ,
    input  logic [31:0]               i_pix_data    ,
    output logic                      o_pix_ready   ,

    input  logic [N_BOX-1:0]          i_active      ,
    input  logic [N_BOX-1:0][15:0]    i_box_x       ,
    input  logic [N_BOX-1:0][15:0]    i_box_y       ,
    input  logic [N_BOX-1:0][15:0]    i_box_w       ,
    input  logic [N_BOX-1:0][15:0]    i_box_h       ,
    input  logic [N_BOX-1:0][3:0]     i_box_thick   ,
    input  logic [N_BOX-1:0][15:0]    i_box_color   ,

    output logic                      o_q_cs_on     ,
    output logic                      o_q_flush     ,
    output logic                      o_q_tx_valid  ,
    output logic [7:0]                o_q_tx_byte   ,
    output logic [3:0]                o_q_tx_tag    ,
    input  logic                      i_q_tx_ready  ,
    input  logic                      i_q_rx_valid  ,
    input  logic [7:0]                i_q_rx_byte   ,
    output logic                      o_q_rx_ready  ,
    input  logic                      i_q_idle
);

localparam logic [7:0] CMD_CASET = 8'h2A ;
localparam logic [7:0] CMD_RASET = 8'h2B ;
localparam logic [7:0] CMD_RAMWR = 8'h2C ;
localparam logic [7:0] OP_CMD    = 8'h02 ;
localparam logic [7:0] OP_PIXELS = 8'h32 ;

typedef enum logic [2:0] {
    S_IDLE   ,
    S_TE     ,
    S_LAUNCH ,
    S_RUN    ,
    S_END
} state_t ;

typedef enum logic [1:0] {
    P_CASET ,
    P_RASET ,
    P_RAMWR
} step_t ;

state_t curr_state ;
state_t next_state ;
step_t  step_q     ;
logic   IDLE_st    ;
logic   TE_st      ;
logic   LAUNCH_st  ;
logic   RUN_st     ;
logic   END_st     ;

assign IDLE_st   = (curr_state == S_IDLE  ) ;
assign TE_st     = (curr_state == S_TE    ) ;
assign LAUNCH_st = (curr_state == S_LAUNCH) ;
assign RUN_st    = (curr_state == S_RUN   ) ;
assign END_st    = (curr_state == S_END   ) ;

logic [15:0] org_x_q     ;
logic [15:0] org_y_q     ;
logic [15:0] size_w_q    ;
logic [15:0] size_h_q    ;
logic [31:0] area        ;
logic [31:0] data_bytes  ;
logic        size_ok     ;
logic        start_now   ;
logic        start_bad   ;
logic        abort_q     ;
logic        late_q      ;
logic        te_timeout  ;
logic [31:0] timer_q     ;

assign area       = {16'h0, i_size_w} * {16'h0, i_size_h}                    ;
assign size_ok    = (i_size_w != 16'h0) & (i_size_h != 16'h0) & (area < 32'h0080_0000) ;
assign data_bytes = {16'h0, size_w_q} * {16'h0, size_h_q} * 32'd2          ;
assign start_now  = (IDLE_st) & (i_start) & (size_ok)                        ;
assign start_bad  = (IDLE_st) & (i_start) & ~(size_ok)                       ;
assign te_timeout = (TE_st) & (i_timeout != 32'h0) & (timer_q >= i_timeout)  ;

always_ff @(posedge i_clk, negedge i_rstn) begin : frame_register
    if (!i_rstn) begin
        org_x_q  <= 16'h0 ;
        org_y_q  <= 16'h0 ;
        size_w_q <= 16'h0 ;
        size_h_q <= 16'h0 ;
    end
    else if (start_now) begin
        org_x_q  <= i_org_x  ;
        org_y_q  <= i_org_y  ;
        size_w_q <= i_size_w ;
        size_h_q <= i_size_h ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : abort_register
    if      (!i_rstn                          ) abort_q <= 1'b0 ;
    else if (IDLE_st                          ) abort_q <= 1'b0 ;
    else if ((i_abort) & ~(END_st)            ) abort_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : late_register
    if      (!i_rstn    ) late_q <= 1'b0 ;
    else if (IDLE_st    ) late_q <= 1'b0 ;
    else if (te_timeout ) late_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : timer_register
    if      (!i_rstn   ) timer_q <= 32'h0           ;
    else if (~TE_st    ) timer_q <= 32'h0           ;
    else                 timer_q <= timer_q + 32'h1 ;
end

logic txn_done ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= S_IDLE     ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    next_state = curr_state ;
    case (curr_state)
        S_IDLE   : if (start_now) next_state = (i_te_wait) ? S_TE : S_LAUNCH ;
        S_TE     : begin
            if      (abort_q                      ) next_state = S_END    ;
            else if ((i_te_rise) | (te_timeout)   ) next_state = S_LAUNCH ;
        end
        S_LAUNCH : next_state = S_RUN ;
        S_RUN    : begin
            if (txn_done) next_state = ((abort_q) | (step_q == P_RAMWR)) ? S_END : S_LAUNCH ;
        end
        S_END    : next_state = S_IDLE ;
        default  : next_state = S_IDLE ;
    endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : step_register
    if      (!i_rstn                              ) step_q <= P_CASET            ;
    else if (start_now                            ) step_q <= P_CASET            ;
    else if ((RUN_st) & (txn_done) & (step_q == P_CASET)) step_q <= P_RASET      ;
    else if ((RUN_st) & (txn_done) & (step_q == P_RASET)) step_q <= P_RAMWR      ;
end

assign o_busy        = ~(IDLE_st)                                          ;
assign o_state       = 4'(curr_state)                                      ;
assign o_ev_done     = (END_st) & ~(abort_q)                               ;
assign o_ev_aborted  = (END_st) & (abort_q)                                ;
assign o_ev_bad_size = (start_bad)                                         ;
assign o_ev_te_late  = (END_st) & (late_q)                                 ;

logic [5:0]  head_index  ;
logic [7:0]  head_byte   ;
logic [15:0] last_x      ;
logic [15:0] last_y      ;
logic [15:0] first_pos   ;
logic [15:0] last_pos    ;
logic        step_pixels ;

assign last_x      = org_x_q + size_w_q - 16'd1                                       ;
assign last_y      = org_y_q + size_h_q - 16'd1                                       ;
assign step_pixels = (step_q == P_RAMWR)                                              ;
assign first_pos   = (step_q == P_CASET) ? org_x_q : org_y_q                          ;
assign last_pos    = (step_q == P_CASET) ? last_x  : last_y                           ;

always_comb begin : head_byte_select
    case (head_index)
        6'd0    : head_byte = (step_pixels) ? OP_PIXELS : OP_CMD                     ;
        6'd2    : head_byte = (step_q == P_CASET) ? CMD_CASET : ((step_q == P_RASET) ? CMD_RASET : CMD_RAMWR) ;
        6'd4    : head_byte = first_pos[15:8]                                         ;
        6'd5    : head_byte = first_pos[7:0]                                          ;
        6'd6    : head_byte = last_pos[15:8]                                          ;
        6'd7    : head_byte = last_pos[7:0]                                           ;
        default : head_byte = 8'h00                                                   ;
    endcase
end

logic        pix_valid ;
logic [7:0]  pix_byte  ;
logic        pix_ready ;

vid_txn u_txn (
    .i_clk          (i_clk                                   ),
    .i_rstn         (i_rstn                                  ),
    .i_start        (LAUNCH_st                               ),
    .i_abort        ((RUN_st) & (abort_q)                    ),
    .i_head_count   ((step_pixels) ? 6'd4 : 6'd8             ),
    .i_dummy_count  (3'd0                                    ),
    .i_data_count   ((step_pixels) ? data_bytes[23:0] : 24'd0 ),
    .i_data_write   (1'b1                                    ),
    .o_busy         (                                        ),
    .o_done         (txn_done                                ),
    .o_head_index   (head_index                              ),
    .i_head_byte    (head_byte                               ),
    .i_head_tag     (4'h8                                    ),
    .o_head_take    (                                        ),
    .i_tx_valid     (pix_valid                               ),
    .i_tx_byte      (pix_byte                                ),
    .o_tx_ready     (pix_ready                               ),
    .o_rx_valid     (                                        ),
    .o_rx_byte      (                                        ),
    .o_rx_index     (                                        ),
    .i_rx_ready     (1'b1                                    ),
    .o_q_cs_on      (o_q_cs_on                               ),
    .o_q_flush      (o_q_flush                               ),
    .o_q_tx_valid   (o_q_tx_valid                            ),
    .o_q_tx_byte    (o_q_tx_byte                             ),
    .o_q_tx_tag     (o_q_tx_tag                              ),
    .i_q_tx_ready   (i_q_tx_ready                            ),
    .i_q_rx_valid   (i_q_rx_valid                            ),
    .i_q_rx_byte    (i_q_rx_byte                             ),
    .o_q_rx_ready   (o_q_rx_ready                            ),
    .i_q_idle       (i_q_idle                                )
);

vid_pix_ser #(
    .N_BOX  (N_BOX )
) u_ser (
    .i_clk          (i_clk         ),
    .i_rstn         (i_rstn        ),
    .i_clear        (start_now     ),
    .i_run          (o_busy        ),
    .i_width        (size_w_q      ),
    .i_swap         (i_swap        ),
    .i_valid        (i_pix_valid   ),
    .i_data         (i_pix_data    ),
    .o_ready        (o_pix_ready   ),
    .o_valid        (pix_valid     ),
    .o_byte         (pix_byte      ),
    .i_ready        (pix_ready     ),
    .i_active       (i_active      ),
    .i_box_x        (i_box_x       ),
    .i_box_y        (i_box_y       ),
    .i_box_w        (i_box_w       ),
    .i_box_h        (i_box_h       ),
    .i_box_thick    (i_box_thick   ),
    .i_box_color    (i_box_color   ),
    .o_drawn_count  (o_drawn_count )
);

endmodule
