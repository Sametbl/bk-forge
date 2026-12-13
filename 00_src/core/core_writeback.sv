/*
 * Filename    : core_writeback.sv
 * Module Name : core_writeback
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Single-port register-file writeback arbitration and result holding.
 */

import riscv_pkg::*;

module core_writeback #(
    parameter int unsigned WB_MAX_SHORT_BYPASS = 8
)(

    input  logic    i_clk               ,
    input  logic    i_rstn              ,

    input  logic    i_stall_alu         ,
    input  logic    i_stall_bru         ,
    input  logic    i_stall_lsu         ,
    input  logic    i_stall_mul         ,
    input  logic    i_stall_div         ,
    input  logic    i_stall_fpu         ,
    input  logic    i_stall_csr         ,

    input  logic    i_flush_alu         ,
    input  logic    i_flush_bru         ,
    input  logic    i_flush_lsu         ,
    input  logic    i_flush_mul         ,
    input  logic    i_flush_div         ,
    input  logic    i_flush_fpu         ,
    input  logic    i_flush_csr         ,

    input  pipe_t   i_alu_wb_pkg        ,
    input  pipe_t   i_bru_wb_pkg        ,
    input  pipe_t   i_lsu_wb_pkg        ,
    input  pipe_t   i_mul_wb_pkg        ,
    input  pipe_t   i_div_wb_pkg        ,
    input  pipe_t   i_fpu_wb_pkg        ,
    input  pipe_t   i_csr_wb_pkg        ,

    output pipe_t   o_alu_wb_pkg        ,
    output pipe_t   o_bru_wb_pkg        ,
    output pipe_t   o_lsu_wb_pkg        ,
    output pipe_t   o_mul_wb_pkg        ,
    output pipe_t   o_div_wb_pkg        ,
    output pipe_t   o_fpu_wb_pkg        ,
    output pipe_t   o_csr_wb_pkg        ,

    output logic    o_wb_fpu_ack        ,

    output logic    o_wb_lsu_ready      ,
    output logic    o_wb_mul_ready      ,
    output logic    o_wb_div_ready      ,

    output logic    o_wb_starve         ,

    output pipe_t   o_wb_rf_pkg
);

pipe_t alu_wb_pkg_q ;
pipe_t bru_wb_pkg_q ;
pipe_t lsu_wb_pkg_q ;
pipe_t mul_wb_pkg_q ;
pipe_t div_wb_pkg_q ;
pipe_t fpu_wb_pkg_q ;
pipe_t csr_wb_pkg_q ;
pipe_t wb_rf_pkg    ;
pipe_t empty_wb_pkg ;
logic [2:0] wb_sel ;

logic           alu_exe_valid, alu_wb_valid ;
logic           bru_exe_valid, bru_wb_valid ;
logic           lsu_exe_valid, lsu_wb_valid ;
logic           mul_exe_valid, mul_wb_valid ;
logic           div_exe_valid, div_wb_valid ;
logic           fpu_exe_valid, fpu_wb_valid ;
logic           csr_exe_valid, csr_wb_valid ;

logic           alu_buff_en, alu_buff_clr ;
logic           bru_buff_en, bru_buff_clr ;
logic           lsu_buff_en, lsu_buff_clr ;
logic           mul_buff_en, mul_buff_clr ;
logic           div_buff_en, div_buff_clr ;
logic           fpu_buff_en, fpu_buff_clr ;
logic           csr_buff_en, csr_buff_clr ;

logic wb_lsu_ack ;
logic wb_mul_ack ;
logic wb_div_ack ;
logic wb_fpu_ack ;

always_comb begin
    alu_exe_valid = (i_alu_wb_pkg.rd_wren  &  i_alu_wb_pkg.valid) ;
    bru_exe_valid = (i_bru_wb_pkg.rd_wren  &  i_bru_wb_pkg.valid) ;
    lsu_exe_valid = (i_lsu_wb_pkg.rd_wren  &  i_lsu_wb_pkg.valid) ;
    mul_exe_valid = (i_mul_wb_pkg.rd_wren  &  i_mul_wb_pkg.valid) ;
    div_exe_valid = (i_div_wb_pkg.rd_wren  &  i_div_wb_pkg.valid) ;
    fpu_exe_valid = (i_fpu_wb_pkg.rd_wren  &  i_fpu_wb_pkg.valid) ;
    csr_exe_valid = (i_csr_wb_pkg.rd_wren  &  i_csr_wb_pkg.valid) ;
    alu_wb_valid  = (alu_wb_pkg_q.rd_wren  &  alu_wb_pkg_q.valid) ;
    bru_wb_valid  = (bru_wb_pkg_q.rd_wren  &  bru_wb_pkg_q.valid) ;
    lsu_wb_valid  = (lsu_wb_pkg_q.rd_wren  &  lsu_wb_pkg_q.valid) ;
    mul_wb_valid  = (mul_wb_pkg_q.rd_wren  &  mul_wb_pkg_q.valid) ;
    div_wb_valid  = (div_wb_pkg_q.rd_wren  &  div_wb_pkg_q.valid) ;
    fpu_wb_valid  = (fpu_wb_pkg_q.rd_wren  &  fpu_wb_pkg_q.valid) ;
    csr_wb_valid  = (csr_wb_pkg_q.rd_wren  &  csr_wb_pkg_q.valid) ;
end

assign alu_buff_en = ~(i_stall_alu) & (alu_exe_valid)                    ;
assign bru_buff_en = ~(i_stall_bru) & (bru_exe_valid)                    ;
assign csr_buff_en = ~(i_stall_csr) & (csr_exe_valid)                    ;
assign lsu_buff_en = ~(i_stall_lsu) & (lsu_exe_valid) & (o_wb_lsu_ready) ;
assign mul_buff_en = ~(i_stall_mul) & (mul_exe_valid) & (o_wb_mul_ready) ;
assign div_buff_en = ~(i_stall_div) & (div_exe_valid) & (o_wb_div_ready) ;

assign fpu_buff_en  = ~(i_stall_fpu) & (fpu_exe_valid) & ~(fpu_wb_valid) ;
assign alu_buff_clr = (i_flush_alu) | (~alu_exe_valid)                   ;
assign bru_buff_clr = (i_flush_bru) | (~bru_exe_valid)                   ;
assign csr_buff_clr = (i_flush_csr) | (~csr_exe_valid)                   ;
assign lsu_buff_clr = (i_flush_lsu) | (wb_lsu_ack & ~lsu_buff_en)        ;
assign mul_buff_clr = (i_flush_mul) | (wb_mul_ack & ~mul_buff_en)        ;
assign div_buff_clr = (i_flush_div) | (wb_div_ack & ~div_buff_en)        ;
assign fpu_buff_clr = (i_flush_fpu) | (wb_fpu_ack)                       ;
assign empty_wb_pkg = {{($bits(wb_rf_pkg)){1'b0}}}                       ;

prim_register_clr #(.WIDTH($bits(alu_wb_pkg_q))) u_alu_exe_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (alu_buff_en  ),
    .i_clear  (alu_buff_clr ),
    .i_d      (i_alu_wb_pkg ),
    .o_q      (alu_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(bru_wb_pkg_q))) u_bru_exe_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (bru_buff_en  ),
    .i_clear  (bru_buff_clr ),
    .i_d      (i_bru_wb_pkg ),
    .o_q      (bru_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(lsu_wb_pkg_q))) u_lsu_retired_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (lsu_buff_en  ),
    .i_clear  (lsu_buff_clr ),
    .i_d      (i_lsu_wb_pkg ),
    .o_q      (lsu_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(mul_wb_pkg_q))) u_mul_retired_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (mul_buff_en  ),
    .i_clear  (mul_buff_clr ),
    .i_d      (i_mul_wb_pkg ),
    .o_q      (mul_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(div_wb_pkg_q))) u_div_retired_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (div_buff_en  ),
    .i_clear  (div_buff_clr ),
    .i_d      (i_div_wb_pkg ),
    .o_q      (div_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(fpu_wb_pkg_q))) u_fpu_retired_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (fpu_buff_en  ),
    .i_clear  (fpu_buff_clr ),
    .i_d      (i_fpu_wb_pkg ),
    .o_q      (fpu_wb_pkg_q )
);

prim_register_clr #(.WIDTH($bits(csr_wb_pkg_q))) u_csr_retired_buffer (
    .i_clk    (i_clk        ),
    .i_rstn   (i_rstn       ),
    .i_en     (csr_buff_en  ),
    .i_clear  (csr_buff_clr ),
    .i_d      (i_csr_wb_pkg ),
    .o_q      (csr_wb_pkg_q )
);

writeback_arbiter #(
    .MAX_SHORT_BYPASS  (WB_MAX_SHORT_BYPASS )
) u_writeback_arbitrator (
    .i_clk        (i_clk        ),
    .i_rstn       (i_rstn       ),
    .i_alu_valid  (alu_wb_valid ),
    .i_bru_valid  (bru_wb_valid ),
    .i_lsu_valid  (lsu_wb_valid ),
    .i_mul_valid  (mul_wb_valid ),
    .i_div_valid  (div_wb_valid ),
    .i_fpu_valid  (fpu_wb_valid ),
    .i_csr_valid  (csr_wb_valid ),
    .o_ack_wb_lsu  (wb_lsu_ack ),
    .o_ack_wb_mul  (wb_mul_ack ),
    .o_ack_wb_div  (wb_div_ack ),
    .o_ack_wb_fpu  (wb_fpu_ack ),
    .o_wb_starve  (o_wb_starve ),
    .o_wb_sel     (wb_sel      )
);

prim_mux_8x1 #(.WIDTH($bits(wb_rf_pkg))) u_writeback_mux (
    .i_sel  (wb_sel       ),
    .i_0    (empty_wb_pkg ),
    .i_1    (alu_wb_pkg_q ),
    .i_2    (bru_wb_pkg_q ),
    .i_3    (csr_wb_pkg_q ),
    .i_4    (lsu_wb_pkg_q ),
    .i_5    (mul_wb_pkg_q ),
    .i_6    (div_wb_pkg_q ),
    .i_7    (fpu_wb_pkg_q ),
    .o_mux  (wb_rf_pkg    )
);

assign o_alu_wb_pkg = alu_wb_pkg_q ;
assign o_bru_wb_pkg = bru_wb_pkg_q ;
assign o_lsu_wb_pkg = lsu_wb_pkg_q ;
assign o_mul_wb_pkg = mul_wb_pkg_q ;
assign o_div_wb_pkg = div_wb_pkg_q ;
assign o_fpu_wb_pkg = fpu_wb_pkg_q ;
assign o_csr_wb_pkg = csr_wb_pkg_q ;
assign o_wb_fpu_ack = wb_fpu_ack   ;
assign o_wb_lsu_ready = ~lsu_wb_valid | wb_lsu_ack ;
assign o_wb_mul_ready = ~mul_wb_valid | wb_mul_ack ;
assign o_wb_div_ready = ~div_wb_valid | wb_div_ack ;
assign o_wb_rf_pkg    = wb_rf_pkg                  ;

`ifdef SIM

        logic [6:0] db_wb_pending    ;
        logic [5:0] db_wb_rd  [7]    ;
        logic       db_waw_violation ;

        always_comb begin : writeback_pending_alias
            db_wb_pending = {fpu_wb_valid        , csr_wb_valid        , div_wb_valid        , mul_wb_valid        , lsu_wb_valid        , bru_wb_valid        , alu_wb_valid        } ;
            db_wb_rd[0]   = {alu_wb_pkg_q.rd_is_float, alu_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[1]   = {bru_wb_pkg_q.rd_is_float, bru_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[2]   = {lsu_wb_pkg_q.rd_is_float, lsu_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[3]   = {mul_wb_pkg_q.rd_is_float, mul_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[4]   = {div_wb_pkg_q.rd_is_float, div_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[5]   = {csr_wb_pkg_q.rd_is_float, csr_wb_pkg_q.rd_addr}                                                                                                           ;
            db_wb_rd[6]   = {fpu_wb_pkg_q.rd_is_float, fpu_wb_pkg_q.rd_addr}                                                                                                           ;
        end

        always_comb begin : writeback_waw_violation_check
            db_waw_violation = 1'b0 ;
            for (int i = 0; i < 7; i++)
                for (int j = i + 1; j < 7; j++)
                    if (db_wb_pending[i] & db_wb_pending[j] &
                        (db_wb_rd[i] == db_wb_rd[j]) & (db_wb_rd[i] != 6'b000000))
                        db_waw_violation = 1'b1 ;
        end

        a_writeback_single_pending_write: assert property (@(posedge i_clk) disable iff (!i_rstn)
            (!db_waw_violation))
          else $error("core_writeback: two retired buffers hold a pending write to the same register, a WAW hazard escaped the Decode interlock");

        a_lsu_slot_never_overwritten: assert property (@(posedge i_clk) disable iff (!i_rstn)
            lsu_buff_en |-> (!lsu_wb_valid | wb_lsu_ack))
          else $error("core_writeback: LSU result overwrote an occupied retirement slot");

        a_mul_slot_never_overwritten: assert property (@(posedge i_clk) disable iff (!i_rstn)
            mul_buff_en |-> (!mul_wb_valid | wb_mul_ack))
          else $error("core_writeback: MUL result overwrote an occupied retirement slot");

        a_div_slot_never_overwritten: assert property (@(posedge i_clk) disable iff (!i_rstn)
            div_buff_en |-> (!div_wb_valid | wb_div_ack))
          else $error("core_writeback: DIV result overwrote an occupied retirement slot");

        logic [FLEN -1:0] db_alu_rd_data ;
        logic [4:0]       db_alu_rd_addr ;
        logic             db_alu_rd_wren ;
        logic             db_alu_valid   ;
        logic [FLEN -1:0] db_bru_rd_data ;
        logic [4:0]       db_bru_rd_addr ;
        logic             db_bru_rd_wren ;
        logic             db_bru_valid   ;
        logic [FLEN -1:0] db_lsu_rd_data ;
        logic [4:0]       db_lsu_rd_addr ;
        logic             db_lsu_rd_wren ;
        logic             db_lsu_valid   ;
        logic [FLEN -1:0] db_mul_rd_data ;
        logic [4:0]       db_mul_rd_addr ;
        logic             db_mul_rd_wren ;
        logic             db_mul_valid   ;
        logic [FLEN -1:0] db_div_rd_data ;
        logic [4:0]       db_div_rd_addr ;
        logic             db_div_rd_wren ;
        logic             db_div_valid   ;

        assign  db_alu_rd_data = alu_wb_pkg_q.rd_data ;
        assign  db_alu_rd_addr = alu_wb_pkg_q.rd_addr ;
        assign  db_alu_rd_wren = alu_wb_pkg_q.rd_wren ;
        assign  db_alu_valid   = alu_wb_pkg_q.valid   ;

        assign  db_bru_rd_data = bru_wb_pkg_q.rd_data ;
        assign  db_bru_rd_addr = bru_wb_pkg_q.rd_addr ;
        assign  db_bru_rd_wren = bru_wb_pkg_q.rd_wren ;
        assign  db_bru_valid   = bru_wb_pkg_q.valid   ;

        assign  db_lsu_rd_data = lsu_wb_pkg_q.rd_data ;
        assign  db_lsu_rd_addr = lsu_wb_pkg_q.rd_addr ;
        assign  db_lsu_rd_wren = lsu_wb_pkg_q.rd_wren ;
        assign  db_lsu_valid   = lsu_wb_pkg_q.valid   ;

        assign  db_mul_rd_data = mul_wb_pkg_q.rd_data ;
        assign  db_mul_rd_addr = mul_wb_pkg_q.rd_addr ;
        assign  db_mul_rd_wren = mul_wb_pkg_q.rd_wren ;
        assign  db_mul_valid   = mul_wb_pkg_q.valid   ;

        assign  db_div_rd_data = div_wb_pkg_q.rd_data ;
        assign  db_div_rd_addr = div_wb_pkg_q.rd_addr ;
        assign  db_div_rd_wren = div_wb_pkg_q.rd_wren ;
        assign  db_div_valid   = div_wb_pkg_q.valid   ;

`endif

endmodule
