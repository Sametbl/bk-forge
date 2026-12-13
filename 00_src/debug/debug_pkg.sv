/*
 * Filename    : debug_pkg.sv
 * Module Name : debug_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Shared RISC-V External Debug 1.0 types and register addresses.
 */

package debug_pkg;

localparam int unsigned DEBUG_DMI_ADDR_WIDTH      = 7       ;
localparam int unsigned DEBUG_DATA_COUNT          = 2       ;
localparam int unsigned DEBUG_PROGBUF_SIZE        = 8       ;

localparam logic [31:0] DEBUG_PROGBUF_BASE        = 32'h0000_0800                      ;
localparam logic [31:0] DEBUG_PROGBUF_WINDOW_LAST = DEBUG_PROGBUF_BASE + 32'h0000_0FFF ;
localparam logic [31:0] DEBUG_IMPLICIT_EBREAK     = 32'h0010_0073                      ;

localparam logic [3:0]  DEBUG_DM_VERSION_1_0      = 4'd3    ;
localparam logic [3:0]  DEBUG_DCSR_XDEBUGVER      = 4'd4    ;
localparam logic [11:0] DEBUG_CSR_DCSR            = 12'h7B0 ;
localparam logic [11:0] DEBUG_CSR_DPC             = 12'h7B1 ;
localparam logic [11:0] DEBUG_CSR_DSCRATCH0       = 12'h7B2 ;
localparam logic [11:0] DEBUG_CSR_DSCRATCH1       = 12'h7B3 ;
localparam logic [11:0] DEBUG_CSR_TSELECT         = 12'h7A0 ;
localparam logic [11:0] DEBUG_CSR_TDATA1          = 12'h7A1 ;
localparam logic [11:0] DEBUG_CSR_TDATA2          = 12'h7A2 ;
localparam logic [11:0] DEBUG_CSR_TINFO           = 12'h7A4 ;

localparam logic [3:0]  DEBUG_HART_NSCRATCH       = 4'd2    ;

typedef enum logic [1:0] {
    DMI_OP_NOP            = 2'b00 ,
    DMI_OP_READ           = 2'b01 ,
    DMI_OP_WRITE          = 2'b10 ,
    DMI_OP_RESERVED       = 2'b11
} dmi_op_e ;

typedef enum logic [1:0] {
    DMI_RSP_SUCCESS       = 2'b00 ,
    DMI_RSP_RESERVED      = 2'b01 ,
    DMI_RSP_FAILED        = 2'b10 ,
    DMI_RSP_BUSY          = 2'b11
} dmi_rsp_e ;

typedef struct packed {
    logic [DEBUG_DMI_ADDR_WIDTH -1:0] addr ;
    logic [31:0]                      data ;
    dmi_op_e                          op   ;
} dmi_req_t ;

typedef struct packed {
    logic [31:0] data ;
    dmi_rsp_e    resp ;
} dmi_rsp_t ;

typedef enum logic [DEBUG_DMI_ADDR_WIDTH -1:0] {
    DMI_ADDR_DATA0        = 7'h04 ,
    DMI_ADDR_DATA1        = 7'h05 ,
    DMI_ADDR_DMCONTROL    = 7'h10 ,
    DMI_ADDR_DMSTATUS     = 7'h11 ,
    DMI_ADDR_HARTINFO     = 7'h12 ,
    DMI_ADDR_HALTSUM1     = 7'h13 ,
    DMI_ADDR_HAWINDOWSEL  = 7'h14 ,
    DMI_ADDR_HAWINDOW     = 7'h15 ,
    DMI_ADDR_ABSTRACTCS   = 7'h16 ,
    DMI_ADDR_COMMAND      = 7'h17 ,
    DMI_ADDR_ABSTRACTAUTO = 7'h18 ,
    DMI_ADDR_CONFSTRPTR0  = 7'h19 ,
    DMI_ADDR_CONFSTRPTR1  = 7'h1A ,
    DMI_ADDR_CONFSTRPTR2  = 7'h1B ,
    DMI_ADDR_CONFSTRPTR3  = 7'h1C ,
    DMI_ADDR_NEXTDM       = 7'h1D ,
    DMI_ADDR_PROGBUF0     = 7'h20 ,
    DMI_ADDR_PROGBUF1     = 7'h21 ,
    DMI_ADDR_PROGBUF2     = 7'h22 ,
    DMI_ADDR_PROGBUF3     = 7'h23 ,
    DMI_ADDR_PROGBUF4     = 7'h24 ,
    DMI_ADDR_PROGBUF5     = 7'h25 ,
    DMI_ADDR_PROGBUF6     = 7'h26 ,
    DMI_ADDR_PROGBUF7     = 7'h27 ,
    DMI_ADDR_AUTHDATA     = 7'h30 ,
    DMI_ADDR_DMCS2        = 7'h32 ,
    DMI_ADDR_HALTSUM2     = 7'h34 ,
    DMI_ADDR_HALTSUM3     = 7'h35 ,
    DMI_ADDR_SBADDRESS3   = 7'h37 ,
    DMI_ADDR_SBCS         = 7'h38 ,
    DMI_ADDR_SBADDRESS0   = 7'h39 ,
    DMI_ADDR_SBADDRESS1   = 7'h3A ,
    DMI_ADDR_SBADDRESS2   = 7'h3B ,
    DMI_ADDR_SBDATA0      = 7'h3C ,
    DMI_ADDR_SBDATA1      = 7'h3D ,
    DMI_ADDR_SBDATA2      = 7'h3E ,
    DMI_ADDR_SBDATA3      = 7'h3F ,
    DMI_ADDR_HALTSUM0     = 7'h40
} dmi_addr_e ;

typedef enum logic [2:0] {
    CMDERR_NONE           = 3'd0  ,
    CMDERR_BUSY           = 3'd1  ,
    CMDERR_NOT_SUPPORTED  = 3'd2  ,
    CMDERR_EXCEPTION      = 3'd3  ,
    CMDERR_HALT_RESUME    = 3'd4  ,
    CMDERR_BUS            = 3'd5  ,
    CMDERR_RESERVED       = 3'd6  ,
    CMDERR_OTHER          = 3'd7
} debug_cmderr_e ;

typedef enum logic [2:0] {
    SBERROR_NONE          = 3'd0  ,
    SBERROR_TIMEOUT       = 3'd1  ,
    SBERROR_BAD_ADDR      = 3'd2  ,
    SBERROR_ALIGNMENT     = 3'd3  ,
    SBERROR_BAD_SIZE      = 3'd4  ,
    SBERROR_OTHER         = 3'd7
} debug_sberror_e ;

typedef struct packed {
    logic [2:0]     sbversion       ;
    logic [5:0]     zero2           ;
    logic           sbbusyerror     ;
    logic           sbbusy          ;
    logic           sbreadonaddr    ;
    logic [2:0]     sbaccess        ;
    logic           sbautoincrement ;
    logic           sbreadondata    ;
    debug_sberror_e sberror         ;
    logic [6:0]     sbasize         ;
    logic           sbaccess128     ;
    logic           sbaccess64      ;
    logic           sbaccess32      ;
    logic           sbaccess16      ;
    logic           sbaccess8       ;
} debug_sbcs_t ;

typedef struct packed {
    logic       haltreq         ;
    logic       resumereq       ;
    logic       hartreset       ;
    logic       ackhavereset    ;
    logic       ackunavail      ;
    logic       hasel           ;
    logic [9:0] hartsello       ;
    logic [9:0] hartselhi       ;
    logic       setkeepalive    ;
    logic       clrkeepalive    ;
    logic       setresethaltreq ;
    logic       clrresethaltreq ;
    logic       ndmreset        ;
    logic       dmactive        ;
} dmcontrol_t ;

typedef struct packed {
    logic [6:0] zero3           ;
    logic       ndmresetpending ;
    logic       stickyunavail   ;
    logic       impebreak       ;
    logic [1:0] zero2           ;
    logic       allhavereset    ;
    logic       anyhavereset    ;
    logic       allresumeack    ;
    logic       anyresumeack    ;
    logic       allnonexistent  ;
    logic       anynonexistent  ;
    logic       allunavail      ;
    logic       anyunavail      ;
    logic       allrunning      ;
    logic       anyrunning      ;
    logic       allhalted       ;
    logic       anyhalted       ;
    logic       authenticated   ;
    logic       authbusy        ;
    logic       hasresethaltreq ;
    logic       confstrptrvalid ;
    logic [3:0] version         ;
} dmstatus_t ;

typedef struct packed {
    logic [7:0]  zero2      ;
    logic [3:0]  nscratch   ;
    logic [2:0]  zero1      ;
    logic        dataaccess ;
    logic [3:0]  datasize   ;
    logic [11:0] dataaddr   ;
} hartinfo_t ;

typedef struct packed {
    logic [2:0]    zero3       ;
    logic [4:0]    progbufsize ;
    logic [10:0]   zero2       ;
    logic          busy        ;
    logic          relaxedpriv ;
    debug_cmderr_e cmderr      ;
    logic [3:0]    zero1       ;
    logic [3:0]    datacount   ;
} abstractcs_t ;

typedef struct packed {
    logic [7:0]  cmdtype ;
    logic [23:0] control ;
} debug_command_t ;

typedef struct packed {
    logic [7:0]  cmdtype          ;
    logic        zero1            ;
    logic [2:0]  aarsize          ;
    logic        aarpostincrement ;
    logic        postexec         ;
    logic        transfer         ;
    logic        write            ;
    logic [15:0] regno            ;
} access_register_command_t ;

typedef struct packed {
    logic [15:0] autoexecprogbuf ;
    logic [3:0]  zero1           ;
    logic [11:0] autoexecdata    ;
} abstractauto_t ;

typedef logic [DEBUG_DATA_COUNT -1:0][31:0]   debug_data_t    ;
typedef logic [DEBUG_PROGBUF_SIZE -1:0][31:0] debug_progbuf_t ;

endpackage
