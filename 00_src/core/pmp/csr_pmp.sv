/*
 * Filename    : csr_pmp.sv
 * Module Name : csr_pmp
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : [CSR] The physical memory protection configuration and address registers.
 */

`include "global_defines.svh"

module csr_pmp #(
    parameter int unsigned NUM_ENTRY = 16
)(

    input  logic                        i_clk          ,
    input  logic                        i_rstn         ,

    input  logic [31:0]                 i_csr_wdata    ,
    input  logic [11:0]                 i_csr_waddr    ,
    input  logic                        i_csr_wren     ,

    output logic [NUM_ENTRY -1:0][7:0]  o_pmpcfg       ,
    output logic [NUM_ENTRY -1:0][31:0] o_pmpaddr
);

localparam int unsigned NUM_CFG_REG       = (NUM_ENTRY + 3) / 4 ;

localparam logic [11:0] CSR_ADDR_PMPCFG0  = 12'h3A0             ;
localparam logic [11:0] CSR_ADDR_PMPADDR0 = 12'h3B0             ;

localparam logic [1:0]  PMP_A_TOR         = 2'd1                ;

logic [NUM_ENTRY -1:0][7:0]  cfg_q  ;
logic [NUM_ENTRY -1:0][31:0] addr_q ;

genvar ent     ;
genvar cfg_reg ;

logic [NUM_ENTRY -1:0] cfg_locked  ;
logic [NUM_ENTRY -1:0] addr_locked ;

generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_lock
        assign cfg_locked[ent] = cfg_q[ent][7] ;

        if (ent == NUM_ENTRY-1) begin : g_addr_lock_top
            assign addr_locked[ent] = cfg_locked[ent] ;
        end
        else begin : g_addr_lock_tor
            assign addr_locked[ent] = (cfg_locked[ent]) | (cfg_locked[ent +1] & (cfg_q[ent +1][4:3] == PMP_A_TOR)) ;
        end
    end
endgenerate

generate
    for (cfg_reg = 0; cfg_reg < NUM_CFG_REG; cfg_reg++) begin : g_cfg_reg
        logic cfg_reg_hit ;

        assign cfg_reg_hit = (i_csr_wren) & (i_csr_waddr == (CSR_ADDR_PMPCFG0 + 12'(cfg_reg))) ;

        for (ent = 0; ent < 4; ent++) begin : g_cfg_byte
            if ((cfg_reg * 4 + ent) < NUM_ENTRY) begin : g_present
                localparam int unsigned E = cfg_reg * 4 + ent ;

                logic       byte_wren  ;
                logic [7:0] byte_wdata ;

                assign byte_wren = (cfg_reg_hit) & (~cfg_locked[E]) ;

                assign byte_wdata = {i_csr_wdata[ent *8 +7],
                                     2'b00,
                                     i_csr_wdata[ent *8 +4],
                                     i_csr_wdata[ent *8 +3],
                                     i_csr_wdata[ent *8 +2],
                                     i_csr_wdata[ent *8 +1] & i_csr_wdata[ent *8 +0],
                                     i_csr_wdata[ent *8 +0]};

                always_ff @(posedge i_clk, negedge i_rstn) begin : cfg_register
                    if      (!i_rstn  ) cfg_q[E] <= 8'h00      ;
                    else if (byte_wren) cfg_q[E] <= byte_wdata ;
                end
            end
        end
    end
endgenerate

generate
    for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_addr_reg
        logic addr_wren ;

        assign addr_wren = (i_csr_wren) & (i_csr_waddr == (CSR_ADDR_PMPADDR0 + 12'(ent))) & (~addr_locked[ent]) ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : addr_register
            if      (!i_rstn  ) addr_q[ent] <= 32'h0000_0000 ;
            else if (addr_wren) addr_q[ent] <= i_csr_wdata   ;
        end
    end
endgenerate

assign o_pmpcfg  = (cfg_q ) ;
assign o_pmpaddr = (addr_q) ;

`ifdef SIM

    generate
        for (ent = 0; ent < NUM_ENTRY; ent++) begin : g_lock_assert
            a_pmp_cfg_locked: assert property (@(posedge i_clk) disable iff (!i_rstn)
                cfg_locked[ent] |=> $stable(cfg_q[ent]))
              else $error("csr_pmp: a locked configuration byte changed");

            a_pmp_addr_locked: assert property (@(posedge i_clk) disable iff (!i_rstn)
                addr_locked[ent] |=> $stable(addr_q[ent]))
              else $error("csr_pmp: a locked address register changed");
        end
    endgenerate
`endif

`ifdef SIM
    logic [NUM_ENTRY -1:0] db_pmp_cfg_locked  ;
    logic [NUM_ENTRY -1:0] db_pmp_addr_locked ;

    assign db_pmp_cfg_locked  = (cfg_locked ) ;
    assign db_pmp_addr_locked = (addr_locked) ;
`endif

endmodule
