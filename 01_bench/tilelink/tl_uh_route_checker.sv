/*
 * Filename    : tl_uh_route_checker.sv
 * Module Name : tl_uh_route_checker
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : End to end check of the channel D routing of the bus.
 */

`include "global_defines.svh"

module tl_uh_route_checker import tl_uh_pkg::*; #(
    parameter int NUM_MASTER = 4    ,
    parameter int NUM_SLAVE  = 4    ,
    parameter bit CROSSBAR   = 1'b0
)(

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,

    input  tl_d_chan_t [NUM_SLAVE -1:0] i_slv_d        ,
    input  logic [NUM_SLAVE -1:0]       i_slv_d_valid  ,
    input  logic [NUM_SLAVE -1:0]       i_slv_d_ready  ,

    input  tl_d_chan_t [NUM_MASTER -1:0] i_mst_d       ,
    input  logic [NUM_MASTER -1:0]      i_mst_d_valid  ,
    input  logic [NUM_MASTER -1:0]      i_mst_d_ready
);

localparam int TAG_W   = (NUM_MASTER > 1) ? $clog2(NUM_MASTER) : 0 ;
localparam int LOCAL_W = TL_SOURCE_W - TAG_W                       ;

int                     error_count  ;
int                     beats_routed ;
int                     beats_error  ;
logic [NUM_MASTER -1:0] mst_hs       ;
logic [NUM_SLAVE -1:0]  slv_hs       ;

assign mst_hs = (i_mst_d_valid & i_mst_d_ready) ;
assign slv_hs = (i_slv_d_valid & i_slv_d_ready) ;

task automatic tsk_fail (input string rule, input string text);
    begin
        error_count = error_count + 1 ;
        $display("\033[0;31m[%0t] TL-ROUTE FAIL (%s): %s\033[0m", $time, rule, text);
        $error("TL-ROUTE FAIL (%s): %s", rule, text);
    end
endtask

initial begin : route_checker_init
    error_count  = 0 ;
    beats_routed = 0 ;
    beats_error  = 0 ;
end

always @(posedge i_clk) begin : route_monitor_shared
    int m        ;
    int s        ;
    int expect_m ;

    if (!CROSSBAR && i_rstn && (|mst_hs)) begin

        if ($countones(mst_hs) != 1)
            tsk_fail("C-12", "more than one master accepted a response beat in the same cycle");
        if ($countones(slv_hs) > 1)
            tsk_fail("C-12", "more than one slave placed a response beat in the same cycle");

        m = 0 ;
        for (int k = 0; k < NUM_MASTER; k++)    if (mst_hs[k])  m = k;

        if (|slv_hs) begin
            s = 0 ;
            for (int k = 0; k < NUM_SLAVE; k++) if (slv_hs[k])  s = k;

            expect_m = (TAG_W > 0) ? int'(i_slv_d[s].source >> LOCAL_W) : 0 ;
            if (m != expect_m)
                tsk_fail("H-15", $sformatf("slave %0d answered source %0h which belongs to master %0d, but master %0d took the beat",
                                            s, i_slv_d[s].source, expect_m, m));

            if (i_mst_d[0].source != (i_slv_d[s].source & TL_SOURCE_W'((1 << LOCAL_W) - 1)))
                tsk_fail("H-16", $sformatf("source %0h was delivered to the master as %0h, the original id was not restored",
                                            i_slv_d[s].source, i_mst_d[0].source));

            if ((i_mst_d[0].opcode  != i_slv_d[s].opcode ) ||
                (i_mst_d[0].param   != i_slv_d[s].param  ) ||
                (i_mst_d[0].size    != i_slv_d[s].size   ) ||
                (i_mst_d[0].denied  != i_slv_d[s].denied ) ||
                (i_mst_d[0].corrupt != i_slv_d[s].corrupt) ||
                (i_mst_d[0].data    != i_slv_d[s].data   ))
                tsk_fail("H-31", $sformatf("the payload was altered in transit, slave %0d sent opcode %0d data %0h, master %0d saw opcode %0d data %0h",
                                            s, i_slv_d[s].opcode, i_slv_d[s].data, m, i_mst_d[0].opcode, i_mst_d[0].data));

            beats_routed = beats_routed + 1 ;
        end
        else begin

            if (!i_mst_d[0].denied)
                tsk_fail("H-21", "a response beat appeared that no slave produced and that is not denied");
            beats_error = beats_error + 1 ;
        end
    end

    else if (!CROSSBAR && i_rstn && (|slv_hs)) begin
        tsk_fail("G-13", "a slave response beat was accepted by the bus but handed to no master");
    end
end

always @(posedge i_clk) begin : route_monitor_crossbar
    int expect_m  ;
    int match_cnt ;

    if (CROSSBAR && i_rstn) begin

        for (int s = 0; s < NUM_SLAVE; s++) begin
            if (slv_hs[s]) begin
                expect_m = (TAG_W > 0) ? int'(i_slv_d[s].source >> LOCAL_W) : 0 ;
                if (!mst_hs[expect_m])
                    tsk_fail("G-13", $sformatf("slave %0d beat for master %0d was accepted but that master took no beat", s, expect_m));
            end
        end

        for (int m = 0; m < NUM_MASTER; m++) begin
            if (mst_hs[m]) begin
                match_cnt = 0 ;
                for (int s = 0; s < NUM_SLAVE; s++) begin
                    expect_m = (TAG_W > 0) ? int'(i_slv_d[s].source >> LOCAL_W) : 0 ;
                    if (slv_hs[s] && (expect_m == m)) begin
                        match_cnt = match_cnt + 1 ;
                        if (i_mst_d[m].source != (i_slv_d[s].source & TL_SOURCE_W'((1 << LOCAL_W) - 1)))
                            tsk_fail("H-16", $sformatf("source %0h was delivered to master %0d as %0h", i_slv_d[s].source, m, i_mst_d[m].source));
                        if ((i_mst_d[m].opcode != i_slv_d[s].opcode) || (i_mst_d[m].param   != i_slv_d[s].param  ) ||
                            (i_mst_d[m].size   != i_slv_d[s].size  ) || (i_mst_d[m].denied  != i_slv_d[s].denied ) ||
                            (i_mst_d[m].corrupt != i_slv_d[s].corrupt) || (i_mst_d[m].data  != i_slv_d[s].data   ))
                            tsk_fail("H-31", $sformatf("payload altered in transit, slave %0d to master %0d", s, m));
                        beats_routed = beats_routed + 1 ;
                    end
                end
                if (match_cnt > 1)
                    tsk_fail("C-12", $sformatf("master %0d took beats of more than one slave in one cycle", m));
                if (match_cnt == 0) begin
                    if (!i_mst_d[m].denied)
                        tsk_fail("H-21", $sformatf("master %0d got a beat that no slave produced and that is not denied", m));
                    beats_error = beats_error + 1 ;
                end
            end
        end
    end
end

function automatic void tsk_report ();
    begin
        $display("  %-22s : %0d beats routed, %0d beats from the error responder, %0d routing errors",
                  "route checker", beats_routed, beats_error, error_count);
    end
endfunction

endmodule
