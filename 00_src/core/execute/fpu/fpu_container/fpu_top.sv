/*
 * Filename    : fpu_top.sv
 * Module Name : fpu_top
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The RV32FD floating point unit, as one container.
 */

import riscv_pkg::*;
import fpu_pkg::*;

module fpu_top
(

    input  logic              i_clk               ,
    input  logic              i_rstn              ,
    input  logic              i_flush             ,
    input  logic              i_trap_kill         ,

    input  logic [4:0]        i_rs1_addr          ,
    input  logic [4:0]        i_rs2_addr          ,
    input  logic [4:0]        i_rs3_addr          ,
    output logic [FLEN -1:0]  o_rs1_data          ,
    output logic [FLEN -1:0]  o_rs2_data          ,
    output logic [FLEN -1:0]  o_rs3_data          ,

    input  logic [4:0]        i_debug_fpr_addr    ,
    input  logic              i_debug_fpr_wren    ,
    input  logic [FLEN -1:0]  i_debug_fpr_wdata   ,
    output logic [FLEN -1:0]  o_debug_fpr_rdata   ,

    input  fpu_t              i_fpu_pkg           ,
    input  hazard_t           i_dcd_hazard_pkg    ,
    output logic              o_fpu_stall         ,
    output logic              o_fpu_busy          ,

    input  pipe_t             i_wb_rf_pkg         ,

    output pipe_t             o_fpu_wb_pkg        ,
    input  logic              i_wb_ack            ,

    output logic              o_fflags_valid      ,
    output logic [4:0]        o_fflags_set        ,
    output logic              o_fs_dirty
);

logic fmt_single   ;
logic sel_addsub   ;
logic sel_mul      ;
logic sel_div      ;
logic sel_sqrt     ;
logic sel_fma      ;
logic sel_logic    ;

assign fmt_single   = (i_fpu_pkg.fpu_fmt == FMT_S)                      ;
assign sel_addsub   = (i_fpu_pkg.fpu_unit == FPU_ADDSUB) & (fmt_single) ;
assign sel_mul      = (i_fpu_pkg.fpu_unit == FPU_MUL   ) & (fmt_single) ;
assign sel_div      = (i_fpu_pkg.fpu_unit == FPU_DIV   ) & (fmt_single) ;
assign sel_sqrt     = (i_fpu_pkg.fpu_unit == FPU_SQRT  ) & (fmt_single) ;
assign sel_fma      = (i_fpu_pkg.fpu_unit == FPU_FMA   ) & (fmt_single) ;
assign sel_logic    = (i_fpu_pkg.fpu_unit == FPU_LOGIC ) & (fmt_single) ;

logic [3:0] pipeline_busy     ;
logic [3:0] pipeline_stall    ;
logic       output_lane_stall ;

fpu_t  addsub_lane_pkg    ;
fpu_t  mul_lane_pkg       ;
fpu_t  div_lane_pkg       ;
fpu_t  sqrt_lane_pkg      ;
fpu_t  fma_lane_pkg       ;
fpu_t  logic_lane_pkg     ;
pipe_t addsub_wb_pkg      ;
pipe_t mul_wb_pkg         ;
pipe_t div_wb_pkg         ;
pipe_t sqrt_wb_pkg        ;
pipe_t fma_wb_pkg         ;
pipe_t logic_wb_pkg       ;
logic  addsub_ready       ;
logic  mul_ready          ;
logic  div_ready          ;
logic  sqrt_ready         ;
logic  fma_ready          ;
logic  logic_ready        ;
logic  addsub_res_ready   ;
logic  mul_res_ready      ;
logic  div_res_ready      ;
logic  sqrt_res_ready     ;
logic  fma_res_ready      ;
logic  logic_res_ready    ;
logic  ack_addsub         ;
logic  ack_mul            ;
logic  ack_div            ;
logic  ack_sqrt           ;
logic  ack_fma            ;
logic  ack_logic          ;
logic  ack_logic_flt      ;

fpu_addsub_lane u_addsub_lane (
    .i_hazard_pkg     (i_dcd_hazard_pkg  ),
    .o_busy           (pipeline_busy[0]  ),
    .o_pending_stall  (pipeline_stall[0] ),
    .i_clk            (i_clk             ),
    .i_rstn           (i_rstn            ),
    .i_flush          (i_flush           ),
    .i_trap_kill      (i_trap_kill       ),
    .i_fpu_pkg        (i_fpu_pkg         ),
    .i_sel            (sel_addsub        ),
    .i_wb_ack         (ack_addsub        ),
    .o_lane_pkg       (addsub_lane_pkg   ),
    .o_res_ready      (addsub_res_ready  ),
    .o_fpu_pkg        (addsub_wb_pkg     ),
    .o_ready          (addsub_ready      )
);

fpu_mul_lane u_mul_lane (
    .i_hazard_pkg     (i_dcd_hazard_pkg  ),
    .o_busy           (pipeline_busy[1]  ),
    .o_pending_stall  (pipeline_stall[1] ),
    .i_clk            (i_clk             ),
    .i_rstn           (i_rstn            ),
    .i_flush          (i_flush           ),
    .i_trap_kill      (i_trap_kill       ),
    .i_fpu_pkg        (i_fpu_pkg         ),
    .i_sel            (sel_mul           ),
    .i_wb_ack         (ack_mul           ),
    .o_lane_pkg       (mul_lane_pkg      ),
    .o_res_ready      (mul_res_ready     ),
    .o_fpu_pkg        (mul_wb_pkg        ),
    .o_ready          (mul_ready         )
);

fpu_div_lane u_div_lane (
    .i_clk        (i_clk         ),
    .i_rstn       (i_rstn        ),
    .i_flush      (i_flush       ),
    .i_trap_kill  (i_trap_kill   ),
    .i_fpu_pkg    (i_fpu_pkg     ),
    .i_sel        (sel_div       ),
    .i_wb_ack     (ack_div       ),
    .o_lane_pkg   (div_lane_pkg  ),
    .o_res_ready  (div_res_ready ),
    .o_fpu_pkg    (div_wb_pkg    ),
    .o_ready      (div_ready     )
);

fpu_sqrt_lane u_sqrt_lane (
    .i_clk        (i_clk          ),
    .i_rstn       (i_rstn         ),
    .i_flush      (i_flush        ),
    .i_trap_kill  (i_trap_kill    ),
    .i_fpu_pkg    (i_fpu_pkg      ),
    .i_sel        (sel_sqrt       ),
    .i_wb_ack     (ack_sqrt       ),
    .o_lane_pkg   (sqrt_lane_pkg  ),
    .o_res_ready  (sqrt_res_ready ),
    .o_fpu_pkg    (sqrt_wb_pkg    ),
    .o_ready      (sqrt_ready     )
);

fpu_fma_lane u_fma_lane (
    .i_hazard_pkg     (i_dcd_hazard_pkg  ),
    .o_busy           (pipeline_busy[2]  ),
    .o_pending_stall  (pipeline_stall[2] ),
    .i_clk            (i_clk             ),
    .i_rstn           (i_rstn            ),
    .i_flush          (i_flush           ),
    .i_trap_kill      (i_trap_kill       ),
    .i_fpu_pkg        (i_fpu_pkg         ),
    .i_sel            (sel_fma           ),
    .i_wb_ack         (ack_fma           ),
    .o_lane_pkg       (fma_lane_pkg      ),
    .o_res_ready      (fma_res_ready     ),
    .o_fpu_pkg        (fma_wb_pkg        ),
    .o_ready          (fma_ready         )
);

fpu_logic_lane u_logic_lane (
    .i_hazard_pkg     (i_dcd_hazard_pkg  ),
    .o_busy           (pipeline_busy[3]  ),
    .o_pending_stall  (pipeline_stall[3] ),
    .i_clk            (i_clk             ),
    .i_rstn           (i_rstn            ),
    .i_flush          (i_flush           ),
    .i_trap_kill      (i_trap_kill       ),
    .i_fpu_pkg        (i_fpu_pkg         ),
    .i_sel            (sel_logic         ),
    .i_wb_ack         (ack_logic         ),
    .o_lane_pkg       (logic_lane_pkg    ),
    .o_res_ready      (logic_res_ready   ),
    .o_fpu_pkg        (logic_wb_pkg      ),
    .o_ready          (logic_ready       )
);

logic ext_flt_req      ;
logic addsub_flt_req   ;
logic mul_flt_req      ;
logic div_flt_req      ;
logic sqrt_flt_req     ;
logic fma_flt_req      ;
logic logic_flt_req    ;
logic logic_int_req    ;

assign ext_flt_req      = (i_wb_rf_pkg.valid    ) & (i_wb_rf_pkg.rd_wren    ) & (i_wb_rf_pkg.rd_is_float    ) ;
assign addsub_flt_req   = (addsub_wb_pkg.valid  ) & (addsub_wb_pkg.rd_wren  ) & (addsub_wb_pkg.rd_is_float  ) ;
assign mul_flt_req      = (mul_wb_pkg.valid     ) & (mul_wb_pkg.rd_wren     ) & (mul_wb_pkg.rd_is_float     ) ;
assign div_flt_req      = (div_wb_pkg.valid     ) & (div_wb_pkg.rd_wren     ) & (div_wb_pkg.rd_is_float     ) ;
assign sqrt_flt_req     = (sqrt_wb_pkg.valid    ) & (sqrt_wb_pkg.rd_wren    ) & (sqrt_wb_pkg.rd_is_float    ) ;
assign fma_flt_req      = (fma_wb_pkg.valid     ) & (fma_wb_pkg.rd_wren     ) & (fma_wb_pkg.rd_is_float     ) ;
assign logic_flt_req    = (logic_wb_pkg.valid   ) & (logic_wb_pkg.rd_wren   ) & (logic_wb_pkg.rd_is_float   ) ;
assign logic_int_req    = (logic_wb_pkg.valid   ) & (logic_wb_pkg.rd_wren   ) & ~(logic_wb_pkg.rd_is_float  ) ;

logic [2:0] flt_wb_sel   ;
pipe_t      flt_wb_pkg   ;
pipe_t      empty_wb_pkg ;

assign empty_wb_pkg = {{($bits(flt_wb_pkg)){1'b0}}} ;

fpu_writeback_arbiter u_fpu_writeback_arbiter (
    .i_ext_valid       (ext_flt_req      ),
    .i_div_valid       (div_flt_req      ),
    .i_sqrt_valid      (sqrt_flt_req     ),
    .i_fma_valid       (fma_flt_req      ),
    .i_mul_valid       (mul_flt_req      ),
    .i_addsub_valid    (addsub_flt_req   ),
    .i_logic_valid     (logic_flt_req    ),
    .o_ack_div         (ack_div          ),
    .o_ack_sqrt        (ack_sqrt         ),
    .o_ack_fma         (ack_fma          ),
    .o_ack_mul         (ack_mul          ),
    .o_ack_addsub      (ack_addsub       ),
    .o_ack_logic       (ack_logic_flt    ),
    .o_wb_sel          (flt_wb_sel       )
);

prim_mux_8x1 #(.WIDTH($bits(flt_wb_pkg))) u_flt_writeback_mux (
    .i_sel  (flt_wb_sel      ),
    .i_0    (empty_wb_pkg    ),
    .i_1    (i_wb_rf_pkg     ),
    .i_2    (div_wb_pkg      ),
    .i_3    (sqrt_wb_pkg     ),
    .i_4    (fma_wb_pkg      ),
    .i_5    (mul_wb_pkg      ),
    .i_6    (addsub_wb_pkg   ),
    .i_7    (logic_wb_pkg    ),
    .o_mux  (flt_wb_pkg      )
);

logic  int_req_valid   ;
logic  int_ack_logic   ;
pipe_t int_wb_pkg      ;

fpu_int_writeback_arbiter u_fpu_int_writeback_arbiter (
    .i_logic_valid    (logic_int_req   ),
    .i_wb_ack         (i_wb_ack        ),
    .o_ack_logic      (int_ack_logic   ),
    .o_int_valid      (int_req_valid   )
);

assign int_wb_pkg = logic_wb_pkg ;

assign ack_logic = (logic_flt_req) ? (ack_logic_flt) : (int_ack_logic) ;

logic [FLEN -1:0] rf_rs1_data ;
logic [FLEN -1:0] rf_rs2_data ;
logic [FLEN -1:0] rf_rs3_data ;

flt_regfile u_flt_regfile (
    .i_clk          (i_clk             ),
    .i_rstn         (i_rstn            ),
    .i_wb_pkg       (flt_wb_pkg        ),
    .i_rs1_addr     (i_rs1_addr        ),
    .i_rs2_addr     (i_rs2_addr        ),
    .i_rs3_addr     (i_rs3_addr        ),
    .i_debug_addr   (i_debug_fpr_addr  ),
    .i_debug_wren   (i_debug_fpr_wren  ),
    .i_debug_wdata  (i_debug_fpr_wdata ),
    .o_debug_rdata  (o_debug_fpr_rdata ),
    .o_rs1_data     (rf_rs1_data       ),
    .o_rs2_data     (rf_rs2_data       ),
    .o_rs3_data     (rf_rs3_data       )
);

fpu_forwarding_unit u_fpu_forwarding_unit (
    .i_rs1_addr       (i_rs1_addr      ),
    .i_rs2_addr       (i_rs2_addr      ),
    .i_rs3_addr       (i_rs3_addr      ),
    .i_rs1_data       (rf_rs1_data     ),
    .i_rs2_data       (rf_rs2_data     ),
    .i_rs3_data       (rf_rs3_data     ),
    .i_ext_wb_pkg     (i_wb_rf_pkg     ),
    .i_addsub_pkg     (addsub_wb_pkg   ),
    .i_mul_pkg        (mul_wb_pkg      ),
    .i_div_pkg        (div_wb_pkg      ),
    .i_sqrt_pkg       (sqrt_wb_pkg     ),
    .i_fma_pkg        (fma_wb_pkg      ),
    .i_logic_pkg      (logic_wb_pkg    ),
    .o_rs1_forwarded  (o_rs1_data      ),
    .o_rs2_forwarded  (o_rs2_data      ),
    .o_rs3_forwarded  (o_rs3_data      )
);

fpu_hazard_detection u_fpu_hazard_detection (
    .i_dcd_hazard_pkg      (i_dcd_hazard_pkg   ),
    .i_addsub_ready        (addsub_ready       ),
    .i_mul_ready           (mul_ready          ),
    .i_div_ready           (div_ready          ),
    .i_sqrt_ready          (sqrt_ready         ),
    .i_fma_ready           (fma_ready          ),
    .i_logic_ready         (logic_ready        ),
    .i_addsub_pkg          (addsub_lane_pkg    ),
    .i_mul_pkg             (mul_lane_pkg       ),
    .i_div_pkg             (div_lane_pkg       ),
    .i_sqrt_pkg            (sqrt_lane_pkg      ),
    .i_fma_pkg             (fma_lane_pkg       ),
    .i_logic_pkg           (logic_lane_pkg     ),
    .i_addsub_res_ready    (addsub_res_ready   ),
    .i_mul_res_ready       (mul_res_ready      ),
    .i_div_res_ready       (div_res_ready      ),
    .i_sqrt_res_ready      (sqrt_res_ready     ),
    .i_fma_res_ready       (fma_res_ready      ),
    .i_logic_res_ready     (logic_res_ready    ),
    .o_stall               (output_lane_stall  )
);

assign o_fpu_stall = output_lane_stall | (|pipeline_stall) ;

logic fpu_busy_single ;

assign fpu_busy_single = (addsub_lane_pkg.valid  ) | (mul_lane_pkg.valid  ) | (div_lane_pkg.valid   ) | (sqrt_lane_pkg.valid    ) | (fma_lane_pkg.valid  ) | (logic_lane_pkg.valid )  ;
assign o_fpu_busy      = (fpu_busy_single) | (|pipeline_busy)                                                                                                     ;

assign o_fflags_valid           = (flt_wb_pkg.valid) & (flt_wb_pkg.rd_wren) & (flt_wb_pkg.is_fp     )  ;
assign o_fflags_set             = (flt_wb_pkg.fflags)                                                  ;
assign o_fs_dirty               = (flt_wb_pkg.valid) & (flt_wb_pkg.rd_wren) & (flt_wb_pkg.rd_is_float) ;
assign o_fpu_wb_pkg.rd_data     = int_wb_pkg.rd_data                                                   ;
assign o_fpu_wb_pkg.rd_addr     = int_wb_pkg.rd_addr                                                   ;
assign o_fpu_wb_pkg.rd_is_float = 1'b0                                                                 ;
assign o_fpu_wb_pkg.fflags      = int_wb_pkg.fflags                                                    ;
assign o_fpu_wb_pkg.is_fp       = 1'b1                                                                 ;
assign o_fpu_wb_pkg.rd_wren     = int_wb_pkg.rd_wren                                                   ;
assign o_fpu_wb_pkg.valid       = int_req_valid                                                        ;

`ifdef SIM
assign o_fpu_wb_pkg.debug_pkg = int_wb_pkg.debug_pkg ;
`endif

`ifdef SIM
    logic [FLEN -1:0] db_fpu_flt_wb_data  ;
    logic [4:0]       db_fpu_flt_wb_addr  ;
    logic             db_fpu_flt_wb_valid ;
    logic [4:0]       db_fpu_fflags       ;
    logic             db_fpu_stall        ;
    logic             db_fpu_busy         ;

    always_comb begin
        db_fpu_flt_wb_data  = flt_wb_pkg.rd_data ;
        db_fpu_flt_wb_addr  = flt_wb_pkg.rd_addr ;
        db_fpu_flt_wb_valid = o_fs_dirty         ;
        db_fpu_fflags       = o_fflags_set       ;
        db_fpu_stall        = o_fpu_stall        ;
        db_fpu_busy         = o_fpu_busy         ;
    end
`endif

endmodule
