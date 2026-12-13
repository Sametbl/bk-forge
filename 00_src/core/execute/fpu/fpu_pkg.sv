/*
 * Filename    : fpu_pkg.sv
 * Module Name : fpu_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Shared constants of the RV32F single precision and RV32D double.
 */

package fpu_pkg;

localparam int          F32_W             = 32                      ;
localparam int          F32_EXP_W         = 8                       ;
localparam int          F32_FRAC_W        = 23                      ;
localparam int          F32_MANT_W        = 24                      ;

localparam int          F32_BIAS          = 127                     ;
localparam int          F32_EXP_MAX       = 127                     ;
localparam int          F32_EXP_MIN       = -126                    ;

localparam logic [31:0] F32_POS_ZERO      = 32'h0000_0000           ;
localparam logic [31:0] F32_NEG_ZERO      = 32'h8000_0000           ;
localparam logic [31:0] F32_POS_INF       = 32'h7F80_0000           ;
localparam logic [31:0] F32_NEG_INF       = 32'hFF80_0000           ;
localparam logic [31:0] F32_POS_MAX       = 32'h7F7F_FFFF           ;
localparam logic [31:0] F32_NEG_MAX       = 32'hFF7F_FFFF           ;
localparam logic [31:0] F32_CANON_NAN     = 32'h7FC0_0000           ;

localparam int          F64_W             = 64                      ;
localparam int          F64_EXP_W         = 11                      ;
localparam int          F64_FRAC_W        = 52                      ;
localparam int          F64_MANT_W        = 53                      ;

localparam int          F64_BIAS          = 1023                    ;
localparam int          F64_EXP_MAX       = 1023                    ;
localparam int          F64_EXP_MIN       = -1022                   ;

localparam logic [63:0] F64_POS_ZERO      = 64'h0000_0000_0000_0000 ;
localparam logic [63:0] F64_NEG_ZERO      = 64'h8000_0000_0000_0000 ;
localparam logic [63:0] F64_POS_INF       = 64'h7FF0_0000_0000_0000 ;
localparam logic [63:0] F64_NEG_INF       = 64'hFFF0_0000_0000_0000 ;
localparam logic [63:0] F64_POS_MAX       = 64'h7FEF_FFFF_FFFF_FFFF ;
localparam logic [63:0] F64_NEG_MAX       = 64'hFFEF_FFFF_FFFF_FFFF ;
localparam logic [63:0] F64_CANON_NAN     = 64'h7FF8_0000_0000_0000 ;

localparam logic [2:0]  FRM_RNE           = 3'b000                  ;
localparam logic [2:0]  FRM_RTZ           = 3'b001                  ;
localparam logic [2:0]  FRM_RDN           = 3'b010                  ;
localparam logic [2:0]  FRM_RUP           = 3'b011                  ;
localparam logic [2:0]  FRM_RMM           = 3'b100                  ;
localparam logic [2:0]  FRM_DYN           = 3'b111                  ;

localparam int          FFLAG_W           = 5                       ;
localparam int          FFLAG_NX          = 0                       ;
localparam int          FFLAG_UF          = 1                       ;
localparam int          FFLAG_OF          = 2                       ;
localparam int          FFLAG_DZ          = 3                       ;
localparam int          FFLAG_NV          = 4                       ;

localparam logic [1:0]  SGNJ_J            = 2'b00                   ;
localparam logic [1:0]  SGNJ_N            = 2'b01                   ;
localparam logic [1:0]  SGNJ_X            = 2'b10                   ;

localparam logic [2:0]  CMP_LE            = 3'b000                  ;
localparam logic [2:0]  CMP_LT            = 3'b001                  ;
localparam logic [2:0]  CMP_EQ            = 3'b010                  ;
localparam logic [2:0]  CMP_MIN           = 3'b100                  ;
localparam logic [2:0]  CMP_MAX           = 3'b101                  ;

localparam int          FCLASS_NEG_INF    = 0                       ;
localparam int          FCLASS_NEG_NORMAL = 1                       ;
localparam int          FCLASS_NEG_SUBNRM = 2                       ;
localparam int          FCLASS_NEG_ZERO   = 3                       ;
localparam int          FCLASS_POS_ZERO   = 4                       ;
localparam int          FCLASS_POS_SUBNRM = 5                       ;
localparam int          FCLASS_POS_NORMAL = 6                       ;
localparam int          FCLASS_POS_INF    = 7                       ;
localparam int          FCLASS_SNAN       = 8                       ;
localparam int          FCLASS_QNAN       = 9                       ;

localparam logic [1:0]  FMA_MADD          = 2'b00                   ;
localparam logic [1:0]  FMA_MSUB          = 2'b01                   ;
localparam logic [1:0]  FMA_NMSUB         = 2'b10                   ;
localparam logic [1:0]  FMA_NMADD         = 2'b11                   ;

endpackage : fpu_pkg
