/*
 * Filename    : vga_framebuffer.sv
 * Module Name : vga_framebuffer
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : VGA framebuffer
 */

module vga_framebuffer #(
    parameter int unsigned WORD_COUNT = 4800 ,
    parameter int unsigned ADDR_WIDTH = (WORD_COUNT <= 1) ? 1 : $clog2(WORD_COUNT)
)(

    input  logic                    i_cpu_clk         ,
    input  logic                    i_cpu_enable      ,
    input  logic [ADDR_WIDTH -1:0]  i_cpu_word_addr   ,
    input  logic [31:0]             i_cpu_wdata       ,
    input  logic [3:0]              i_cpu_bmask       ,
    input  logic                    i_cpu_wren        ,
    output logic [31:0]             o_cpu_rdata       ,

    input  logic                    i_pixel_clk       ,
    input  logic [ADDR_WIDTH -1:0]  i_pixel_word_addr ,
    output logic [31:0]             o_pixel_rdata
);

altsyncram #(
    .address_aclr_b                      ("NONE"                ),
    .address_reg_b                       ("CLOCK1"              ),
    .byte_size                           (8                     ),
    .clock_enable_input_a                ("BYPASS"              ),
    .clock_enable_input_b                ("BYPASS"              ),
    .clock_enable_output_a               ("BYPASS"              ),
    .clock_enable_output_b               ("BYPASS"              ),
    .intended_device_family              ("Cyclone V"           ),
    .lpm_type                            ("altsyncram"           ),
    .numwords_a                          (WORD_COUNT            ),
    .numwords_b                          (WORD_COUNT            ),
    .operation_mode                      ("BIDIR_DUAL_PORT"     ),
    .outdata_aclr_a                      ("NONE"                ),
    .outdata_aclr_b                      ("NONE"                ),
    .outdata_reg_a                       ("UNREGISTERED"        ),
    .outdata_reg_b                       ("UNREGISTERED"        ),
    .power_up_uninitialized              ("TRUE"                ),
    .ram_block_type                      ("M10K"                ),
    .rdcontrol_reg_b                     ("CLOCK1"              ),
    .read_during_write_mode_mixed_ports  ("DONT_CARE"           ),
    .read_during_write_mode_port_a        ("NEW_DATA_NO_NBE_READ"),
    .read_during_write_mode_port_b        ("NEW_DATA_NO_NBE_READ"),
    .width_a                             (32                    ),
    .width_b                             (32                    ),
    .width_byteena_a                     (4                     ),
    .widthad_a                           (ADDR_WIDTH            ),
    .widthad_b                           (ADDR_WIDTH            )
) u_framebuffer_ram (
    .aclr0          (1'b0                            ),
    .aclr1          (1'b0                            ),
    .address_a      (i_cpu_word_addr                 ),
    .address_b      (i_pixel_word_addr               ),
    .addressstall_a (1'b0                            ),
    .addressstall_b (1'b0                            ),
    .byteena_a      (i_cpu_bmask                     ),
    .byteena_b      (1'b1                            ),
    .clock0         (i_cpu_clk                       ),
    .clock1         (i_pixel_clk                     ),
    .clocken0       (1'b1                            ),
    .clocken1       (1'b1                            ),
    .clocken2       (1'b1                            ),
    .clocken3       (1'b1                            ),
    .data_a         (i_cpu_wdata                     ),
    .data_b         (32'd0                           ),
    .eccstatus      (                                ),
    .q_a            (o_cpu_rdata                     ),
    .q_b            (o_pixel_rdata                   ),
    .rden_a         (i_cpu_enable                    ),
    .rden_b         (1'b1                            ),
    .wren_a         (i_cpu_enable & i_cpu_wren       ),
    .wren_b         (1'b0                            )
);

`ifdef SIM
initial begin : parameter_check
    assert (WORD_COUNT > 0) else $fatal(1, "vga_framebuffer WORD_COUNT must be positive") ;
end
`endif

endmodule
