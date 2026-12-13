/*
 * Filename    : fpu_pipeline_metadata.sv
 * Module Name : fpu_pipeline_metadata
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Stall-aligned FPU metadata and intermediate-stage RAW/WAW interlocks.
 */

import riscv_pkg::*;

module fpu_pipeline_metadata #(
    parameter int STAGES = 4
) (
    input  logic    i_clk          ,
    input  logic    i_rstn         ,
    input  logic    i_flush        ,
    input  logic    i_advance      ,
    input  logic    i_accept       ,
    input  fpu_t    i_pkg          ,
    input  hazard_t i_hazard_pkg   ,
    output fpu_t    o_pkg          ,
    output logic    o_busy         ,
    output logic    o_stall
);

fpu_t [STAGES -1:0]      metadata_q      ;
fpu_t                    input_d         ;
logic [STAGES -1:0]      valid           ;
logic [STAGES -1:0]      hazard          ;
logic [3:0][5:0]         decode_tag      ;
logic [3:0]              decode_use      ;

always_comb begin : input_metadata

    input_d       = i_pkg    ;
    input_d.valid = i_accept ;
end

assign decode_tag[0] = {i_hazard_pkg.rs1_is_float, i_hazard_pkg.rs1_addr} ;
assign decode_tag[1] = {i_hazard_pkg.rs2_is_float, i_hazard_pkg.rs2_addr} ;
assign decode_tag[2] = {i_hazard_pkg.rs3_is_float, i_hazard_pkg.rs3_addr} ;
assign decode_tag[3] = {i_hazard_pkg.rd_is_float, i_hazard_pkg.rd_addr}   ;
assign decode_use[0] = i_hazard_pkg.use_rs1 & (|decode_tag[0])            ;
assign decode_use[1] = i_hazard_pkg.use_rs2 & (|decode_tag[1])            ;
assign decode_use[2] = i_hazard_pkg.use_rs3 & (|decode_tag[2])            ;
assign decode_use[3] = i_hazard_pkg.rd_wren & (|decode_tag[3])            ;

generate
    for (genvar stage = 0; stage < STAGES; stage = stage + 1) begin : g_stage
        fpu_t       next_d      ;
        logic [5:0] destination ;
        logic       pending     ;
        logic [3:0] conflict    ;

        if (stage == 0) begin : g_input
            assign next_d = input_d ;
        end else begin : g_follow
            assign next_d = metadata_q[stage -1] ;
        end

        always_ff @(posedge i_clk, negedge i_rstn) begin : metadata_register
            if      (!i_rstn  ) metadata_q[stage] <= '0     ;
            else if (i_flush  ) metadata_q[stage] <= '0     ;
            else if (i_advance) metadata_q[stage] <= next_d ;
        end

        assign valid[stage] = metadata_q[stage].valid                                    ;
        assign destination  = {metadata_q[stage].rd_is_float, metadata_q[stage].rd_addr} ;
        assign pending      = valid[stage] & metadata_q[stage].rd_wren & (|destination)  ;

        for (genvar source = 0; source < 4; source = source + 1) begin : g_compare
            assign conflict[source] = decode_use[source] & (decode_tag[source] == destination) ;
        end

        if (stage < STAGES -1) begin : g_pending
            assign hazard[stage] = pending & (|conflict) ;
        end else begin : g_result
            assign hazard[stage] = 1'b0 ;
        end
    end
endgenerate

assign o_pkg   = metadata_q[STAGES -1]                           ;
assign o_busy  = (|valid) & ~i_flush                             ;
assign o_stall = (|hazard) & i_hazard_pkg.valid & ~i_flush ;

`ifdef SIM
initial begin : parameter_check
    assert (STAGES >= 2) else $fatal(1, "FPU metadata requires at least two stages");
end
`endif

endmodule
