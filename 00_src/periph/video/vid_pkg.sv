/*
 * Filename    : vid_pkg.sv
 * Module Name : vid_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Codes shared by the video transport blocks.
 */

package vid_pkg;

typedef enum logic [3:0] {
    C_GOOD    = 4'd0 ,
    C_CRC     = 4'd1 ,
    C_HDR     = 4'd2 ,
    C_LEN     = 4'd3 ,
    C_STALE   = 4'd4 ,
    C_ID      = 4'd5 ,
    C_TIMEOUT = 4'd6 ,
    C_FPGA    = 4'd7 ,
    C_ABORTED = 4'd8
} cause_t ;

typedef enum logic [1:0] {
    K_REQ = 2'd0 ,
    K_HDR = 2'd1 ,
    K_PAY = 2'd2 ,
    K_ABT = 2'd3
} kind_t ;

endpackage
