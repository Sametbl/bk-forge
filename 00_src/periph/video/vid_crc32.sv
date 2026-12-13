/*
 * Filename    : vid_crc32.sv
 * Module Name : vid_crc32
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : CRC-32 (IEEE 802.3, zlib) of a byte stream, one byte per clock.
 */

module vid_crc32 (

    input  logic         i_clk       ,
    input  logic         i_rstn      ,

    input  logic         i_init      ,
    input  logic         i_valid     ,
    input  logic [7:0]   i_byte      ,

    output logic [31:0]  o_crc       ,
    output logic [31:0]  o_crc_next
);

localparam logic [31:0] POLY  = 32'hEDB8_8320 ;
localparam logic [31:0] START = 32'hFFFF_FFFF ;

logic [31:0]      crc_q  ;
logic [8:0][31:0] step   ;

assign step[0] = crc_q ^ {24'h0, i_byte} ;

generate
    for (genvar bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin : g_step
        assign step[bit_index + 1] = (step[bit_index] >> 1) ^ ((step[bit_index][0]) ? POLY : 32'h0) ;
    end
endgenerate

always_ff @(posedge i_clk, negedge i_rstn) begin : crc_register
    if      (!i_rstn ) crc_q <= START   ;
    else if (i_init  ) crc_q <= START   ;
    else if (i_valid ) crc_q <= step[8] ;
end

assign o_crc      = ~crc_q    ;
assign o_crc_next = ~step[8]  ;

endmodule
