/*
 * Filename    : tl_uh_xbar_a_checker.sv
 * Module Name : tl_uh_xbar_a_checker
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : End to end check of the channel A routing of the crossbar.
 */

`include "global_defines.svh"

module tl_uh_xbar_a_checker import tl_uh_pkg::*; #(
    parameter int                               NUM_MASTER = 4  ,
    parameter int                               NUM_SLAVE  = 24 ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_BASE = '0 ,
    parameter logic [NUM_SLAVE *TL_ADDR_W -1:0] SLAVE_MASK = '0
)(
    input  logic                         i_clk         ,
    input  logic                         i_rstn        ,
    input  tl_a_chan_t [NUM_MASTER -1:0] i_mst_a       ,
    input  logic [NUM_MASTER -1:0]       i_mst_a_valid ,
    input  logic [NUM_MASTER -1:0]       i_mst_a_ready ,
    input  tl_a_chan_t [NUM_SLAVE -1:0]  i_slv_a       ,
    input  logic [NUM_SLAVE -1:0]        i_slv_a_valid ,
    input  logic [NUM_SLAVE -1:0]        i_slv_a_ready
);

localparam int TAG_W   = (NUM_MASTER > 1) ? $clog2(NUM_MASTER) : 0 ;
localparam int LOCAL_W = TL_SOURCE_W - TAG_W                       ;

int error_count ;
int beats_checked ;

function automatic int f_owner (input logic [TL_ADDR_W -1:0] address);
    begin
        f_owner = NUM_SLAVE ;
        for (int s = NUM_SLAVE -1; s >= 0; s--)
            if ((address & ~SLAVE_MASK[s*TL_ADDR_W +: TL_ADDR_W]) == (SLAVE_BASE[s*TL_ADDR_W +: TL_ADDR_W] & ~SLAVE_MASK[s*TL_ADDR_W +: TL_ADDR_W]))
                f_owner = s ;
    end
endfunction

task automatic tsk_fail (input string rule, input string text);
    begin
        error_count = error_count + 1 ;
        if (error_count <= 20) $display("\033[0;31m[%0t] XBAR-A FAIL (%s): %s\033[0m", $time, rule, text);
        $error("XBAR-A FAIL (%s): %s", rule, text);
    end
endtask

initial begin : a_checker_init
    error_count   = 0 ;
    beats_checked = 0 ;
end

always @(posedge i_clk) begin : a_route_monitor
    int mst_of ;
    int cnt    ;
    int own    ;
    if (i_rstn) begin

        for (int s = 0; s < NUM_SLAVE; s++) begin
            if (i_slv_a_valid[s] && i_slv_a_ready[s]) begin
                mst_of = (TAG_W > 0) ? int'(i_slv_a[s].source >> LOCAL_W) : 0 ;
                if (mst_of >= NUM_MASTER) begin
                    tsk_fail("A-01", $sformatf("slave %0d got source %0h that names no master", s, i_slv_a[s].source));
                end
                else begin
                    if (!(i_mst_a_valid[mst_of] && i_mst_a_ready[mst_of]))
                        tsk_fail("A-02", $sformatf("slave %0d took a beat of master %0d that master did not hand over", s, mst_of));
                    else if ((i_slv_a[s].opcode != i_mst_a[mst_of].opcode) || (i_slv_a[s].param   != i_mst_a[mst_of].param  ) ||
                             (i_slv_a[s].size   != i_mst_a[mst_of].size  ) || (i_slv_a[s].address != i_mst_a[mst_of].address) ||
                             (i_slv_a[s].mask   != i_mst_a[mst_of].mask  ) || (i_slv_a[s].data    != i_mst_a[mst_of].data   ) ||
                             (i_slv_a[s].corrupt != i_mst_a[mst_of].corrupt) ||
                             ((i_slv_a[s].source & TL_SOURCE_W'((1 << LOCAL_W) - 1)) != i_mst_a[mst_of].source))
                        tsk_fail("A-03", $sformatf("payload altered in transit, master %0d to slave %0d", mst_of, s));
                    if (f_owner(i_slv_a[s].address) != s)
                        tsk_fail("A-04", $sformatf("slave %0d got address %08h that belongs to slave %0d", s, i_slv_a[s].address, f_owner(i_slv_a[s].address)));
                    beats_checked = beats_checked + 1 ;
                end
            end
        end

        for (int m = 0; m < NUM_MASTER; m++) begin
            if (i_mst_a_valid[m] && i_mst_a_ready[m]) begin
                cnt = 0 ;
                for (int s = 0; s < NUM_SLAVE; s++)
                    if (i_slv_a_valid[s] && i_slv_a_ready[s] && (((TAG_W > 0) ? int'(i_slv_a[s].source >> LOCAL_W) : 0) == m))
                        cnt = cnt + 1 ;
                own = f_owner(i_mst_a[m].address) ;
                if ((own == NUM_SLAVE) && (cnt != 0))
                    tsk_fail("A-05", $sformatf("master %0d unmapped address %08h reached a slave", m, i_mst_a[m].address));
                if ((own != NUM_SLAVE) && (cnt != 1))
                    tsk_fail("A-06", $sformatf("master %0d beat reached %0d slaves, owner %0d", m, cnt, own));
            end
        end
    end
end

function automatic void tsk_report ();
    begin
        $display("  %-22s : %0d slave beats checked, %0d routing errors", "xbar A routing", beats_checked, error_count);
    end
endfunction

endmodule
