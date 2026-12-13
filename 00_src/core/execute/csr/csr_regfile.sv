/*
 * Filename    : csr_regfile.sv
 * Module Name : csr_regfile
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Container of every Machine mode Control and Status Register.
 */

`include "global_defines.svh"

import riscv_csr_pkg::*;

module csr_regfile #(
    parameter logic [31:0] HART_ID = 32'h0000_0000
)(

    input  logic                             i_clk               ,
    input  logic                             i_rstn              ,

    input  logic                             i_msip              ,
    input  logic                             i_mtip              ,
    input  logic                             i_meip              ,

    input  logic [63:0]                      i_mtime             ,

    input  logic [11:0]                      i_csr_addr          ,
    input  logic [31:0]                      i_csr_wdata         ,
    input  logic                             i_csr_wren          ,
    output logic [31:0]                      o_csr_read_data     ,
    output logic [31:0]                      o_csr_rmw_data      ,

    input  logic                             i_trap_taken        ,
    input  logic [31:0]                      i_trap_cause        ,
    input  logic [31:0]                      i_trap_value        ,
    input  logic [31:0]                      i_trap_epc          ,
    input  logic                             i_trap_interrupt    ,
    input  logic [4:0]                       i_trap_code         ,
    input  logic                             i_mret_taken        ,
    input  logic                             i_sret_taken        ,
    input  logic                             i_dret_taken        ,
    input  logic [1:0]                       i_dret_prv          ,

    input  logic                             i_instr_retired     ,
    input  logic [1:0]                       i_instr_retired_more,
    input  logic                             i_dmem_error        ,
    input  logic [PMU_EVT_NUM -1:0][1:0]     i_pmu_events        ,
    input  logic                             i_pmu_freeze        ,

    input  logic                             i_fflags_valid      ,
    input  logic [4:0]                       i_fflags_set        ,
    input  logic                             i_fs_dirty          ,

    output priviledge_t                      o_current_privilege ,
    output logic [31:0]                      o_mstatus           ,
    output logic                             o_mstatus_mie       ,
    output logic [1:0]                       o_mstatus_fs        ,
    output csr_mcounteren_t                  o_mcounteren        ,

    output logic [PMP_NUM_ENTRY -1:0][7:0]   o_pmpcfg            ,
    output logic [PMP_NUM_ENTRY -1:0][31:0]  o_pmpaddr           ,
    output csr_mie_t                         o_mie               ,
    output csr_mip_t                         o_mip               ,
    output logic [31:0]                      o_mepc              ,
    output logic [31:0]                      o_trap_vector       ,
    output logic [2:0]                       o_frm
);

csr_misa_t          misa          ;
csr_mstatus_t       mstatus       ;
csr_mtvec_t         mtvec         ;
csr_mepc_t          mepc          ;
csr_mie_t           mie           ;
csr_mip_t           mip           ;
csr_mcause_t        mcause        ;
csr_mtval_t         mtval         ;
csr_mscratch_t      mscratch      ;
csr_fcsr_t          fcsr          ;
csr_mcountinhibit_t mcountinhibit ;
csr_mcounteren_t    mcounteren    ;

logic               pmu_hit             ;
logic [31:0]        pmu_rdata           ;
logic               pmu_cycle_inhibit   ;
logic               pmu_instret_inhibit ;
logic               pmu_lcofi_set       ;

logic [PMP_NUM_ENTRY -1:0][7:0]  pmpcfg       ;
logic [PMP_NUM_ENTRY -1:0][31:0] pmpaddr      ;
logic                            pmpcfg_hit   ;
logic                            pmpaddr_hit  ;
logic [31:0]                     pmpcfg_read  ;
logic [31:0]                     pmpaddr_read ;

logic [31:0]  mvendorid  ;
logic [31:0]  marchid    ;
logic [31:0]  mimpid     ;
logic [31:0]  mhartid    ;
logic [31:0]  mconfigptr ;
logic [63:0]  mcycle     ;
logic [63:0]  minstret   ;

logic [31:0] mstatush      ;
logic [31:0] trap_vector   ;

assign mstatush = 32'h0000_0000 ;

priviledge_t curr_priv ;
priviledge_t next_priv ;

logic priv_change ;

assign priv_change = (i_trap_taken) | (i_mret_taken) | (i_sret_taken) | (i_dret_taken) ;

always_comb begin : next_privilege_selection
    if      (i_trap_taken ) next_priv = MACHINE                    ;
    else if (i_mret_taken ) next_priv = priviledge_t'(mstatus.MPP) ;
    else if (i_sret_taken ) next_priv = USER                       ;
    else                    next_priv = priviledge_t'(i_dret_prv)  ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin
    if      (~i_rstn    ) curr_priv <= MACHINE   ;
    else if (priv_change) curr_priv <= next_priv ;
    else                  curr_priv <= curr_priv ;
end

    csr_misa u_csr_misa (
        .i_clk   (i_clk  ),
        .i_rstn  (i_rstn ),
        .o_misa  (misa   )
    );

csr_machine_info #(
    .HART_ID  (HART_ID )
) u_csr_machine_info (
    .o_mvendorid   (mvendorid  ),
    .o_marchid     (marchid    ),
    .o_mimpid      (mimpid     ),
    .o_mhartid     (mhartid    ),
    .o_mconfigptr  (mconfigptr )
);

logic fcsr_addr_hit ;
logic fs_dirty      ;

assign fcsr_addr_hit = (i_csr_addr == CSR_ADDR_FFLAGS) | (i_csr_addr == CSR_ADDR_FRM   ) | (i_csr_addr == CSR_ADDR_FCSR  ) ;
assign fs_dirty      = (i_fs_dirty) | (i_csr_wren & fcsr_addr_hit) | (i_fflags_valid & (|i_fflags_set))                    ;

csr_mstatus u_csr_mstatus (
    .i_clk           (i_clk             ),
    .i_rstn          (i_rstn            ),
    .i_csr_wdata     (i_csr_wdata       ),
    .i_csr_waddr     (i_csr_addr        ),
    .i_csr_wren      (i_csr_wren        ),
    .i_curr_priv     (curr_priv         ),
    .i_trap_taken    (i_trap_taken      ),
    .i_mret          (i_mret_taken      ),
    .i_sret          (i_sret_taken      ),
    .i_fs_dirty      (fs_dirty          ),
    .o_mstatus  (mstatus )
);

csr_mtvec u_csr_mtvec (
    .i_clk             (i_clk            ),
    .i_rstn            (i_rstn           ),
    .i_csr_wdata       (i_csr_wdata      ),
    .i_csr_waddr       (i_csr_addr       ),
    .i_csr_wren        (i_csr_wren       ),
    .i_trap_interrupt  (i_trap_interrupt ),
    .i_trap_code       (i_trap_code      ),
    .o_trap_vector     (trap_vector      ),
    .o_mtvec           (mtvec            )
);

csr_mepc u_csr_mepc (
    .i_clk             (i_clk       ),
    .i_rstn            (i_rstn      ),
    .i_csr_waddr       (i_csr_addr  ),
    .i_csr_wdata       (i_csr_wdata ),
    .i_csr_wren        (i_csr_wren  ),
    .i_trap_taken      (i_trap_taken),
    .i_interrupted_pc  (i_trap_epc  ),
    .o_mepc            (mepc        )
);

csr_mie u_csr_mie (
    .i_clk        (i_clk         ),
    .i_rstn       (i_rstn        ),
    .i_csr_wdata  (i_csr_wdata   ),
    .i_csr_waddr  (i_csr_addr    ),
    .i_csr_wren   (i_csr_wren    ),
    .o_mie        (mie           )
);

csr_mip  u_csr_mip (
    .i_clk        (i_clk         ),
    .i_rstn       (i_rstn        ),
    .i_csr_wdata  (i_csr_wdata   ),
    .i_csr_waddr  (i_csr_addr    ),
    .i_csr_wren   (i_csr_wren    ),
    .i_msip       (i_msip        ),
    .i_mtip       (i_mtip        ),
    .i_meip       (i_meip        ),
    .i_lcofi_set  (pmu_lcofi_set ),
    .o_mip        (mip           )
);

csr_mcause u_csr_mcause (
    .i_clk         (i_clk        ),
    .i_rstn        (i_rstn       ),
    .i_csr_wdata   (i_csr_wdata  ),
    .i_csr_waddr   (i_csr_addr   ),
    .i_csr_wren    (i_csr_wren   ),
    .i_trap_taken  (i_trap_taken ),
    .i_trap_cause  (i_trap_cause ),
    .o_mcause      (mcause       )
);

csr_mtval u_csr_mtval (
    .i_clk         (i_clk        ),
    .i_rstn        (i_rstn       ),
    .i_csr_wdata   (i_csr_wdata  ),
    .i_csr_waddr   (i_csr_addr   ),
    .i_csr_wren    (i_csr_wren   ),
    .i_trap_taken  (i_trap_taken ),
    .i_trap_value  (i_trap_value ),
    .o_mtval       (mtval        )
);

csr_mscratch u_csr_mscratch (
    .i_clk        (i_clk       ),
    .i_rstn       (i_rstn      ),
    .i_csr_wdata  (i_csr_wdata ),
    .i_csr_waddr  (i_csr_addr  ),
    .i_csr_wren   (i_csr_wren  ),
    .o_mscratch   (mscratch    )
);

csr_fcsr u_csr_fcsr (
    .i_clk           (i_clk          ),
    .i_rstn          (i_rstn         ),
    .i_csr_wdata     (i_csr_wdata    ),
    .i_csr_waddr     (i_csr_addr     ),
    .i_csr_wren      (i_csr_wren     ),
    .i_fflags_valid  (i_fflags_valid ),
    .i_fflags_set    (i_fflags_set   ),
    .o_fcsr          (fcsr           ),
    .o_frm           (o_frm          )
);

csr_pmp #(
    .NUM_ENTRY  (PMP_NUM_ENTRY )
) u_csr_pmp (
    .i_clk        (i_clk       ),
    .i_rstn       (i_rstn      ),
    .i_csr_wdata  (i_csr_wdata ),
    .i_csr_waddr  (i_csr_addr  ),
    .i_csr_wren   (i_csr_wren  ),
    .o_pmpcfg     (pmpcfg      ),
    .o_pmpaddr    (pmpaddr     )
);

csr_mcounteren u_csr_mcounteren (
    .i_clk         (i_clk       ),
    .i_rstn        (i_rstn      ),
    .i_csr_wdata   (i_csr_wdata ),
    .i_csr_waddr   (i_csr_addr  ),
    .i_csr_wren    (i_csr_wren  ),
    .o_mcounteren  (mcounteren  )
);

csr_mcountinhibit u_csr_mcountinhibit (
    .i_clk            (i_clk         ),
    .i_rstn           (i_rstn        ),
    .i_csr_wdata      (i_csr_wdata   ),
    .i_csr_waddr      (i_csr_addr    ),
    .i_csr_wren       (i_csr_wren    ),
    .o_mcountinhibit  (mcountinhibit )
);

csr_counter64 #(
    .ADDR_LO  (CSR_ADDR_MCYCLE  ),
    .ADDR_HI  (CSR_ADDR_MCYCLEH )
) u_csr_mcycle (
    .i_clk        (i_clk            ),
    .i_rstn       (i_rstn           ),
    .i_csr_wdata  (i_csr_wdata      ),
    .i_csr_waddr  (i_csr_addr       ),
    .i_csr_wren   (i_csr_wren       ),
    .i_count_en   (1'b1             ),
    .i_count_more (2'b00            ),
    .i_count_back (1'b0             ),
    .i_inhibit    ((mcountinhibit.CY) | (pmu_cycle_inhibit) ),
    .o_count      (mcycle           )
);

logic       retired_q             ;
logic [1:0] retired_more_q        ;
logic       pmu_instret_inhibit_q ;
always_ff @(posedge i_clk, negedge i_rstn) begin : retire_delay_register
    if (!i_rstn) begin retired_q <= 1'b0 ; retired_more_q <= 2'b00 ; pmu_instret_inhibit_q <= 1'b0 ; end
    else         begin retired_q <= i_instr_retired ; retired_more_q <= i_instr_retired_more ; pmu_instret_inhibit_q <= pmu_instret_inhibit ; end
end

logic retired_undo ;
assign retired_undo = (i_dmem_error) & (i_trap_taken) ;

csr_counter64 #(
    .ADDR_LO  (CSR_ADDR_MINSTRET  ),
    .ADDR_HI  (CSR_ADDR_MINSTRETH )
) u_csr_minstret (
    .i_clk        (i_clk            ),
    .i_rstn       (i_rstn           ),
    .i_csr_wdata  (i_csr_wdata      ),
    .i_csr_waddr  (i_csr_addr       ),
    .i_csr_wren   (i_csr_wren       ),
    .i_count_en   (retired_q        ),
    .i_count_more (retired_more_q   ),
    .i_count_back (retired_undo     ),
    .i_inhibit    ((mcountinhibit.IR) | (pmu_instret_inhibit_q) ),
    .o_count      (minstret         )
);

csr_pmu #(
    .XLEN       (32          ),
    .NUM_CNT    (PMU_NUM_CNT )
) u_csr_pmu (
    .i_clk                (i_clk               ),
    .i_rstn               (i_rstn              ),
    .i_csr_addr           (i_csr_addr          ),
    .i_csr_wdata          (i_csr_wdata         ),
    .i_csr_wren           (i_csr_wren          ),
    .i_events             (i_pmu_events        ),
    .i_curr_priv          (curr_priv           ),
    .i_mcountinhibit_hpm  (mcountinhibit.HPM   ),
    .i_freeze             (i_pmu_freeze        ),
    .o_hit                (pmu_hit             ),
    .o_rdata              (pmu_rdata           ),
    .o_cycle_inhibit      (pmu_cycle_inhibit   ),
    .o_instret_inhibit    (pmu_instret_inhibit ),
    .o_lcofi_set          (pmu_lcofi_set       )
);

logic [31:0] csr_read_data ;

always_comb begin : csr_read_multiplexer

    if      (i_csr_addr == CSR_ADDR_FFLAGS) csr_read_data = {27'h0, fcsr[4:0]  } ;
    else if (i_csr_addr == CSR_ADDR_FRM   ) csr_read_data = {29'h0, fcsr.FRM   } ;
    else if (i_csr_addr == CSR_ADDR_FCSR  ) csr_read_data = {24'h0, fcsr[7:0]  } ;

    else if (i_csr_addr == CSR_ADDR_CYCLE        )  csr_read_data = mcycle  [31: 0];
    else if (i_csr_addr == CSR_ADDR_CYCLEH       )  csr_read_data = mcycle  [63:32];
    else if (i_csr_addr == CSR_ADDR_TIME         )  csr_read_data = i_mtime [31: 0];
    else if (i_csr_addr == CSR_ADDR_TIMEH        )  csr_read_data = i_mtime [63:32];
    else if (i_csr_addr == CSR_ADDR_INSTRET      )  csr_read_data = minstret[31: 0];
    else if (i_csr_addr == CSR_ADDR_INSTRETH     )  csr_read_data = minstret[63:32];

    else if (i_csr_addr == CSR_ADDR_MVENDORID    )  csr_read_data = mvendorid ;
    else if (i_csr_addr == CSR_ADDR_MARCHID      )  csr_read_data = marchid   ;
    else if (i_csr_addr == CSR_ADDR_MIMPID       )  csr_read_data = mimpid    ;
    else if (i_csr_addr == CSR_ADDR_MHARTID      )  csr_read_data = mhartid   ;
    else if (i_csr_addr == CSR_ADDR_MCONFIGPTR   )  csr_read_data = mconfigptr;

    else if (pmpcfg_hit                          )  csr_read_data = pmpcfg_read ;
    else if (pmpaddr_hit                         )  csr_read_data = pmpaddr_read;

    else if (i_csr_addr == CSR_ADDR_MSTATUS      )  csr_read_data = mstatus   ;
    else if (i_csr_addr == CSR_ADDR_MCOUNTEREN   )  csr_read_data = mcounteren;
    else if (i_csr_addr == CSR_ADDR_MISA         )  csr_read_data = misa      ;
    else if (i_csr_addr == CSR_ADDR_MIE          )  csr_read_data = mie       ;
    else if (i_csr_addr == CSR_ADDR_MTVEC        )  csr_read_data = mtvec     ;
    else if (i_csr_addr == CSR_ADDR_MSTATUSH     )  csr_read_data = mstatush  ;

    else if (i_csr_addr == CSR_ADDR_MSCRATCH     )  csr_read_data = mscratch  ;
    else if (i_csr_addr == CSR_ADDR_MEPC         )  csr_read_data = mepc      ;
    else if (i_csr_addr == CSR_ADDR_MCAUSE       )  csr_read_data = mcause    ;
    else if (i_csr_addr == CSR_ADDR_MTVAL        )  csr_read_data = mtval     ;
    else if (i_csr_addr == CSR_ADDR_MIP          )  csr_read_data = mip       ;

    else if (i_csr_addr == CSR_ADDR_MCOUNTINHIBIT)  csr_read_data = mcountinhibit ;
    else if (i_csr_addr == CSR_ADDR_MCYCLE       )  csr_read_data = mcycle  [31: 0];
    else if (i_csr_addr == CSR_ADDR_MCYCLEH      )  csr_read_data = mcycle  [63:32];
    else if (i_csr_addr == CSR_ADDR_MINSTRET     )  csr_read_data = minstret[31: 0];
    else if (i_csr_addr == CSR_ADDR_MINSTRETH    )  csr_read_data = minstret[63:32];

    else if (pmu_hit                             )  csr_read_data = pmu_rdata     ;
    else                                            csr_read_data = 32'h0;
end

assign o_csr_read_data = csr_read_data ;

assign o_csr_rmw_data      = csr_read_data ;
assign o_current_privilege = curr_priv    ;
assign o_mstatus           = mstatus      ;
assign o_mstatus_mie       = mstatus.MIE  ;
assign o_mstatus_fs        = mstatus.FS   ;
assign o_mcounteren    = mcounteren    ;

assign pmpcfg_hit  = (i_csr_addr >= CSR_ADDR_PMPCFG0 ) & (i_csr_addr <= CSR_ADDR_PMPCFG3 )  ;
assign pmpaddr_hit = (i_csr_addr >= CSR_ADDR_PMPADDR0) & (i_csr_addr <= CSR_ADDR_PMPADDR15) ;

assign pmpcfg_read  = {pmpcfg[{i_csr_addr[1:0], 2'd3}],
                       pmpcfg[{i_csr_addr[1:0], 2'd2}],
                       pmpcfg[{i_csr_addr[1:0], 2'd1}],
                       pmpcfg[{i_csr_addr[1:0], 2'd0}]};

assign pmpaddr_read  = pmpaddr[i_csr_addr[3:0]] ;
assign o_pmpcfg      = pmpcfg                   ;
assign o_pmpaddr     = pmpaddr                  ;
assign o_mie         = mie                      ;
assign o_mip         = mip                      ;
assign o_mepc        = mepc.MEPC                ;
assign o_trap_vector = trap_vector              ;

endmodule
