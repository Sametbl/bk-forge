/*
 * Filename    : soc_ram.sv
 * Module Name : soc_ram
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The SoC's unified physical RAM, behind a simple byte-enabled memory.
 */

`include "global_defines.svh"

module soc_ram #(
    parameter  string       INIT_FILE              = ""                ,
    parameter  bit          REQUIRE_IMAGE          = 1'b1              ,
    parameter  bit          READ_ONLY              = 1'b0              ,
    parameter  bit          ALLOW_PROGRAM_OVERRIDE = 1'b1              ,
    parameter  bit          ALLOW_EXTRA_IMAGES     = 1'b1              ,
    parameter  int unsigned SIZE                   = 2**23             ,
    parameter  int unsigned APERTURE_SIZE          = 2**26             ,
    parameter  int unsigned LATENCY_MAX            = 0                 ,
    parameter  bit          LATENCY_RAND           = 1'b0
)(

    input  logic         i_clk     ,
    input  logic         i_rstn    ,

    input  logic [31:0]  i_addr    ,
    input  logic [31:0]  i_wdata   ,
    input  logic [3:0]   i_bmsk    ,
    input  logic         i_wren    ,
    input  logic         i_valid   ,
    output logic         o_ready   ,

    input  logic         i_ready   ,
    output logic [31:0]  o_data    ,
    output logic         o_valid   ,
    output logic         o_oor
);

localparam int unsigned AddrW         = $clog2(SIZE)                                          ;
localparam int unsigned ApertureAddrW = $clog2((APERTURE_SIZE > SIZE) ? APERTURE_SIZE : SIZE) ;
localparam bit          HasAperture   = (ApertureAddrW > AddrW)                               ;

logic        addr_oor       ;
logic        access_err     ;
logic [31:0] rd_data        ;
logic        wr_en          ;
logic        ram_req_accept ;

generate
    if (HasAperture) begin : g_oor_check
        assign addr_oor = (|i_addr[ApertureAddrW -1:AddrW]) ;
    end
    else begin : g_no_aperture
        assign addr_oor = 1'b0 ;
    end
endgenerate

assign access_err     = (addr_oor) | ((READ_ONLY) & (i_wren)) ;
assign wr_en          = (i_wren) & (i_valid) & (~access_err)  ;
assign ram_req_accept = (i_valid) & (o_ready)                 ;

    `ifndef SIM
        `define SOC_RAM_INFERRED
    `endif

`ifndef SOC_RAM_INFERRED

    logic [7:0] mem [SIZE] ;

    string  image_file ;
    integer image_fd ;
    integer init_idx ;

    localparam int          EXTRA_IMAGES           = 4                 ;

    string  extra_file ;
    integer extra_off ;
    integer extra_idx ;

    initial begin : image_load

        for (init_idx = 0; init_idx < SIZE; init_idx = init_idx + 1) mem[init_idx] = 8'h00;

        image_file = INIT_FILE ;
        if (ALLOW_PROGRAM_OVERRIDE)
            void'($value$plusargs("PROGRAMFILE=%s", image_file));

        if ((image_file == "") && REQUIRE_IMAGE) begin
            $display("[RAM] FATAL: no program image.");
            $fatal(1, "no program image");
        end
        else if (image_file != "") begin

            image_fd = $fopen(image_file, "r") ;
            if (image_fd == 0) begin
                $display("[RAM] FATAL: program image not found:");
                $display("      %s", image_file);
                $fatal(1, "program image not found");
            end
            $fclose(image_fd);
            $readmemh(image_file, mem);
        end

        for (extra_idx = 1; extra_idx <= EXTRA_IMAGES; extra_idx = extra_idx + 1) begin
            extra_file = "" ;
            extra_off  = 0  ;

            if ((ALLOW_EXTRA_IMAGES) && ($value$plusargs($sformatf("RAMIMAGE%0d=%%s", extra_idx), extra_file))) begin
                void'($value$plusargs($sformatf("RAMOFFSET%0d=%%h", extra_idx), extra_off));
                image_fd = $fopen(extra_file, "r") ;
                if (image_fd == 0) begin
                    $display("[RAM] FATAL: extra image %0d not found:", extra_idx);
                    $display("      %s", extra_file);
                    $fatal(1, "extra image not found");
                end
                $fclose(image_fd);

                if (extra_off >= SIZE) begin
                    $display("[RAM] FATAL: image %0d offset 0x%08h is past the %0d byte RAM.",
                             extra_idx, extra_off, SIZE);
                    $fatal(1, "extra image offset out of range");
                end

                $readmemh(extra_file, mem, extra_off);
                $display("[RAM] image %0d at byte offset 0x%08h : %s",
                         extra_idx, extra_off, extra_file);
            end
        end
    end

    always_ff @(posedge i_clk) begin : sim_write
        if (wr_en) begin
            if (i_bmsk[3]) mem[i_addr[AddrW -1:0] + 3] <= i_wdata[31:24];
            if (i_bmsk[2]) mem[i_addr[AddrW -1:0] + 2] <= i_wdata[23:16];
            if (i_bmsk[1]) mem[i_addr[AddrW -1:0] + 1] <= i_wdata[15: 8];
            if (i_bmsk[0]) mem[i_addr[AddrW -1:0]    ] <= i_wdata[7: 0];
        end
    end

    assign rd_data = (addr_oor) ? 32'h0000_0000 : {mem[i_addr[AddrW -1:0] + 3], mem[i_addr[AddrW -1:0] + 2], mem[i_addr[AddrW -1:0] + 1], mem[i_addr[AddrW -1:0]    ]} ;

`else

    localparam int unsigned WordDepth              = SIZE / 4          ;
    localparam int unsigned WordAddrW              = $clog2(WordDepth) ;

    logic [7:0]            mem_b0 [WordDepth] ;
    logic [7:0]            mem_b1 [WordDepth] ;
    logic [7:0]            mem_b2 [WordDepth] ;
    logic [7:0]            mem_b3 [WordDepth] ;
    logic [WordAddrW -1:0] word_addr          ;
    logic [31:0]           rd_data_q          ;

    assign word_addr = i_addr[WordAddrW +1:2] ;

    always_ff @(posedge i_clk) begin : fpga_write
        if (wr_en) begin
            if      (i_bmsk[0]) mem_b0[word_addr] <= i_wdata[7: 0] ;
            if      (i_bmsk[1]) mem_b1[word_addr] <= i_wdata[15: 8] ;
            if      (i_bmsk[2]) mem_b2[word_addr] <= i_wdata[23:16] ;
            if      (i_bmsk[3]) mem_b3[word_addr] <= i_wdata[31:24] ;
        end
    end

`ifdef SIM

    logic [7:0] init_img [SIZE] ;
    string      init_file       ;
    integer init_fd ;
    integer img_idx ;

    initial begin : inferred_image_load
        for (img_idx = 0; img_idx < SIZE; img_idx = img_idx + 1) init_img[img_idx] = 8'h00;
        init_file = INIT_FILE ;
        if (ALLOW_PROGRAM_OVERRIDE)
            void'($value$plusargs("PROGRAMFILE=%s", init_file));

        if ((init_file == "") && REQUIRE_IMAGE) begin
            $display("[RAM] FATAL: no program image.");
            $fatal(1, "no program image");
        end
        else if (init_file != "") begin
            init_fd = $fopen(init_file, "r") ;
            if (init_fd == 0) begin
                $display("[RAM] FATAL: program image not found:");
                $display("      %s", init_file);
                $fatal(1, "program image not found");
            end
            $fclose(init_fd);
            $readmemh(init_file, init_img);
        end

        for (img_idx = 0; img_idx < (SIZE/4); img_idx = img_idx + 1) begin
            mem_b0[img_idx] = init_img[(img_idx *4) +0] ;
            mem_b1[img_idx] = init_img[(img_idx *4) +1] ;
            mem_b2[img_idx] = init_img[(img_idx *4) +2] ;
            mem_b3[img_idx] = init_img[(img_idx *4) +3] ;
        end
        $display("[RAM] inferred model loaded %0d bytes.", SIZE);
    end
`endif

    always_ff @(posedge i_clk) begin : fpga_read
        if (ram_req_accept)
            rd_data_q <= {mem_b3[word_addr], mem_b2[word_addr], mem_b1[word_addr], mem_b0[word_addr]} ;
    end

    assign rd_data = rd_data_q ;
`endif

generate
    if (LATENCY_MAX == 0) begin : g_zero_latency
`ifndef SOC_RAM_INFERRED
        assign o_valid = i_valid ;
        assign o_ready = 1'b1    ;
`else

        logic busy_q ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : inferred_ram_handshake
            if      (!i_rstn         ) busy_q <= 1'b0 ;
            else if (ram_req_accept  ) busy_q <= 1'b1 ;
            else if (busy_q & i_ready) busy_q <= 1'b0 ;
        end

        assign o_valid = busy_q                ;
        assign o_ready = (~busy_q) | (i_ready) ;
`endif
    end
    else begin : g_modelled_latency
`ifdef SIM
        int unsigned wait_q ;
        logic        busy_q ;

        always_ff @(posedge i_clk, negedge i_rstn) begin : latency_counter
            if (!i_rstn) begin
                wait_q <= 0    ;
                busy_q <= 1'b0 ;
            end
            else if (i_valid && !busy_q) begin
                busy_q <= 1'b1                                                            ;
                wait_q <= (LATENCY_RAND) ? ($urandom_range(LATENCY_MAX, 1)) : LATENCY_MAX ;
            end
            else if (busy_q && (wait_q > 0)) begin
                wait_q <= wait_q - 1 ;
            end
            else if (busy_q && i_ready) begin
                busy_q <= 1'b0 ;
            end
        end

        assign o_valid = (busy_q) & (wait_q == 0) ;
        assign o_ready = (~busy_q)                ;
`else

        assign o_valid = i_valid ;
        assign o_ready = 1'b1    ;
`endif
    end
endgenerate

assign o_data = (rd_data) ;

`ifndef SOC_RAM_INFERRED
assign o_oor = (access_err) ;
`else
logic oor_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : inferred_ram_oor
    if      (!i_rstn       ) oor_q <= 1'b0       ;
    else if (ram_req_accept) oor_q <= access_err ;
end

assign o_oor = (oor_q) ;
`endif

endmodule

`ifdef SOC_RAM_INFERRED
    `undef SOC_RAM_INFERRED
`endif
