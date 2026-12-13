/*
 * Filename    : crc.sv
 * Module Name : crc
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : CRC unit: register block and a one byte per clock engine with a programmable polynomial.
 */

`include "global_defines.svh"
module crc #(
    parameter logic [31:0] BASE_ADDR = `CRC_BASE_ADDR
)(

    input  logic         i_clk              ,
    input  logic         i_rstn             ,

    input  logic [31:0]  i_bus_addr         ,
    input  logic [31:0]  i_bus_wdata        ,
    input  logic [3:0]   i_bus_bmask        ,
    input  logic         i_bus_wren         ,
    input  logic         i_bus_valid        ,
    output logic [31:0]  o_bus_rdata        ,
    output logic         o_bus_hit          ,
    output logic         o_bus_ready
);

localparam logic [31:0] CTRL_ADDR   = BASE_ADDR + `CRC_CTRL_OFFSET   ;
localparam logic [31:0] INIT_ADDR   = BASE_ADDR + `CRC_INIT_OFFSET   ;
localparam logic [31:0] POLY_ADDR   = BASE_ADDR + `CRC_POLY_OFFSET   ;
localparam logic [31:0] XOROUT_ADDR = BASE_ADDR + `CRC_XOROUT_OFFSET ;
localparam logic [31:0] DATA_ADDR   = BASE_ADDR + `CRC_DATA_OFFSET   ;
localparam logic [31:0] VALUE_ADDR  = BASE_ADDR + `CRC_VALUE_OFFSET  ;

logic        busy_st       ;
logic        bus_take      ;
logic        bus_write     ;
logic        ctrl_hit      ;
logic        init_hit      ;
logic        poly_hit      ;
logic        xorout_hit    ;
logic        data_hit      ;
logic        value_hit     ;
logic        ctrl_wren     ;
logic        reset_en      ;
logic        data_wren     ;
logic        value_wren    ;
logic [31:0] bmask_word    ;

assign bus_take   = (i_bus_valid) & (~busy_st)                                           ;
assign bus_write  = (bus_take) & (i_bus_wren)                                            ;
assign ctrl_hit   = (i_bus_addr == CTRL_ADDR  )                                          ;
assign init_hit   = (i_bus_addr == INIT_ADDR  )                                          ;
assign poly_hit   = (i_bus_addr == POLY_ADDR  )                                          ;
assign xorout_hit = (i_bus_addr == XOROUT_ADDR)                                          ;
assign data_hit   = (i_bus_addr == DATA_ADDR  )                                          ;
assign value_hit  = (i_bus_addr == VALUE_ADDR )                                          ;
assign ctrl_wren  = (bus_write) & (ctrl_hit) & (i_bus_bmask[0])                          ;
assign reset_en   = (ctrl_wren) & (i_bus_wdata[0])                                       ;
assign data_wren  = (bus_write) & (data_hit)                                             ;
assign value_wren = (bus_write) & (value_hit)                                            ;
assign bmask_word = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}}, {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}} ;

logic [1:0]  size_q        ;
logic        rev_in_q      ;
logic        rev_out_q     ;
logic [31:0] init_q        ;
logic [31:0] poly_q        ;
logic [31:0] xorout_q      ;
logic [3:0]  init_byte_en  ;
logic [3:0]  poly_byte_en  ;
logic [3:0]  xorout_byte_en;

assign init_byte_en   = {(4){(bus_write) & (init_hit  )}} & i_bus_bmask ;
assign poly_byte_en   = {(4){(bus_write) & (poly_hit  )}} & i_bus_bmask ;
assign xorout_byte_en = {(4){(bus_write) & (xorout_hit)}} & i_bus_bmask ;

always_ff @(posedge i_clk, negedge i_rstn) begin : ctrl_register
    if (!i_rstn) begin
        size_q    <= 2'd0 ;
        rev_in_q  <= 1'b1 ;
        rev_out_q <= 1'b1 ;
    end
    else if (ctrl_wren) begin
        size_q    <= i_bus_wdata[2:1] ;
        rev_in_q  <= i_bus_wdata[3]   ;
        rev_out_q <= i_bus_wdata[4]   ;
    end
end

prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_init_reg (
    .i_clk      (i_clk          ),
    .i_rstn     (i_rstn         ),
    .i_byte_en  (init_byte_en   ),
    .i_d        (i_bus_wdata    ),
    .o_q        (init_q         )
);

prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'h04C1_1DB7)) u_poly_reg (
    .i_clk      (i_clk          ),
    .i_rstn     (i_rstn         ),
    .i_byte_en  (poly_byte_en   ),
    .i_d        (i_bus_wdata    ),
    .o_q        (poly_q         )
);

prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_xorout_reg (
    .i_clk      (i_clk          ),
    .i_rstn     (i_rstn         ),
    .i_byte_en  (xorout_byte_en ),
    .i_d        (i_bus_wdata    ),
    .o_q        (xorout_q       )
);

logic [1:0]  size_use      ;
logic [31:0] width_mask    ;
logic [31:0] top_mask      ;
logic [4:0]  reflect_shift ;

assign size_use = (ctrl_wren) ? i_bus_wdata[2:1] : size_q ;

always_comb begin : width_select
    case (size_use)
        2'd0    : begin width_mask = 32'hFFFF_FFFF ; top_mask = 32'h8000_0000 ; reflect_shift = 5'd0  ; end
        2'd1    : begin width_mask = 32'h0000_FFFF ; top_mask = 32'h0000_8000 ; reflect_shift = 5'd16 ; end
        2'd2    : begin width_mask = 32'h0000_00FF ; top_mask = 32'h0000_0080 ; reflect_shift = 5'd24 ; end
        default : begin width_mask = 32'h0000_007F ; top_mask = 32'h0000_0040 ; reflect_shift = 5'd25 ; end
    endcase
end

logic [31:0] data_q        ;
logic [3:0]  pend_q        ;
logic [3:0]  lane_sel      ;
logic [7:0]  lane_byte     ;
logic [7:0]  engine_byte   ;
logic        step_en       ;

assign busy_st     = (|pend_q)                                                                ;
assign step_en     = (busy_st)                                                                ;
assign lane_sel    = pend_q & (~pend_q + 4'd1)                                                ;
assign lane_byte   = ({(8){lane_sel[0]}} & data_q[7:0]  ) | ({(8){lane_sel[1]}} & data_q[15:8]) |
                     ({(8){lane_sel[2]}} & data_q[23:16]) | ({(8){lane_sel[3]}} & data_q[31:24]) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : byte_buffer_register
    if (!i_rstn) begin
        data_q <= 32'h0000_0000 ;
        pend_q <= 4'h0          ;
    end
    else if (data_wren) begin
        data_q <= i_bus_wdata   ;
        pend_q <= i_bus_bmask   ;
    end
    else if (step_en) begin
        pend_q <= pend_q & ~lane_sel ;
    end
end

logic [31:0] value_q       ;
logic [31:0] chain [0:8]   ;
logic [7:0]  chain_fb      ;
logic [31:0] value_masked  ;
logic [31:0] value_refl32  ;
logic [31:0] value_refl    ;
logic [31:0] result_pre    ;

genvar bit_idx ;
generate
    for (bit_idx = 0; bit_idx < 8; bit_idx++) begin : g_byte_reflect
        assign engine_byte[bit_idx] = (rev_in_q) ? lane_byte[7 - bit_idx] : lane_byte[bit_idx] ;
    end
    for (bit_idx = 0; bit_idx < 8; bit_idx++) begin : g_step
        assign chain_fb[bit_idx]   = (|(chain[bit_idx] & top_mask)) ^ engine_byte[7 - bit_idx]                      ;
        assign chain[bit_idx + 1]  = ((chain[bit_idx] << 1) & width_mask) ^ ({(32){chain_fb[bit_idx]}} & poly_q & width_mask) ;
    end
    for (bit_idx = 0; bit_idx < 32; bit_idx++) begin : g_value_reflect
        assign value_refl32[bit_idx] = value_masked[31 - bit_idx] ;
    end
endgenerate

assign chain[0]     = value_q & width_mask                                   ;
assign value_masked = value_q & width_mask                                   ;
assign value_refl   = value_refl32 >> reflect_shift                          ;
assign result_pre   = (rev_out_q) ? value_refl : value_masked                ;

logic        value_en      ;
logic [31:0] value_d       ;

assign value_en = (reset_en) | (value_wren) | (step_en) ;

always_comb begin : value_select
    if      (step_en  ) value_d = chain[8]                                              ;
    else if (reset_en ) value_d = init_q & width_mask                                   ;
    else                value_d = (value_q & ~bmask_word) | (i_bus_wdata & bmask_word)  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : value_register
    if      (!i_rstn ) value_q <= 32'hFFFF_FFFF ;
    else if (value_en) value_q <= value_d       ;
end

logic [31:0] crc_rdata     ;

assign crc_rdata = ({(32){ctrl_hit  }} & {23'h0, busy_st, 3'h0, rev_out_q, rev_in_q, size_q, 1'b0}) |
                   ({(32){init_hit  }} & init_q                                                    ) |
                   ({(32){poly_hit  }} & poly_q                                                    ) |
                   ({(32){xorout_hit}} & xorout_q                                                  ) |
                   ({(32){data_hit  }} & ((result_pre ^ xorout_q) & width_mask)                    ) |
                   ({(32){value_hit }} & value_q                                                   ) ;

assign o_bus_rdata = (i_bus_valid) ? crc_rdata : 32'h0000_0000                                              ;
assign o_bus_hit   = (ctrl_hit) | (init_hit) | (poly_hit) | (xorout_hit) | (data_hit) | (value_hit)         ;
assign o_bus_ready = (~busy_st)                                                                             ;

endmodule
