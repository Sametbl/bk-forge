/*
 * Filename    : debug_trigger.sv
 * Module Name : debug_trigger
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Two address-match triggers (Sdtrig mcontrol): instruction breakpoint or data watchpoint.
 */

module debug_trigger #(
    parameter bit LOADSTORE_TRIGGER = 1'b1
)(

    input  logic         i_clk               ,
    input  logic         i_rstn              ,

    input  logic [11:0]  i_csr_addr          ,
    input  logic         i_csr_wren          ,
    input  logic [31:0]  i_csr_wdata         ,
    output logic [31:0]  o_csr_rdata         ,

    input  logic [1:0]   i_current_privilege ,
    input  logic         i_fire_enable       ,
    input  logic         i_instr_issue       ,
    input  logic [31:0]  i_instr_pc          ,
    input  logic         i_access_accept     ,
    input  logic         i_access_load       ,
    input  logic         i_access_store      ,
    input  logic [31:0]  i_access_addr       ,

    output logic         o_exec_hit          ,
    output logic         o_access_hit        ,
    output logic         o_exec_armed
);

logic         tselect_q    ;
logic [1:0]   execute_q    ;
logic [1:0]   load_q       ;
logic [1:0]   store_q      ;
logic [1:0]   m_q          ;
logic [1:0]   s_q          ;
logic [1:0]   u_q          ;
logic [1:0]   napot_q      ;
logic [1:0]   timing_q     ;
logic [1:0]   hit_q        ;
logic [31:0]  address_q [2] ;
logic [1:0]   exec_hit_vec   ;
logic [1:0]   access_hit_vec ;
logic         tselect_write  ;
logic         tdata1_write   ;
logic         tdata2_write   ;
logic [1:0]   tdata1_select  ;
logic [1:0]   tdata2_select  ;

assign tselect_write = (i_csr_wren) & (i_csr_addr == debug_pkg::DEBUG_CSR_TSELECT) ;
assign tdata1_write  = (i_csr_wren) & (i_csr_addr == debug_pkg::DEBUG_CSR_TDATA1 ) ;
assign tdata2_write  = (i_csr_wren) & (i_csr_addr == debug_pkg::DEBUG_CSR_TDATA2 ) ;
assign tdata1_select = {(tdata1_write) & (tselect_q), (tdata1_write) & (~tselect_q)} ;
assign tdata2_select = {(tdata2_write) & (tselect_q), (tdata2_write) & (~tselect_q)} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : tselect_register
    if      (!i_rstn                                         ) tselect_q <= 1'b0           ;
    else if ((tselect_write) & (i_csr_wdata[31:1] == 31'h0)  ) tselect_q <= i_csr_wdata[0] ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : trigger_control_registers
    if (!i_rstn) begin
        execute_q <= 2'b00 ;
        load_q    <= 2'b00 ;
        store_q   <= 2'b00 ;
        m_q       <= 2'b00 ;
        s_q       <= 2'b00 ;
        u_q       <= 2'b00 ;
        napot_q   <= 2'b00 ;
        timing_q  <= {2{LOADSTORE_TRIGGER}} ;
    end
    else begin
        for (int idx = 0; idx < 2; idx++) begin
            if (tdata1_select[idx]) begin
                execute_q[idx] <= i_csr_wdata[2]                                                         ;
                load_q[idx]    <= (LOADSTORE_TRIGGER) & (i_csr_wdata[0]) & (~i_csr_wdata[2])             ;
                store_q[idx]   <= (LOADSTORE_TRIGGER) & (i_csr_wdata[1]) & (~i_csr_wdata[2])             ;
                m_q[idx]       <= i_csr_wdata[6]                                                         ;
                s_q[idx]       <= i_csr_wdata[4]                                                         ;
                u_q[idx]       <= i_csr_wdata[3]                                                         ;
                napot_q[idx]   <= (i_csr_wdata[10:7] == 4'd1)                                            ;
                timing_q[idx]  <= (LOADSTORE_TRIGGER) & (i_csr_wdata[18])                                ;
            end
        end
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : trigger_hit_register
    if (!i_rstn) hit_q <= 2'b00 ;
    else begin
        for (int idx = 0; idx < 2; idx++) begin
            if      ((exec_hit_vec[idx]) | (access_hit_vec[idx])) hit_q[idx] <= 1'b1           ;
            else if (tdata1_select[idx]                         ) hit_q[idx] <= i_csr_wdata[20] ;
        end
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : trigger_address_registers
    if (!i_rstn) begin
        address_q[0] <= 32'h0000_0000 ;
        address_q[1] <= 32'h0000_0000 ;
    end
    else begin
        for (int idx = 0; idx < 2; idx++) begin
            if (tdata2_select[idx]) address_q[idx] <= i_csr_wdata ;
        end
    end
end

logic [1:0]   priv_enabled   ;
logic [31:0]  napot_mask [2] ;
logic [1:0]   exec_match     ;
logic [1:0]   access_match   ;

always_comb begin : trigger_match
    for (int idx = 0; idx < 2; idx++) begin
        napot_mask[idx] = ~(address_q[idx] ^ (address_q[idx] + 32'd1)) ;
        case (i_current_privilege)
            2'b11   : priv_enabled[idx] = m_q[idx] ;
            2'b01   : priv_enabled[idx] = s_q[idx] ;
            2'b00   : priv_enabled[idx] = u_q[idx] ;
            default : priv_enabled[idx] = 1'b0     ;
        endcase
        if (napot_q[idx]) begin
            exec_match[idx]   = (((i_instr_pc   ^ address_q[idx]) & napot_mask[idx]) == 32'h0000_0000) ;
            access_match[idx] = (((i_access_addr ^ address_q[idx]) & napot_mask[idx]) == 32'h0000_0000) ;
        end
        else begin
            exec_match[idx]   = (i_instr_pc[31:1] == address_q[idx][31:1]) ;
            access_match[idx] = (i_access_addr    == address_q[idx]      ) ;
        end
    end
end

logic exec_fire_st   ;
logic access_fire_st ;

assign exec_fire_st   = (i_fire_enable) & (i_instr_issue)   ;
assign access_fire_st = (i_fire_enable) & (i_access_accept) ;

always_comb begin : trigger_hit_flags
    for (int idx = 0; idx < 2; idx++) begin
        exec_hit_vec[idx]   = (exec_fire_st) & (execute_q[idx]) & (priv_enabled[idx]) & (exec_match[idx]) ;
        access_hit_vec[idx] = (access_fire_st) & (priv_enabled[idx]) & (access_match[idx]) &
                              (((load_q[idx]) & (i_access_load)) | ((store_q[idx]) & (i_access_store))) ;
    end
end

assign o_exec_hit   = |exec_hit_vec   ;
assign o_access_hit = |access_hit_vec ;
assign o_exec_armed = (|execute_q) | (|load_q) | (|store_q) ;

logic [31:0] tdata1_read ;

always_comb begin : tdata1_readback
    tdata1_read        = 32'h0000_0000                                            ;
    tdata1_read[31:28] = 4'd2                                                     ;
    tdata1_read[27]    = 1'b1                                                     ;
    tdata1_read[26:21] = 6'd31                                                    ;
    tdata1_read[20]    = hit_q[tselect_q]                                         ;
    tdata1_read[18]    = (timing_q[tselect_q]) & (~execute_q[tselect_q])          ;
    tdata1_read[15:12] = 4'd1                                                     ;
    tdata1_read[10:7]  = {3'b000, napot_q[tselect_q]}                             ;
    tdata1_read[6]     = m_q[tselect_q]                                           ;
    tdata1_read[4]     = s_q[tselect_q]                                           ;
    tdata1_read[3]     = u_q[tselect_q]                                           ;
    tdata1_read[2]     = execute_q[tselect_q]                                     ;
    tdata1_read[1]     = store_q[tselect_q]                                       ;
    tdata1_read[0]     = load_q[tselect_q]                                        ;
end

always_comb begin : trigger_csr_read_mux
    case (i_csr_addr)
        debug_pkg::DEBUG_CSR_TSELECT : o_csr_rdata = {31'h0, tselect_q}   ;
        debug_pkg::DEBUG_CSR_TDATA1  : o_csr_rdata = tdata1_read          ;
        debug_pkg::DEBUG_CSR_TDATA2  : o_csr_rdata = address_q[tselect_q] ;
        debug_pkg::DEBUG_CSR_TINFO   : o_csr_rdata = 32'h0000_0004        ;
        default                      : o_csr_rdata = 32'h0000_0000        ;
    endcase
end

`ifdef SIM
a_access_hit_has_accept: assert property (@(posedge i_clk) disable iff (!i_rstn)
    o_access_hit |-> i_access_accept)
  else $error("debug_trigger: data watchpoint fired without an accepted access");
`endif

endmodule
