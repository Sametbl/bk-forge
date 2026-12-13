/*
 * Filename    : prim_sram_1r1w.sv
 * Module Name : prim_sram_1r1w
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Synchronous memory, one read port and one write port, initialized at power-up.
 */

`include "global_defines.svh"

module prim_sram_1r1w #(
    parameter int                WIDTH     = 32                               ,
    parameter int                DEPTH     = 256                              ,
    parameter logic [WIDTH -1:0] CLEAR_VAL = {WIDTH{1'b0}}                    ,
    parameter int                ADDR_W    = (DEPTH <= 1) ? 1 : $clog2(DEPTH)
)(

    input  logic                   i_clk     ,
    input  logic                   i_rstn    ,

    input  logic [ADDR_W -1:0]     i_rd_addr ,
    input  logic                   i_rd_en   ,
    output logic [WIDTH -1:0]      o_rd_data ,

    input  logic [ADDR_W -1:0]     i_wr_addr ,
    input  logic [WIDTH -1:0]      i_wr_data ,
    input  logic                   i_wr_en   ,
    output logic                   o_ready
);

typedef enum logic [0:0] {
    CLEAR ,
    RUN
} state_t ;

state_t             curr_state ;
state_t             next_state ;
logic               CLEAR_st   ;
logic               RUN_st     ;
logic [ADDR_W -1:0] clear_addr ;
logic               clear_last ;

assign CLEAR_st = (curr_state == CLEAR) ;
assign RUN_st   = (curr_state == RUN  ) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : clear_state_register
    if      (!i_rstn) curr_state <= CLEAR      ;
    else              curr_state <= next_state ;
end

always_comb begin : clear_next_state
    case (curr_state)
        CLEAR   : if      (clear_last) next_state = RUN   ;
                  else                 next_state = CLEAR ;

        RUN     :                      next_state = RUN   ;

        default :                      next_state = CLEAR ;
    endcase
end

prim_up_counter #(.WIDTH(ADDR_W)) u_clear_counter (
    .i_clk        (i_clk          ),
    .i_rstn       (i_rstn         ),
    .i_en         (CLEAR_st       ),
    .i_load       (1'b0           ),
    .i_load_data  ({ADDR_W{1'b0}} ),
    .o_count      (clear_addr     )
);

assign clear_last = (clear_addr == ADDR_W'(DEPTH - 1)) ;

logic [ADDR_W -1:0] mem_wr_addr ;
logic [WIDTH -1:0]  mem_wr_data ;
logic               mem_wr_en   ;

assign mem_wr_en = (CLEAR_st) | (i_wr_en & RUN_st) ;

prim_mux_2x1 #(.WIDTH(ADDR_W)) u_wr_addr_mux (
    .i_sel  (CLEAR_st    ),
    .i_0    (i_wr_addr   ),
    .i_1    (clear_addr  ),
    .o_mux  (mem_wr_addr )
);

prim_mux_2x1 #(.WIDTH(WIDTH)) u_wr_data_mux (
    .i_sel  (CLEAR_st    ),
    .i_0    (i_wr_data   ),
    .i_1    (CLEAR_VAL   ),
    .o_mux  (mem_wr_data )
);

logic [WIDTH -1:0] rd_data_q ;

`ifdef PRIM_SRAM_USE_PDK

prim_sram_pdk #(
    .WIDTH   (WIDTH   ),
    .DEPTH   (DEPTH   ),
    .ADDR_W  (ADDR_W  )
) u_pdk_sram (
    .clk      (i_clk       ),
    .rd_addr  (i_rd_addr   ),
    .rd_en    (i_rd_en     ),
    .rd_data  (rd_data_q   ),
    .wr_addr  (mem_wr_addr ),
    .wr_data  (mem_wr_data ),
    .wr_en    (mem_wr_en   )
);

`else

logic [WIDTH -1:0] mem [DEPTH] ;

always_ff @(posedge i_clk) begin : memory_write_port
    if      (mem_wr_en) mem[mem_wr_addr] <= mem_wr_data ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : memory_read_port
    if      (!i_rstn) rd_data_q <= CLEAR_VAL      ;
    else if (i_rd_en) rd_data_q <= mem[i_rd_addr] ;
end

`endif

assign o_rd_data = rd_data_q ;
assign o_ready   = RUN_st    ;

endmodule
