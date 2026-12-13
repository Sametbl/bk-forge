/*
 * Filename    : core_scoreboard_taps.svh
 * Module Name : core_scoreboard_taps
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Verifies the core scoreboard taps block.
 */

logic [4:0] debug_rd_addr ;

logic [SB_XLEN -1:0] debug_rd_data      ;
logic                debug_rd_wren      ;
logic                debug_valid        ;
logic                debug_rd_float     ;
logic                debug_program_exec ;

assign debug_rd_addr      = `SB_CORE_PATH.wb_rf_pkg.rd_addr               ;
assign debug_rd_data      = `SB_CORE_PATH.wb_rf_pkg.rd_data[SB_XLEN -1:0] ;
assign debug_rd_wren      = `SB_CORE_PATH.wb_rf_pkg.rd_wren               ;
assign debug_valid        = `SB_CORE_PATH.wb_rf_pkg.valid                 ;
assign debug_rd_float     = `SB_CORE_PATH.wb_rf_pkg.rd_is_float           ;
assign debug_program_exec = `SB_CORE_PATH.debug_exec_active               ;

always @(posedge clk) begin
    if (rstn && !debug_program_exec) begin
        scoreboard_sample(
            debug_rd_addr  ,
            debug_rd_data  ,
            debug_valid    ,
            debug_rd_wren  ,
            debug_rd_float
        );
    end
end

logic [4:0] debug_flt_rd_addr ;

logic [SB_FLEN -1:0] debug_flt_rd_data  ;
logic                debug_flt_rd_wren  ;
logic                debug_flt_valid    ;
logic                debug_flt_is_float ;

assign debug_flt_rd_addr  = `SB_CORE_PATH.u_fpu.u_flt_regfile.i_wb_pkg.rd_addr     ;
assign debug_flt_rd_data  = `SB_CORE_PATH.u_fpu.u_flt_regfile.i_wb_pkg.rd_data     ;
assign debug_flt_rd_wren  = `SB_CORE_PATH.u_fpu.u_flt_regfile.i_wb_pkg.rd_wren     ;
assign debug_flt_valid    = `SB_CORE_PATH.u_fpu.u_flt_regfile.i_wb_pkg.valid       ;
assign debug_flt_is_float = `SB_CORE_PATH.u_fpu.u_flt_regfile.i_wb_pkg.rd_is_float ;

always @(posedge clk) begin
    if (rstn && !debug_program_exec) begin
        flt_scoreboard_sample(
            debug_flt_rd_addr ,
            debug_flt_rd_data ,
            debug_flt_valid   ,
            debug_flt_rd_wren ,
            debug_flt_is_float
        );
    end
end

logic        debug_mstatus_wren   ;
logic        debug_misa_wren      ;
logic        debug_mie_wren       ;
logic        debug_mtvec_wren     ;
logic        debug_mscratch_wren  ;
logic        debug_mepc_wren      ;
logic        debug_mcause_wren    ;
logic        debug_mtval_wren     ;
logic        debug_mip_wren       ;
logic [31:0] debug_mstatus_wdata  ;
logic [31:0] debug_misa_wdata     ;
logic [31:0] debug_mie_wdata      ;
logic [31:0] debug_mtvec_wdata    ;
logic [31:0] debug_mscratch_wdata ;
logic [31:0] debug_mepc_wdata     ;
logic [31:0] debug_mcause_wdata   ;
logic [31:0] debug_mtval_wdata    ;
logic [31:0] debug_mip_wdata      ;

assign debug_mstatus_wren   = `SB_CSR(mstatus).u_mstatus_reg.i_en   ;

assign debug_misa_wren      = 1'b0                                  ;
assign debug_mie_wren       = `SB_CSR(mie).u_mie_reg.i_en           ;
assign debug_mtvec_wren     = `SB_CSR(mtvec).u_mtvec_reg.i_en       ;
assign debug_mscratch_wren  = `SB_CSR(mscratch).u_mscratch_reg.i_en ;
assign debug_mepc_wren      = `SB_CSR(mepc).u_mepc_reg.i_en         ;
assign debug_mcause_wren    = `SB_CSR(mcause).u_mcause_reg.i_en     ;
assign debug_mtval_wren     = `SB_CSR(mtval).u_mtval_reg.i_en       ;
assign debug_mip_wren       = `SB_CSR(mip).u_mip_reg.i_en           ;
assign debug_mstatus_wdata  = `SB_CSR(mstatus).u_mstatus_reg.i_d    ;
assign debug_misa_wdata     = 32'h0                                 ;
assign debug_mie_wdata      = `SB_CSR(mie).u_mie_reg.i_d            ;
assign debug_mtvec_wdata    = `SB_CSR(mtvec).u_mtvec_reg.i_d        ;
assign debug_mscratch_wdata = `SB_CSR(mscratch).u_mscratch_reg.i_d  ;
assign debug_mepc_wdata     = `SB_CSR(mepc).u_mepc_reg.i_d          ;
assign debug_mcause_wdata   = `SB_CSR(mcause).u_mcause_reg.i_d      ;
assign debug_mtval_wdata    = `SB_CSR(mtval).u_mtval_reg.i_d        ;
assign debug_mip_wdata      = `SB_CSR(mip).u_mip_reg.i_d            ;

logic        debug_fflags_wren  ;
logic        debug_frm_wren     ;
logic [31:0] debug_fflags_wdata ;
logic [31:0] debug_frm_wdata    ;

assign debug_fflags_wren  = `SB_CSR(fcsr).fflags_wren | `SB_CSR(fcsr).fcsr_wren | (`SB_CSR(fcsr).i_fflags_valid & (|`SB_CSR(fcsr).i_fflags_set)) ;
assign debug_frm_wren     = `SB_CSR(fcsr).frm_wren | `SB_CSR(fcsr).fcsr_wren                                                                     ;
assign debug_fflags_wdata = {27'h0, `SB_CSR(fcsr).fflags_next}                                                                                   ;
assign debug_frm_wdata    = {29'h0, `SB_CSR(fcsr).fcsr_d.FRM }                                                                                   ;

logic        debug_mcounteren_wren  ;
logic [31:0] debug_mcounteren_wdata ;

assign debug_mcounteren_wren  = `SB_CSR(mcounteren).mcounteren_wren      ;
assign debug_mcounteren_wdata = `SB_CSR(mcounteren).u_mcounteren_reg.i_d ;

logic        debug_mcountinhibit_wren  ;
logic        debug_mcycle_wren         ;
logic        debug_mcycleh_wren        ;
logic        debug_minstret_wren       ;
logic        debug_minstreth_wren      ;
logic [31:0] debug_mcountinhibit_wdata ;
logic [31:0] debug_mcycle_wdata        ;
logic [31:0] debug_mcycleh_wdata       ;
logic [31:0] debug_minstret_wdata      ;
logic [31:0] debug_minstreth_wdata     ;

assign debug_mcountinhibit_wren  = `SB_CSR(mcountinhibit).mcountinhibit_wren      ;
assign debug_mcountinhibit_wdata = `SB_CSR(mcountinhibit).u_mcountinhibit_reg.i_d ;
assign debug_mcycle_wren         = `SB_CSR(mcycle).lo_wren                        ;
assign debug_mcycleh_wren        = `SB_CSR(mcycle).hi_wren                        ;
assign debug_minstret_wren       = `SB_CSR(minstret).lo_wren                      ;
assign debug_minstreth_wren      = `SB_CSR(minstret).hi_wren                      ;
assign debug_mcycle_wdata        = `SB_CSR(mcycle).count_d[31: 0]                 ;
assign debug_mcycleh_wdata       = `SB_CSR(mcycle).count_d[63:32]                 ;
assign debug_minstret_wdata      = `SB_CSR(minstret).count_d[31: 0]               ;
assign debug_minstreth_wdata     = `SB_CSR(minstret).count_d[63:32]               ;

initial begin
`ifndef SB_SKIP_FFLAGS_TAP
    csr_declare_tap(12'h001);
`endif
    csr_declare_tap(12'h002);
`ifndef SB_SKIP_TRAP_CSR_TAPS
    csr_declare_tap(12'h300);
`endif
    csr_declare_tap(12'h301);
    csr_declare_tap(12'h304);
    csr_declare_tap(12'h305);
    csr_declare_tap(12'h306);
    csr_declare_tap(12'h320);
    csr_declare_tap(12'h340);
`ifndef SB_SKIP_TRAP_CSR_TAPS
    csr_declare_tap(12'h341);
    csr_declare_tap(12'h342);
    csr_declare_tap(12'h343);
`endif
    csr_declare_tap(12'h344);
    csr_declare_tap(12'hB00);
    csr_declare_tap(12'hB02);
    csr_declare_tap(12'hB80);
    csr_declare_tap(12'hB82);
end

always @(posedge clk) begin
    if (rstn && !debug_program_exec) begin
`ifndef SB_SKIP_FFLAGS_TAP
        csr_check_addr(12'h001, debug_fflags_wren       , debug_fflags_wdata       );
`endif
        csr_check_addr(12'h002, debug_frm_wren          , debug_frm_wdata          );
`ifndef SB_SKIP_TRAP_CSR_TAPS
        csr_check_addr(12'h300, debug_mstatus_wren      , debug_mstatus_wdata      );
`endif
        csr_check_addr(12'h301, debug_misa_wren         , debug_misa_wdata         );
        csr_check_addr(12'h304, debug_mie_wren          , debug_mie_wdata          );
        csr_check_addr(12'h305, debug_mtvec_wren        , debug_mtvec_wdata        );
        csr_check_addr(12'h306, debug_mcounteren_wren   , debug_mcounteren_wdata   );
        csr_check_addr(12'h320, debug_mcountinhibit_wren, debug_mcountinhibit_wdata);
        csr_check_addr(12'h340, debug_mscratch_wren     , debug_mscratch_wdata     );
`ifndef SB_SKIP_TRAP_CSR_TAPS
        csr_check_addr(12'h341, debug_mepc_wren         , debug_mepc_wdata         );
        csr_check_addr(12'h342, debug_mcause_wren       , debug_mcause_wdata       );
        csr_check_addr(12'h343, debug_mtval_wren        , debug_mtval_wdata        );
`endif
        csr_check_addr(12'h344, debug_mip_wren          , debug_mip_wdata          );
        csr_check_addr(12'hB00, debug_mcycle_wren       , debug_mcycle_wdata       );
        csr_check_addr(12'hB02, debug_minstret_wren     , debug_minstret_wdata     );
        csr_check_addr(12'hB80, debug_mcycleh_wren      , debug_mcycleh_wdata      );
        csr_check_addr(12'hB82, debug_minstreth_wren    , debug_minstreth_wdata    );
    end
end
