/*
 * Filename    : gdma_engine.sv
 * Module Name : gdma_engine
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Transfer engine of the general DMA: one element at a time for all channels, round-robin between channels.
 */

`include "global_defines.svh"

module gdma_engine #(
    parameter int unsigned NUM_CH  = 4  ,
    parameter int unsigned NUM_REQ = 13
)(

    input  logic                       i_clk            ,
    input  logic                       i_rstn           ,

    input  logic                       i_global_en      ,

    input  logic [NUM_CH -1:0]         i_want           ,
    input  logic [NUM_CH -1:0][1:0]    i_width          ,
    input  logic [NUM_CH -1:0]         i_periph         ,
    input  logic [NUM_CH -1:0][4:0]    i_req_id         ,
    input  logic [NUM_CH -1:0]         i_fifo_on_read   ,
    input  logic [NUM_CH -1:0][31:0]   i_src_addr       ,
    input  logic [NUM_CH -1:0][31:0]   i_dst_addr       ,

    output logic [NUM_CH -1:0]         o_active         ,
    output logic [NUM_CH -1:0]         o_elem_ok        ,
    output logic [NUM_CH -1:0]         o_elem_err       ,
    output logic                       o_elem_err_wr    ,

    input  logic [NUM_REQ -1:0]        i_req            ,
    output logic [NUM_REQ -1:0]        o_req_ack        ,

    output logic [31:0]                o_mem_addr       ,
    output logic [31:0]                o_mem_wdata      ,
    output logic [3:0]                 o_mem_bmsk       ,
    output logic                       o_mem_wren       ,
    output logic                       o_mem_valid      ,
    input  logic                       i_mem_ready      ,
    input  logic [31:0]                i_mem_rdata      ,
    input  logic                       i_mem_rsp_valid  ,
    output logic                       o_mem_rsp_ready  ,
    input  logic                       i_mem_rsp_error
);

localparam int unsigned CH_IDX_W = (NUM_CH > 1) ? $clog2(NUM_CH) : 1 ;

logic [NUM_CH -1:0] channel_ready ;

generate
    for (genvar channel = 0; channel < NUM_CH; channel = channel + 1) begin : g_channel_ready
        logic line_valid ;
        logic line_high  ;
        assign line_valid = (32'(i_req_id[channel]) < NUM_REQ) ;
        assign line_high  = (line_valid) & (i_req[i_req_id[channel]]) ;
        assign channel_ready[channel] = (i_want[channel]) & (i_global_en) & ((~i_periph[channel]) | (line_high)) ;
    end
endgenerate

typedef enum logic [2:0] {
    IDLE       ,
    READ       ,
    READ_WAIT  ,
    WRITE      ,
    WRITE_WAIT ,
    FINISH
} state_t ;

state_t curr_state    ;
state_t next_state    ;
logic   IDLE_st       ;
logic   READ_st       ;
logic   READ_WAIT_st  ;
logic   WRITE_st      ;
logic   WRITE_WAIT_st ;
logic   FINISH_st     ;

logic [NUM_CH -1:0]   arbiter_request ;
logic [NUM_CH -1:0]   grant           ;
logic [CH_IDX_W -1:0] grant_index     ;
logic                 grant_valid     ;

assign arbiter_request = (IDLE_st) ? channel_ready : '0 ;

tl_uh_rr_arbiter #(
    .N         (NUM_CH ),
    .FIXED     (1'b0   )
) u_channel_arbiter (
    .i_clk     (i_clk           ),
    .i_rstn    (i_rstn          ),
    .i_req     (arbiter_request ),
    .i_hold    (1'b0            ),
    .i_advance (grant_valid     ),
    .o_grant   (grant           ),
    .o_index   (grant_index     ),
    .o_valid   (grant_valid     )
);

logic read_answer  ;
logic write_answer ;

assign IDLE_st       = (curr_state == IDLE      ) ;
assign READ_st       = (curr_state == READ      ) ;
assign READ_WAIT_st  = (curr_state == READ_WAIT ) ;
assign WRITE_st      = (curr_state == WRITE     ) ;
assign WRITE_WAIT_st = (curr_state == WRITE_WAIT) ;
assign FINISH_st     = (curr_state == FINISH    ) ;
assign read_answer   = (READ_WAIT_st ) & (i_mem_rsp_valid) ;
assign write_answer  = (WRITE_WAIT_st) & (i_mem_rsp_valid) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin : next_state_logic
    case (curr_state)
        IDLE       : if      (grant_valid                      ) next_state = READ       ;
                     else                                        next_state = IDLE       ;

        READ       : if      (i_mem_ready                      ) next_state = READ_WAIT  ;
                     else                                        next_state = READ       ;

        READ_WAIT  : if      (read_answer & i_mem_rsp_error    ) next_state = FINISH     ;
                     else if (read_answer                      ) next_state = WRITE      ;
                     else                                        next_state = READ_WAIT  ;

        WRITE      : if      (i_mem_ready                      ) next_state = WRITE_WAIT ;
                     else                                        next_state = WRITE      ;

        WRITE_WAIT : if      (write_answer                     ) next_state = FINISH     ;
                     else                                        next_state = WRITE_WAIT ;

        FINISH     :                                             next_state = IDLE       ;

        default    :                                             next_state = IDLE       ;
    endcase
end

logic [CH_IDX_W -1:0] active_index_q  ;
logic [NUM_CH -1:0]   active_onehot_q ;
logic                 error_q         ;
logic                 error_write_q   ;
logic                 fifo_done_q     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : active_index_register
    if      (!i_rstn    ) active_index_q  <= '0          ;
    else if (grant_valid) active_index_q  <= grant_index ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : active_onehot_register
    if      (!i_rstn    ) active_onehot_q <= '0          ;
    else if (grant_valid) active_onehot_q <= grant       ;
    else if (FINISH_st  ) active_onehot_q <= '0          ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : error_register
    if      (!i_rstn                                     ) error_q <= 1'b0 ;
    else if (grant_valid                                 ) error_q <= 1'b0 ;
    else if ((read_answer | write_answer) & i_mem_rsp_error) error_q <= 1'b1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : error_write_register
    if      (!i_rstn                            ) error_write_q <= 1'b0 ;
    else if (grant_valid                        ) error_write_q <= 1'b0 ;
    else if (write_answer & i_mem_rsp_error     ) error_write_q <= 1'b1 ;
end

logic fifo_access_clean ;

assign fifo_access_clean = (i_mem_rsp_valid) & (~i_mem_rsp_error) & (i_periph[active_index_q]) &
                           (((READ_WAIT_st) & (i_fifo_on_read[active_index_q])) | ((WRITE_WAIT_st) & (~i_fifo_on_read[active_index_q]))) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : fifo_done_register
    if      (!i_rstn          ) fifo_done_q <= 1'b0 ;
    else if (grant_valid      ) fifo_done_q <= 1'b0 ;
    else if (fifo_access_clean) fifo_done_q <= 1'b1 ;
end

logic [31:0] src_addr    ;
logic [31:0] dst_addr    ;
logic [1:0]  width       ;
logic [3:0]  element_lanes ;
logic [31:0] element_data ;
logic [31:0] element_data_q ;

assign src_addr      = i_src_addr[active_index_q]                                                    ;
assign dst_addr      = i_dst_addr[active_index_q]                                                    ;
assign width         = i_width   [active_index_q]                                                    ;
assign element_lanes = (width == 2'd0) ? 4'b0001 : ((width == 2'd1) ? 4'b0011 : 4'b1111)             ;
assign element_data  = i_mem_rdata >> {src_addr[1:0], 3'b000}                                        ;

always_ff @(posedge i_clk, negedge i_rstn) begin : element_data_register
    if      (!i_rstn    ) element_data_q <= 32'h0         ;
    else if (read_answer) element_data_q <= element_data  ;
end

assign o_mem_addr      = (WRITE_st) ? dst_addr : src_addr                                  ;
assign o_mem_wdata     = element_data_q << {dst_addr[1:0], 3'b000}                         ;
assign o_mem_bmsk      = (WRITE_st) ? (element_lanes << dst_addr[1:0]) : 4'b0000           ;
assign o_mem_wren      = (WRITE_st)                                                        ;
assign o_mem_valid     = (READ_st) | (WRITE_st)                                            ;
assign o_mem_rsp_ready = (READ_WAIT_st) | (WRITE_WAIT_st)                                  ;

logic [4:0] ack_id ;

assign ack_id        = i_req_id[active_index_q]                                                                         ;
assign o_active      = (active_onehot_q) | ((grant_valid) ? grant : '0)                                                 ;
assign o_elem_ok     = ((FINISH_st) & (~error_q)) ? active_onehot_q : '0                                                ;
assign o_elem_err    = ((FINISH_st) & ( error_q)) ? active_onehot_q : '0                                                ;
assign o_elem_err_wr = (error_write_q)                                                                                  ;
assign o_req_ack     = ((FINISH_st) & (fifo_done_q) & (32'(ack_id) < NUM_REQ)) ? (NUM_REQ'(1) << ack_id) : '0           ;

`ifdef SIM
initial begin : parameter_check
    if (NUM_CH  < 1 || NUM_CH  > 8 ) $error("gdma_engine: NUM_CH must be 1 to 8");
    if (NUM_REQ < 1 || NUM_REQ > 31) $error("gdma_engine: NUM_REQ must be 1 to 31");
end

always_ff @(posedge i_clk) begin : assert_one_ack_per_element
    if ((i_rstn) & (|o_req_ack) & (~FINISH_st))
        $error("[%0t] gdma_engine: request acknowledge outside FINISH", $time);
end
`endif

endmodule
