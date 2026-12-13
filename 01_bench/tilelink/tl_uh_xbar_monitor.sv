/*
 * Filename    : tl_uh_xbar_monitor.sv
 * Module Name : tl_uh_xbar_monitor
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Passive checker set of ONE tl_uh_xbar: a protocol checker on every link, the A and D route checkers, a hang watchdog.
 */

`include "global_defines.svh"

module tl_uh_xbar_monitor import tl_uh_pkg::*; #(
    parameter int                               NUM_MASTER = 3     ,
    parameter int                               NUM_SLAVE  = 16    ,
    parameter int                               AGE_LIMIT  = 50000 ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_BASE = '0    ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_MASK = '0
)(

    input  logic                         i_clk         ,
    input  logic                         i_rstn        ,

    input  tl_a_chan_t [NUM_MASTER -1:0] i_mst_a       ,
    input  logic [NUM_MASTER -1:0]       i_mst_a_valid ,
    input  logic [NUM_MASTER -1:0]       i_mst_a_ready ,
    input  tl_d_chan_t [NUM_MASTER -1:0] i_mst_d       ,
    input  logic [NUM_MASTER -1:0]       i_mst_d_valid ,
    input  logic [NUM_MASTER -1:0]       i_mst_d_ready ,

    input  tl_a_chan_t [NUM_SLAVE -1:0]  i_slv_a       ,
    input  logic [NUM_SLAVE -1:0]        i_slv_a_valid ,
    input  logic [NUM_SLAVE -1:0]        i_slv_a_ready ,
    input  tl_d_chan_t [NUM_SLAVE -1:0]  i_slv_d       ,
    input  logic [NUM_SLAVE -1:0]        i_slv_d_valid ,
    input  logic [NUM_SLAVE -1:0]        i_slv_d_ready
);

localparam string MST_NAME [0:3] = '{"mst0_ifetch", "mst1_lsu", "mst2", "mst3+"} ;

genvar mst_idx ;
genvar slv_idx ;

int mst_err [0:NUM_MASTER -1] ;
int mst_req [0:NUM_MASTER -1] ;
int mst_rsp [0:NUM_MASTER -1] ;
int mst_aw  [0:NUM_MASTER -1] ;
int mst_dw  [0:NUM_MASTER -1] ;
int slv_err [0:NUM_SLAVE -1]  ;
int slv_req [0:NUM_SLAVE -1]  ;
int slv_rsp [0:NUM_SLAVE -1]  ;
int slv_aw  [0:NUM_SLAVE -1]  ;
int slv_dw  [0:NUM_SLAVE -1]  ;

generate
    for (mst_idx = 0; mst_idx < NUM_MASTER; mst_idx++) begin : gen_mst
        tl_uh_protocol_checker #(
            .LINK_NAME ((mst_idx < 4) ? MST_NAME[mst_idx] : MST_NAME[3] )
        ) u_chk (
            .i_clk      (i_clk                   ),
            .i_rstn     (i_rstn                  ),
            .i_a        (i_mst_a      [mst_idx]  ),
            .i_a_valid  (i_mst_a_valid[mst_idx]  ),
            .i_a_ready  (i_mst_a_ready[mst_idx]  ),
            .i_d        (i_mst_d      [mst_idx]  ),
            .i_d_valid  (i_mst_d_valid[mst_idx]  ),
            .i_d_ready  (i_mst_d_ready[mst_idx]  )
        );

        assign mst_err[mst_idx] = u_chk.error_count  ;
        assign mst_req[mst_idx] = u_chk.a_msg_count  ;
        assign mst_rsp[mst_idx] = u_chk.d_msg_count  ;
        assign mst_aw [mst_idx] = u_chk.a_wait_count ;
        assign mst_dw [mst_idx] = u_chk.d_wait_count ;
    end

    for (slv_idx = 0; slv_idx < NUM_SLAVE; slv_idx++) begin : gen_slv
        tl_uh_protocol_checker #(
            .LINK_NAME ($sformatf("slv%0d", slv_idx) )
        ) u_chk (
            .i_clk      (i_clk                   ),
            .i_rstn     (i_rstn                  ),
            .i_a        (i_slv_a      [slv_idx]  ),
            .i_a_valid  (i_slv_a_valid[slv_idx]  ),
            .i_a_ready  (i_slv_a_ready[slv_idx]  ),
            .i_d        (i_slv_d      [slv_idx]  ),
            .i_d_valid  (i_slv_d_valid[slv_idx]  ),
            .i_d_ready  (i_slv_d_ready[slv_idx]  )
        );

        assign slv_err[slv_idx] = u_chk.error_count  ;
        assign slv_req[slv_idx] = u_chk.a_msg_count  ;
        assign slv_rsp[slv_idx] = u_chk.d_msg_count  ;
        assign slv_aw [slv_idx] = u_chk.a_wait_count ;
        assign slv_dw [slv_idx] = u_chk.d_wait_count ;
    end
endgenerate

tl_uh_xbar_a_checker #(
    .NUM_MASTER (NUM_MASTER ),
    .NUM_SLAVE  (NUM_SLAVE  ),
    .SLAVE_BASE (SLAVE_BASE ),
    .SLAVE_MASK (SLAVE_MASK )
) u_a_route (
    .i_clk          (i_clk         ),
    .i_rstn         (i_rstn        ),
    .i_mst_a        (i_mst_a       ),
    .i_mst_a_valid  (i_mst_a_valid ),
    .i_mst_a_ready  (i_mst_a_ready ),
    .i_slv_a        (i_slv_a       ),
    .i_slv_a_valid  (i_slv_a_valid ),
    .i_slv_a_ready  (i_slv_a_ready )
);

tl_uh_route_checker #(
    .NUM_MASTER (NUM_MASTER ),
    .NUM_SLAVE  (NUM_SLAVE  ),
    .CROSSBAR   (1'b1       )
) u_d_route (
    .i_clk          (i_clk         ),
    .i_rstn         (i_rstn        ),
    .i_slv_d        (i_slv_d       ),
    .i_slv_d_valid  (i_slv_d_valid ),
    .i_slv_d_ready  (i_slv_d_ready ),
    .i_mst_d        (i_mst_d       ),
    .i_mst_d_valid  (i_mst_d_valid ),
    .i_mst_d_ready  (i_mst_d_ready )
);

int hang_age   [0:NUM_MASTER -1] ;
int hang_last  [0:NUM_MASTER -1] ;
int hang_error                   ;

initial begin : hang_init
    hang_error = 0 ;
    for (int m = 0; m < NUM_MASTER; m++) begin
        hang_age [m] = 0 ;
        hang_last[m] = 0 ;
    end
end

always @(posedge i_clk) begin : hang_watchdog
    for (int m = 0; m < NUM_MASTER; m++) begin
        if (!i_rstn || (mst_req[m] == mst_rsp[m]) || (mst_rsp[m] != hang_last[m])) hang_age[m] = 0 ;
        else                                                                       hang_age[m] = hang_age[m] + 1 ;
        hang_last[m] = mst_rsp[m] ;
        if (hang_age[m] == AGE_LIMIT) begin
            hang_error = hang_error + 1 ;
            $display("\033[0;31m[%0t] XBAR-HANG: master %0d has %0d requests outstanding and no response for %0d cycles\033[0m", $time, m, mst_req[m] - mst_rsp[m], AGE_LIMIT);
            $error("XBAR-HANG: master %0d waited %0d cycles for a response", m, AGE_LIMIT);
        end
    end
end

function automatic int f_total_errors ();
    int errors ;
    begin
        errors = u_a_route.error_count + u_d_route.error_count + hang_error ;
        for (int m = 0; m < NUM_MASTER; m++)    errors = errors + mst_err[m] ;
        for (int s = 0; s < NUM_SLAVE; s++)     errors = errors + slv_err[s] ;
`ifdef SIM
        errors = errors + tl_uh_xbar.f_sim_error_total() ;
`endif
        f_total_errors = errors ;
    end
endfunction

final begin : xbar_monitor_summary
    int errors  ;
    int checked ;
    errors  = f_total_errors() ;
    checked = 0 ;
    for (int m = 0; m < NUM_MASTER; m++)    checked = checked + mst_req[m] ;
    $display("");
    $display("----------------------- TileLink crossbar checkers (%m) -----------------------");
    for (int m = 0; m < NUM_MASTER; m++)
        $display("  %-22s : %0d requests, %0d responses, %0d stalled A cycles, %0d stalled D cycles, %0d protocol errors", MST_NAME[(m < 3) ? m : 3], mst_req[m], mst_rsp[m], mst_aw[m], mst_dw[m], mst_err[m]);
    for (int s = 0; s < NUM_SLAVE; s++)
        $display("  slv%-19d : %0d requests, %0d responses, %0d stalled A cycles, %0d stalled D cycles, %0d protocol errors", s, slv_req[s], slv_rsp[s], slv_aw[s], slv_dw[s], slv_err[s]);
    u_a_route.tsk_report();
    u_d_route.tsk_report();
    if ((errors == 0) && (checked > 0))
        $display("TL-BUS-CHECK PASS - %0d requests checked end to end, 0 errors (crossbar)", checked);
    else if (errors == 0)
        $display("TL-BUS-CHECK FAIL - no request was seen, nothing was checked (crossbar)");
    else
        $display("TL-BUS-CHECK FAIL - %0d requests, %0d errors (crossbar)", checked, errors);
end

endmodule

bind tl_uh_xbar tl_uh_xbar_monitor #(
    .NUM_MASTER (NUM_MASTER ),
    .NUM_SLAVE  (NUM_SLAVE  ),
    .SLAVE_BASE (SLAVE_BASE ),
    .SLAVE_MASK (SLAVE_MASK )
) u_xbar_monitor (
    .i_clk          (i_clk          ),
    .i_rstn         (i_rstn         ),
    .i_mst_a        (i_mst_a        ),
    .i_mst_a_valid  (i_mst_a_valid  ),
    .i_mst_a_ready  (o_mst_a_ready  ),
    .i_mst_d        (o_mst_d        ),
    .i_mst_d_valid  (o_mst_d_valid  ),
    .i_mst_d_ready  (i_mst_d_ready  ),
    .i_slv_a        (o_slv_a        ),
    .i_slv_a_valid  (o_slv_a_valid  ),
    .i_slv_a_ready  (i_slv_a_ready  ),
    .i_slv_d        (i_slv_d        ),
    .i_slv_d_valid  (i_slv_d_valid  ),
    .i_slv_d_ready  (o_slv_d_ready  )
);
