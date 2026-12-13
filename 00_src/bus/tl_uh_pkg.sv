/*
 * Filename    : tl_uh_pkg.sv
 * Module Name : tl_uh_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Type and constant package of the TileLink TL-UH subsystem.
 */

`include "global_defines.svh"

package tl_uh_pkg;

localparam int TL_DATA_W    = `TL_DATA_WIDTH   ;
localparam int TL_ADDR_W    = `TL_ADDR_WIDTH   ;
localparam int TL_SOURCE_W  = `TL_SOURCE_WIDTH ;
localparam int TL_SINK_W    = `TL_SINK_WIDTH   ;
localparam int TL_SIZE_W    = `TL_SIZE_WIDTH   ;
localparam int TL_MASK_W    = `TL_MASK_WIDTH   ;
localparam int TL_BEAT_B    = `TL_BEAT_BYTES   ;
localparam int TL_BEAT_LSB  = `TL_BEAT_LSB     ;
localparam int TL_MAX_SIZE  = `TL_MAX_SIZE     ;
localparam int TL_MAX_BEATS = `TL_MAX_BEATS    ;

localparam int TL_ENC_SIZE = (1 << TL_SIZE_W) - 1;

localparam int TL_BCNT_W   = (TL_ENC_SIZE > TL_BEAT_LSB) ? (TL_ENC_SIZE - TL_BEAT_LSB) : 1 ;
localparam int TL_BNUM_W   = TL_BCNT_W + 1                                                 ;

localparam int TL_ENC_BEATS = (1 << TL_BCNT_W);

localparam logic [TL_SIZE_W -1:0] TL_BEAT_SIZE = TL_SIZE_W'(TL_BEAT_LSB);

localparam logic [2:0] TL_PUT_FULL_DATA = 3'd0;
localparam logic [2:0] TL_PUT_PART_DATA = 3'd1;
localparam logic [2:0] TL_ARITHMETIC    = 3'd2;
localparam logic [2:0] TL_LOGICAL       = 3'd3;
localparam logic [2:0] TL_GET           = 3'd4;
localparam logic [2:0] TL_INTENT        = 3'd5;
localparam logic [2:0] TL_ACQUIRE_BLOCK = 3'd6;
localparam logic [2:0] TL_ACQUIRE_PERM  = 3'd7;

localparam logic [2:0] TL_ACCESS_ACK      = 3'd0;
localparam logic [2:0] TL_ACCESS_ACK_DATA = 3'd1;
localparam logic [2:0] TL_HINT_ACK        = 3'd2;
localparam logic [2:0] TL_GRANT           = 3'd4;
localparam logic [2:0] TL_GRANT_DATA      = 3'd5;
localparam logic [2:0] TL_RELEASE_ACK     = 3'd6;

localparam logic [2:0] TL_ARITH_MIN       = 3'd0;
localparam logic [2:0] TL_ARITH_MAX       = 3'd1;
localparam logic [2:0] TL_ARITH_MINU      = 3'd2;
localparam logic [2:0] TL_ARITH_MAXU      = 3'd3;
localparam logic [2:0] TL_ARITH_ADD       = 3'd4;

localparam logic [2:0] TL_LOGIC_XOR       = 3'd0;
localparam logic [2:0] TL_LOGIC_OR        = 3'd1;
localparam logic [2:0] TL_LOGIC_AND       = 3'd2;
localparam logic [2:0] TL_LOGIC_SWAP      = 3'd3;

localparam logic [2:0] TL_HINT_PREFETCH_READ  = 3'd0;
localparam logic [2:0] TL_HINT_PREFETCH_WRITE = 3'd1;

localparam logic [1:0] TL_D_PARAM_ZERO = 2'd0;

typedef struct packed {
    logic [2:0]              opcode  ;
    logic [2:0]              param   ;
    logic [TL_SIZE_W -1:0]   size    ;
    logic [TL_SOURCE_W -1:0] source  ;
    logic [TL_ADDR_W -1:0]   address ;
    logic [TL_MASK_W -1:0]   mask    ;
    logic [TL_DATA_W -1:0]   data    ;
    logic                    corrupt ;
} tl_a_chan_t ;

typedef struct packed {
    logic [2:0]              opcode  ;
    logic [1:0]              param   ;
    logic [TL_SIZE_W -1:0]   size    ;
    logic [TL_SOURCE_W -1:0] source  ;
    logic [TL_SINK_W -1:0]   sink    ;
    logic                    denied  ;
    logic [TL_DATA_W -1:0]   data    ;
    logic                    corrupt ;
} tl_d_chan_t ;

function automatic logic [TL_MASK_W -1:0] tl_full_mask (input logic [TL_ADDR_W -1:0] address,
                                                       input logic [TL_SIZE_W -1:0] size   );
    logic [TL_MASK_W -1:0] lane_group   ;
    logic [TL_MASK_W -1:0] byte_in_beat ;
    logic [TL_MASK_W -1:0] lane_offset  ;

    byte_in_beat = TL_MASK_W'(address & TL_ADDR_W'(TL_BEAT_B - 1))            ;
    lane_group   = (TL_MASK_W'(1) << (TL_MASK_W'(1) << size)) - TL_MASK_W'(1) ;
    lane_offset  = byte_in_beat & ~((TL_MASK_W'(1) << size) - TL_MASK_W'(1))  ;
    if      (size >= TL_BEAT_SIZE) tl_full_mask = {TL_MASK_W{1'b1}}         ;
    else                           tl_full_mask = lane_group << lane_offset ;
endfunction

function automatic logic tl_addr_aligned (input logic [TL_ADDR_W -1:0] address,
                                          input logic [TL_SIZE_W -1:0] size   );
    logic [TL_ADDR_W -1:0] align_mask ;
    align_mask      = (TL_ADDR_W'(1) << size) - TL_ADDR_W'(1)       ;
    tl_addr_aligned = ((address & align_mask) == {TL_ADDR_W{1'b0}}) ;
endfunction

function automatic logic tl_a_param_legal (input logic [2:0] opcode,
                                           input logic [2:0] param );
    case (opcode)
        TL_ARITHMETIC : tl_a_param_legal = (param <= TL_ARITH_ADD           ) ;
        TL_LOGICAL    : tl_a_param_legal = (param <= TL_LOGIC_SWAP          ) ;
        TL_INTENT     : tl_a_param_legal = (param <= TL_HINT_PREFETCH_WRITE ) ;
        default       : tl_a_param_legal = (param == 3'd0                   ) ;
    endcase
endfunction

function automatic logic tl_a_mask_legal (input logic [2:0]             opcode ,
                                          input logic [TL_MASK_W -1:0]  mask   ,
                                          input logic [TL_ADDR_W -1:0]  address,
                                          input logic [TL_SIZE_W -1:0]  size   );
    logic [TL_MASK_W -1:0] window ;
    window = tl_full_mask(address, size) ;
    if (opcode == TL_PUT_PART_DATA) tl_a_mask_legal = ((mask & ~window) == {TL_MASK_W{1'b0}}) ;
    else                            tl_a_mask_legal = (mask == window)                         ;
endfunction

`ifdef SIM

function automatic logic tl_a_has_data (input logic [2:0] opcode);
    tl_a_has_data = (opcode == TL_PUT_FULL_DATA) | (opcode == TL_PUT_PART_DATA) | (opcode == TL_ARITHMETIC   ) | (opcode == TL_LOGICAL      ) ;
endfunction

function automatic logic tl_d_has_data (input logic [2:0] opcode);
    tl_d_has_data = (opcode == TL_ACCESS_ACK_DATA) | (opcode == TL_GRANT_DATA) ;
endfunction

function automatic logic tl_a_opcode_legal (input logic [2:0] opcode);
    tl_a_opcode_legal = (opcode <= TL_INTENT) ;
endfunction

function automatic logic [2:0] tl_rsp_opcode (input logic [2:0] a_opcode);
    case (a_opcode)
        TL_PUT_FULL_DATA : tl_rsp_opcode = TL_ACCESS_ACK      ;
        TL_PUT_PART_DATA : tl_rsp_opcode = TL_ACCESS_ACK      ;
        TL_ARITHMETIC    : tl_rsp_opcode = TL_ACCESS_ACK_DATA ;
        TL_LOGICAL       : tl_rsp_opcode = TL_ACCESS_ACK_DATA ;
        TL_GET           : tl_rsp_opcode = TL_ACCESS_ACK_DATA ;
        TL_INTENT        : tl_rsp_opcode = TL_HINT_ACK        ;
        default          : tl_rsp_opcode = TL_ACCESS_ACK      ;
    endcase
endfunction

function automatic logic [TL_BNUM_W -1:0] tl_num_beats (input logic [TL_SIZE_W -1:0] size    ,
                                                       input logic                 has_data);
    if      (!has_data || (size <= TL_BEAT_SIZE)) tl_num_beats = TL_BNUM_W'(1)                            ;
    else                                          tl_num_beats = (TL_BNUM_W'(1) << (size - TL_BEAT_SIZE)) ;
endfunction

`endif

`ifdef SIM

localparam int                    TL_DBG_NAME_B          = 16                                                            ;
localparam int                    TL_DBG_NAME_W          = 8 * TL_DBG_NAME_B                                             ;

function automatic logic [TL_DBG_NAME_W -1:0] tl_dbg_a_opcode_name (input logic [2:0] opcode);
    case (opcode)
        TL_PUT_FULL_DATA : tl_dbg_a_opcode_name = "PutFullData     " ;
        TL_PUT_PART_DATA : tl_dbg_a_opcode_name = "PutPartialData  " ;
        TL_ARITHMETIC    : tl_dbg_a_opcode_name = "ArithmeticData  " ;
        TL_LOGICAL       : tl_dbg_a_opcode_name = "LogicalData     " ;
        TL_GET           : tl_dbg_a_opcode_name = "Get             " ;
        TL_INTENT        : tl_dbg_a_opcode_name = "Intent          " ;
        TL_ACQUIRE_BLOCK : tl_dbg_a_opcode_name = "AcquireBlock ILL" ;
        default          : tl_dbg_a_opcode_name = "AcquirePerm ILL " ;
    endcase
endfunction

function automatic logic [TL_DBG_NAME_W -1:0] tl_dbg_d_opcode_name (input logic [2:0] opcode);
    case (opcode)
        TL_ACCESS_ACK      : tl_dbg_d_opcode_name = "AccessAck       " ;
        TL_ACCESS_ACK_DATA : tl_dbg_d_opcode_name = "AccessAckData   " ;
        TL_HINT_ACK        : tl_dbg_d_opcode_name = "HintAck         " ;
        TL_GRANT           : tl_dbg_d_opcode_name = "Grant ILL       " ;
        TL_GRANT_DATA      : tl_dbg_d_opcode_name = "GrantData ILL   " ;
        TL_RELEASE_ACK     : tl_dbg_d_opcode_name = "ReleaseAck ILL  " ;
        default            : tl_dbg_d_opcode_name = "RESERVED        " ;
    endcase
endfunction

function automatic logic [TL_DBG_NAME_W -1:0] tl_dbg_a_param_name (input logic [2:0] opcode,
                                                                  input logic [2:0] param );
    case (opcode)
        TL_ARITHMETIC : case (param)
                            TL_ARITH_MIN  : tl_dbg_a_param_name = "MIN             " ;
                            TL_ARITH_MAX  : tl_dbg_a_param_name = "MAX             " ;
                            TL_ARITH_MINU : tl_dbg_a_param_name = "MINU            " ;
                            TL_ARITH_MAXU : tl_dbg_a_param_name = "MAXU            " ;
                            TL_ARITH_ADD  : tl_dbg_a_param_name = "ADD             " ;
                            default       : tl_dbg_a_param_name = "arith? ILL      " ;
                        endcase
        TL_LOGICAL    : case (param)
                            TL_LOGIC_XOR  : tl_dbg_a_param_name = "XOR             " ;
                            TL_LOGIC_OR   : tl_dbg_a_param_name = "OR              " ;
                            TL_LOGIC_AND  : tl_dbg_a_param_name = "AND             " ;
                            TL_LOGIC_SWAP : tl_dbg_a_param_name = "SWAP            " ;
                            default       : tl_dbg_a_param_name = "logic? ILL      " ;
                        endcase
        TL_INTENT     : case (param)
                            TL_HINT_PREFETCH_READ  : tl_dbg_a_param_name = "PrefetchRead    " ;
                            TL_HINT_PREFETCH_WRITE : tl_dbg_a_param_name = "PrefetchWrite   " ;
                            default                : tl_dbg_a_param_name = "hint? ILL       " ;
                        endcase
        default       : tl_dbg_a_param_name = (param == 3'd0) ? "-               "
                                                              : "must be 0 ILL   ";
    endcase
endfunction

function automatic logic [TL_DBG_NAME_W -1:0] tl_dbg_a_kind_name (input logic [2:0] opcode);
    case (opcode)
        TL_PUT_FULL_DATA : tl_dbg_a_kind_name = "WRITE           " ;
        TL_PUT_PART_DATA : tl_dbg_a_kind_name = "WRITE partial   " ;
        TL_ARITHMETIC    : tl_dbg_a_kind_name = "ATOMIC arith    " ;
        TL_LOGICAL       : tl_dbg_a_kind_name = "ATOMIC logic    " ;
        TL_GET           : tl_dbg_a_kind_name = "READ            " ;
        TL_INTENT        : tl_dbg_a_kind_name = "HINT            " ;
        default          : tl_dbg_a_kind_name = "ILLEGAL         " ;
    endcase
endfunction

function automatic logic [TL_DBG_NAME_W -1:0] tl_dbg_yes_no (input logic flag);
    tl_dbg_yes_no = (flag) ? "YES             " : "no              " ;
endfunction

`endif

endpackage : tl_uh_pkg
