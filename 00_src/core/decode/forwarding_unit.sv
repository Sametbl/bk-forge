/*
 * Filename    : forwarding_unit.sv
 * Module Name : forwarding_unit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Implements the forwarding unit block.
 */

`include "global_defines.svh"

import riscv_pkg::pipe_t;

module forwarding_unit (
    input  logic [4:0]   i_rs1_addr                    ,
    input  logic [4:0]   i_rs2_addr                    ,
    input  logic [31:0]  i_rs1_data                    ,
    input  logic [31:0]  i_rs2_data                    ,
    input  logic         i_rs1_ram_interior            ,
    input  logic         i_valid                       ,
    input  logic         i_use_rs1                     ,
    input  logic         i_use_rs2                     ,

    input  pipe_t        i_alu_wb_pkg_d                ,
    input  pipe_t        i_bru_wb_pkg_d                ,
    input  pipe_t        i_lsu_wb_pkg_d                ,
    input  pipe_t        i_mul_wb_pkg_d                ,
    input  pipe_t        i_div_wb_pkg_d                ,
    input  pipe_t        i_fpu_wb_pkg_d                ,
    input  pipe_t        i_csr_wb_pkg_d                ,

    input  pipe_t        i_alu_wb_pkg_q                ,
    input  pipe_t        i_bru_wb_pkg_q                ,
    input  pipe_t        i_lsu_wb_pkg_q                ,
    input  pipe_t        i_mul_wb_pkg_q                ,
    input  pipe_t        i_div_wb_pkg_q                ,
    input  pipe_t        i_fpu_wb_pkg_q                ,
    input  pipe_t        i_csr_wb_pkg_q                ,

    input  logic         i_rs1_is_float                ,
    input  logic         i_rs2_is_float                ,
    output logic [31:0]  o_rs1_forwarded               ,
    output logic [31:0]  o_rs2_forwarded               ,
    output logic         o_rs1_ram_interior
);

logic [31:0] alu_fwd_data_d, alu_fwd_data_q ;
logic [31:0] bru_fwd_data_d, bru_fwd_data_q ;
logic [31:0] lsu_fwd_data_d, lsu_fwd_data_q ;
logic [31:0] mul_fwd_data_d, mul_fwd_data_q ;
logic [31:0] div_fwd_data_d, div_fwd_data_q ;
logic [31:0] fpu_fwd_data_d, fpu_fwd_data_q ;
logic [31:0] csr_fwd_data_d, csr_fwd_data_q ;

logic [4:0] alu_rd_addr_d , alu_rd_addr_q ;
logic [4:0] bru_rd_addr_d , bru_rd_addr_q ;
logic [4:0] lsu_rd_addr_d , lsu_rd_addr_q ;
logic [4:0] mul_rd_addr_d , mul_rd_addr_q ;
logic [4:0] div_rd_addr_d , div_rd_addr_q ;
logic [4:0] fpu_rd_addr_d , fpu_rd_addr_q ;
logic [4:0] csr_rd_addr_d , csr_rd_addr_q ;

logic        alu_valid_d   , alu_valid_q ;
logic        bru_valid_d   , bru_valid_q ;
logic        lsu_valid_d   , lsu_valid_q ;
logic        mul_valid_d   , mul_valid_q ;
logic        div_valid_d   , div_valid_q ;
logic        fpu_valid_d   , fpu_valid_q ;
logic        csr_valid_d   , csr_valid_q ;

always_comb begin : forwarding_payload_decode

        alu_fwd_data_d = i_alu_wb_pkg_d.rd_data[31:0] ;
        bru_fwd_data_d = i_bru_wb_pkg_d.rd_data[31:0] ;
        lsu_fwd_data_d = i_lsu_wb_pkg_d.rd_data[31:0] ;
        mul_fwd_data_d = i_mul_wb_pkg_d.rd_data[31:0] ;
        div_fwd_data_d = i_div_wb_pkg_d.rd_data[31:0] ;
        fpu_fwd_data_d = i_fpu_wb_pkg_d.rd_data[31:0] ;
        csr_fwd_data_d = i_csr_wb_pkg_d.rd_data[31:0] ;

        alu_fwd_data_q = i_alu_wb_pkg_q.rd_data[31:0] ;
        bru_fwd_data_q = i_bru_wb_pkg_q.rd_data[31:0] ;
        lsu_fwd_data_q = i_lsu_wb_pkg_q.rd_data[31:0] ;
        mul_fwd_data_q = i_mul_wb_pkg_q.rd_data[31:0] ;
        div_fwd_data_q = i_div_wb_pkg_q.rd_data[31:0] ;
        fpu_fwd_data_q = i_fpu_wb_pkg_q.rd_data[31:0] ;
        csr_fwd_data_q = i_csr_wb_pkg_q.rd_data[31:0] ;
        alu_rd_addr_d  = i_alu_wb_pkg_d.rd_addr       ;
        bru_rd_addr_d  = i_bru_wb_pkg_d.rd_addr       ;
        lsu_rd_addr_d  = i_lsu_wb_pkg_d.rd_addr       ;
        mul_rd_addr_d  = i_mul_wb_pkg_d.rd_addr       ;
        div_rd_addr_d  = i_div_wb_pkg_d.rd_addr       ;
        fpu_rd_addr_d  = i_fpu_wb_pkg_d.rd_addr       ;
        csr_rd_addr_d  = i_csr_wb_pkg_d.rd_addr       ;
        alu_rd_addr_q  = i_alu_wb_pkg_q.rd_addr       ;
        bru_rd_addr_q  = i_bru_wb_pkg_q.rd_addr       ;
        lsu_rd_addr_q  = i_lsu_wb_pkg_q.rd_addr       ;
        mul_rd_addr_q  = i_mul_wb_pkg_q.rd_addr       ;
        div_rd_addr_q  = i_div_wb_pkg_q.rd_addr       ;
        fpu_rd_addr_q  = i_fpu_wb_pkg_q.rd_addr       ;
        csr_rd_addr_q  = i_csr_wb_pkg_q.rd_addr       ;

        alu_valid_d = (i_alu_wb_pkg_d.valid & i_alu_wb_pkg_d.rd_wren & ~i_alu_wb_pkg_d.rd_is_float) ;
        bru_valid_d = (i_bru_wb_pkg_d.valid & i_bru_wb_pkg_d.rd_wren & ~i_bru_wb_pkg_d.rd_is_float) ;
        lsu_valid_d = (i_lsu_wb_pkg_d.valid & i_lsu_wb_pkg_d.rd_wren & ~i_lsu_wb_pkg_d.rd_is_float) ;
        mul_valid_d = (i_mul_wb_pkg_d.valid & i_mul_wb_pkg_d.rd_wren & ~i_mul_wb_pkg_d.rd_is_float) ;
        div_valid_d = (i_div_wb_pkg_d.valid & i_div_wb_pkg_d.rd_wren & ~i_div_wb_pkg_d.rd_is_float) ;
        fpu_valid_d = (i_fpu_wb_pkg_d.valid & i_fpu_wb_pkg_d.rd_wren & ~i_fpu_wb_pkg_d.rd_is_float) ;
        csr_valid_d = (i_csr_wb_pkg_d.valid & i_csr_wb_pkg_d.rd_wren & ~i_csr_wb_pkg_d.rd_is_float) ;

        alu_valid_q = (i_alu_wb_pkg_q.valid & i_alu_wb_pkg_q.rd_wren & ~i_alu_wb_pkg_q.rd_is_float) ;
        bru_valid_q = (i_bru_wb_pkg_q.valid & i_bru_wb_pkg_q.rd_wren & ~i_bru_wb_pkg_q.rd_is_float) ;
        lsu_valid_q = (i_lsu_wb_pkg_q.valid & i_lsu_wb_pkg_q.rd_wren & ~i_lsu_wb_pkg_q.rd_is_float) ;
        mul_valid_q = (i_mul_wb_pkg_q.valid & i_mul_wb_pkg_q.rd_wren & ~i_mul_wb_pkg_q.rd_is_float) ;
        div_valid_q = (i_div_wb_pkg_q.valid & i_div_wb_pkg_q.rd_wren & ~i_div_wb_pkg_q.rd_is_float) ;
        fpu_valid_q = (i_fpu_wb_pkg_q.valid & i_fpu_wb_pkg_q.rd_wren & ~i_fpu_wb_pkg_q.rd_is_float) ;
        csr_valid_q = (i_csr_wb_pkg_q.valid & i_csr_wb_pkg_q.rd_wren & ~i_csr_wb_pkg_q.rd_is_float) ;
end

logic       rs1_alu_hit_d, rs1_alu_hit_q ;
logic       rs1_bru_hit_d, rs1_bru_hit_q ;
logic       rs1_lsu_hit_d, rs1_lsu_hit_q ;
logic       rs1_mul_hit_d, rs1_mul_hit_q ;
logic       rs1_div_hit_d, rs1_div_hit_q ;
logic       rs1_fpu_hit_d, rs1_fpu_hit_q ;
logic       rs1_csr_hit_d, rs1_csr_hit_q ;

logic       rs2_alu_hit_d, rs2_alu_hit_q ;
logic       rs2_bru_hit_d, rs2_bru_hit_q ;
logic       rs2_lsu_hit_d, rs2_lsu_hit_q ;
logic       rs2_mul_hit_d, rs2_mul_hit_q ;
logic       rs2_div_hit_d, rs2_div_hit_q ;
logic       rs2_fpu_hit_d, rs2_fpu_hit_q ;
logic       rs2_csr_hit_d, rs2_csr_hit_q ;

forwarding_cell u_check_alu_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(alu_rd_addr_d), .i_vld(alu_valid_d), .o_hit1(rs1_alu_hit_d), .o_hit2(rs2_alu_hit_d));

forwarding_cell u_check_bru_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(bru_rd_addr_d), .i_vld(bru_valid_d), .o_hit1(rs1_bru_hit_d), .o_hit2(rs2_bru_hit_d));

forwarding_cell u_check_lsu_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(lsu_rd_addr_d), .i_vld(lsu_valid_d), .o_hit1(rs1_lsu_hit_d), .o_hit2(rs2_lsu_hit_d));

forwarding_cell u_check_mul_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(mul_rd_addr_d), .i_vld(mul_valid_d), .o_hit1(rs1_mul_hit_d), .o_hit2(rs2_mul_hit_d));

forwarding_cell u_check_div_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(div_rd_addr_d), .i_vld(div_valid_d), .o_hit1(rs1_div_hit_d), .o_hit2(rs2_div_hit_d));

forwarding_cell u_check_fpu_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(fpu_rd_addr_d), .i_vld(fpu_valid_d), .o_hit1(rs1_fpu_hit_d), .o_hit2(rs2_fpu_hit_d));

forwarding_cell u_check_csr_d (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(csr_rd_addr_d), .i_vld(csr_valid_d), .o_hit1(rs1_csr_hit_d), .o_hit2(rs2_csr_hit_d));

forwarding_cell u_check_alu_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(alu_rd_addr_q), .i_vld(alu_valid_q), .o_hit1(rs1_alu_hit_q), .o_hit2(rs2_alu_hit_q));

forwarding_cell u_check_bru_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(bru_rd_addr_q), .i_vld(bru_valid_q), .o_hit1(rs1_bru_hit_q), .o_hit2(rs2_bru_hit_q));

forwarding_cell u_check_lsu_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(lsu_rd_addr_q), .i_vld(lsu_valid_q), .o_hit1(rs1_lsu_hit_q), .o_hit2(rs2_lsu_hit_q));

forwarding_cell u_check_mul_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(mul_rd_addr_q), .i_vld(mul_valid_q), .o_hit1(rs1_mul_hit_q), .o_hit2(rs2_mul_hit_q));

forwarding_cell u_check_div_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(div_rd_addr_q), .i_vld(div_valid_q), .o_hit1(rs1_div_hit_q), .o_hit2(rs2_div_hit_q));

forwarding_cell u_check_fpu_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(fpu_rd_addr_q), .i_vld(fpu_valid_q), .o_hit1(rs1_fpu_hit_q), .o_hit2(rs2_fpu_hit_q));

forwarding_cell u_check_csr_q (.i_rs1(i_rs1_addr), .i_rs2(i_rs2_addr), .i_rd(csr_rd_addr_q), .i_vld(csr_valid_q), .o_hit1(rs1_csr_hit_q), .o_hit2(rs2_csr_hit_q));

localparam int          SOURCE_COUNT = 14                  ;
localparam logic [31:0] RAM_BASE     = `SOC_DMEM_BASE_ADDR ;
localparam logic [31:0] RAM_MASK     = `SOC_DMEM_ADDR_MASK ;
localparam logic [31:0] RAM_LAST     = RAM_BASE | RAM_MASK ;
logic [SOURCE_COUNT -1:0]       source_ram_interior ;
logic [SOURCE_COUNT:0]          rs1_ram_select      ;
logic [SOURCE_COUNT -1:0][31:0] source_data         ;
logic [SOURCE_COUNT -1:0]       rs1_match           ;
logic [SOURCE_COUNT -1:0]       rs2_match           ;
logic [SOURCE_COUNT -1:0]       rs1_select          ;
logic [SOURCE_COUNT -1:0]       rs2_select          ;
logic [31:0][SOURCE_COUNT:0]    rs1_data_bit        ;
logic [31:0][SOURCE_COUNT:0]    rs2_data_bit        ;

assign source_data = {fpu_fwd_data_q, div_fwd_data_q, mul_fwd_data_q,
                      lsu_fwd_data_q, csr_fwd_data_q, bru_fwd_data_q, alu_fwd_data_q,
                      fpu_fwd_data_d, div_fwd_data_d, mul_fwd_data_d,
                      lsu_fwd_data_d, csr_fwd_data_d, bru_fwd_data_d, alu_fwd_data_d} ;
assign rs1_match = {SOURCE_COUNT{i_valid & i_use_rs1 & ~i_rs1_is_float}} &
                   {rs1_fpu_hit_q, rs1_div_hit_q, rs1_mul_hit_q, rs1_lsu_hit_q,
                    rs1_csr_hit_q, rs1_bru_hit_q, rs1_alu_hit_q,
                    rs1_fpu_hit_d, rs1_div_hit_d, rs1_mul_hit_d, rs1_lsu_hit_d,
                    rs1_csr_hit_d, rs1_bru_hit_d, rs1_alu_hit_d} ;
assign rs2_match = {SOURCE_COUNT{i_valid & i_use_rs2 & ~i_rs2_is_float}} &
                   {rs2_fpu_hit_q, rs2_div_hit_q, rs2_mul_hit_q, rs2_lsu_hit_q,
                    rs2_csr_hit_q, rs2_bru_hit_q, rs2_alu_hit_q,
                    rs2_fpu_hit_d, rs2_div_hit_d, rs2_mul_hit_d, rs2_lsu_hit_d,
                    rs2_csr_hit_d, rs2_bru_hit_d, rs2_alu_hit_d} ;

genvar source_idx, data_idx ;
generate
    for (source_idx = 0; source_idx < SOURCE_COUNT; source_idx++) begin : g_priority

        assign source_ram_interior[source_idx] = ((source_data[source_idx] & ~RAM_MASK) == RAM_BASE) &
                                                 (source_data[source_idx][31:16] > RAM_BASE[31:16]) &
                                                 (source_data[source_idx][31:16] < RAM_LAST[31:16]);
        assign rs1_ram_select[source_idx] = rs1_select[source_idx] & source_ram_interior[source_idx] ;
        if (source_idx == 0) begin : g_first
            assign rs1_select[source_idx] = rs1_match[source_idx] ;
            assign rs2_select[source_idx] = rs2_match[source_idx] ;
        end
        else begin : g_remaining
            assign rs1_select[source_idx] = rs1_match[source_idx] & ~(|rs1_match[source_idx -1:0]) ;
            assign rs2_select[source_idx] = rs2_match[source_idx] & ~(|rs2_match[source_idx -1:0]) ;
        end
    end
    for (data_idx = 0; data_idx < 32; data_idx++) begin : g_payload
        for (source_idx = 0; source_idx < SOURCE_COUNT; source_idx++) begin : g_source
            assign rs1_data_bit[data_idx][source_idx] = rs1_select[source_idx] & source_data[source_idx][data_idx] ;
            assign rs2_data_bit[data_idx][source_idx] = rs2_select[source_idx] & source_data[source_idx][data_idx] ;
        end
        assign rs1_data_bit[data_idx][SOURCE_COUNT] = ~(|rs1_match) & i_rs1_data[data_idx] ;
        assign rs2_data_bit[data_idx][SOURCE_COUNT] = ~(|rs2_match) & i_rs2_data[data_idx] ;
        assign o_rs1_forwarded[data_idx]            = |rs1_data_bit[data_idx]              ;
        assign o_rs2_forwarded[data_idx]            = |rs2_data_bit[data_idx]              ;
    end
endgenerate

assign rs1_ram_select[SOURCE_COUNT] = ~(|rs1_match) & i_rs1_ram_interior ;
assign o_rs1_ram_interior           = |rs1_ram_select                    ;

endmodule
