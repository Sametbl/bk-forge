/*
 * Filename    : fpu_writeback_arbiter.sv
 * Module Name : fpu_writeback_arbiter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Grants the single flt_regfile write port.
 */

module fpu_writeback_arbiter (
    input  logic         i_ext_valid         ,
    input  logic         i_div_valid         ,
    input  logic         i_sqrt_valid        ,
    input  logic         i_fma_valid         ,
    input  logic         i_mul_valid         ,
    input  logic         i_addsub_valid      ,
    input  logic         i_logic_valid       ,
    output logic         o_ack_div           ,
    output logic         o_ack_sqrt          ,
    output logic         o_ack_fma           ,
    output logic         o_ack_mul           ,
    output logic         o_ack_addsub        ,
    output logic         o_ack_logic         ,
    output logic [2:0]   o_wb_sel
);

logic [2:0] wb_mux_sel ;
logic [5:0] wb_ack     ;

always_comb begin
    if (i_ext_valid) begin
        wb_ack     = 6'b00_0000 ;
        wb_mux_sel = 3'd1       ;
    end
    else if (i_div_valid) begin
        wb_ack     = 6'b00_0001 ;
        wb_mux_sel = 3'd2       ;
    end
    else if (i_sqrt_valid) begin
        wb_ack     = 6'b00_0010 ;
        wb_mux_sel = 3'd3       ;
    end
    else if (i_fma_valid) begin
        wb_ack     = 6'b00_0100 ;
        wb_mux_sel = 3'd4       ;
    end
    else if (i_mul_valid) begin
        wb_ack     = 6'b00_1000 ;
        wb_mux_sel = 3'd5       ;
    end
    else if (i_addsub_valid) begin
        wb_ack     = 6'b01_0000 ;
        wb_mux_sel = 3'd6       ;
    end
    else if (i_logic_valid) begin
        wb_ack     = 6'b10_0000 ;
        wb_mux_sel = 3'd7       ;
    end
    else begin
        wb_ack     = 6'b00_0000 ;
        wb_mux_sel = 3'd0       ;
    end
end

assign o_wb_sel     = wb_mux_sel ;
assign o_ack_div    = wb_ack[0]  ;
assign o_ack_sqrt   = wb_ack[1]  ;
assign o_ack_fma    = wb_ack[2]  ;
assign o_ack_mul    = wb_ack[3]  ;
assign o_ack_addsub = wb_ack[4]  ;
assign o_ack_logic  = wb_ack[5]  ;

endmodule
