/*
 * Filename    : i2c_input_filter.sv
 * Module Name : i2c_input_filter
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Two flip-flop synchroniser and programmable glitch filter for one I2C pin.
 */

module i2c_input_filter #(
    parameter int unsigned MAX_STAGES = 16
)(

    input  logic       i_clk     ,
    input  logic       i_rstn    ,

    input  logic [4:0] i_stages  ,

    input  logic       i_pin     ,
    output logic       o_clean
);

logic [1:0] sync_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sync_register
    if (!i_rstn) sync_q <= 2'b11                  ;
    else         sync_q <= {sync_q[0], i_pin}     ;
end

logic [MAX_STAGES -1:0] history_q  ;
logic [MAX_STAGES -1:0] stage_mask ;
logic [4:0]             stages     ;
logic                   all_high   ;
logic                   all_low    ;

always_ff @(posedge i_clk, negedge i_rstn) begin : history_register
    if (!i_rstn) history_q <= '1                                              ;
    else         history_q <= {history_q[MAX_STAGES -2:0], sync_q[1]}         ;
end

always_comb begin : stage_mask_select
    stages = (i_stages < 5'd2) ? 5'd2 : i_stages ;
    if (stages > 5'(MAX_STAGES)) stages = 5'(MAX_STAGES) ;
    for (int i = 0; i < MAX_STAGES; i++) stage_mask[i] = (i < int'(stages)) ;
end

assign all_high = (&(history_q | ~stage_mask))  ;
assign all_low  = ~(|(history_q & stage_mask))  ;

logic clean_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : clean_register
    if      (!i_rstn ) clean_q <= 1'b1 ;
    else if (all_high) clean_q <= 1'b1 ;
    else if (all_low ) clean_q <= 1'b0 ;
end

assign o_clean = (clean_q) ;

endmodule
