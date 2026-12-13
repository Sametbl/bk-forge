/*
 * Filename    : hazard_detection.sv
 * Module Name : hazard_detection
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Pipeline interlock for the multi-cycle execution units.
 */

import riscv_pkg::*;

module hazard_detection
(
    input  hazard_t      i_dcd_hazard_pkg    ,

    input  logic         i_lsu_ready         ,
    input  logic         i_lsu_drained       ,
    input  logic         i_device_wait       ,
    input  logic         i_csr_wren          ,
    input  logic         i_mul_ready         ,
    input  logic         i_div_ready         ,

    input  logic         i_fpu_stall         ,

    input  logic [31:0]  i_lsu_int_pending   ,
    input  logic [31:0]  i_lsu_float_pending ,
    input  logic         i_lsu_result_valid  ,
    input  logic [4:0]   i_lsu_result_rd     ,
    input  logic         i_lsu_result_float  ,
    input  logic [31:0]  i_mul_int_pending   ,
    input  logic         i_mul_result_valid  ,
    input  logic         i_mul_wren          ,
    input  logic         i_div_wren          ,
    input  logic [4:0]   i_rd_addr_mul       ,
    input  logic [4:0]   i_rd_addr_div       ,

    input  logic         i_mul_is_float      ,
    input  logic         i_div_is_float      ,

    input  logic         i_lsu_wb_wren       ,
    input  logic         i_lsu_wb_grant      ,
    input  logic         i_mul_wb_wren       ,
    input  logic         i_div_wb_wren       ,

    input  logic [4:0]   i_rd_addr_lsu_wb    ,
    input  logic [4:0]   i_rd_addr_mul_wb    ,
    input  logic [4:0]   i_rd_addr_div_wb    ,

    input  logic         i_lsu_wb_is_float   ,
    input  logic         i_mul_wb_is_float   ,
    input  logic         i_div_wb_is_float   ,

    input  logic         i_fpu_wren          ,
    input  logic [4:0]   i_rd_addr_fpu       ,
    input  logic         i_fpu_wb_wren       ,
    input  logic [4:0]   i_rd_addr_fpu_wb    ,

    output logic         o_discard_lsu       ,
    output logic         o_discard_mul       ,
    output logic         o_discard_div       ,
    output logic         o_stall             ,
    output logic         o_stall_but_lsq
);

logic [4:0] dec_rs1_addr      ;
logic [4:0] dec_rs2_addr      ;
logic [4:0] dec_rs3_addr      ;
logic [4:0] dec_rd_addr       ;
logic       dec_use_rs1       ;
logic       dec_use_rs2       ;
logic       dec_use_rs3       ;
logic       dec_load_en       ;
logic       dec_store_en      ;
logic       dec_fence         ;
logic       dec_fence_i       ;
logic       dec_sfence_vma    ;
logic       dec_csr_state_use ;
logic       wait_for_csr      ;
logic       dec_mul_en        ;
logic       dec_div_en        ;
logic       dec_wren          ;
logic       dec_valid         ;
logic       dec_rs1_float     ;
logic       dec_rs2_float     ;
logic       dec_rs3_float     ;
logic       dec_rd_float      ;

logic [5:0] dec_rs1_tag    ;
logic [5:0] dec_rs2_tag    ;
logic [5:0] dec_rs3_tag    ;
logic [5:0] dec_rd_tag     ;
logic [5:0] mul_tag        ;
logic [5:0] div_tag        ;
logic [5:0] fpu_tag        ;
logic [5:0] lsu_result_tag ;
logic [5:0] lsu_wb_tag     ;
logic [5:0] mul_wb_tag     ;
logic [5:0] div_wb_tag     ;
logic [5:0] fpu_wb_tag     ;

always_comb begin : signal_aliasing
    dec_rs1_addr      = i_dcd_hazard_pkg.rs1_addr      ;
    dec_rs2_addr      = i_dcd_hazard_pkg.rs2_addr      ;
    dec_rs3_addr      = i_dcd_hazard_pkg.rs3_addr      ;
    dec_rd_addr       = i_dcd_hazard_pkg.rd_addr       ;
    dec_use_rs1       = i_dcd_hazard_pkg.use_rs1       ;
    dec_use_rs2       = i_dcd_hazard_pkg.use_rs2       ;
    dec_use_rs3       = i_dcd_hazard_pkg.use_rs3       ;
    dec_load_en       = i_dcd_hazard_pkg.load_en       ;
    dec_store_en      = i_dcd_hazard_pkg.store_en      ;
    dec_fence         = i_dcd_hazard_pkg.fence         ;
    dec_fence_i       = i_dcd_hazard_pkg.fence_i       ;
    dec_sfence_vma    = i_dcd_hazard_pkg.sfence_vma    ;
    dec_csr_state_use = i_dcd_hazard_pkg.csr_state_use ;
    dec_mul_en        = i_dcd_hazard_pkg.mul_en        ;
    dec_div_en        = i_dcd_hazard_pkg.div_en        ;
    dec_wren          = i_dcd_hazard_pkg.rd_wren       ;
    dec_valid         = i_dcd_hazard_pkg.valid         ;
    dec_rs1_float     = i_dcd_hazard_pkg.rs1_is_float  ;
    dec_rs2_float     = i_dcd_hazard_pkg.rs2_is_float  ;
    dec_rs3_float     = i_dcd_hazard_pkg.rs3_is_float  ;
    dec_rd_float      = i_dcd_hazard_pkg.rd_is_float   ;
end

assign dec_rs1_tag    = {dec_rs1_float, dec_rs1_addr}         ;
assign dec_rs2_tag    = {dec_rs2_float, dec_rs2_addr}         ;
assign dec_rs3_tag    = {dec_rs3_float, dec_rs3_addr}         ;
assign dec_rd_tag     = {dec_rd_float , dec_rd_addr }         ;
assign mul_tag        = {i_mul_is_float, i_rd_addr_mul}       ;
assign div_tag        = {i_div_is_float, i_rd_addr_div}       ;
assign fpu_tag        = {1'b0          , i_rd_addr_fpu}       ;
assign lsu_result_tag = {i_lsu_result_float, i_lsu_result_rd} ;
assign lsu_wb_tag     = {i_lsu_wb_is_float, i_rd_addr_lsu_wb} ;
assign mul_wb_tag     = {i_mul_wb_is_float, i_rd_addr_mul_wb} ;
assign div_wb_tag     = {i_div_wb_is_float, i_rd_addr_div_wb} ;
assign fpu_wb_tag     = {1'b0             , i_rd_addr_fpu_wb} ;

logic dec_rs1_valid ;
logic dec_rs2_valid ;
logic dec_rs3_valid ;
logic dec_rd_valid  ;

logic rs1_eq_rd_mul ;
logic rs2_eq_rd_mul ;
logic rs3_eq_rd_mul ;
logic rs1_eq_rd_div ;
logic rs2_eq_rd_div ;
logic rs3_eq_rd_div ;

logic rd_eq_rd_mul ;
logic rd_eq_rd_div ;
logic rd_eq_rd_fpu ;

logic rd_eq_rd_lsu_wb ;
logic rd_eq_rd_mul_wb ;
logic rd_eq_rd_div_wb ;
logic rd_eq_rd_fpu_wb ;

assign dec_rs1_valid = (dec_valid) & (dec_use_rs1) & ~(~dec_rs1_float & (dec_rs1_addr == 5'b00000)) ;
assign dec_rs2_valid = (dec_valid) & (dec_use_rs2) & ~(~dec_rs2_float & (dec_rs2_addr == 5'b00000)) ;
assign dec_rs3_valid = (dec_valid) & (dec_use_rs3) & ~(~dec_rs3_float & (dec_rs3_addr == 5'b00000)) ;
assign dec_rd_valid  = (dec_valid) & (dec_wren)    & ~(~dec_rd_float  & (dec_rd_addr  == 5'b00000)) ;

always_comb begin : source_address_comparison

    rs1_eq_rd_mul = (dec_rs1_tag == mul_tag) & dec_rs1_valid ;
    rs2_eq_rd_mul = (dec_rs2_tag == mul_tag) & dec_rs2_valid ;
    rs3_eq_rd_mul = (dec_rs3_tag == mul_tag) & dec_rs3_valid ;

    rs1_eq_rd_div = (dec_rs1_tag == div_tag) & dec_rs1_valid ;
    rs2_eq_rd_div = (dec_rs2_tag == div_tag) & dec_rs2_valid ;
    rs3_eq_rd_div = (dec_rs3_tag == div_tag) & dec_rs3_valid ;
end

always_comb begin : destination_address_comparison
    rd_eq_rd_mul = (dec_rd_tag == mul_tag) & dec_rd_valid ;
    rd_eq_rd_div = (dec_rd_tag == div_tag) & dec_rd_valid ;
    rd_eq_rd_fpu = (dec_rd_tag == fpu_tag) & dec_rd_valid ;
end

always_comb begin : retired_buffer_address_comparison
    rd_eq_rd_lsu_wb = (dec_rd_tag == lsu_wb_tag) & dec_rd_valid ;
    rd_eq_rd_mul_wb = (dec_rd_tag == mul_wb_tag) & dec_rd_valid ;
    rd_eq_rd_div_wb = (dec_rd_tag == div_wb_tag) & dec_rd_valid ;
    rd_eq_rd_fpu_wb = (dec_rd_tag == fpu_wb_tag) & dec_rd_valid ;
end

logic wait_for_lsu   ;
logic wait_for_lsq   ;
logic wait_for_drain ;
logic wait_for_mul  ;
logic wait_for_div   ;
logic raw_depend_lsu ;
logic raw_depend_mul ;
logic raw_depend_div ;

logic waw_lsu ;
logic waw_mul ;
logic waw_div ;
logic waw_fpu ;

logic waw_lsu_wb            ;
logic waw_mul_wb            ;
logic waw_div_wb            ;
logic waw_fpu_wb            ;
logic rs1_lsu_result_hit    ;
logic rs2_lsu_result_hit    ;
logic rs3_lsu_result_hit    ;
logic raw_depend_lsu_active ;
logic raw_depend_lsu_wb     ;
logic raw_depend_mul_stage  ;
logic raw_depend_mul_output ;
logic waw_mul_stage         ;

always_comb begin : hazard_detection

    wait_for_lsq   = (~i_lsu_ready  ) & (dec_load_en | dec_store_en)                ;
    wait_for_drain = (~i_lsu_drained) & (dec_fence | dec_fence_i | dec_sfence_vma) ;
    wait_for_lsu   = (wait_for_lsq  ) | (wait_for_drain)                           ;

    wait_for_csr = (i_csr_wren) & (dec_valid)    ;
    wait_for_mul = (~i_mul_ready) & (dec_mul_en) ;
    wait_for_div = (~i_div_ready) & (dec_div_en) ;
end

always_comb begin : raw_detection

    rs1_lsu_result_hit = (i_lsu_result_valid) & ~(i_lsu_result_float) & (dec_rs1_tag == lsu_result_tag) ;
    rs2_lsu_result_hit = (i_lsu_result_valid) & ~(i_lsu_result_float) & (dec_rs2_tag == lsu_result_tag) ;
    rs3_lsu_result_hit = (i_lsu_result_valid) & ~(i_lsu_result_float) & (dec_rs3_tag == lsu_result_tag) ;

    raw_depend_lsu_active = (dec_rs1_valid & ((dec_rs1_float) ?
                        i_lsu_float_pending[dec_rs1_addr] : i_lsu_int_pending[dec_rs1_addr]) &
                        ~rs1_lsu_result_hit) |
                     (dec_rs2_valid & ((dec_rs2_float) ?
                        i_lsu_float_pending[dec_rs2_addr] : i_lsu_int_pending[dec_rs2_addr]) &
                        ~rs2_lsu_result_hit) |
                     (dec_rs3_valid & ((dec_rs3_float) ?
                        i_lsu_float_pending[dec_rs3_addr] : i_lsu_int_pending[dec_rs3_addr]) &
                        ~rs3_lsu_result_hit);

    raw_depend_lsu_wb = (i_lsu_wb_wren) & (i_lsu_wb_is_float) & ~(i_lsu_wb_grant) &
                        (((dec_rs1_tag == lsu_wb_tag) & dec_rs1_valid) |
                         ((dec_rs2_tag == lsu_wb_tag) & dec_rs2_valid) |
                         ((dec_rs3_tag == lsu_wb_tag) & dec_rs3_valid));
    raw_depend_lsu = (raw_depend_lsu_active | raw_depend_lsu_wb)                    ;

    raw_depend_mul_stage  = (dec_rs1_valid & ~dec_rs1_float & i_mul_int_pending[dec_rs1_addr]) |
                            (dec_rs2_valid & ~dec_rs2_float & i_mul_int_pending[dec_rs2_addr]) |
                            (dec_rs3_valid & ~dec_rs3_float & i_mul_int_pending[dec_rs3_addr]) ;
    raw_depend_mul_output = (rs1_eq_rd_mul | rs2_eq_rd_mul | rs3_eq_rd_mul) & (i_mul_wren) & (~i_mul_result_valid) ;
    raw_depend_mul        = (raw_depend_mul_stage | raw_depend_mul_output)                                         ;
    raw_depend_div = (rs1_eq_rd_div | rs2_eq_rd_div | rs3_eq_rd_div) & (i_div_wren) ;
end

always_comb begin : waw_detection
    waw_lsu = (dec_rd_valid) & (~raw_depend_lsu) & ((dec_rd_float) ? i_lsu_float_pending[dec_rd_addr] : i_lsu_int_pending[dec_rd_addr]) ;
    waw_mul_stage = (dec_rd_valid) & (~dec_rd_float) & (i_mul_int_pending[dec_rd_addr])                                                 ;
    waw_mul = ((rd_eq_rd_mul & i_mul_wren) | waw_mul_stage) & (~raw_depend_mul)                                                         ;
    waw_div = (rd_eq_rd_div) & (~raw_depend_div) & (i_div_wren)                                                                         ;
    waw_fpu = (rd_eq_rd_fpu)                     & (i_fpu_wren)                                                                         ;
end

always_comb begin : waw_writeback_detection
    waw_lsu_wb = (rd_eq_rd_lsu_wb) & (i_lsu_wb_wren) ;
    waw_mul_wb = (rd_eq_rd_mul_wb) & (i_mul_wb_wren) ;
    waw_div_wb = (rd_eq_rd_div_wb) & (i_div_wb_wren) ;
    waw_fpu_wb = (rd_eq_rd_fpu_wb) & (i_fpu_wb_wren) ;
end

assign o_stall  = (wait_for_lsu   | wait_for_mul   | wait_for_div  | wait_for_csr) |
                  (raw_depend_lsu | raw_depend_mul | raw_depend_div) |
                  (waw_lsu        | waw_mul        | waw_div       ) |
                  (waw_lsu_wb     | waw_mul_wb     | waw_div_wb    ) |
                  (waw_fpu        | waw_fpu_wb                     ) |
                  (i_fpu_stall    | i_device_wait                  );

assign o_stall_but_lsq = (wait_for_drain | wait_for_mul   | wait_for_div  | wait_for_csr) |
                         (raw_depend_lsu | raw_depend_mul | raw_depend_div) |
                         (waw_lsu        | waw_mul        | waw_div       ) |
                         (waw_lsu_wb     | waw_mul_wb     | waw_div_wb    ) |
                         (waw_fpu        | waw_fpu_wb                     ) |
                         (i_fpu_stall    | i_device_wait                  );

assign o_discard_lsu = waw_lsu ;
assign o_discard_mul = waw_mul ;
assign o_discard_div = waw_div ;

endmodule
