/*
 * Filename    : fpu_forwarding_unit.sv
 * Module Name : fpu_forwarding_unit
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Float operand forwarding, inside the FPU container.
 */

import riscv_pkg::*;

module fpu_forwarding_unit (
    input  logic [4:0]        i_rs1_addr          ,
    input  logic [4:0]        i_rs2_addr          ,
    input  logic [4:0]        i_rs3_addr          ,
    input  logic [FLEN -1:0]  i_rs1_data          ,
    input  logic [FLEN -1:0]  i_rs2_data          ,
    input  logic [FLEN -1:0]  i_rs3_data          ,

    input  pipe_t             i_ext_wb_pkg        ,
    input  pipe_t             i_addsub_pkg        ,
    input  pipe_t             i_mul_pkg           ,
    input  pipe_t             i_div_pkg           ,
    input  pipe_t             i_sqrt_pkg          ,
    input  pipe_t             i_fma_pkg           ,
    input  pipe_t             i_logic_pkg         ,
    output logic [FLEN -1:0]  o_rs1_forwarded     ,
    output logic [FLEN -1:0]  o_rs2_forwarded     ,
    output logic [FLEN -1:0]  o_rs3_forwarded
);

logic addsub_valid   ;
logic mul_valid      ;
logic div_valid      ;
logic sqrt_valid     ;
logic fma_valid      ;
logic logic_valid    ;
logic ext_wb_valid   ;

assign ext_wb_valid   = (i_ext_wb_pkg.valid   ) & (i_ext_wb_pkg.rd_wren   ) & (i_ext_wb_pkg.rd_is_float   ) ;
assign addsub_valid   = (i_addsub_pkg.valid  ) & (i_addsub_pkg.rd_wren  ) & (i_addsub_pkg.rd_is_float  )    ;
assign mul_valid      = (i_mul_pkg.valid     ) & (i_mul_pkg.rd_wren     ) & (i_mul_pkg.rd_is_float     )    ;
assign div_valid      = (i_div_pkg.valid     ) & (i_div_pkg.rd_wren     ) & (i_div_pkg.rd_is_float     )    ;
assign sqrt_valid     = (i_sqrt_pkg.valid    ) & (i_sqrt_pkg.rd_wren    ) & (i_sqrt_pkg.rd_is_float    )    ;
assign fma_valid      = (i_fma_pkg.valid     ) & (i_fma_pkg.rd_wren     ) & (i_fma_pkg.rd_is_float     )    ;
assign logic_valid    = (i_logic_pkg.valid   ) & (i_logic_pkg.rd_wren   ) & (i_logic_pkg.rd_is_float   )    ;

logic rs1_addsub_hit  , rs2_addsub_hit  , rs3_addsub_hit ;
logic rs1_mul_hit     , rs2_mul_hit     , rs3_mul_hit    ;
logic rs1_div_hit     , rs2_div_hit     , rs3_div_hit    ;
logic rs1_sqrt_hit    , rs2_sqrt_hit    , rs3_sqrt_hit   ;
logic rs1_fma_hit     , rs2_fma_hit     , rs3_fma_hit    ;
logic rs1_logic_hit   , rs2_logic_hit   , rs3_logic_hit  ;

logic rs1_ext_wb_hit  , rs2_ext_wb_hit  , rs3_ext_wb_hit   ;

fpu_forwarding_cell u_check_ext_wb (
    .i_rs1   (i_rs1_addr         ), .i_rs2  (i_rs2_addr         ), .i_rs3  (i_rs3_addr      ),
    .i_rd    (i_ext_wb_pkg.rd_addr), .i_vld  (ext_wb_valid                                  ),
    .o_hit1  (rs1_ext_wb_hit      ), .o_hit2 (rs2_ext_wb_hit     ), .o_hit3 (rs3_ext_wb_hit )
);

fpu_forwarding_cell u_check_addsub (
    .i_rs1   (i_rs1_addr         ), .i_rs2  (i_rs2_addr         ), .i_rs3  (i_rs3_addr      ),
    .i_rd    (i_addsub_pkg.rd_addr), .i_vld  (addsub_valid                                  ),
    .o_hit1  (rs1_addsub_hit      ), .o_hit2 (rs2_addsub_hit     ), .o_hit3 (rs3_addsub_hit )
);

fpu_forwarding_cell u_check_mul (
    .i_rs1   (i_rs1_addr      ), .i_rs2  (i_rs2_addr      ), .i_rs3  (i_rs3_addr   ),
    .i_rd    (i_mul_pkg.rd_addr), .i_vld  (mul_valid                               ),
    .o_hit1  (rs1_mul_hit      ), .o_hit2 (rs2_mul_hit     ), .o_hit3 (rs3_mul_hit )
);

fpu_forwarding_cell u_check_div (
    .i_rs1   (i_rs1_addr      ), .i_rs2  (i_rs2_addr      ), .i_rs3  (i_rs3_addr   ),
    .i_rd    (i_div_pkg.rd_addr), .i_vld  (div_valid                               ),
    .o_hit1  (rs1_div_hit      ), .o_hit2 (rs2_div_hit     ), .o_hit3 (rs3_div_hit )
);

fpu_forwarding_cell u_check_sqrt (
    .i_rs1   (i_rs1_addr       ), .i_rs2  (i_rs2_addr       ), .i_rs3  (i_rs3_addr    ),
    .i_rd    (i_sqrt_pkg.rd_addr), .i_vld  (sqrt_valid                                ),
    .o_hit1  (rs1_sqrt_hit      ), .o_hit2 (rs2_sqrt_hit     ), .o_hit3 (rs3_sqrt_hit )
);

fpu_forwarding_cell u_check_fma (
    .i_rs1   (i_rs1_addr      ), .i_rs2  (i_rs2_addr      ), .i_rs3  (i_rs3_addr   ),
    .i_rd    (i_fma_pkg.rd_addr), .i_vld  (fma_valid                               ),
    .o_hit1  (rs1_fma_hit      ), .o_hit2 (rs2_fma_hit     ), .o_hit3 (rs3_fma_hit )
);

fpu_forwarding_cell u_check_logic (
    .i_rs1   (i_rs1_addr        ), .i_rs2  (i_rs2_addr        ), .i_rs3  (i_rs3_addr     ),
    .i_rd    (i_logic_pkg.rd_addr), .i_vld  (logic_valid                                 ),
    .o_hit1  (rs1_logic_hit      ), .o_hit2 (rs2_logic_hit     ), .o_hit3 (rs3_logic_hit )
);

always_comb begin : rs1_forwarding
    if      (rs1_ext_wb_hit  ) o_rs1_forwarded = i_ext_wb_pkg.rd_data   ;
    else if (rs1_addsub_hit  ) o_rs1_forwarded = i_addsub_pkg.rd_data   ;
    else if (rs1_mul_hit     ) o_rs1_forwarded = i_mul_pkg.rd_data      ;
    else if (rs1_div_hit     ) o_rs1_forwarded = i_div_pkg.rd_data      ;
    else if (rs1_sqrt_hit    ) o_rs1_forwarded = i_sqrt_pkg.rd_data     ;
    else if (rs1_fma_hit     ) o_rs1_forwarded = i_fma_pkg.rd_data      ;
    else if (rs1_logic_hit   ) o_rs1_forwarded = i_logic_pkg.rd_data    ;
    else                       o_rs1_forwarded = i_rs1_data             ;
end

always_comb begin : rs2_forwarding
    if      (rs2_ext_wb_hit  ) o_rs2_forwarded = i_ext_wb_pkg.rd_data   ;
    else if (rs2_addsub_hit  ) o_rs2_forwarded = i_addsub_pkg.rd_data   ;
    else if (rs2_mul_hit     ) o_rs2_forwarded = i_mul_pkg.rd_data      ;
    else if (rs2_div_hit     ) o_rs2_forwarded = i_div_pkg.rd_data      ;
    else if (rs2_sqrt_hit    ) o_rs2_forwarded = i_sqrt_pkg.rd_data     ;
    else if (rs2_fma_hit     ) o_rs2_forwarded = i_fma_pkg.rd_data      ;
    else if (rs2_logic_hit   ) o_rs2_forwarded = i_logic_pkg.rd_data    ;
    else                       o_rs2_forwarded = i_rs2_data             ;
end

always_comb begin : rs3_forwarding
    if      (rs3_ext_wb_hit  ) o_rs3_forwarded = i_ext_wb_pkg.rd_data   ;
    else if (rs3_addsub_hit  ) o_rs3_forwarded = i_addsub_pkg.rd_data   ;
    else if (rs3_mul_hit     ) o_rs3_forwarded = i_mul_pkg.rd_data      ;
    else if (rs3_div_hit     ) o_rs3_forwarded = i_div_pkg.rd_data      ;
    else if (rs3_sqrt_hit    ) o_rs3_forwarded = i_sqrt_pkg.rd_data     ;
    else if (rs3_fma_hit     ) o_rs3_forwarded = i_fma_pkg.rd_data      ;
    else if (rs3_logic_hit   ) o_rs3_forwarded = i_logic_pkg.rd_data    ;
    else                       o_rs3_forwarded = i_rs3_data             ;
end

endmodule
