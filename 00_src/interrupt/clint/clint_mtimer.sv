/*
 * Filename    : clint_mtimer.sv
 * Module Name : clint_mtimer
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : ACLINT Machine-level Timer device (MTIMER).
 */

`include "global_defines.svh"
module clint_mtimer #(
    parameter int          NUM_HART           = 1                                                ,
    parameter logic [31:0] MTIMECMP_BASE_ADDR = (`CLINT_BASE_ADDR + `CLINT_MTIMECMP_BASE_OFFSET) ,
    parameter logic [31:0] MTIME_BASE_ADDR    = (`CLINT_BASE_ADDR + `CLINT_MTIME_OFFSET        )
)(

    input  logic                   i_clk          ,
    input  logic                   i_rstn         ,
    input  logic                   i_mtime_tick   ,

    input  logic [31:0]            i_bus_addr     ,
    input  logic [31:0]            i_bus_wdata    ,
    input  logic [3:0]             i_bus_bmask    ,
    input  logic                   i_bus_wren     ,
    input  logic                   i_bus_valid    ,

    output logic [31:0]            o_bus_rdata    ,
    output logic                   o_bus_hit      ,
    output logic [NUM_HART -1:0]   o_mtip         ,
    output logic [63:0]            o_mtime
);

localparam logic [31:0] MTIME_LO_ADDR = MTIME_BASE_ADDR + 32'h0000_0000 ;
localparam logic [31:0] MTIME_HI_ADDR = MTIME_BASE_ADDR + 32'h0000_0004 ;

logic bus_aligned ;
logic bus_write   ;

assign bus_aligned = (i_bus_addr[1:0] == 2'b00)               ;
assign bus_write   = (i_bus_valid & i_bus_wren) & bus_aligned ;

logic        mtime_lo_hit    ;
logic        mtime_hi_hit    ;
logic        mtime_lo_wren   ;
logic        mtime_hi_wren   ;
logic        mtime_load      ;
logic [3:0]  lo_lane_wren    ;
logic [3:0]  hi_lane_wren    ;
logic [63:0] mtime_load_data ;
logic [63:0] mtime_q         ;

assign mtime_lo_hit  = bus_aligned & (i_bus_addr == MTIME_LO_ADDR)      ;
assign mtime_hi_hit  = bus_aligned & (i_bus_addr == MTIME_HI_ADDR)      ;
assign mtime_lo_wren = mtime_lo_hit & bus_write                         ;
assign mtime_hi_wren = mtime_hi_hit & bus_write                         ;
assign mtime_load    = (mtime_lo_wren | mtime_hi_wren) & (|i_bus_bmask) ;

generate
for (genvar b = 0; b < 4; b++) begin : gen_mtime_byte_merge
    assign lo_lane_wren[b] = mtime_lo_wren & i_bus_bmask[b] ;
    assign hi_lane_wren[b] = mtime_hi_wren & i_bus_bmask[b] ;

    assign mtime_load_data[b *8 +: 8]      = lo_lane_wren[b] ? i_bus_wdata[b *8 +: 8] : mtime_q[b *8 +: 8]      ;
    assign mtime_load_data[32 +b *8 +: 8]  = hi_lane_wren[b] ? i_bus_wdata[b *8 +: 8] : mtime_q[32 +b *8 +: 8] ;
end
endgenerate

prim_up_counter #(.WIDTH(64)) u_mtime_counter (
    .i_clk        (i_clk           ),
    .i_rstn       (i_rstn          ),
    .i_en         (i_mtime_tick    ),
    .i_load       (mtime_load      ),
    .i_load_data  (mtime_load_data ),
    .o_count      (mtime_q         )
);

logic [NUM_HART -1:0] mtimecmp_lo_hit             ;
logic [NUM_HART -1:0] mtimecmp_hi_hit             ;
logic [63:0]          mtimecmp_q       [NUM_HART] ;
logic [63:0]          mtimecmp_chain [NUM_HART+1] ;

assign mtimecmp_chain[0] = 64'h0000_0000_0000_0000 ;

generate
for (genvar h = 0; h < NUM_HART; h++) begin : gen_hart_mtimecmp
    localparam logic [31:0] MTIMECMP_LO_ADDR = MTIMECMP_BASE_ADDR + 32'(8*h)         ;
    localparam logic [31:0] MTIMECMP_HI_ADDR = MTIMECMP_BASE_ADDR + 32'(8*h) + 32'h4 ;

    logic       hart_hit            ;
    logic [3:0] mtimecmp_lo_byte_en ;
    logic [3:0] mtimecmp_hi_byte_en ;

    assign mtimecmp_lo_hit[h]  = bus_aligned & (i_bus_addr == MTIMECMP_LO_ADDR)      ;
    assign mtimecmp_hi_hit[h]  = bus_aligned & (i_bus_addr == MTIMECMP_HI_ADDR)      ;
    assign hart_hit            = mtimecmp_lo_hit[h] | mtimecmp_hi_hit[h]             ;
    assign mtimecmp_lo_byte_en = {(4){mtimecmp_lo_hit[h] & bus_write}} & i_bus_bmask ;
    assign mtimecmp_hi_byte_en = {(4){mtimecmp_hi_hit[h] & bus_write}} & i_bus_bmask ;

    prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_mtimecmp_lo_reg (
        .i_clk      (i_clk                ),
        .i_rstn     (i_rstn               ),
        .i_byte_en  (mtimecmp_lo_byte_en  ),
        .i_d        (i_bus_wdata          ),
        .o_q        (mtimecmp_q[h][31: 0] )
    );

    prim_register_byte_en #(.NUM_BYTE(4), .RESET_VAL(32'hFFFF_FFFF)) u_mtimecmp_hi_reg (
        .i_clk      (i_clk                ),
        .i_rstn     (i_rstn               ),
        .i_byte_en  (mtimecmp_hi_byte_en  ),
        .i_d        (i_bus_wdata          ),
        .o_q        (mtimecmp_q[h][63:32] )
    );

    assign o_mtip[h] = (mtime_q >= mtimecmp_q[h]) ;

    assign mtimecmp_chain[h+1] = mtimecmp_chain[h] | ({(64){hart_hit}} & mtimecmp_q[h]) ;
end
endgenerate

logic [63:0] mtimecmp_sel     ;
logic        mtimecmp_any_hit ;
logic [31:0] mtimer_rdata     ;

assign mtimecmp_sel     = mtimecmp_chain[NUM_HART]               ;
assign mtimecmp_any_hit = (|mtimecmp_lo_hit) | (|mtimecmp_hi_hit) ;

assign mtimer_rdata = ({(32){mtime_lo_hit    }} & mtime_q     [31: 0]) |
                      ({(32){mtime_hi_hit    }} & mtime_q     [63:32]) |
                      ({(32){|mtimecmp_lo_hit}} & mtimecmp_sel[31: 0]) |
                      ({(32){|mtimecmp_hi_hit}} & mtimecmp_sel[63:32]) ;

assign o_bus_rdata = (mtimer_rdata)                                        ;
assign o_bus_hit   = (mtime_lo_hit) | (mtime_hi_hit) | (mtimecmp_any_hit)  ;
assign o_mtime     = (mtime_q     )                                        ;

`ifdef SIM
logic [63:0] db_mtime       ;
logic [63:0] db_mtimecmp_h0 ;
logic        db_mtip_h0     ;

assign db_mtime       = (mtime_q      ) ;
assign db_mtimecmp_h0 = (mtimecmp_q[0]) ;
assign db_mtip_h0     = (o_mtip[0]    ) ;
`endif

endmodule
