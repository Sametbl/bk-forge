/*
 * Filename    : timer_pkg.sv
 * Module Name : timer_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Shared types and constants of the general purpose timer.
 */

`include "global_defines.svh"
package timer_pkg;

localparam int unsigned TIMER_MAX_CH = 4                ;
localparam int unsigned TIMER_INT_W  = `TIMER_INT_WIDTH ;
localparam int unsigned TIMER_FILT_W = 16               ;

typedef struct packed {
    logic [1:0] ccs   ;
    logic       ocpe  ;
    logic       ocfe  ;
    logic [2:0] ocm   ;
    logic       occe  ;
    logic [1:0] icpsc ;
    logic [3:0] icf   ;
    logic       cce   ;
    logic       ccp   ;
    logic       ccne  ;
    logic       ccnp  ;
    logic       ois   ;
    logic       oisn  ;
} timer_ch_cfg_t ;

typedef struct packed {

    logic       cen    ;
    logic       udis   ;
    logic       urs    ;
    logic       opm    ;
    logic       dir    ;
    logic [1:0] cms    ;
    logic       arpe   ;
    logic       dbgfrz ;
    logic       ccpe   ;

    logic [2:0] mms  ;
    logic       ti0s ;

    logic [2:0] sms  ;
    logic [2:0] ts   ;
    logic       msm  ;
    logic [3:0] etf  ;
    logic [1:0] etps ;
    logic       etp  ;
    logic       ece  ;

    logic [7:0] dtg  ;
    logic       ossi ;
    logic       ossr ;
    logic       bke  ;
    logic       bkp  ;
    logic       aoe  ;
    logic       moe  ;
    logic [3:0] bkf  ;
} timer_cfg_t ;

endpackage
