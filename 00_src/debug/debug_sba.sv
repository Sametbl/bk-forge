/*
 * Filename    : debug_sba.sv
 * Module Name : debug_sba
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : RISC-V External Debug 1.0 System Bus Access engine.
 */

import debug_pkg::*;

module debug_sba (

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic         i_dmactive          ,
    input  logic         i_soc_rstn          ,

    input  dmi_req_t     i_dmi_req           ,
    input  logic         i_dmi_req_valid     ,
    output logic [31:0]  o_dmi_rdata         ,

    output logic [31:0]  o_bus_addr          ,
    output logic [31:0]  o_bus_wdata         ,
    output logic [3:0]   o_bus_bmsk          ,
    output logic         o_bus_wren          ,
    output logic         o_bus_valid         ,
    input  logic         i_bus_ready         ,
    input  logic [31:0]  i_bus_rdata         ,
    input  logic         i_bus_rsp_valid     ,
    output logic         o_bus_rsp_ready     ,
    input  logic         i_bus_rsp_error
);

typedef enum logic [1:0] {
    SBA_IDLE     ,
    SBA_REQUEST  ,
    SBA_RESPONSE
} sba_state_e ;

sba_state_e curr_state  ;
sba_state_e next_state  ;
logic       IDLE_st     ;
logic       REQUEST_st  ;
logic       RESPONSE_st ;
logic       access_start ;

assign IDLE_st     = (curr_state == SBA_IDLE    ) ;
assign REQUEST_st  = (curr_state == SBA_REQUEST ) ;
assign RESPONSE_st = (curr_state == SBA_RESPONSE) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_state_register
    if      (!i_rstn    ) curr_state <= SBA_IDLE   ;
    else if (!i_dmactive) curr_state <= SBA_IDLE   ;
    else if (!i_soc_rstn) curr_state <= SBA_IDLE   ;
    else                  curr_state <= next_state ;
end

always_comb begin : system_bus_next_state_logic
    case (curr_state)
        SBA_IDLE     : if      (access_start   ) next_state = SBA_REQUEST  ;
                       else                      next_state = SBA_IDLE     ;

        SBA_REQUEST  : if      (i_bus_ready    ) next_state = SBA_RESPONSE ;
                       else                      next_state = SBA_REQUEST  ;

        SBA_RESPONSE : if      (i_bus_rsp_valid) next_state = SBA_IDLE     ;
                       else                      next_state = SBA_RESPONSE ;

        default      :                           next_state = SBA_IDLE     ;
    endcase
end

logic           sbreadonaddr_q    ;
logic [2:0]     sbaccess_q        ;
logic           sbautoincrement_q ;
logic           sbreadondata_q    ;
logic           sbbusyerror_q     ;
debug_sberror_e sberror_q         ;
logic [31:0]    sbaddress0_q      ;
logic [31:0]    sbdata0_q         ;
logic [31:0]    access_addr_q     ;
logic [31:0]    access_data_q     ;
logic [2:0]     access_size_q     ;
logic           access_write_q    ;
logic           dmi_read          ;
logic           dmi_write         ;
logic           sbcs_write        ;
logic           sbaddress_write   ;
logic           sbdata_read       ;
logic           sbdata_write      ;
logic           sbdata_access     ;
logic           dmi_busy_access   ;
logic           sbcs_update       ;

assign dmi_read        = (i_dmi_req_valid) & (i_dmi_req.op == DMI_OP_READ )     ;
assign dmi_write       = (i_dmi_req_valid) & (i_dmi_req.op == DMI_OP_WRITE)     ;
assign sbcs_write      = (dmi_write) & (i_dmi_req.addr == DMI_ADDR_SBCS      )  ;
assign sbaddress_write = (dmi_write) & (i_dmi_req.addr == DMI_ADDR_SBADDRESS0)  ;
assign sbdata_read     = (dmi_read ) & (i_dmi_req.addr == DMI_ADDR_SBDATA0    ) ;
assign sbdata_write    = (dmi_write) & (i_dmi_req.addr == DMI_ADDR_SBDATA0    ) ;
assign sbdata_access   = (sbdata_read) | (sbdata_write)                         ;
assign sbcs_update     = (sbcs_write) & (IDLE_st)                               ;
assign dmi_busy_access = (~IDLE_st) & ((sbaddress_write) | (sbdata_access))     ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sbread_on_address_register
    if      (!i_rstn    ) sbreadonaddr_q <= 1'b0               ;
    else if (!i_dmactive) sbreadonaddr_q <= 1'b0               ;
    else if (sbcs_update) sbreadonaddr_q <= i_dmi_req.data[20] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_access_size_register
    if      (!i_rstn    ) sbaccess_q <= 3'd2                  ;
    else if (!i_dmactive) sbaccess_q <= 3'd2                  ;
    else if (sbcs_update) sbaccess_q <= i_dmi_req.data[19:17] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_auto_increment_register
    if      (!i_rstn    ) sbautoincrement_q <= 1'b0               ;
    else if (!i_dmactive) sbautoincrement_q <= 1'b0               ;
    else if (sbcs_update) sbautoincrement_q <= i_dmi_req.data[16] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : sbread_on_data_register
    if      (!i_rstn    ) sbreadondata_q <= 1'b0               ;
    else if (!i_dmactive) sbreadondata_q <= 1'b0               ;
    else if (sbcs_update) sbreadondata_q <= i_dmi_req.data[15] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_busy_error_register
    if      (!i_rstn                        ) sbbusyerror_q <= 1'b0 ;
    else if (!i_dmactive                    ) sbbusyerror_q <= 1'b0 ;
    else if (dmi_busy_access                ) sbbusyerror_q <= 1'b1 ;
    else if (sbcs_write & i_dmi_req.data[22]) sbbusyerror_q <= 1'b0 ;
end

logic        trigger_read_on_addr ;
logic        trigger_read_on_data ;
logic        access_trigger       ;
logic        access_write         ;
logic [31:0] access_addr          ;
logic [31:0] access_data          ;
logic        access_size_valid    ;
logic        access_aligned       ;
logic        access_legal         ;
logic        access_refused       ;
logic        access_killed        ;
logic        access_bad_size      ;
logic        access_bad_alignment ;
logic        access_allowed       ;
logic        response_ok          ;
logic        response_error       ;

assign trigger_read_on_addr = (sbaddress_write) & (IDLE_st) & (sbreadonaddr_q)                               ;
assign trigger_read_on_data = (sbdata_read     ) & (IDLE_st) & (sbreadondata_q)                              ;
assign access_trigger       = (trigger_read_on_addr) | (trigger_read_on_data) | ((sbdata_write) & (IDLE_st)) ;
assign access_write         = (sbdata_write)                                                                 ;
assign access_addr          = (trigger_read_on_addr) ? i_dmi_req.data : sbaddress0_q                         ;
assign access_data          = i_dmi_req.data                                                                 ;
assign access_allowed       = (sberror_q == SBERROR_NONE) & (~sbbusyerror_q)                                 ;
assign response_ok          = (RESPONSE_st) & (i_bus_rsp_valid) & (~i_bus_rsp_error)                         ;
assign response_error       = (RESPONSE_st) & (i_bus_rsp_valid) & (i_bus_rsp_error)                          ;
assign access_size_valid    = (sbaccess_q == 3'd0) | (sbaccess_q == 3'd1) | (sbaccess_q == 3'd2)             ;

always_comb begin : access_alignment_logic
    case (sbaccess_q)
        3'd0    : access_aligned = 1'b1                 ;
        3'd1    : access_aligned = (~access_addr[0])    ;
        3'd2    : access_aligned = (~|access_addr[1:0]) ;
        default : access_aligned = 1'b0                 ;
    endcase
end

assign access_legal         = (access_trigger) & (access_allowed) & (access_size_valid) & (access_aligned)  ;
assign access_start         = (access_legal) & (i_soc_rstn)                                                 ;
assign access_refused       = (access_legal) & (~i_soc_rstn)                                                ;
assign access_killed        = (~IDLE_st) & (~i_soc_rstn)                                                    ;
assign access_bad_size      = (access_trigger) & (access_allowed) & (~access_size_valid)                    ;
assign access_bad_alignment = (access_trigger) & (access_allowed) & (access_size_valid) & (~access_aligned) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_error_register
    if      (!i_rstn                               ) sberror_q <= SBERROR_NONE      ;
    else if (!i_dmactive                           ) sberror_q <= SBERROR_NONE      ;
    else if (response_error                        ) sberror_q <= SBERROR_BAD_ADDR  ;
    else if (access_killed | access_refused        ) sberror_q <= SBERROR_OTHER     ;
    else if (access_bad_size                       ) sberror_q <= SBERROR_BAD_SIZE  ;
    else if (access_bad_alignment                  ) sberror_q <= SBERROR_ALIGNMENT ;
    else if (sbcs_write & (|i_dmi_req.data[14:12]) ) sberror_q <= debug_sberror_e'(sberror_q & ~i_dmi_req.data[14:12]) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_address_register
    if      (!i_rstn                        ) sbaddress0_q <= 32'h0000_0000  ;
    else if (!i_dmactive                    ) sbaddress0_q <= 32'h0000_0000  ;
    else if (sbaddress_write & IDLE_st      ) sbaddress0_q <= i_dmi_req.data ;
    else if (response_ok & sbautoincrement_q)
        case (sbaccess_q)
            3'd0    : sbaddress0_q <= sbaddress0_q + 32'd1 ;
            3'd1    : sbaddress0_q <= sbaddress0_q + 32'd2 ;
            default : sbaddress0_q <= sbaddress0_q + 32'd4 ;
        endcase
end

always_ff @(posedge i_clk, negedge i_rstn) begin : system_bus_data_register
    if      (!i_rstn                          ) sbdata0_q <= 32'h0000_0000  ;
    else if (!i_dmactive                      ) sbdata0_q <= 32'h0000_0000  ;
    else if (sbdata_write & IDLE_st           ) sbdata0_q <= i_dmi_req.data ;
    else if (response_ok & (~access_write_q)  ) begin
        case (access_size_q)
            3'd0: begin
                case (access_addr_q[1:0])
                    2'd0    : sbdata0_q <= {24'h000000, i_bus_rdata[7: 0]}  ;
                    2'd1    : sbdata0_q <= {24'h000000, i_bus_rdata[15: 8]} ;
                    2'd2    : sbdata0_q <= {24'h000000, i_bus_rdata[23:16]} ;
                    default : sbdata0_q <= {24'h000000, i_bus_rdata[31:24]} ;
                endcase
            end
            3'd1: begin
                if      (access_addr_q[1]) sbdata0_q <= {16'h0000, i_bus_rdata[31:16]} ;
                else                       sbdata0_q <= {16'h0000, i_bus_rdata[15: 0]} ;
            end
            default : sbdata0_q <= i_bus_rdata ;
        endcase
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : access_address_register
    if      (!i_rstn     ) access_addr_q <= 32'h0000_0000 ;
    else if (!i_dmactive ) access_addr_q <= 32'h0000_0000 ;
    else if (access_start) access_addr_q <= access_addr   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : access_data_register
    if      (!i_rstn     ) access_data_q <= 32'h0000_0000 ;
    else if (!i_dmactive ) access_data_q <= 32'h0000_0000 ;
    else if (access_start) access_data_q <= access_data   ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : access_size_register
    if      (!i_rstn     ) access_size_q <= 3'd2       ;
    else if (!i_dmactive ) access_size_q <= 3'd2       ;
    else if (access_start) access_size_q <= sbaccess_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : access_write_register
    if      (!i_rstn     ) access_write_q <= 1'b0         ;
    else if (!i_dmactive ) access_write_q <= 1'b0         ;
    else if (access_start) access_write_q <= access_write ;
end

always_comb begin : bus_write_lane_logic
    o_bus_bmsk  = 4'hF          ;
    o_bus_wdata = access_data_q ;

    case (access_size_q)
        3'd0: begin
            case (access_addr_q[1:0])
                2'd0: begin
                    o_bus_bmsk  = 4'b0001                          ;
                    o_bus_wdata = {24'h000000, access_data_q[7:0]} ;
                end
                2'd1: begin
                    o_bus_bmsk  = 4'b0010                               ;
                    o_bus_wdata = {16'h0000, access_data_q[7:0], 8'h00} ;
                end
                2'd2: begin
                    o_bus_bmsk  = 4'b0100                               ;
                    o_bus_wdata = {8'h00, access_data_q[7:0], 16'h0000} ;
                end
                default: begin
                    o_bus_bmsk  = 4'b1000                          ;
                    o_bus_wdata = {access_data_q[7:0], 24'h000000} ;
                end
            endcase
        end
        3'd1: begin
            if (access_addr_q[1]) begin
                o_bus_bmsk  = 4'b1100                         ;
                o_bus_wdata = {access_data_q[15:0], 16'h0000} ;
            end
            else begin
                o_bus_bmsk  = 4'b0011                         ;
                o_bus_wdata = {16'h0000, access_data_q[15:0]} ;
            end
        end
        default: begin
            o_bus_bmsk  = 4'hF          ;
            o_bus_wdata = access_data_q ;
        end
    endcase
end

debug_sbcs_t sbcs_read ;

always_comb begin : sbcs_readback_logic
    sbcs_read                 = '0                ;
    sbcs_read.sbversion       = 3'd1              ;
    sbcs_read.sbbusyerror     = sbbusyerror_q     ;
    sbcs_read.sbbusy          = (~IDLE_st)    ;
    sbcs_read.sbreadonaddr    = sbreadonaddr_q    ;
    sbcs_read.sbaccess        = sbaccess_q        ;
    sbcs_read.sbautoincrement = sbautoincrement_q ;
    sbcs_read.sbreadondata    = sbreadondata_q    ;
    sbcs_read.sberror         = sberror_q         ;
    sbcs_read.sbasize         = 7'd32             ;
    sbcs_read.sbaccess32      = 1'b1              ;
    sbcs_read.sbaccess16      = 1'b1              ;
    sbcs_read.sbaccess8       = 1'b1              ;
end

always_comb begin : dmi_readback_logic
    case (i_dmi_req.addr)
        DMI_ADDR_SBCS       : o_dmi_rdata = sbcs_read     ;
        DMI_ADDR_SBADDRESS0 : o_dmi_rdata = sbaddress0_q  ;
        DMI_ADDR_SBDATA0    : o_dmi_rdata = sbdata0_q     ;
        default             : o_dmi_rdata = 32'h0000_0000 ;
    endcase
end

assign o_bus_addr      = (access_addr_q   ) ;
assign o_bus_wren      = (access_write_q  ) ;
assign o_bus_valid     = (REQUEST_st) & (i_soc_rstn) ;
assign o_bus_rsp_ready = (RESPONSE_st )     ;

`ifdef SIM
    a_request_stable: assert property (@(posedge i_clk) disable iff (!i_rstn)
        o_bus_valid & (~i_bus_ready) |=> $stable({o_bus_addr, o_bus_wdata ,
                                                   o_bus_bmsk, o_bus_wren}))
      else $error("debug_sba: bus request changed while backpressured");

    a_response_only_when_busy: assert property (@(posedge i_clk) disable iff (!i_rstn)
        i_bus_rsp_valid |-> RESPONSE_st)
      else $error("debug_sba: bus response arrived without an outstanding request");
`endif

endmodule
