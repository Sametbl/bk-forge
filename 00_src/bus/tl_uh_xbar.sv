/*
 * Filename    : tl_uh_xbar.sv
 * Module Name : tl_uh_xbar
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : TileLink TL-UH crossbar, N masters to M slaves, same ports as tl_uh_bus.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module tl_uh_xbar #(
    parameter int                               NUM_MASTER = `TL_NUM_MASTER           ,
    parameter int                               NUM_SLAVE  = `TL_NUM_SLAVE            ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_BASE = `TL_SLAVE_BASE_LIST      ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_MASK = `TL_SLAVE_MASK_LIST
)(

    input  logic                             i_clk          ,
    input  logic                             i_rstn         ,

    input  tl_a_chan_t [NUM_MASTER -1:0]     i_mst_a        ,
    input  logic [NUM_MASTER -1:0]           i_mst_a_valid  ,
    output logic [NUM_MASTER -1:0]           o_mst_a_ready  ,
    output tl_d_chan_t [NUM_MASTER -1:0]     o_mst_d        ,
    output logic [NUM_MASTER -1:0]           o_mst_d_valid  ,
    input  logic [NUM_MASTER -1:0]           i_mst_d_ready  ,

    output tl_a_chan_t [NUM_SLAVE -1:0]      o_slv_a        ,
    output logic [NUM_SLAVE -1:0]            o_slv_a_valid  ,
    input  logic [NUM_SLAVE -1:0]            i_slv_a_ready  ,
    input  tl_d_chan_t [NUM_SLAVE -1:0]      i_slv_d        ,
    input  logic [NUM_SLAVE -1:0]            i_slv_d_valid  ,
    output logic [NUM_SLAVE -1:0]            o_slv_d_ready  ,

    output logic                             o_a_first      ,
    output logic                             o_a_last       ,
    output logic                             o_d_first      ,
    output logic                             o_d_last       ,
    output logic                             o_unmapped
);

localparam int NUM_PORT = NUM_SLAVE + 1                             ;
localparam int TAG_W    = (NUM_MASTER > 1) ? $clog2(NUM_MASTER) : 0 ;
localparam int LOCAL_W  = TL_SOURCE_W - TAG_W                       ;

genvar master_idx, port_idx, port_bit, master_bit ;

logic [NUM_MASTER -1:0][NUM_PORT -1:0] master_target  ;
tl_a_chan_t [NUM_MASTER -1:0]          tagged_a       ;
logic [NUM_PORT -1:0][NUM_MASTER -1:0] a_grant        ;
tl_a_chan_t [NUM_PORT -1:0]            port_a         ;
logic [NUM_PORT -1:0]                  port_a_valid   ;
logic [NUM_PORT -1:0]                  port_a_ready   ;
logic [NUM_PORT -1:0]                  port_a_first   ;
logic [NUM_PORT -1:0]                  port_a_last    ;
tl_d_chan_t [NUM_PORT -1:0]            port_d         ;
logic [NUM_PORT -1:0]                  port_d_valid   ;
logic [NUM_PORT -1:0]                  port_d_ready   ;
logic [NUM_MASTER -1:0][NUM_PORT -1:0] d_grant        ;
logic [NUM_MASTER -1:0]                master_d_first ;
logic [NUM_MASTER -1:0]                master_d_last  ;

`ifdef SIM

int sim_errors = 0 ;
int slave_port_errors  [NUM_PORT]   ;
int master_port_errors [NUM_MASTER] ;

function automatic int f_sim_error_total ();
    begin
        f_sim_error_total = sim_errors ;
        for (int p = 0; p < NUM_PORT; p++)      f_sim_error_total += slave_port_errors[p] ;
        for (int m = 0; m < NUM_MASTER; m++)    f_sim_error_total += master_port_errors[m] ;
    end
endfunction
`endif

generate
    for (master_idx = 0; master_idx < NUM_MASTER; master_idx++) begin : gen_master_decode
        logic [NUM_SLAVE -1:0] dec_select     ;
        logic [NUM_SLAVE -1:0] dec_region_hit ;
        logic                  dec_error      ;
        logic [NUM_PORT -1:0]  target_new     ;
        logic [NUM_PORT -1:0]  target_q       ;
        logic                  target_en      ;
        logic                  master_first   ;

        tl_uh_addr_decoder #(
            .NUM_SLAVE   (NUM_SLAVE  ),
            .SLAVE_BASE  (SLAVE_BASE ),
            .SLAVE_MASK  (SLAVE_MASK )
        ) u_addr_decoder (
            .i_address     (i_mst_a[master_idx].address ),
            .o_select      (dec_select                  ),
            .o_region_hit  (dec_region_hit              ),
            .o_error       (dec_error                   )
        );

        tl_uh_beat_tracker #(
            .D_CHANNEL  (1'b0 )
        ) u_master_a_tracker (
            .i_clk       (i_clk                      ),
            .i_rstn      (i_rstn                     ),
            .i_clear     (1'b0                       ),
            .i_opcode    (i_mst_a[master_idx].opcode ),
            .i_size      (i_mst_a[master_idx].size   ),
            .i_valid     (i_mst_a_valid[master_idx]  ),
            .i_ready     (o_mst_a_ready[master_idx]  ),
            .o_first     (master_first               ),
            .o_last      (                           ),
            .o_beat_idx  (                           ),
            .o_num_beat  (                           ),
            .o_busy      (                           )
        );

`ifdef SIM

        always @(posedge i_clk) begin : check_region_map_is_disjoint
            if (i_rstn & i_mst_a_valid[master_idx] & ((dec_region_hit & (dec_region_hit - 1'b1)) != {NUM_SLAVE{1'b0}})) begin
                $error("[%0t] tl_uh_xbar: master %0d address %0h is claimed by more than one slave (hit = %b)",
                        $time, master_idx, i_mst_a[master_idx].address, dec_region_hit);
                sim_errors++;
            end
        end
`endif

        assign target_new                = ({dec_error, dec_select})                                                        ;
        assign master_target[master_idx] = (master_first) ? target_new : target_q                                           ;
        assign target_en                 = (master_first & i_mst_a_valid[master_idx] & o_mst_a_ready[master_idx])           ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : target_register
            if      (!i_rstn  ) target_q <= {NUM_PORT{1'b0}} ;
            else if (target_en) target_q <= target_new       ;
        end

        assign tagged_a[master_idx].opcode  = (i_mst_a[master_idx].opcode  ) ;
        assign tagged_a[master_idx].param   = (i_mst_a[master_idx].param   ) ;
        assign tagged_a[master_idx].size    = (i_mst_a[master_idx].size    ) ;
        assign tagged_a[master_idx].address = (i_mst_a[master_idx].address ) ;
        assign tagged_a[master_idx].mask    = (i_mst_a[master_idx].mask    ) ;
        assign tagged_a[master_idx].data    = (i_mst_a[master_idx].data    ) ;
        assign tagged_a[master_idx].corrupt = (i_mst_a[master_idx].corrupt ) ;

        if (TAG_W > 0) begin : gen_source_tag
            assign tagged_a[master_idx].source = {TAG_W'(master_idx), i_mst_a[master_idx].source[LOCAL_W -1:0]} ;
        end
        else begin : gen_source_pass
            assign tagged_a[master_idx].source = (i_mst_a[master_idx].source) ;
        end
    end
endgenerate

generate
    for (port_idx = 0; port_idx < NUM_PORT; port_idx++) begin : gen_slave_request
        logic [NUM_MASTER -1:0] request_vec ;

        for (master_bit = 0; master_bit < NUM_MASTER; master_bit++) begin : gen_request_vec
            assign request_vec[master_bit] = (i_mst_a_valid[master_bit] & master_target[master_bit][port_idx]) ;
        end

        tl_uh_xbar_slave_port #(
            .NUM_MASTER  (NUM_MASTER )
        ) u_slave_port (
            .i_clk          (i_clk                  ),
            .i_rstn         (i_rstn                 ),
            .i_mst_a        (tagged_a               ),
            .i_mst_request  (request_vec            ),
            .o_mst_grant    (a_grant[port_idx]      ),
            .o_slv_a        (port_a[port_idx]       ),
            .o_slv_a_valid  (port_a_valid[port_idx] ),
            .i_slv_a_ready  (port_a_ready[port_idx] ),
            .o_first        (port_a_first[port_idx] ),
            .o_last         (port_a_last[port_idx]  )
        );
    end

    for (port_idx = 0; port_idx < NUM_SLAVE; port_idx++) begin : gen_slave_a_output
        assign o_slv_a      [port_idx] = (port_a      [port_idx]) ;
        assign o_slv_a_valid[port_idx] = (port_a_valid[port_idx]) ;
        assign port_a_ready [port_idx] = (i_slv_a_ready[port_idx]) ;
    end
endgenerate

generate
    for (master_idx = 0; master_idx < NUM_MASTER; master_idx++) begin : gen_master_a_ready
        logic [NUM_PORT -1:0] port_accept ;

        for (port_bit = 0; port_bit < NUM_PORT; port_bit++) begin : gen_port_accept
            assign port_accept[port_bit] = (a_grant[port_bit][master_idx] & port_a_ready[port_bit]) ;
        end

        assign o_mst_a_ready[master_idx] = (|port_accept) ;
    end
endgenerate

tl_d_chan_t err_d       ;
logic       err_a_ready ;
logic       err_d_valid ;

tl_uh_error_slave u_error_slave (
    .i_clk      (i_clk                   ),
    .i_rstn     (i_rstn                  ),
    .i_a        (port_a[NUM_SLAVE]       ),
    .i_a_valid  (port_a_valid[NUM_SLAVE] ),
    .o_a_ready  (err_a_ready             ),
    .o_d        (err_d                   ),
    .o_d_valid  (err_d_valid             ),
    .i_d_ready  (port_d_ready[NUM_SLAVE] )
);

assign port_a_ready[NUM_SLAVE] = (err_a_ready) ;
assign port_d_valid[NUM_SLAVE] = (err_d_valid) ;
assign port_d[NUM_SLAVE]       = (err_d      ) ;

generate
    for (port_idx = 0; port_idx < NUM_SLAVE; port_idx++) begin : gen_slave_d_input
        assign port_d      [port_idx]  = (i_slv_d      [port_idx]) ;
        assign port_d_valid[port_idx]  = (i_slv_d_valid[port_idx]) ;
        assign o_slv_d_ready[port_idx] = (port_d_ready [port_idx]) ;
    end
endgenerate

generate
    for (master_idx = 0; master_idx < NUM_MASTER; master_idx++) begin : gen_master_response
        tl_uh_xbar_master_port #(
            .NUM_MASTER    (NUM_MASTER ),
            .NUM_PORT      (NUM_PORT   ),
            .MASTER_INDEX  (master_idx )
        ) u_master_port (
            .i_clk          (i_clk                     ),
            .i_rstn         (i_rstn                    ),
            .i_slv_d        (port_d                    ),
            .i_slv_d_valid  (port_d_valid              ),
            .o_slv_grant    (d_grant[master_idx]       ),
            .o_mst_d        (o_mst_d[master_idx]       ),
            .o_mst_d_valid  (o_mst_d_valid[master_idx] ),
            .i_mst_d_ready  (i_mst_d_ready[master_idx] ),
            .o_first        (master_d_first[master_idx]),
            .o_last         (master_d_last[master_idx] )
        );
    end
endgenerate

generate
    for (port_idx = 0; port_idx < NUM_PORT; port_idx++) begin : gen_port_d_ready
        logic [NUM_MASTER -1:0] master_accept ;
        logic                   route_in_range ;
        logic                   orphan_beat    ;

        for (master_bit = 0; master_bit < NUM_MASTER; master_bit++) begin : gen_master_accept
            assign master_accept[master_bit] = (d_grant[master_bit][port_idx] & i_mst_d_ready[master_bit]) ;
        end

        if (TAG_W > 0) begin : gen_range_check
            assign route_in_range = ({1'b0, port_d[port_idx].source[TL_SOURCE_W -1 -: TAG_W]} < (TAG_W+1)'(NUM_MASTER)) ;
        end
        else begin : gen_range_single
            assign route_in_range = 1'b1 ;
        end

        assign orphan_beat            = (port_d_valid[port_idx] & ~route_in_range) ;
        assign port_d_ready[port_idx] = ((|master_accept) | orphan_beat)           ;

`ifdef SIM
        always @(posedge i_clk) begin : check_route_index_in_range
            if (i_rstn & orphan_beat) begin
                $error("[%0t] tl_uh_xbar: d_source %0h of port %0d routes to a master which does not exist",
                        $time, port_d[port_idx].source, port_idx);
                sim_errors++;
            end
        end
`endif
    end
endgenerate

assign o_a_first  = (|(port_a_first   & port_a_valid )) ;
assign o_a_last   = (|(port_a_last    & port_a_valid )) ;
assign o_d_first  = (|(master_d_first & o_mst_d_valid)) ;
assign o_d_last   = (|(master_d_last  & o_mst_d_valid)) ;
assign o_unmapped = (port_a_valid[NUM_SLAVE])           ;

`ifdef SIM
generate
    for (port_idx = 0; port_idx < NUM_PORT; port_idx++) begin : gen_count_slave_port
        assign slave_port_errors[port_idx] = gen_slave_request[port_idx].u_slave_port.sim_errors ;
    end
    for (master_idx = 0; master_idx < NUM_MASTER; master_idx++) begin : gen_count_master_port
        assign master_port_errors[master_idx] = gen_master_response[master_idx].u_master_port.sim_errors ;
    end
endgenerate

generate
    if (TAG_W > 0) begin : gen_check_source_prefix
        for (master_idx = 0; master_idx < NUM_MASTER; master_idx++) begin : gen_check_master
            always @(posedge i_clk) begin : check_source_prefix_is_zero
                if (i_rstn & i_mst_a_valid[master_idx] & (i_mst_a[master_idx].source[TL_SOURCE_W -1 -: TAG_W] !== {TAG_W{1'b0}})) begin
                    $error("[%0t] tl_uh_xbar: master %0d used a_source %0h, the top %0d bits belong to the master index",
                            $time, master_idx, i_mst_a[master_idx].source, TAG_W);
                    sim_errors++;
                end
            end
        end
    end
endgenerate
`endif

endmodule
