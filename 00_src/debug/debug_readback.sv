/*
 * Filename    : debug_readback.sv
 * Module Name : debug_readback
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Read data of the Debug Module registers, selected by the DMI address.
 */

import debug_pkg::*;

module debug_readback #(
    parameter logic [31:0] NEXT_DM_ADDR       = 32'h0000_0000 ,
    parameter logic        HAS_RESET_HALT_REQ = 1'b0
)(

    input  logic [6:0]        i_addr                   ,

    input  logic              i_dmactive               ,
    input  logic              i_hartreset              ,
    input  logic              i_ndmreset               ,
    input  logic [19:0]       i_hartsel                ,
    input  logic              i_hart_exists            ,

    input  logic              i_hart_halted            ,
    input  logic              i_hart_running           ,
    input  logic              i_hart_unavailable       ,
    input  logic              i_hart_resumeack         ,
    input  logic              i_havereset              ,
    input  logic              i_ndmreset_pending       ,

    input  logic              i_cmd_busy               ,
    input  debug_cmderr_e     i_cmderr                 ,
    input  abstractauto_t     i_abstractauto           ,

    input  debug_data_t       i_data                   ,
    input  debug_progbuf_t    i_progbuf                ,

    input  logic [31:0]       i_sba_dmi_rdata          ,

    output logic [31:0]       o_read_data
);

dmcontrol_t  dmcontrol_read  ;
dmstatus_t   dmstatus_read   ;
hartinfo_t   hartinfo_read   ;
abstractcs_t abstractcs_read ;

always_comb begin : dmcontrol_readback_logic
    dmcontrol_read           = '0               ;
    dmcontrol_read.hartreset = i_hartreset      ;
    dmcontrol_read.hartsello = i_hartsel[9:0]   ;
    dmcontrol_read.hartselhi = i_hartsel[19:10] ;
    dmcontrol_read.ndmreset  = i_ndmreset       ;
    dmcontrol_read.dmactive  = i_dmactive       ;
end

always_comb begin : dmstatus_readback_logic
    dmstatus_read                 = '0                                       ;
    dmstatus_read.ndmresetpending = (i_ndmreset) | (i_ndmreset_pending)      ;
    dmstatus_read.impebreak       = 1'b1                                     ;
    dmstatus_read.allhavereset    = i_havereset                              ;
    dmstatus_read.anyhavereset    = i_havereset                              ;
    dmstatus_read.allresumeack    = i_hart_resumeack                         ;
    dmstatus_read.anyresumeack    = i_hart_resumeack                         ;
    dmstatus_read.allunavail      = i_hart_unavailable                       ;
    dmstatus_read.anyunavail      = i_hart_unavailable                       ;
    dmstatus_read.allrunning      = (i_hart_running) & (~i_hart_unavailable) ;
    dmstatus_read.anyrunning      = (i_hart_running) & (~i_hart_unavailable) ;
    dmstatus_read.allhalted       = (i_hart_halted ) & (~i_hart_unavailable) ;
    dmstatus_read.anyhalted       = (i_hart_halted ) & (~i_hart_unavailable) ;
    dmstatus_read.authenticated   = 1'b1                                     ;

    dmstatus_read.hasresethaltreq = HAS_RESET_HALT_REQ   ;
    dmstatus_read.version         = DEBUG_DM_VERSION_1_0 ;
    if (!i_hart_exists) dmstatus_read[19:8] = 12'h0C0 ;
end

always_comb begin : hartinfo_readback_logic
    hartinfo_read          = '0                  ;
    hartinfo_read.nscratch = DEBUG_HART_NSCRATCH ;

    hartinfo_read.dataaccess = 1'b0    ;
    hartinfo_read.datasize   = 4'h0    ;
    hartinfo_read.dataaddr   = 12'h000 ;
end

always_comb begin : abstractcs_readback_logic
    abstractcs_read             = '0                     ;
    abstractcs_read.progbufsize = 5'(DEBUG_PROGBUF_SIZE) ;
    abstractcs_read.busy        = i_cmd_busy             ;
    abstractcs_read.cmderr      = i_cmderr               ;
    abstractcs_read.datacount   = 4'(DEBUG_DATA_COUNT)   ;
end

always_comb begin : dmi_read_mux
    o_read_data = 32'h0000_0000 ;

    if (i_addr == DMI_ADDR_DMCONTROL) begin
        o_read_data = dmcontrol_read ;
    end
    else if (i_dmactive) begin
        case (i_addr)
            DMI_ADDR_DATA0        : o_read_data = i_data[0]                ;
            DMI_ADDR_DATA1        : o_read_data = i_data[1]                ;
            DMI_ADDR_DMSTATUS     : o_read_data = dmstatus_read            ;
            DMI_ADDR_HARTINFO     : o_read_data = hartinfo_read            ;
            DMI_ADDR_HALTSUM1     : o_read_data = {31'h0, i_hart_halted}   ;
            DMI_ADDR_ABSTRACTCS   : o_read_data = abstractcs_read          ;
            DMI_ADDR_COMMAND      : o_read_data = 32'h0000_0000            ;
            DMI_ADDR_ABSTRACTAUTO : o_read_data = i_abstractauto           ;
            DMI_ADDR_NEXTDM       : o_read_data = NEXT_DM_ADDR             ;
            DMI_ADDR_PROGBUF0     : o_read_data = i_progbuf[0]             ;
            DMI_ADDR_PROGBUF1     : o_read_data = i_progbuf[1]             ;
            DMI_ADDR_PROGBUF2     : o_read_data = i_progbuf[2]             ;
            DMI_ADDR_PROGBUF3     : o_read_data = i_progbuf[3]             ;
            DMI_ADDR_PROGBUF4     : o_read_data = i_progbuf[4]             ;
            DMI_ADDR_PROGBUF5     : o_read_data = i_progbuf[5]             ;
            DMI_ADDR_PROGBUF6     : o_read_data = i_progbuf[6]             ;
            DMI_ADDR_PROGBUF7     : o_read_data = i_progbuf[7]             ;
            DMI_ADDR_SBCS         : o_read_data = i_sba_dmi_rdata          ;
            DMI_ADDR_SBADDRESS0   : o_read_data = i_sba_dmi_rdata          ;
            DMI_ADDR_SBDATA0      : o_read_data = i_sba_dmi_rdata          ;
            DMI_ADDR_HALTSUM0     : o_read_data = {31'h0, i_hart_halted}   ;
            default               : o_read_data = 32'h0000_0000            ;
        endcase
    end
end

endmodule
