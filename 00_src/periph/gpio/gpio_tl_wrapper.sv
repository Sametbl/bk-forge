/*
 * Filename    : gpio_tl_wrapper.sv
 * Module Name : gpio_tl_wrapper
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : The GPIO peripheral behind a TileLink TL-UH slave port.
 */

`include "global_defines.svh"

import tl_uh_pkg::*;

module gpio_tl_wrapper #(
    parameter int unsigned NUM_GPIO  = `GPIO_NUM_PIN   ,
    parameter logic [31:0] BASE_ADDR = `GPIO_BASE_ADDR ,
    parameter logic [31:0] ADDR_MASK = `GPIO_ADDR_MASK
)(

    input  logic                        i_clk               ,
    input  logic                        i_rstn              ,

    input  tl_a_chan_t                  i_a                 ,
    input  logic                        i_a_valid           ,
    output logic                        o_a_ready           ,

    output tl_d_chan_t                  o_d                 ,
    output logic                        o_d_valid           ,
    input  logic                        i_d_ready           ,

    input  logic [NUM_GPIO -1:0]        i_gpio_in           ,
    input  logic [1:0]                  i_boot_mode         ,
    output logic [NUM_GPIO -1:0]        o_gpio_out          ,
    output logic [NUM_GPIO -1:0]        o_gpio_oe           ,
    output logic [NUM_GPIO *4 -1:0]     o_pinmux_function   ,
    output logic [NUM_GPIO -1:0]        o_gpio_pull_up      ,
    output logic [NUM_GPIO -1:0]        o_gpio_pull_down    ,

    output logic                        o_intr
);

logic [TL_ADDR_W -1:0] mem_addr  ;
logic [TL_DATA_W -1:0] mem_wdata ;
logic [TL_MASK_W -1:0] mem_bmsk  ;
logic                  mem_wren  ;
logic                  mem_valid ;
logic [31:0]           mem_rdata ;
logic                  mem_hit   ;

tl_uh_dev_adapter #(
    .MAX_SIZE       (TL_BEAT_LSB       ),
    .MAX_AMO_SIZE   (TL_BEAT_LSB       ),
    .SUPPORT_BURST  (1'b0              ),
    .AMO_MODE       (0                 ),
    .WRITE_ACK      (1'b1              ),
    .ADDR_MASK      ({TL_ADDR_W{1'b1}} )
) u_gpio_dev (
    .i_clk         (i_clk     ),
    .i_rstn        (i_rstn    ),
    .i_a           (i_a       ),
    .i_a_valid     (i_a_valid ),
    .o_a_ready     (o_a_ready ),
    .o_d           (o_d       ),
    .o_d_valid     (o_d_valid ),
    .i_d_ready     (i_d_ready ),
    .o_mem_addr    (mem_addr  ),
    .o_mem_wdata   (mem_wdata ),
    .o_mem_bmsk    (mem_bmsk  ),
    .o_mem_wren    (mem_wren  ),
    .o_mem_amo_en  (          ),
    .o_mem_amo_op  (          ),
    .o_mem_valid   (mem_valid ),
    .i_mem_ready   (1'b1      ),
    .i_mem_rdata   (mem_rdata ),
    .i_mem_valid   (mem_valid ),
    .i_mem_err     (1'b0      ),
    .o_mem_ready   (          )
);

gpio #(
    .NUM_GPIO   (NUM_GPIO  ),
    .BASE_ADDR  (BASE_ADDR ),
    .ADDR_MASK  (ADDR_MASK )
) u_gpio (
    .i_clk              (i_clk             ),
    .i_rstn             (i_rstn            ),
    .i_bus_addr         (mem_addr          ),
    .i_bus_wdata        (mem_wdata         ),
    .i_bus_bmask        (mem_bmsk          ),
    .i_bus_wren         (mem_wren          ),
    .i_bus_valid        (mem_valid         ),
    .o_bus_rdata        (mem_rdata         ),
    .o_bus_hit          (mem_hit           ),
    .i_gpio_in          (i_gpio_in         ),
    .i_boot_mode        (i_boot_mode       ),
    .o_gpio_out         (o_gpio_out        ),
    .o_gpio_oe          (o_gpio_oe         ),
    .o_pinmux_function  (o_pinmux_function ),
    .o_gpio_pull_up     (o_gpio_pull_up    ),
    .o_gpio_pull_down   (o_gpio_pull_down  ),
    .o_intr             (o_intr            )
);

endmodule
