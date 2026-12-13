/*
 * Filename    : i2c_pkg.sv
 * Module Name : i2c_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Shared constants of the I2C master: bit operations, command bits, register offsets.
 */

package i2c_pkg;

localparam logic [1:0] OP_START = 2'd0 ;
localparam logic [1:0] OP_STOP  = 2'd1 ;
localparam logic [1:0] OP_WRITE = 2'd2 ;
localparam logic [1:0] OP_READ  = 2'd3 ;

localparam int unsigned CMD_W     = 5 ;
localparam int unsigned CMD_START = 0 ;
localparam int unsigned CMD_STOP  = 1 ;
localparam int unsigned CMD_READ  = 2 ;
localparam int unsigned CMD_WRITE = 3 ;
localparam int unsigned CMD_NACK  = 4 ;

localparam logic [11:0] OFF_CTRL     = 12'h000 ;
localparam logic [11:0] OFF_STATUS   = 12'h004 ;
localparam logic [11:0] OFF_CMD      = 12'h008 ;
localparam logic [11:0] OFF_TXDATA   = 12'h00C ;
localparam logic [11:0] OFF_RXDATA   = 12'h010 ;
localparam logic [11:0] OFF_SCL_LOW  = 12'h014 ;
localparam logic [11:0] OFF_SCL_HIGH = 12'h018 ;
localparam logic [11:0] OFF_INT_STAT = 12'h01C ;
localparam logic [11:0] OFF_INT_EN   = 12'h020 ;
localparam logic [11:0] OFF_INT_MASK = 12'h024 ;
localparam logic [11:0] OFF_LEVEL    = 12'h02C ;
localparam logic [11:0] OFF_VERSION  = 12'h030 ;
localparam logic [11:0] OFF_FILTER   = 12'h034 ;
localparam logic [11:0] OFF_TIMEOUT  = 12'h038 ;
localparam logic [11:0] OFF_FIFO_WM  = 12'h03C ;
localparam logic [11:0] OFF_TGT_CTRL = 12'h040 ;
localparam logic [11:0] OFF_TGT_ADDR = 12'h044 ;
localparam logic [11:0] OFF_TGT_TX   = 12'h048 ;
localparam logic [11:0] OFF_TGT_RX   = 12'h04C ;
localparam logic [11:0] OFF_TGT_STAT = 12'h050 ;

endpackage
