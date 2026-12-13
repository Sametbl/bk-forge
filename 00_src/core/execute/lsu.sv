/*
 * Filename    : lsu.sv
 * Module Name : lsu
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Effective address generation and Data Memory handshake control.
 */

`include "global_defines.svh"

import riscv_pkg::*;

module lsu #(
    parameter bit ENABLE_REQUEST_BYPASS = 1'b1
)(

    input  logic         i_clk                    ,
    input  logic         i_rstn                   ,
    input  logic         i_stall                  ,
    input  logic         i_flush                  ,
    input  logic         i_trap_kill              ,
    input  logic         i_reservation_kill       ,
    input  lsu_t         i_lsu_pkg                ,
    input  logic         i_bypass_unrestricted    ,
    input  logic [3:0]   i_forward_mask           ,
    input  logic [31:0]  i_forward_data           ,
    input  logic         i_reservation_cancel     ,
    input  logic         i_wb_ack                 ,
    input  logic         i_mret_taken             ,
    input  logic         i_snoop_valid            ,
    input  logic [31:0]  i_snoop_addr             ,

    input  logic [31:0]  i_lsu_paddr              ,
    input  logic [31:0]  i_lsu_paddr_hi           ,

    input  logic [31:0]  i_dmem_rdata             ,
    input  logic         i_dmem_valid             ,
    input  logic         i_dmem_error             ,
    input  logic         i_dmem_ready             ,

    output logic [31:0]  o_lsu_addr               ,
    output logic [31:0]  o_lsu_wdata              ,
    output logic [3:0]   o_lsu_bmsk               ,
    output logic         o_lsu_wren               ,
    output logic         o_lsu_amo_en             ,
    output amo_op_e      o_lsu_amo_op             ,
    output logic         o_lsu_valid              ,
    output logic         o_lsu_ready              ,

    output pipe_t        o_lsu_pkg                ,
    output logic         o_lsu_idle               ,

    output lsu_trap_t    o_trap_pkg
);

typedef enum logic [1:0] {
    IDLE     ,
    REQUEST  ,
    RESPONSE ,
    SC_FAIL
} state_t ;

state_t curr_state        ;
state_t next_state        ;
logic   IDLE_stage        ;
logic   REQUEST_stage     ;
logic   RESPONSE_stage    ;
logic   SC_FAIL_stage     ;
logic   dmem_req_accept   ;
logic   dmem_rsq_accept   ;
logic   req_inflight      ;
logic   discard_q         ;
logic   access_last       ;
logic   response_release  ;
logic   lsu_accept_ready  ;
logic   bypass_request    ;
logic   bypass_req_accept ;

always_comb begin : state_indication_signal
    IDLE_stage     = (curr_state == IDLE     ) ;
    REQUEST_stage  = (curr_state == REQUEST  ) ;
    RESPONSE_stage = (curr_state == RESPONSE ) ;
    SC_FAIL_stage  = (curr_state == SC_FAIL  ) ;
end

lsu_t        lsu_pkg_q            ;
logic [3:0]  forward_mask_q       ;
logic [31:0] forward_data_q       ;
logic        reservation_cancel_q ;
logic        pre_valid            ;
logic        buffer_en            ;
logic        buffer_clear         ;
logic        accept_req           ;
logic        accept_bus           ;
logic        accept_null          ;

prim_register_clr #(.WIDTH($bits(lsu_pkg_q)))  u_LSU_stage_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (buffer_en    ),
    .i_clear  (buffer_clear ),
    .i_d      (i_lsu_pkg    ),
    .o_q      (lsu_pkg_q    )
);

prim_register #(.WIDTH(4)) u_forward_mask_buffer (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (buffer_en      ),
    .i_d     (i_forward_mask ),
    .o_q     (forward_mask_q )
);

prim_register #(.WIDTH(32)) u_forward_data_buffer (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (buffer_en      ),
    .i_d     (i_forward_data ),
    .o_q     (forward_data_q )
);

always_ff @(posedge i_clk, negedge i_rstn) begin : reservation_cancel_register
    if      (!i_rstn           ) reservation_cancel_q <= 1'b0                 ;
    else if (i_reservation_kill) reservation_cancel_q <= 1'b1                 ;
    else if (buffer_en         ) reservation_cancel_q <= i_reservation_cancel ;
    else if (buffer_clear      ) reservation_cancel_q <= 1'b0                 ;
end

logic [31:0]      effective_addr ;
logic [31:0]      phys_addr      ;
logic [31:0]      phys_addr_hi   ;
logic [31:0]      base_addr      ;
logic [31:0]      offset_addr    ;
logic [FLEN -1:0] store_data     ;
logic [4:0]       rd_addr        ;
logic [3:0]       bytemask       ;
logic             lsu_signed     ;
logic             lsu_double     ;
logic             rd_is_float    ;
logic             load_en        ;
logic             store_en       ;
logic             amo_en         ;
logic             lr_en          ;
logic             sc_en          ;
amo_op_e          amo_op         ;
logic             rd_wren        ;
logic             valid          ;

always_comb begin : signal_extraction_and_renaming
    base_addr   = lsu_pkg_q.base_addr                     ;
    offset_addr = lsu_pkg_q.offset_addr                   ;
    store_data  = lsu_pkg_q.store_data                    ;
    bytemask    = lsu_pkg_q.lsu_bytemask                  ;
    lsu_signed  = lsu_pkg_q.lsu_signed                    ;
    lsu_double  = lsu_pkg_q.lsu_double                    ;
    rd_is_float = lsu_pkg_q.rd_is_float                   ;
    rd_addr     = lsu_pkg_q.rd_addr                       ;
    load_en     = lsu_pkg_q.load_en                       ;
    store_en    = lsu_pkg_q.store_en                      ;
    amo_en      = lsu_pkg_q.amo_en                        ;
    lr_en       = lsu_pkg_q.lr_en                         ;
    sc_en       = lsu_pkg_q.sc_en                         ;
    amo_op      = lsu_pkg_q.amo_op                        ;
    rd_wren     = lsu_pkg_q.rd_wren                       ;
    valid       = lsu_pkg_q.valid & ~i_flush & ~discard_q ;
end

assign pre_valid = i_lsu_pkg.valid ;

logic [31:0] pre_effective_addr ;
logic [1:0]  pre_addr_offset    ;
logic        pre_size_halfword  ;
logic        pre_size_word      ;
logic        pre_misalign       ;

prim_adder_32bit u_pre_effective_addr_adder (
    .i_a     (i_lsu_pkg.base_addr   ),
    .i_b     (i_lsu_pkg.offset_addr ),
    .i_sub   (1'b0                  ),
    .o_sum   (pre_effective_addr    ),
    .o_cout  (                      )
);

assign pre_addr_offset   = (pre_effective_addr[1:0])                                                                                             ;
assign pre_size_halfword = (i_lsu_pkg.lsu_bytemask == 4'b0011)                                                                                   ;
assign pre_size_word     = (i_lsu_pkg.lsu_bytemask == 4'b1111)                                                                                   ;
assign pre_misalign      = (pre_valid) & ( (pre_size_halfword & pre_addr_offset[0]        ) | (pre_size_word     & (pre_addr_offset != 2'b00)) ) ;

logic pre_sc_en   ;
logic pre_sc_hit  ;
logic pre_sc_fail ;

assign pre_sc_en   = (i_lsu_pkg.sc_en)                         ;
assign pre_sc_fail = (pre_valid) & (pre_sc_en) & ~(pre_sc_hit) ;

assign accept_req   = (lsu_accept_ready) & (pre_valid) & ~(i_flush) & ~(i_trap_kill) & ~(pre_misalign) ;
assign accept_bus   = (accept_req) & ~(pre_sc_fail)                                                    ;
assign accept_null  = (accept_req) &  (pre_sc_fail)                                                    ;
assign buffer_en    = (accept_req)                                                                     ;
assign buffer_clear = (lsu_accept_ready) & ~(buffer_en)                                                ;

prim_adder_32bit u_effective_addr_adder (
    .i_a     (base_addr      ),
    .i_b     (offset_addr    ),
    .i_sub   (1'b0           ),
    .o_sum   (effective_addr ),
    .o_cout  (               )
);

prim_register #(.WIDTH(32)) u_paddr_buffer (
    .i_clk   (i_clk       ),
    .i_rstn  (i_rstn      ),
    .i_en    (buffer_en   ),
    .i_d     (i_lsu_paddr ),
    .o_q     (phys_addr   )
);

prim_register #(.WIDTH(32)) u_paddr_hi_buffer (
    .i_clk   (i_clk          ),
    .i_rstn  (i_rstn         ),
    .i_en    (buffer_en      ),
    .i_d     (i_lsu_paddr_hi ),
    .o_q     (phys_addr_hi   )
);

logic        beat_q    ;
logic        beat_set  ;
logic        beat_clr  ;
logic        beat_last ;
logic [31:0] beat_addr ;

assign beat_set  = (dmem_rsq_accept) & (lsu_double) & ~(beat_q) ;
assign beat_clr  = (lsu_accept_ready)                           ;
assign beat_last = ~(lsu_double) | (beat_q)                     ;

prim_register_clr #(.WIDTH(1)) u_beat_reg (
    .i_clk    (i_clk    ),
    .i_rstn   (i_rstn   ),
    .i_en     (beat_set ),
    .i_clear  (beat_clr ),
    .i_d      (1'b1     ),
    .o_q      (beat_q   )
);

assign beat_addr = (beat_q) ? phys_addr_hi : phys_addr ;

logic [1:0]  addr_offset   ;
logic [31:0] word_addr     ;
logic [3:0]  bytemask_lane ;
logic        size_nop      ;
logic        size_byte     ;
logic        size_halfword ;
logic        size_word     ;
logic        addr_misalign ;

assign addr_offset   = (beat_addr[1:0])         ;
assign word_addr     = {beat_addr[31:2], 2'b00} ;
assign size_nop      = (bytemask == 4'b0000)    ;
assign size_byte     = (bytemask == 4'b0001)    ;
assign size_halfword = (bytemask == 4'b0011)    ;
assign size_word     = (bytemask == 4'b1111)    ;

assign bytemask_lane = 4'(bytemask << addr_offset) ;

assign addr_misalign = (size_halfword & addr_offset[0]) | (size_word     & (addr_offset != 2'b00)) ;

logic [3:0][7:0] wdata_lane ;

logic [63:0] store_data_wide ;
logic [31:0] store_word      ;

assign store_data_wide = 64'(store_data)                                           ;
assign store_word      = (beat_q) ? store_data_wide[63:32] : store_data_wide[31:0] ;

always_comb begin : store_lane0_placement
    if      (addr_offset == 2'b00) wdata_lane[0] = store_word[7: 0] ;
    else                           wdata_lane[0] = 8'h00            ;
end

always_comb begin : store_lane1_placement
    if      (addr_offset == 2'b00) wdata_lane[1] = store_word[15: 8] ;
    else if (addr_offset == 2'b01) wdata_lane[1] = store_word[7: 0]  ;
    else                           wdata_lane[1] = 8'h00             ;
end

always_comb begin : store_lane2_placement
    if      (addr_offset == 2'b00) wdata_lane[2] = store_word[23:16] ;
    else if (addr_offset == 2'b01) wdata_lane[2] = store_word[15: 8] ;
    else if (addr_offset == 2'b10) wdata_lane[2] = store_word[7: 0]  ;
    else                           wdata_lane[2] = 8'h00             ;
end

always_comb begin : store_lane3_placement
    if      (addr_offset == 2'b00) wdata_lane[3] = store_word[31:24] ;
    else if (addr_offset == 2'b01) wdata_lane[3] = store_word[23:16] ;
    else if (addr_offset == 2'b10) wdata_lane[3] = store_word[15: 8] ;
    else                           wdata_lane[3] = store_word[7: 0]  ;
end

logic [1:0]  pre_lane_offset   ;
logic [3:0]  pre_bytemask_lane ;
logic [31:0] pre_store_word    ;
logic [31:0] pre_wdata_lane    ;

assign bypass_request    = ENABLE_REQUEST_BYPASS & accept_bus ;
assign bypass_req_accept = (bypass_request) & (i_dmem_ready)                                                                                               ;
assign pre_lane_offset   = (pre_effective_addr[1:0])                                                                                                       ;
assign pre_bytemask_lane = 4'(i_lsu_pkg.lsu_bytemask << pre_lane_offset)                                                                                   ;
assign pre_store_word    = i_lsu_pkg.store_data[31:0]                                                                                                      ;

always_comb begin : bypass_store_data_lane_placement
    if      (pre_lane_offset == 2'b00) pre_wdata_lane = pre_store_word                     ;
    else if (pre_lane_offset == 2'b01) pre_wdata_lane = {pre_store_word[23:0],  8'h00}     ;
    else if (pre_lane_offset == 2'b10) pre_wdata_lane = {pre_store_word[15:0], 16'h0000}   ;
    else                               pre_wdata_lane = {pre_store_word[7:0], 24'h00_0000} ;
end

always_comb begin : memory_request_payload_selection
    if (bypass_request) begin
        o_lsu_addr   = {i_lsu_paddr[31:2], 2'b00} ;
        o_lsu_wdata  = pre_wdata_lane             ;
        o_lsu_bmsk   = pre_bytemask_lane          ;
        o_lsu_wren   = i_lsu_pkg.store_en         ;
        o_lsu_amo_en = i_lsu_pkg.amo_en           ;
        o_lsu_amo_op = i_lsu_pkg.amo_op           ;
    end
    else begin
        o_lsu_addr   = word_addr     ;
        o_lsu_wdata  = wdata_lane    ;
        o_lsu_bmsk   = bytemask_lane ;
        o_lsu_wren   = store_en      ;
        o_lsu_amo_en = amo_en        ;
        o_lsu_amo_op = amo_op        ;
    end
end

assign o_lsu_valid = (REQUEST_stage) | (bypass_request) ;

assign o_lsu_ready      = (RESPONSE_stage) & (i_wb_ack | ~(load_en | sc_en) | ~beat_last | i_dmem_error) ;
assign dmem_req_accept  = (o_lsu_valid) & (i_dmem_ready)                                  ;
assign dmem_rsq_accept  = (o_lsu_ready) & (i_dmem_valid)                                  ;
assign req_inflight     = (REQUEST_stage) | (RESPONSE_stage)                              ;

assign access_last      = (beat_last) | (i_dmem_error)                                    ;
assign response_release = (RESPONSE_stage) & (dmem_rsq_accept) & (access_last)            ;
assign lsu_accept_ready = (IDLE_stage) | (response_release)                               ;

logic discard_set ;
logic discard_clr ;

assign discard_set = (i_flush) & (req_inflight) & ~(dmem_rsq_accept) ;
assign discard_clr = (dmem_rsq_accept)                               ;

prim_register_clr #(.WIDTH(1)) u_discard_reg (
    .i_clk    (i_clk       ),
    .i_rstn   (i_rstn      ),
    .i_en     (discard_set ),
    .i_clear  (discard_clr ),
    .i_d      (1'b1        ),
    .o_q      (discard_q   )
);

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (!i_rstn) curr_state <= IDLE       ;
    else              curr_state <= next_state ;
end

always_comb begin
    case(curr_state)
        IDLE     : if      (bypass_req_accept                   ) next_state = RESPONSE ;
                   else if (accept_bus                          ) next_state = REQUEST  ;
                   else if (accept_null                         ) next_state = SC_FAIL  ;
                   else                                           next_state = IDLE     ;

        REQUEST  : if      (dmem_req_accept                     ) next_state = RESPONSE ;
                   else                                           next_state = REQUEST  ;

        RESPONSE : if      (response_release & bypass_req_accept) next_state = RESPONSE ;
                   else if (response_release & accept_bus       ) next_state = REQUEST  ;
                   else if (response_release & accept_null      ) next_state = SC_FAIL  ;
                   else if (response_release                    ) next_state = IDLE     ;
                   else if (dmem_rsq_accept                     ) next_state = REQUEST  ;
                   else                                           next_state = RESPONSE ;

        SC_FAIL  : if      (i_wb_ack                            ) next_state = IDLE     ;
                   else                                           next_state = SC_FAIL  ;

        default  :                                                next_state = IDLE     ;
    endcase
end

logic res_reserve_en         ;
logic res_probe_en           ;
logic res_release_en         ;
logic res_hit                ;
logic res_reserved           ;
logic sc_resolved            ;
logic reserve_turn_same_word ;
logic snoop_turn_same_word   ;
logic reserve_turn_hit       ;
logic reserve_turn_kill      ;

assign res_reserve_en = (dmem_rsq_accept) & (valid) & (lr_en) & ~(reservation_cancel_q) & ~(i_reservation_kill) & ~(i_dmem_error) ;
assign res_probe_en   = (dmem_rsq_accept) & (valid) & (store_en | amo_en)                                       ;
assign sc_resolved    = ((dmem_rsq_accept) & (valid) & (sc_en)) | (SC_FAIL_stage)                               ;
assign res_release_en = (sc_resolved) | (i_reservation_kill) | (i_mret_taken)                                   ;

lr_sc_reservation u_reservation (
    .i_clk           (i_clk          ),
    .i_rstn          (i_rstn         ),
    .i_reserve_en    (res_reserve_en ),
    .i_reserve_addr  (phys_addr      ),
    .i_probe_en      (res_probe_en   ),
    .i_probe_addr    (phys_addr      ),
    .i_snoop_en      (i_snoop_valid  ),
    .i_snoop_addr    (i_snoop_addr   ),
    .i_release_en    (res_release_en ),
    .i_check_addr    (i_lsu_paddr    ),
    .o_reserved      (res_reserved   ),
    .o_hit           (res_hit        )
);

assign reserve_turn_same_word = (phys_addr[31:2] == i_lsu_paddr[31:2])                                                                                         ;
assign snoop_turn_same_word   = (i_snoop_addr[31:2] == i_lsu_paddr[31:2])                                                                                      ;
assign reserve_turn_hit       = (res_reserve_en) & (reserve_turn_same_word)                                                                                    ;
assign reserve_turn_kill      = (res_reserve_en) | (res_release_en) | ((res_probe_en) & (reserve_turn_same_word)) | ((i_snoop_valid) & (snoop_turn_same_word)) ;
assign pre_sc_hit             = (reserve_turn_hit) | ((res_hit) & ~(reserve_turn_kill))                                                                        ;

logic [31:0]     rdata_lane      ;
logic [3:0][7:0] rdata_extended  ;
logic [31:0]     rdata_forwarded ;

always_comb begin : forwarded_read_data_merge
    if      (forward_mask_q[0]) rdata_forwarded[7: 0] = forward_data_q[7: 0] ;
    else                        rdata_forwarded[7: 0] = i_dmem_rdata [7: 0]  ;
    if      (forward_mask_q[1]) rdata_forwarded[15: 8] = forward_data_q[15: 8] ;
    else                        rdata_forwarded[15: 8] = i_dmem_rdata [15: 8]  ;
    if      (forward_mask_q[2]) rdata_forwarded[23:16] = forward_data_q[23:16] ;
    else                        rdata_forwarded[23:16] = i_dmem_rdata [23:16]  ;
    if      (forward_mask_q[3]) rdata_forwarded[31:24] = forward_data_q[31:24] ;
    else                        rdata_forwarded[31:24] = i_dmem_rdata [31:24]  ;
end

always_comb begin : load_lane_alignment
    if      (addr_offset == 2'b00) rdata_lane = {             rdata_forwarded[31: 0]} ;
    else if (addr_offset == 2'b01) rdata_lane = { 8'h00     , rdata_forwarded[31: 8]} ;
    else if (addr_offset == 2'b10) rdata_lane = {16'h0000   , rdata_forwarded[31:16]} ;
    else                           rdata_lane = {24'h00_0000, rdata_forwarded[31:24]} ;
end

always_comb begin : read_byte0_extension
    if      (size_nop) rdata_extended[0] = 8'h00            ;
    else               rdata_extended[0] = rdata_lane[7: 0] ;
end

always_comb begin : read_byte1_extension
    if      (size_nop               ) rdata_extended[1] = 8'h00              ;
    else if (size_byte &  lsu_signed) rdata_extended[1] = {8{rdata_lane[7]}} ;
    else if (size_byte & ~lsu_signed) rdata_extended[1] = 8'h00              ;
    else                              rdata_extended[1] = rdata_lane[15: 8]  ;
end

always_comb begin : read_byte2_extension
    if      (size_nop                   ) rdata_extended[2] = 8'h00               ;
    else if (size_byte     &  lsu_signed) rdata_extended[2] = {8{rdata_lane[7]}}  ;
    else if (size_halfword &  lsu_signed) rdata_extended[2] = {8{rdata_lane[15]}} ;
    else if (size_byte | size_halfword  ) rdata_extended[2] = 8'h00               ;
    else                                  rdata_extended[2] = rdata_lane[23:16]   ;
end

always_comb begin : read_byte3_extension
    if      (size_nop                   ) rdata_extended[3] = 8'h00               ;
    else if (size_byte     &  lsu_signed) rdata_extended[3] = {8{rdata_lane[7]}}  ;
    else if (size_halfword &  lsu_signed) rdata_extended[3] = {8{rdata_lane[15]}} ;
    else if (size_byte | size_halfword  ) rdata_extended[3] = 8'h00               ;
    else                                  rdata_extended[3] = rdata_lane[31:24]   ;
end

logic [31:0] load_lo_q  ;
logic        load_lo_en ;

assign load_lo_en = (dmem_rsq_accept) & (load_en) & (lsu_double) & ~(beat_q) ;

prim_register_clr #(.WIDTH(32)) u_load_low_word_reg (
    .i_clk    (i_clk      ),
    .i_rstn   (i_rstn     ),
    .i_en     (load_lo_en ),
    .i_clear  (1'b0       ),
    .i_d      (rdata_lane ),
    .o_q      (load_lo_q  )
);

logic [31:0]      sc_result        ;
logic [FLEN -1:0] wb_rd_data       ;
logic [FLEN -1:0] load_word_data   ;
logic [FLEN -1:0] load_double_data ;
logic             sc_fail_retire   ;
logic             box_load         ;

assign sc_result      = {31'h0, SC_FAIL_stage}    ;
assign sc_fail_retire = (SC_FAIL_stage) & (valid) ;

assign box_load = (rd_is_float) & ~(lsu_double) ;

fpu_nan_box u_load_nan_box (
    .i_data  (rdata_extended ),
    .i_en    (box_load       ),
    .o_data  (load_word_data )
);

assign load_double_data = FLEN'({rdata_lane, load_lo_q}) ;

always_comb begin : writeback_data_selection
    if      (sc_en     ) wb_rd_data = FLEN'(sc_result) ;
    else if (lsu_double) wb_rd_data = load_double_data ;
    else                 wb_rd_data = load_word_data   ;
end

assign o_lsu_pkg.rd_data     = wb_rd_data               ;
assign o_lsu_pkg.rd_addr     = rd_addr                  ;
assign o_lsu_pkg.rd_is_float = (rd_is_float)            ;
assign o_lsu_pkg.fflags      = 5'b0_0000                ;
assign o_lsu_pkg.is_fp       = 1'b0                     ;
assign o_lsu_pkg.rd_wren     = (rd_wren) & ~(discard_q) ;

assign o_lsu_pkg.valid = ((dmem_rsq_accept) & (valid) & (beat_last) & ~(i_dmem_error) & (load_en | sc_en)) | (sc_fail_retire) ;
assign o_lsu_idle      = (lsu_accept_ready)                                                                 ;

assign o_trap_pkg.pc             = (i_lsu_pkg.pc     )                                         ;
assign o_trap_pkg.addr           = (pre_effective_addr)                                        ;
assign o_trap_pkg.load_misalign  = (pre_misalign) & (i_lsu_pkg.load_en ) & ~(i_lsu_pkg.amo_en) ;
assign o_trap_pkg.store_misalign = (pre_misalign) & (i_lsu_pkg.store_en |  i_lsu_pkg.amo_en)   ;

assign o_trap_pkg.load_page_fault  = 1'b0                                    ;
assign o_trap_pkg.store_page_fault = 1'b0                                    ;
assign o_trap_pkg.load_pmp_fault   = 1'b0                                    ;
assign o_trap_pkg.store_pmp_fault  = 1'b0                                    ;
assign o_trap_pkg.req_pc           = (lsu_pkg_q.pc   )                       ;
assign o_trap_pkg.req_addr         = (effective_addr )                       ;
assign o_trap_pkg.req_load         = (req_inflight) & (load_en ) & ~(amo_en) ;
assign o_trap_pkg.req_store        = (req_inflight) & (store_en |  amo_en)   ;
assign o_trap_pkg.accept           = 1'b0                                    ;
assign o_trap_pkg.accept_load      = 1'b0                                    ;
assign o_trap_pkg.accept_store     = 1'b0                                    ;

`ifndef SYNTHESIS
`ifdef SIM
    property no_misaligned_request ;
        @(posedge i_clk) disable iff (!i_rstn)
        (o_lsu_valid) |-> ((bypass_request) ? !pre_misalign : !addr_misalign);
    endproperty
    assert property (no_misaligned_request)
        else $error("lsu: a misaligned access reached the memory, addr = 0x%08h", beat_addr);

    property double_second_beat_is_next_word ;
        @(posedge i_clk) disable iff (!i_rstn)
        (REQUEST_stage & o_lsu_valid & lsu_double & beat_q)
        |-> (beat_addr == phys_addr_hi);
    endproperty
    assert property (double_second_beat_is_next_word)
        else $error("lsu: the second beat of a double access is not at its own translation");

    property double_hi_is_next_word_within_a_page ;
        @(posedge i_clk) disable iff (!i_rstn)
        (accept_bus & i_lsu_pkg.lsu_double & (i_lsu_paddr[11:2] != 10'h3FF))
        |-> (i_lsu_paddr_hi == i_lsu_paddr + 32'd4);
    endproperty
    assert property (double_hi_is_next_word_within_a_page)
        else $error("lsu: a double inside one page has a high word that is not at + 4");

    property beat_only_for_double ;
        @(posedge i_clk) disable iff (!i_rstn)
        (beat_q) |-> (lsu_double);
    endproperty
    assert property (beat_only_for_double)
        else $error("lsu: a single word access reached the second beat");
`endif
`endif

`ifdef SIM
assign o_lsu_pkg.debug_pkg = lsu_pkg_q.debug_pkg ;

a_req_addr_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_lsu_valid && !i_dmem_ready) |=> $stable({o_lsu_addr, o_lsu_wdata, o_lsu_bmsk, o_lsu_wren}))
  else $error("lsu: the Data Memory request payload changed before it was accepted");

a_req_valid_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_lsu_valid && !i_dmem_ready) |=> o_lsu_valid)
  else $error("lsu: the Data Memory request valid was retracted before it was accepted");

a_single_outstanding: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (RESPONSE_stage && o_lsu_valid) |-> (dmem_rsq_accept && bypass_request))
  else $error("lsu: a second request was issued while one was still outstanding");

a_bypass_request_holds: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (bypass_request && !i_dmem_ready) |=>
        (REQUEST_stage && o_lsu_valid &&
         $stable({o_lsu_addr, o_lsu_wdata, o_lsu_bmsk, o_lsu_wren ,
                  o_lsu_amo_en, o_lsu_amo_op})))
  else $error("lsu: a bypassed request changed before the memory accepted it");

a_rsp_expected: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (dmem_rsq_accept) |-> RESPONSE_stage)
  else $error("lsu: a response was consumed outside of the RESPONSE state");

a_req_word_aligned: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_lsu_valid) |-> (o_lsu_addr[1:0] == 2'b00))
  else $error("lsu: the Data Memory request address is not word aligned");

a_discard_no_writeback: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (discard_q) |-> !o_lsu_pkg.valid)
  else $error("lsu: a wrong-path response was written back");

a_error_taken_at_once: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (RESPONSE_stage && i_dmem_valid && i_dmem_error) |-> (dmem_rsq_accept && !o_lsu_pkg.valid))
  else $error("lsu: a bus error was held for another cycle, or it wrote a result");

a_load_store_exclusive: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (REQUEST_stage) |-> !(load_en && store_en))
  else $error("lsu: the operation is decoded as a Load and a Store at the same time");

a_amo_never_wren: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (o_lsu_valid && o_lsu_amo_en) |-> !o_lsu_wren)
  else $error("lsu: an atomic was presented to the bus with the write enable raised");

a_sc_fail_is_silent: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (SC_FAIL_stage) |-> !o_lsu_valid)
  else $error("lsu: a failing store conditional reached the memory");

a_reservation_consumed: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (sc_resolved) |=> !u_reservation.valid_q || $past(res_reserve_en))
  else $error("lsu: the reservation outlived the store conditional that resolved it");

a_only_lr_reserves: assert property (@(posedge i_clk) disable iff (!i_rstn)
    (res_reserve_en) |-> (lr_en && load_en && !store_en))
  else $error("lsu: something other than LR.W armed the reservation");

    logic [FLEN -1:0] db_read_data            ;
    logic [31:0]      db_effective_addr       ;
    logic [31:0]      db_lsu_instr_bin        ;
    logic [31:0]      db_lsu_pc               ;
    logic [31:0]      db_lsu_imm              ;
    logic [4:0]       db_lsu_rs1_addr         ;
    logic [4:0]       db_lsu_rs2_addr         ;
    logic [4:0]       db_lsu_rd_addr          ;
    logic             db_lsu_use_pc           ;
    logic             db_lsu_use_imm          ;
    logic             db_lsu_use_rs1          ;
    logic             db_lsu_use_rs2          ;
    logic             db_lsu_alu_en           ;
    logic             db_lsu_branch_en        ;
    logic             db_lsu_load_en          ;
    logic             db_lsu_store_en         ;
    logic             db_lsu_mul_en           ;
    logic             db_lsu_div_en           ;
    logic             db_lsu_wren             ;
    logic             db_lsu_valid            ;
    logic             db_lsu_predicted_valid  ;
    logic [1:0]       db_lsu_predicted_count  ;
    logic [11:0]      db_lsu_predicted_ghr    ;
    logic [31:0]      db_lsu_predicted_target ;

    assign db_lsu_instr_bin        = lsu_pkg_q.debug_pkg.instr_bin        ;
    assign db_lsu_pc               = lsu_pkg_q.debug_pkg.pc               ;
    assign db_lsu_imm              = lsu_pkg_q.debug_pkg.imm              ;
    assign db_lsu_rs1_addr         = lsu_pkg_q.debug_pkg.rs1_addr         ;
    assign db_lsu_rs2_addr         = lsu_pkg_q.debug_pkg.rs2_addr         ;
    assign db_lsu_rd_addr          = lsu_pkg_q.debug_pkg.rd_addr          ;
    assign db_lsu_use_pc           = lsu_pkg_q.debug_pkg.use_pc           ;
    assign db_lsu_use_imm          = lsu_pkg_q.debug_pkg.use_imm          ;
    assign db_lsu_use_rs1          = lsu_pkg_q.debug_pkg.use_rs1          ;
    assign db_lsu_use_rs2          = lsu_pkg_q.debug_pkg.use_rs2          ;
    assign db_lsu_alu_en           = lsu_pkg_q.debug_pkg.alu_en           ;
    assign db_lsu_branch_en        = lsu_pkg_q.debug_pkg.branch_en        ;
    assign db_lsu_load_en          = lsu_pkg_q.debug_pkg.load_en          ;
    assign db_lsu_store_en         = lsu_pkg_q.debug_pkg.store_en         ;
    assign db_lsu_mul_en           = lsu_pkg_q.debug_pkg.mul_en           ;
    assign db_lsu_div_en           = lsu_pkg_q.debug_pkg.div_en           ;
    assign db_lsu_wren             = lsu_pkg_q.debug_pkg.rd_wren          ;
    assign db_lsu_valid            = lsu_pkg_q.debug_pkg.valid            ;
    assign db_lsu_predicted_valid  = lsu_pkg_q.debug_pkg.predicted_valid  ;
    assign db_lsu_predicted_count  = lsu_pkg_q.debug_pkg.predicted_count  ;
    assign db_lsu_predicted_ghr    = lsu_pkg_q.debug_pkg.predicted_ghr    ;
    assign db_lsu_predicted_target = lsu_pkg_q.debug_pkg.predicted_target ;

    assign db_read_data      = o_lsu_pkg.rd_data ;
    assign db_effective_addr = effective_addr    ;

    logic       db_lsu_amo_en    ;
    logic [3:0] db_lsu_amo_op    ;
    logic       db_lsu_lr_en     ;
    logic       db_lsu_sc_en     ;
    logic       db_lsu_sc_fail   ;
    logic       db_lsu_res_valid ;
    logic       db_lsu_res_hit   ;

    assign db_lsu_amo_en    = (amo_en        ) ;
    assign db_lsu_amo_op    = (amo_op        ) ;
    assign db_lsu_lr_en     = (lr_en         ) ;
    assign db_lsu_sc_en     = (sc_en         ) ;
    assign db_lsu_sc_fail   = (SC_FAIL_stage ) ;
    assign db_lsu_res_valid = (res_reserved  ) ;
    assign db_lsu_res_hit   = (res_hit       ) ;

`endif

endmodule
