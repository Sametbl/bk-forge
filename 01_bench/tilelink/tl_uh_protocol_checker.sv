/*
 * Filename    : tl_uh_protocol_checker.sv
 * Module Name : tl_uh_protocol_checker
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Passive TL-UH conformance monitor for ONE link.
 */

`include "global_defines.svh"

module tl_uh_protocol_checker import tl_uh_pkg::*; #(
    parameter string LINK_NAME = "link"
)(

    input  logic         i_clk     ,
    input  logic         i_rstn    ,
    input  tl_a_chan_t   i_a       ,
    input  logic         i_a_valid ,
    input  logic         i_a_ready ,
    input  tl_d_chan_t   i_d       ,
    input  logic         i_d_valid ,
    input  logic         i_d_ready
);

localparam int SRC_N = (1 << TL_SOURCE_W) ;

int error_count ;
int a_msg_count ;
int d_msg_count ;
int a_wait_count ;
int d_wait_count ;

logic [SRC_N -1:0]     inflight_q  ;
logic [2:0]            req_opcode  [0:SRC_N -1] ;
logic [TL_SIZE_W -1:0] req_size    [0:SRC_N -1] ;

logic                    a_hs_st        ;
logic                    a_first_st     ;
logic                    a_multi_st     ;
logic                    a_last_st      ;
logic                    a_open_st      ;
logic [TL_SOURCE_W -1:0] a_open_src     ;
logic                    d_hs_st        ;
logic                    d_first_st     ;
logic                    d_last_st      ;
logic [TL_SOURCE_W -1:0] d_src_st       ;
logic                    reuse_st       ;
logic                    zero_lat_st    ;
logic [SRC_N -1:0]       a_set_vec      ;
logic [SRC_N -1:0]       d_clr_vec      ;

int                      rule_hits [string] ;
int                      warn_hits [string] ;
int                      warn_count ;

logic                    a_busy       ;
int                      a_left       ;
logic [2:0]              a_lk_opcode  ;
logic [2:0]              a_lk_param   ;
logic [TL_SIZE_W -1:0]   a_lk_size    ;
logic [TL_SOURCE_W -1:0] a_lk_source  ;
logic [TL_ADDR_W -1:0]   a_lk_address ;

logic                    d_busy      ;
int                      d_left      ;
logic [2:0]              d_lk_opcode ;
logic [TL_SIZE_W -1:0]   d_lk_size   ;
logic [TL_SOURCE_W -1:0] d_lk_source ;
logic                    d_lk_denied ;

task automatic tsk_fail (input string rule, input string text);
    begin
        error_count = error_count + 1 ;
        if (rule_hits.exists(rule)) rule_hits[rule] = rule_hits[rule] + 1 ;
        else                        rule_hits[rule] = 1                    ;
        $display("\033[0;31m[%0t] TL-CHECK FAIL %s (%s): %s\033[0m", $time, LINK_NAME, rule, text);
        $error("TL-CHECK FAIL %s (%s): %s", rule, LINK_NAME, text);
    end
endtask

task automatic tsk_warn (input string rule, input string text);
    begin
        warn_count = warn_count + 1 ;
        if (warn_hits.exists(rule)) warn_hits[rule] = warn_hits[rule] + 1 ;
        else                        warn_hits[rule] = 1                    ;
        if (warn_count <= 4)
            $display("\033[0;33m[%0t] TL-CHECK WARN %s (%s): %s\033[0m", $time, LINK_NAME, rule, text);
    end
endtask

task automatic tsk_check_a_first ();
    logic [TL_MASK_W -1:0] full ;
    begin
        full = tl_full_mask(i_a.address, i_a.size) ;

        if (!tl_a_opcode_legal(i_a.opcode))
            tsk_fail("A-08", $sformatf("illegal a_opcode %0d on a TL-UH link", i_a.opcode));

        if      ((i_a.opcode == TL_ARITHMETIC) && (i_a.param > TL_ARITH_ADD ))
            tsk_fail("A-13", $sformatf("ArithmeticData with a_param %0d, only 0..4 exist", i_a.param));
        else if ((i_a.opcode == TL_LOGICAL   ) && (i_a.param > TL_LOGIC_SWAP))
            tsk_fail("A-16", $sformatf("LogicalData with a_param %0d, only 0..3 exist", i_a.param));
        else if ((i_a.opcode == TL_INTENT    ) && (i_a.param > TL_HINT_PREFETCH_WRITE))
            tsk_fail("A-17", $sformatf("Intent with a_param %0d, only 0..1 exist in 1.8.1", i_a.param));
        else if (((i_a.opcode == TL_GET) | (i_a.opcode == TL_PUT_FULL_DATA) |
                  (i_a.opcode == TL_PUT_PART_DATA)) && (i_a.param != 3'd0))
            tsk_fail("A-18", $sformatf("a_param must be 0 for opcode %0d, saw %0d", i_a.opcode, i_a.param));

        if (!tl_addr_aligned(i_a.address, i_a.size))
            tsk_fail("A-29", $sformatf("a_address %0h is not aligned to a_size %0d", i_a.address, i_a.size));

        if (inflight_q[i_a.source] && !reuse_st)
            tsk_fail("B-26", $sformatf("a_source %0h is reused while still outstanding", i_a.source));
    end
endtask

task automatic tsk_check_a_beat ();
    logic [TL_MASK_W -1:0] full ;
    begin
        full = tl_full_mask(i_a.address, i_a.size) ;

        if (i_a.opcode == TL_PUT_PART_DATA) begin
            if ((i_a.mask & ~full) != {TL_MASK_W{1'b0}})
                tsk_fail("C-17", $sformatf("PutPartialData mask %0h selects a lane outside the window %0h",
                                            i_a.mask, full));
        end
        else if (tl_a_opcode_legal(i_a.opcode)) begin
            if (i_a.mask != full)
                tsk_fail("C-17", $sformatf("opcode %0d needs the full mask %0h, saw %0h",
                                            i_a.opcode, full, i_a.mask));
        end

        if (!tl_a_has_data(i_a.opcode) && i_a.corrupt)
            tsk_fail("E-06", "a_corrupt is set on a message that carries no data");
    end
endtask

task automatic tsk_check_a_stable ();
    begin

        if ((i_a.opcode  != a_lk_opcode ) || (i_a.param != a_lk_param) ||
            (i_a.size    != a_lk_size   ) || (i_a.source != a_lk_source))
            tsk_fail("C-06", "a control field moved inside a burst");

        if (i_a.address != a_lk_address)
            tsk_fail("C-07", $sformatf("a_address moved from %0h to %0h inside a burst, it must stay at the base",
                                        a_lk_address, i_a.address));
    end
endtask

task automatic tsk_check_d_first ();
    logic                  known_st  ;
    logic [2:0]            rq_opcode ;
    logic [TL_SIZE_W -1:0] rq_size   ;
    begin
        known_st  = inflight_q[i_d.source] || zero_lat_st ;
        rq_opcode = inflight_q[i_d.source] ? req_opcode[i_d.source] : i_a.opcode ;
        rq_size   = inflight_q[i_d.source] ? req_size[i_d.source]   : i_a.size   ;

        if (i_d.opcode > TL_HINT_ACK)
            tsk_fail("A-10", $sformatf("illegal d_opcode %0d on a TL-UH link", i_d.opcode));

        if (!known_st)
            tsk_fail("P-01", $sformatf("response for d_source %0h which has no request in flight", i_d.source));
        else begin

            if (i_d.opcode != tl_rsp_opcode(rq_opcode))
                tsk_fail("P-03", $sformatf("d_opcode %0d does not pair with a_opcode %0d", i_d.opcode, rq_opcode));

            if (i_d.size != rq_size)
                tsk_fail("P-02", $sformatf("d_size %0d does not echo a_size %0d", i_d.size, rq_size));
        end

        if ((a_open_st && !a_last_st && (a_open_src == i_d.source)) || (zero_lat_st && a_multi_st))
            tsk_fail("P-04", $sformatf("response for d_source %0h before the last A beat of its request", i_d.source));
    end
endtask

task automatic tsk_check_d_beat ();
    begin

        if (i_d.param != TL_D_PARAM_ZERO)
            tsk_fail("A-19", $sformatf("d_param must be 0 in TL-UH, saw %0d", i_d.param));

        if (i_d.sink != {TL_SINK_W{1'b0}})
            tsk_fail("A-20", "d_sink must be 0 in TL-UH");

        if ((i_d.opcode == TL_ACCESS_ACK_DATA) && i_d.denied && !i_d.corrupt)
            tsk_fail("E-08", "denied AccessAckData beat is not marked corrupt");

        if (((i_d.opcode == TL_ACCESS_ACK) || (i_d.opcode == TL_HINT_ACK)) && i_d.corrupt)
            tsk_fail("E-09", $sformatf("d_corrupt is set on d_opcode %0d, which carries no data", i_d.opcode));
    end
endtask

task automatic tsk_check_d_stable ();
    begin

        if ((i_d.opcode != d_lk_opcode) || (i_d.size != d_lk_size) || (i_d.source != d_lk_source))
            tsk_fail("C-09", "a control field moved inside a response burst");

        if (i_d.denied != d_lk_denied)
            tsk_fail("C-11", "d_denied moved inside a response burst, a response is denied as a whole");
    end
endtask

task automatic tsk_decode ();
    int a_nb ;
    int d_nb ;
    begin
        a_nb = int'(tl_num_beats(i_a.size, tl_a_has_data(i_a.opcode))) ;
        d_nb = int'(tl_num_beats(i_d.size, tl_d_has_data(i_d.opcode))) ;

        a_hs_st    = i_a_valid && i_a_ready                                  ;
        a_first_st = a_hs_st && !a_busy                                      ;
        a_multi_st = a_first_st && (a_nb > 1)                                ;
        a_last_st  = a_hs_st && (a_busy ? (a_left == 1) : (a_nb == 1))       ;
        a_open_st  = a_busy                                                  ;
        a_open_src = a_lk_source                                             ;
        d_hs_st    = i_d_valid && i_d_ready                                  ;
        d_first_st = d_hs_st && !d_busy                                      ;
        d_last_st  = d_hs_st && (d_busy ? (d_left == 1) : (d_nb == 1))       ;
        d_src_st   = d_busy ? d_lk_source : i_d.source                       ;

        reuse_st    = a_first_st && d_last_st && (i_a.source == d_src_st) && inflight_q[i_a.source] ;
        zero_lat_st = a_first_st && d_first_st && (i_a.source == i_d.source) && !inflight_q[i_a.source] ;

        a_set_vec = a_first_st ? (SRC_N'(1) << i_a.source) : {SRC_N{1'b0}} ;
        d_clr_vec = d_last_st  ? (SRC_N'(1) << d_src_st  ) : {SRC_N{1'b0}} ;
    end
endtask

task automatic tsk_a_side ();
    begin
        if (a_hs_st) begin
            tsk_check_a_beat();

            if (a_first_st) begin
                tsk_check_a_first();

                a_lk_opcode  = i_a.opcode  ;
                a_lk_param   = i_a.param   ;
                a_lk_size    = i_a.size    ;
                a_lk_source  = i_a.source  ;
                a_lk_address = i_a.address ;
                if (a_multi_st) begin
                    a_busy = 1'b1 ;
                    a_left = int'(tl_num_beats(i_a.size, tl_a_has_data(i_a.opcode))) - 1 ;
                end
                else begin
                    a_msg_count = a_msg_count + 1 ;
                end
            end
            else begin
                tsk_check_a_stable();
                a_left = a_left - 1 ;
                if (a_left == 0) begin
                    a_busy      = 1'b0            ;
                    a_msg_count = a_msg_count + 1 ;
                end
            end
        end
    end
endtask

task automatic tsk_d_side ();
    begin
        if (d_hs_st) begin
            tsk_check_d_beat();

            if (d_first_st) begin
                tsk_check_d_first();

                d_lk_opcode = i_d.opcode  ;
                d_lk_size   = i_d.size    ;
                d_lk_source = i_d.source  ;
                d_lk_denied = i_d.denied  ;
                if (!d_last_st) begin
                    d_busy = 1'b1 ;
                    d_left = int'(tl_num_beats(i_d.size, tl_d_has_data(i_d.opcode))) - 1 ;
                end
                else begin
                    d_msg_count = d_msg_count + 1 ;
                end
            end
            else begin
                tsk_check_d_stable();
                d_left = d_left - 1 ;
                if (d_left == 0) begin
                    d_busy      = 1'b0            ;
                    d_msg_count = d_msg_count + 1 ;
                end
            end
        end
    end
endtask

initial begin : checker_init
    error_count = 0    ;
    warn_count  = 0    ;
    a_msg_count = 0    ;
    d_msg_count = 0    ;
    a_wait_count = 0   ;
    d_wait_count = 0   ;
    a_busy      = 1'b0 ;
    d_busy      = 1'b0 ;
    a_left      = 0    ;
    d_left      = 0    ;
    inflight_q  = {SRC_N{1'b0}} ;
end

always @(posedge i_clk) begin : tracker
    if (!i_rstn) begin

        a_busy     = 1'b0           ;
        d_busy     = 1'b0           ;
        inflight_q = {SRC_N{1'b0}}  ;
    end
    else begin
        tsk_decode();
        tsk_a_side();
        tsk_d_side();

        if (a_first_st) begin
            req_opcode[i_a.source] = i_a.opcode ;
            req_size[i_a.source]   = i_a.size   ;
        end

        inflight_q = (inflight_q | a_set_vec) & ~(d_clr_vec & ~(reuse_st ? a_set_vec : {SRC_N{1'b0}})) ;
    end
end

always @(posedge i_clk) begin : channel_a_offered_beat_monitor
    if (i_rstn && i_a_valid && !i_a_ready)     a_wait_count = a_wait_count + 1 ;
    if (i_rstn && i_a_valid && !i_a_ready && a_busy)     tsk_check_a_stable();
end

always @(posedge i_clk) begin : channel_d_offered_beat_monitor
    if (i_rstn && i_d_valid && !i_d_ready)     d_wait_count = d_wait_count + 1 ;
    if (i_rstn && i_d_valid && !i_d_ready && d_busy)     tsk_check_d_stable();
end

task automatic tsk_report ();
    begin
        $display("  %-22s : %0d requests, %0d responses, %0d protocol errors",
                  LINK_NAME, a_msg_count, d_msg_count, error_count);
        if (warn_count != 0)
            $display("\033[0;33m    %s: %0d warnings (same-clock source reuse)\033[0m", LINK_NAME, warn_count);
        for (int s = 0; s < SRC_N; s++)
            if (inflight_q[s])
                $display("\033[0;33m    WARNING %s: source %0h is still outstanding at the end of the test\033[0m",
                          LINK_NAME, s);
    end
endtask

endmodule
