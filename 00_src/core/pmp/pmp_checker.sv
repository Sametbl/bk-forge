/*
 * Filename    : pmp_checker.sv
 * Module Name : pmp_checker
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [PMP] Physical memory protection check for one access.
 */

`include "global_defines.svh"

import riscv_csr_pkg::MACHINE;
import riscv_csr_pkg::EXC_INSTR_ACCESS_FAULT;
import riscv_csr_pkg::EXC_LOAD_ACCESS_FAULT;
import riscv_csr_pkg::EXC_STORE_ACCESS_FAULT;

module pmp_checker #(
    parameter int unsigned NUM_ENTRY = 16
)(

    input  logic [31:0]                 i_addr         ,
    input  logic [1:0]                  i_access       ,
    input  logic [1:0]                  i_priv         ,

    input  logic [NUM_ENTRY -1:0][7:0]  i_pmpcfg       ,
    input  logic [NUM_ENTRY -1:0][31:0] i_pmpaddr      ,

    output logic                        o_permitted    ,
    output logic                        o_fault        ,
    output logic [4:0]                  o_fault_cause
);

parameter logic [1:0] ACCESS_FETCH = 2'd0 ;
parameter logic [1:0] ACCESS_LOAD  = 2'd1 ;
parameter logic [1:0] ACCESS_STORE = 2'd2 ;

parameter logic [1:0] PMP_A_OFF   = 2'd0 ;
parameter logic [1:0] PMP_A_TOR   = 2'd1 ;
parameter logic [1:0] PMP_A_NA4   = 2'd2 ;
parameter logic [1:0] PMP_A_NAPOT = 2'd3 ;

logic [NUM_ENTRY -1:0]      cfg_r ;
logic [NUM_ENTRY -1:0]      cfg_w ;
logic [NUM_ENTRY -1:0]      cfg_x ;
logic [NUM_ENTRY -1:0][1:0] cfg_a ;
logic [NUM_ENTRY -1:0]      cfg_l ;

logic [31:0] addr_word ;

assign addr_word = {2'b00, i_addr[31:2]} ;

genvar ent ;
generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_cfg_decode
        assign cfg_r[ent] = i_pmpcfg[ent][0]   ;
        assign cfg_w[ent] = i_pmpcfg[ent][1]   ;
        assign cfg_x[ent] = i_pmpcfg[ent][2]   ;
        assign cfg_a[ent] = i_pmpcfg[ent][4:3] ;
        assign cfg_l[ent] = i_pmpcfg[ent][7]   ;
    end
endgenerate

logic [NUM_ENTRY -1:0] match_tor   ;
logic [NUM_ENTRY -1:0] match_na4   ;
logic [NUM_ENTRY -1:0] match_napot ;
logic [NUM_ENTRY -1:0] entry_match ;

generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_entry_match

        logic [31:0] tor_base ;

        if (ent == 0) begin : g_tor_base_zero
            assign tor_base = 32'd0 ;
        end
        else begin : g_tor_base_prev
            assign tor_base = i_pmpaddr[ent -1] ;
        end

        assign match_tor[ent] = (addr_word >= tor_base) & (addr_word <  i_pmpaddr[ent]) ;

        assign match_na4[ent] = (addr_word == i_pmpaddr[ent]) ;

        logic [31:0] napot_mask ;

        assign napot_mask       = (i_pmpaddr[ent] ^ (i_pmpaddr[ent] + 32'd1))                   ;
        assign match_napot[ent] = (((addr_word ^ i_pmpaddr[ent]) & ~napot_mask) == 32'd0) ;

        assign entry_match[ent] = (cfg_a[ent] == PMP_A_TOR  ) ? match_tor  [ent] :
                                  (cfg_a[ent] == PMP_A_NA4  ) ? match_na4  [ent] :
                                  (cfg_a[ent] == PMP_A_NAPOT) ? match_napot[ent] :
                                                                1'b0             ;
    end
endgenerate

logic [NUM_ENTRY:0]    hit_before   ;
logic [NUM_ENTRY -1:0] entry_decide ;

assign hit_before[0] = 1'b0 ;

generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_priority
        assign entry_decide[ent]  = (entry_match[ent]) & (~hit_before[ent]) ;
        assign hit_before[ent +1] = (hit_before[ent]) | (entry_match[ent])  ;
    end
endgenerate

logic any_match ;

assign any_match = (hit_before[NUM_ENTRY]) ;

logic [NUM_ENTRY -1:0] entry_grant ;

logic priv_is_m ;

assign priv_is_m = (i_priv == 2'(MACHINE)) ;

generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_entry_grant
        logic type_ok  ;
        logic enforced ;

        assign type_ok          = ((i_access == ACCESS_FETCH) & cfg_x[ent]) | ((i_access == ACCESS_LOAD ) & cfg_r[ent]) | ((i_access == ACCESS_STORE) & cfg_w[ent]) ;
        assign enforced         = (~priv_is_m) | (cfg_l[ent])                                                                                                                      ;
        assign entry_grant[ent] = (entry_decide[ent]) & ((~enforced) | (type_ok))                                                                                                  ;
    end
endgenerate

logic matched_grant ;

assign matched_grant = (|entry_grant) ;

logic no_match_grant ;
logic permitted      ;

assign no_match_grant = (~any_match) & (priv_is_m)                   ;
assign permitted      = (matched_grant) | (no_match_grant) ;

logic [4:0] fault_cause ;

always_comb begin : fault_cause_select
    case (i_access)
        ACCESS_FETCH : fault_cause = EXC_INSTR_ACCESS_FAULT ;
        ACCESS_LOAD  : fault_cause = EXC_LOAD_ACCESS_FAULT  ;
        default      : fault_cause = EXC_STORE_ACCESS_FAULT ;
    endcase
end

assign o_permitted   = (permitted  )         ;
assign o_fault       = (~permitted)         ;
assign o_fault_cause = (fault_cause)         ;

`ifdef SIM

    always_comb begin : a_pmp_single_decider
        assert ($onehot0(entry_decide))
          else $error("pmp_checker: more than one entry decided the same access");
    end

    always_comb begin : a_pmp_fault_has_cause
        if (o_fault) begin
            assert (o_fault_cause != 5'd0)
              else $error("pmp_checker: a denial named no cause");
        end
    end
`endif

`ifdef SIM
    logic [NUM_ENTRY -1:0] db_pmp_match  ;
    logic [NUM_ENTRY -1:0] db_pmp_decide ;
    logic                  db_pmp_any    ;
    logic                  db_pmp_grant  ;

    assign db_pmp_match  = (entry_match ) ;
    assign db_pmp_decide = (entry_decide) ;
    assign db_pmp_any    = (any_match   ) ;
    assign db_pmp_grant  = (permitted   ) ;
`endif

endmodule
