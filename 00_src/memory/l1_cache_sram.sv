/*
 * Filename    : l1_cache_sram.sv
 * Module Name : l1_cache_sram
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : One-read/one-write synchronous SRAM wrapper for the L1 caches.
 */

`include "global_defines.svh"

module l1_cache_sram #(
    parameter int                WIDTH       = 32                               ,
    parameter int                DEPTH       = 64                               ,
    parameter bit                INIT_CLEAR  = 1'b0                             ,
    parameter logic [WIDTH -1:0] CLEAR_VALUE = {WIDTH{1'b0}}                    ,
    parameter int                ADDR_WIDTH  = (DEPTH <= 1) ? 1 : $clog2(DEPTH)
)(

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,

    input  logic [ADDR_WIDTH -1:0] i_rd_addr ,
    input  logic                   i_rd_en   ,
    output logic [WIDTH -1:0]      o_rd_data ,

    input  logic [ADDR_WIDTH -1:0] i_wr_addr ,
    input  logic [WIDTH -1:0]      i_wr_data ,
    input  logic                   i_wr_en   ,
    output logic                   o_ready
);

typedef enum logic [0:0] {
    CLEAR ,
    READY
} state_t ;

state_t                 curr_state  ;
state_t                 next_state  ;
logic                   CLEAR_st    ;
logic                   READY_st    ;
logic [ADDR_WIDTH -1:0] clear_addr  ;
logic                   clear_last  ;

assign CLEAR_st = (curr_state == CLEAR) ;
assign READY_st = (curr_state == READY) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : state_register
    if      (!i_rstn) curr_state <= (INIT_CLEAR) ? CLEAR : READY ;
    else              curr_state <= next_state                   ;
end

always_comb begin : next_state_logic
    case (curr_state)
        CLEAR   : if      (clear_last) next_state = READY                        ;
                  else                 next_state = CLEAR                        ;

        READY   :                      next_state = READY                        ;
        default :                      next_state = (INIT_CLEAR) ? CLEAR : READY ;
    endcase
end

prim_up_counter #(.WIDTH(ADDR_WIDTH)) u_clear_counter (
    .i_clk        (i_clk              ),
    .i_rstn       (i_rstn             ),
    .i_en         (CLEAR_st           ),
    .i_load       (1'b0               ),
    .i_load_data  ({ADDR_WIDTH{1'b0}} ),
    .o_count      (clear_addr         )
);

assign clear_last = (clear_addr == ADDR_WIDTH'(DEPTH - 1)) ;

logic [ADDR_WIDTH -1:0] mem_wr_addr ;
logic [WIDTH -1:0]      mem_wr_data ;
logic                   mem_wr_en   ;

assign mem_wr_addr = (CLEAR_st) ? clear_addr  : i_wr_addr ;
assign mem_wr_data = (CLEAR_st) ? CLEAR_VALUE : i_wr_data ;
assign mem_wr_en   = (CLEAR_st) | (READY_st & i_wr_en)    ;

`ifdef L1_CACHE_USE_PDK_SRAM

    l1_cache_pdk_sram #(
        .WIDTH       (WIDTH      ),
        .DEPTH       (DEPTH      ),
        .ADDR_WIDTH  (ADDR_WIDTH )
    ) u_pdk_sram (
        .i_clk      (i_clk       ),
        .i_rd_addr  (i_rd_addr   ),
        .i_rd_en    (i_rd_en     ),
        .o_rd_data  (o_rd_data   ),
        .i_wr_addr  (mem_wr_addr ),
        .i_wr_data  (mem_wr_data ),
        .i_wr_en    (mem_wr_en   )
    );

`else

    logic [WIDTH -1:0] mem [0:DEPTH -1] ;
    logic [WIDTH -1:0] rd_data_q        ;

    always_ff @(posedge i_clk) begin : memory_write_port
        if      (mem_wr_en) mem[mem_wr_addr] <= mem_wr_data ;
    end

    always_ff @(posedge i_clk, negedge i_rstn) begin : memory_read_port
        if      (!i_rstn) rd_data_q <= CLEAR_VALUE    ;
        else if (i_rd_en) rd_data_q <= mem[i_rd_addr] ;
    end

    assign o_rd_data = (rd_data_q) ;

`endif

assign o_ready = (READY_st) ;

`ifdef SIM
    initial begin : parameter_checks
        if (WIDTH < 1)     $fatal(1, "l1_cache_sram: WIDTH must be positive");
        if (DEPTH < 1)     $fatal(1, "l1_cache_sram: DEPTH must be positive");
    end
`endif

endmodule
