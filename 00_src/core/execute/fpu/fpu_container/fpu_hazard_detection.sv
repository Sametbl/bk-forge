/*
 * Filename    : fpu_hazard_detection.sv
 * Module Name : fpu_hazard_detection
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Pipeline interlock for the twelve lanes of the FPU container.
 */

import riscv_pkg::*;

module fpu_hazard_detection (
    input  hazard_t i_dcd_hazard_pkg         ,

    input  logic    i_addsub_ready           ,
    input  logic    i_mul_ready              ,
    input  logic    i_div_ready              ,
    input  logic    i_sqrt_ready             ,
    input  logic    i_fma_ready              ,
    input  logic    i_logic_ready            ,

    input  fpu_t    i_addsub_pkg             ,
    input  fpu_t    i_mul_pkg                ,
    input  fpu_t    i_div_pkg                ,
    input  fpu_t    i_sqrt_pkg               ,
    input  fpu_t    i_fma_pkg                ,
    input  fpu_t    i_logic_pkg              ,

    input  logic    i_addsub_res_ready       ,
    input  logic    i_mul_res_ready          ,
    input  logic    i_div_res_ready          ,
    input  logic    i_sqrt_res_ready         ,
    input  logic    i_fma_res_ready          ,
    input  logic    i_logic_res_ready        ,
    output logic    o_stall
);

localparam int NUM_LANE = 6 ;

logic [4:0] dec_rs1_addr  ;
logic [4:0] dec_rs2_addr  ;
logic [4:0] dec_rs3_addr  ;
logic [4:0] dec_rd_addr   ;
logic       dec_use_rs1   ;
logic       dec_use_rs2   ;
logic       dec_use_rs3   ;
logic       dec_wren      ;
logic       dec_valid     ;
logic       dec_fpu_en    ;
fpu_unit_e  dec_fpu_unit  ;
fpu_fmt_e   dec_fpu_fmt   ;
logic       dec_rs1_float ;
logic       dec_rs2_float ;
logic       dec_rs3_float ;
logic       dec_rd_float  ;

always_comb begin : signal_aliasing
    dec_rs1_addr  = i_dcd_hazard_pkg.rs1_addr     ;
    dec_rs2_addr  = i_dcd_hazard_pkg.rs2_addr     ;
    dec_rs3_addr  = i_dcd_hazard_pkg.rs3_addr     ;
    dec_rd_addr   = i_dcd_hazard_pkg.rd_addr      ;
    dec_use_rs1   = i_dcd_hazard_pkg.use_rs1      ;
    dec_use_rs2   = i_dcd_hazard_pkg.use_rs2      ;
    dec_use_rs3   = i_dcd_hazard_pkg.use_rs3      ;
    dec_wren      = i_dcd_hazard_pkg.rd_wren      ;
    dec_valid     = i_dcd_hazard_pkg.valid        ;
    dec_fpu_en    = i_dcd_hazard_pkg.fpu_en       ;
    dec_fpu_unit  = i_dcd_hazard_pkg.fpu_unit     ;
    dec_fpu_fmt   = i_dcd_hazard_pkg.fpu_fmt      ;
    dec_rs1_float = i_dcd_hazard_pkg.rs1_is_float ;
    dec_rs2_float = i_dcd_hazard_pkg.rs2_is_float ;
    dec_rs3_float = i_dcd_hazard_pkg.rs3_is_float ;
    dec_rd_float  = i_dcd_hazard_pkg.rd_is_float  ;
end

logic dec_fmt_single ;

assign dec_fmt_single = (dec_fpu_fmt == FMT_S) ;

logic [5:0] dec_rs1_tag ;
logic [5:0] dec_rs2_tag ;
logic [5:0] dec_rs3_tag ;
logic [5:0] dec_rd_tag  ;

assign dec_rs1_tag = {dec_rs1_float, dec_rs1_addr} ;
assign dec_rs2_tag = {dec_rs2_float, dec_rs2_addr} ;
assign dec_rs3_tag = {dec_rs3_float, dec_rs3_addr} ;
assign dec_rd_tag  = {dec_rd_float , dec_rd_addr } ;

logic dec_rs1_valid ;
logic dec_rs2_valid ;
logic dec_rs3_valid ;
logic dec_rd_valid  ;

assign dec_rs1_valid = (dec_valid) & (dec_use_rs1) & ~(~dec_rs1_float & (dec_rs1_addr == 5'b00000)) ;
assign dec_rs2_valid = (dec_valid) & (dec_use_rs2) & ~(~dec_rs2_float & (dec_rs2_addr == 5'b00000)) ;
assign dec_rs3_valid = (dec_valid) & (dec_use_rs3) & ~(~dec_rs3_float & (dec_rs3_addr == 5'b00000)) ;
assign dec_rd_valid  = (dec_valid) & (dec_wren   ) & ~(~dec_rd_float  & (dec_rd_addr  == 5'b00000)) ;

fpu_t       lane_pkg       [NUM_LANE] ;
logic       lane_res_ready [NUM_LANE] ;
logic       lane_pending   [NUM_LANE] ;
logic [5:0] lane_tag [NUM_LANE]       ;

always_comb begin : lane_package_collection
    lane_pkg[0]  = i_addsub_pkg   ;
    lane_pkg[1]  = i_mul_pkg      ;
    lane_pkg[2]  = i_div_pkg      ;
    lane_pkg[3]  = i_sqrt_pkg     ;
    lane_pkg[4]  = i_fma_pkg      ;
    lane_pkg[5]  = i_logic_pkg    ;
end

always_comb begin : lane_result_ready_collection
    lane_res_ready[0]  = i_addsub_res_ready   ;
    lane_res_ready[1]  = i_mul_res_ready      ;
    lane_res_ready[2]  = i_div_res_ready      ;
    lane_res_ready[3]  = i_sqrt_res_ready     ;
    lane_res_ready[4]  = i_fma_res_ready      ;
    lane_res_ready[5]  = i_logic_res_ready    ;
end

always_comb begin : lane_pending_write
    for (int i = 0; i < NUM_LANE; i++)
        lane_pending[i] = (lane_pkg[i].valid) & (lane_pkg[i].rd_wren) ;
end

always_comb begin : lane_tag_build
    for (int i = 0; i < NUM_LANE; i++)
        lane_tag[i] = {lane_pkg[i].rd_is_float, lane_pkg[i].rd_addr} ;
end

logic raw_hazard        ;
logic waw_hazard        ;
logic structural_hazard ;

always_comb begin : raw_detection
    raw_hazard = 1'b0 ;
    for (int i = 0; i < NUM_LANE; i++)
        if ((lane_pending[i]) & ~(lane_res_ready[i]))
            if ((dec_rs1_valid & (dec_rs1_tag == lane_tag[i])) |
                (dec_rs2_valid & (dec_rs2_tag == lane_tag[i])) |
                (dec_rs3_valid & (dec_rs3_tag == lane_tag[i])))
                raw_hazard = 1'b1 ;
end

always_comb begin : waw_detection
    waw_hazard = 1'b0 ;
    for (int i = 0; i < NUM_LANE; i++)
        if ((lane_pending[i]) & (dec_rd_valid) & (dec_rd_tag == lane_tag[i]))
            waw_hazard = 1'b1 ;
end

always_comb begin : structural_detection
    if      (~dec_fpu_en                                    ) structural_hazard = 1'b0              ;
    else if ((dec_fpu_unit == FPU_ADDSUB) & (dec_fmt_single)) structural_hazard = ~i_addsub_ready   ;
    else if ((dec_fpu_unit == FPU_MUL   ) & (dec_fmt_single)) structural_hazard = ~i_mul_ready      ;
    else if ((dec_fpu_unit == FPU_DIV   ) & (dec_fmt_single)) structural_hazard = ~i_div_ready      ;
    else if ((dec_fpu_unit == FPU_SQRT  ) & (dec_fmt_single)) structural_hazard = ~i_sqrt_ready     ;
    else if ((dec_fpu_unit == FPU_FMA   ) & (dec_fmt_single)) structural_hazard = ~i_fma_ready      ;
    else if ((dec_fpu_unit == FPU_LOGIC ) & (dec_fmt_single)) structural_hazard = ~i_logic_ready    ;
    else                                                      structural_hazard = 1'b0              ;
end

assign o_stall = (raw_hazard) | (waw_hazard) | (structural_hazard) ;

endmodule
