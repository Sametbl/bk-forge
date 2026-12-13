/*
 * Filename    : gpio.sv
 * Module Name : gpio
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Width-configurable GPIO register block and interrupt controller.
 */

`include "global_defines.svh"

module gpio #(
    parameter int unsigned NUM_GPIO  = `GPIO_NUM_PIN   ,
    parameter logic [31:0] BASE_ADDR = `GPIO_BASE_ADDR ,
    parameter logic [31:0] ADDR_MASK = `GPIO_ADDR_MASK
)(

    input  logic                        i_clk               ,
    input  logic                        i_rstn              ,

    input  logic [31:0]                 i_bus_addr          ,
    input  logic [31:0]                 i_bus_wdata         ,
    input  logic [3:0]                  i_bus_bmask         ,
    input  logic                        i_bus_wren          ,
    input  logic                        i_bus_valid         ,
    output logic [31:0]                 o_bus_rdata         ,
    output logic                        o_bus_hit           ,

    input  logic [NUM_GPIO -1:0]        i_gpio_in           ,
    input  logic [1:0]                  i_boot_mode         ,
    output logic [NUM_GPIO -1:0]        o_gpio_out          ,
    output logic [NUM_GPIO -1:0]        o_gpio_oe           ,
    output logic [NUM_GPIO *4 -1:0]     o_pinmux_function   ,
    output logic [NUM_GPIO -1:0]        o_gpio_pull_up      ,
    output logic [NUM_GPIO -1:0]        o_gpio_pull_down    ,

    output logic                        o_intr
);

localparam logic [31:0] GPIO_IMPLEMENTED_MASK = 32'hFFFF_FFFF >> (32 - NUM_GPIO)    ;
localparam logic [11:0] OFF_DATA_IN           = 12'(`GPIO_DATA_IN_OFFSET          ) ;
localparam logic [11:0] OFF_DATA_OUT          = 12'(`GPIO_DATA_OUT_OFFSET         ) ;
localparam logic [11:0] OFF_OUT_SET           = 12'(`GPIO_OUT_SET_OFFSET          ) ;
localparam logic [11:0] OFF_OUT_CLEAR         = 12'(`GPIO_OUT_CLEAR_OFFSET        ) ;
localparam logic [11:0] OFF_OUT_TOGGLE        = 12'(`GPIO_OUT_TOGGLE_OFFSET       ) ;
localparam logic [11:0] OFF_OUTPUT_ENABLE     = 12'(`GPIO_OUTPUT_ENABLE_OFFSET    ) ;
localparam logic [11:0] OFF_OE_SET            = 12'(`GPIO_OE_SET_OFFSET           ) ;
localparam logic [11:0] OFF_OE_CLEAR          = 12'(`GPIO_OE_CLEAR_OFFSET         ) ;
localparam logic [11:0] OFF_OE_TOGGLE         = 12'(`GPIO_OE_TOGGLE_OFFSET        ) ;
localparam logic [11:0] OFF_OPEN_DRAIN        = 12'(`GPIO_OPEN_DRAIN_OFFSET       ) ;
localparam logic [11:0] OFF_INPUT_FILTER      = 12'(`GPIO_INPUT_FILTER_OFFSET     ) ;
localparam logic [11:0] OFF_FILTER_DIV        = 12'(`GPIO_INPUT_FILTER_DIV_OFFSET ) ;
localparam logic [11:0] OFF_PINMUX0           = 12'(`GPIO_PINMUX0_OFFSET          ) ;
localparam logic [11:0] OFF_PINMUX1           = 12'(`GPIO_PINMUX1_OFFSET          ) ;
localparam logic [11:0] OFF_PINMUX2           = 12'(`GPIO_PINMUX2_OFFSET          ) ;
localparam logic [11:0] OFF_PINMUX3           = 12'(`GPIO_PINMUX3_OFFSET          ) ;
localparam logic [11:0] OFF_INTR_STATE        = 12'(`GPIO_INTR_STATE_OFFSET       ) ;
localparam logic [11:0] OFF_INTR_ENABLE       = 12'(`GPIO_INTR_ENABLE_OFFSET      ) ;
localparam logic [11:0] OFF_INTR_ENABLE_SET   = 12'(`GPIO_INTR_ENABLE_SET_OFFSET  ) ;
localparam logic [11:0] OFF_INTR_ENABLE_CLEAR = 12'(`GPIO_INTR_ENABLE_CLEAR_OFFSET) ;
localparam logic [11:0] OFF_INTR_RISING       = 12'(`GPIO_INTR_RISING_OFFSET      ) ;
localparam logic [11:0] OFF_INTR_FALLING      = 12'(`GPIO_INTR_FALLING_OFFSET     ) ;
localparam logic [11:0] OFF_INTR_HIGH         = 12'(`GPIO_INTR_HIGH_OFFSET        ) ;
localparam logic [11:0] OFF_INTR_LOW          = 12'(`GPIO_INTR_LOW_OFFSET         ) ;
localparam logic [11:0] OFF_INTR_FORCE        = 12'(`GPIO_INTR_FORCE_OFFSET       ) ;
localparam logic [11:0] OFF_PULL_UP           = 12'(`GPIO_PULL_UP_OFFSET          ) ;
localparam logic [11:0] OFF_PULL_DOWN         = 12'(`GPIO_PULL_DOWN_OFFSET        ) ;
localparam logic [11:0] OFF_VERSION           = 12'(`GPIO_VERSION_OFFSET          ) ;
localparam logic [11:0] OFF_CONFIG            = 12'(`GPIO_CONFIG_OFFSET           ) ;
localparam logic [11:0] OFF_BOOT_MODE         = 12'(`GPIO_BOOT_MODE_OFFSET        ) ;

logic                 region_hit ;
logic                 page_hit   ;
logic                 aligned    ;
logic [11:0]          offset     ;
logic                 bus_write  ;
logic                 bus_read   ;
logic [31:0]          bus_wmask  ;
logic [31:0]          write_data ;
logic [NUM_GPIO -1:0] pin_wmask  ;
logic [NUM_GPIO -1:0] pin_wdata  ;
logic [15:0]          div_wmask  ;
logic [15:0]          div_wdata  ;

assign region_hit = ((i_bus_addr & ~ADDR_MASK) == (BASE_ADDR & ~ADDR_MASK))                   ;
assign page_hit   = region_hit & (((i_bus_addr & ADDR_MASK) & ~`GPIO_REG_PAGE_MASK) == 32'h0) ;
assign aligned    = (i_bus_addr[1:0] == 2'b00)                                                ;
assign offset     = i_bus_addr[11:0] & 12'hFFC                                                ;
assign bus_write  = i_bus_valid & i_bus_wren & page_hit & aligned                             ;
assign bus_read   = i_bus_valid & ~i_bus_wren & page_hit & aligned                            ;
assign bus_wmask  = {{8{i_bus_bmask[3]}}, {8{i_bus_bmask[2]}},
                     {8{i_bus_bmask[1]}}, {8{i_bus_bmask[0]}}}                                 ;
assign write_data = i_bus_wdata & bus_wmask & GPIO_IMPLEMENTED_MASK ;
assign o_bus_hit  = region_hit                                      ;
assign pin_wmask  = bus_wmask [NUM_GPIO -1:0]                       ;
assign pin_wdata  = write_data[NUM_GPIO -1:0]                       ;
assign div_wmask  = bus_wmask [15:0]                                ;
assign div_wdata  = i_bus_wdata[15:0] & div_wmask                   ;

logic wr_data_out          ;
logic wr_out_set           ;
logic wr_out_clear         ;
logic wr_out_toggle        ;
logic wr_output_enable     ;
logic wr_oe_set            ;
logic wr_oe_clear          ;
logic wr_oe_toggle         ;
logic wr_open_drain        ;
logic wr_input_filter      ;
logic wr_input_filter_div  ;
logic wr_pinmux0           ;
logic wr_pinmux1           ;
logic wr_pinmux2           ;
logic wr_pinmux3           ;
logic wr_intr_state        ;
logic wr_intr_enable       ;
logic wr_intr_enable_set   ;
logic wr_intr_enable_clear ;
logic wr_intr_rising       ;
logic wr_intr_falling      ;
logic wr_intr_high         ;
logic wr_intr_low          ;
logic wr_intr_force        ;
logic wr_pull_up           ;
logic wr_pull_down         ;

assign wr_data_out          = bus_write & (offset == OFF_DATA_OUT         ) ;
assign wr_out_set           = bus_write & (offset == OFF_OUT_SET          ) ;
assign wr_out_clear         = bus_write & (offset == OFF_OUT_CLEAR        ) ;
assign wr_out_toggle        = bus_write & (offset == OFF_OUT_TOGGLE       ) ;
assign wr_output_enable     = bus_write & (offset == OFF_OUTPUT_ENABLE    ) ;
assign wr_oe_set            = bus_write & (offset == OFF_OE_SET           ) ;
assign wr_oe_clear          = bus_write & (offset == OFF_OE_CLEAR         ) ;
assign wr_oe_toggle         = bus_write & (offset == OFF_OE_TOGGLE        ) ;
assign wr_open_drain        = bus_write & (offset == OFF_OPEN_DRAIN       ) ;
assign wr_input_filter      = bus_write & (offset == OFF_INPUT_FILTER     ) ;
assign wr_input_filter_div  = bus_write & (offset == OFF_FILTER_DIV     ) ;
assign wr_pinmux0           = bus_write & (offset == OFF_PINMUX0          ) ;
assign wr_pinmux1           = bus_write & (offset == OFF_PINMUX1          ) ;
assign wr_pinmux2           = bus_write & (offset == OFF_PINMUX2          ) ;
assign wr_pinmux3           = bus_write & (offset == OFF_PINMUX3          ) ;
assign wr_intr_state        = bus_write & (offset == OFF_INTR_STATE       ) ;
assign wr_intr_enable       = bus_write & (offset == OFF_INTR_ENABLE      ) ;
assign wr_intr_enable_set   = bus_write & (offset == OFF_INTR_ENABLE_SET  ) ;
assign wr_intr_enable_clear = bus_write & (offset == OFF_INTR_ENABLE_CLEAR) ;
assign wr_intr_rising       = bus_write & (offset == OFF_INTR_RISING      ) ;
assign wr_intr_falling      = bus_write & (offset == OFF_INTR_FALLING     ) ;
assign wr_intr_high         = bus_write & (offset == OFF_INTR_HIGH        ) ;
assign wr_intr_low          = bus_write & (offset == OFF_INTR_LOW         ) ;
assign wr_intr_force        = bus_write & (offset == OFF_INTR_FORCE       ) ;
assign wr_pull_up           = bus_write & (offset == OFF_PULL_UP          ) ;
assign wr_pull_down         = bus_write & (offset == OFF_PULL_DOWN        ) ;

logic [NUM_GPIO -1:0] data_out_q      ;
logic [NUM_GPIO -1:0] output_enable_q ;
logic [NUM_GPIO -1:0] open_drain_q    ;
logic [NUM_GPIO -1:0] input_filter_q  ;
logic [15:0]          input_div_q     ;
logic [NUM_GPIO -1:0] intr_enable_q   ;
logic [NUM_GPIO -1:0] intr_rising_q   ;
logic [NUM_GPIO -1:0] intr_falling_q  ;
logic [NUM_GPIO -1:0] intr_high_q     ;
logic [NUM_GPIO -1:0] intr_low_q      ;
logic [NUM_GPIO -1:0] pull_up_q       ;
logic [NUM_GPIO -1:0] pull_down_q     ;
logic [31:0]          pinmux0_q       ;
logic [31:0]          pinmux1_q       ;
logic [31:0]          pinmux2_q       ;
logic [31:0]          pinmux3_q       ;
logic [1:0]           boot_mode_meta_q     ;
logic [1:0]           boot_mode_sync_q     ;
logic [1:0]           boot_mode_q          ;
logic [1:0]           boot_capture_count_q ;
logic                 boot_capture_done    ;

assign boot_capture_done = (boot_capture_count_q == 2'd3) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : data_out_register
    if      (!i_rstn      ) data_out_q <= '0                                       ;
    else if (wr_data_out  ) data_out_q <= (data_out_q & ~pin_wmask) | pin_wdata    ;
    else if (wr_out_set   ) data_out_q <= (data_out_q |  pin_wdata)                ;
    else if (wr_out_clear ) data_out_q <= (data_out_q & ~pin_wdata)                ;
    else if (wr_out_toggle) data_out_q <= (data_out_q ^  pin_wdata)                ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : output_enable_register
    if      (!i_rstn         ) output_enable_q <= '0                                          ;
    else if (wr_output_enable) output_enable_q <= (output_enable_q & ~pin_wmask) | pin_wdata  ;
    else if (wr_oe_set       ) output_enable_q <= (output_enable_q |  pin_wdata)              ;
    else if (wr_oe_clear     ) output_enable_q <= (output_enable_q & ~pin_wdata)              ;
    else if (wr_oe_toggle    ) output_enable_q <= (output_enable_q ^  pin_wdata)              ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : intr_enable_register
    if      (!i_rstn             ) intr_enable_q <= '0                                        ;
    else if (wr_intr_enable      ) intr_enable_q <= (intr_enable_q & ~pin_wmask) | pin_wdata  ;
    else if (wr_intr_enable_set  ) intr_enable_q <= (intr_enable_q |  pin_wdata)              ;
    else if (wr_intr_enable_clear) intr_enable_q <= (intr_enable_q & ~pin_wdata)              ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : open_drain_register
    if      (!i_rstn      ) open_drain_q <= '0                                     ;
    else if (wr_open_drain) open_drain_q <= (open_drain_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : input_filter_enable_register
    if      (!i_rstn        ) input_filter_q <= '0                                       ;
    else if (wr_input_filter) input_filter_q <= (input_filter_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : input_filter_div_register
    if      (!i_rstn            ) input_div_q <= '0                                  ;
    else if (wr_input_filter_div) input_div_q <= (input_div_q & ~div_wmask) | div_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : intr_rising_register
    if      (!i_rstn       ) intr_rising_q <= '0                                      ;
    else if (wr_intr_rising) intr_rising_q <= (intr_rising_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : intr_falling_register
    if      (!i_rstn        ) intr_falling_q <= '0                                       ;
    else if (wr_intr_falling) intr_falling_q <= (intr_falling_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : intr_high_register
    if      (!i_rstn     ) intr_high_q <= '0                                    ;
    else if (wr_intr_high) intr_high_q <= (intr_high_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : intr_low_register
    if      (!i_rstn    ) intr_low_q <= '0                                   ;
    else if (wr_intr_low) intr_low_q <= (intr_low_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pull_up_register
    if      (!i_rstn    ) pull_up_q <= '0                                    ;
    else if (wr_pull_up ) pull_up_q <= (pull_up_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pull_down_register
    if      (!i_rstn      ) pull_down_q <= '0                                        ;
    else if (wr_pull_down ) pull_down_q <= (pull_down_q & ~pin_wmask) | pin_wdata ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pinmux0_register
    if      (!i_rstn   ) pinmux0_q <= 32'h0000_0000                                        ;
    else if (wr_pinmux0) pinmux0_q <= (pinmux0_q & ~bus_wmask) | (i_bus_wdata & bus_wmask) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pinmux1_register
    if      (!i_rstn   ) pinmux1_q <= 32'h0000_0000                                        ;
    else if (wr_pinmux1) pinmux1_q <= (pinmux1_q & ~bus_wmask) | (i_bus_wdata & bus_wmask) ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pinmux2_register
    if      (!i_rstn   ) pinmux2_q <= 32'h0000_0000                                        ;
    else if (wr_pinmux2) pinmux2_q <= (pinmux2_q & ~bus_wmask) | (i_bus_wdata & bus_wmask) ;
end

always_ff @(posedge i_clk) begin : boot_mode_synchronizer
    boot_mode_meta_q <= i_boot_mode      ;
    boot_mode_sync_q <= boot_mode_meta_q ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : boot_mode_register
    if (!i_rstn) begin
        boot_mode_q          <= 2'b00 ;
        boot_capture_count_q <= '0    ;
    end
    else if (!boot_capture_done) begin
        boot_mode_q          <= boot_mode_sync_q            ;
        boot_capture_count_q <= boot_capture_count_q + 2'd1 ;
    end
end

always_ff @(posedge i_clk, negedge i_rstn) begin : pinmux3_register
    if      (!i_rstn   ) pinmux3_q <= 32'h0000_0000                                        ;
    else if (wr_pinmux3) pinmux3_q <= (pinmux3_q & ~bus_wmask) | (i_bus_wdata & bus_wmask) ;
end

logic [15:0]          sample_count_q    ;
logic                 sample_tick       ;
logic [NUM_GPIO -1:0] input_meta_q      ;
logic [NUM_GPIO -1:0] input_sync_q      ;
logic [NUM_GPIO -1:0] input_sync_prev_q ;
logic [NUM_GPIO -1:0] input_filtered_q  ;
logic [NUM_GPIO -1:0] input_stable_high ;
logic [NUM_GPIO -1:0] input_stable_low  ;
logic [NUM_GPIO -1:0] gpio_input        ;
logic [NUM_GPIO -1:0] gpio_input_q      ;
logic [NUM_GPIO -1:0] gpio_rise         ;
logic [NUM_GPIO -1:0] gpio_fall         ;

assign sample_tick = (sample_count_q >= input_div_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : sample_divider_register
    if      (!i_rstn    ) sample_count_q <= '0                     ;
    else if (sample_tick) sample_count_q <= '0                     ;
    else                  sample_count_q <= sample_count_q + 16'd1 ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : input_synchronizer
    if (!i_rstn) begin
        input_meta_q      <= '0 ;
        input_sync_q      <= '0 ;
        input_sync_prev_q <= '0 ;
    end
    else begin
        input_meta_q      <= i_gpio_in    ;
        input_sync_q      <= input_meta_q ;
        if (sample_tick) input_sync_prev_q <= input_sync_q ;
    end
end

assign input_stable_high = input_sync_q &  input_sync_prev_q  ;
assign input_stable_low  = ~input_sync_q & ~input_sync_prev_q ;

logic [NUM_GPIO -1:0] input_filtered_next ;

assign input_filtered_next = (sample_tick) ? ((input_filtered_q | input_stable_high) & ~input_stable_low) : input_filtered_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : input_filter_register
    if (!i_rstn) input_filtered_q <= '0                                                                                 ;
    else         input_filtered_q <= (input_filtered_next & input_filter_q) | (input_sync_q & ~input_filter_q)          ;
end

assign gpio_input = (input_filtered_q & input_filter_q) | (input_sync_q & ~input_filter_q) ;

always_ff @(posedge i_clk, negedge i_rstn) begin : input_history_register
    if      (!i_rstn) gpio_input_q <= '0         ;
    else              gpio_input_q <= gpio_input ;
end

assign gpio_rise = gpio_input & ~gpio_input_q  ;
assign gpio_fall = ~gpio_input &  gpio_input_q ;

logic [NUM_GPIO -1:0] intr_event   ;
logic [NUM_GPIO -1:0] intr_clear   ;
logic [NUM_GPIO -1:0] intr_force   ;
logic [NUM_GPIO -1:0] intr_state_q ;

assign intr_event = (gpio_rise  & intr_rising_q ) |
                    (gpio_fall  & intr_falling_q) |
                    (gpio_input & intr_high_q   ) |
                    (~gpio_input & intr_low_q   )  ;
assign intr_clear = (pin_wdata) & {NUM_GPIO{wr_intr_state}} ;
assign intr_force = (pin_wdata) & {NUM_GPIO{wr_intr_force}} ;

always_ff @(posedge i_clk, negedge i_rstn) begin : interrupt_state_register
    if      (!i_rstn) intr_state_q <= '0                                                     ;
    else              intr_state_q <= (intr_state_q & ~intr_clear) | intr_event | intr_force ;
end

assign o_gpio_out        = data_out_q & ~open_drain_q                     ;
assign o_gpio_oe         = output_enable_q & ~(open_drain_q & data_out_q) ;
assign o_pinmux_function = {pinmux3_q, pinmux2_q, pinmux1_q, pinmux0_q}   ;
assign o_gpio_pull_up    = pull_up_q                                      ;
assign o_gpio_pull_down  = pull_down_q                                    ;
assign o_intr            = |(intr_state_q & intr_enable_q)                ;

always_comb begin : read_data_mux
    case (offset)
        OFF_DATA_IN       : o_bus_rdata = 32'(gpio_input      ) ;
        OFF_DATA_OUT      : o_bus_rdata = 32'(data_out_q      ) ;
        OFF_OUTPUT_ENABLE : o_bus_rdata = 32'(output_enable_q ) ;
        OFF_OPEN_DRAIN    : o_bus_rdata = 32'(open_drain_q    ) ;
        OFF_INPUT_FILTER  : o_bus_rdata = 32'(input_filter_q  ) ;
        OFF_FILTER_DIV    : o_bus_rdata = 32'(input_div_q    ) ;
        OFF_PINMUX0       : o_bus_rdata = pinmux0_q             ;
        OFF_PINMUX1       : o_bus_rdata = pinmux1_q             ;
        OFF_PINMUX2       : o_bus_rdata = pinmux2_q             ;
        OFF_PINMUX3       : o_bus_rdata = pinmux3_q             ;
        OFF_INTR_STATE    : o_bus_rdata = 32'(intr_state_q    ) ;
        OFF_INTR_ENABLE   : o_bus_rdata = 32'(intr_enable_q   ) ;
        OFF_INTR_RISING   : o_bus_rdata = 32'(intr_rising_q   ) ;
        OFF_INTR_FALLING  : o_bus_rdata = 32'(intr_falling_q  ) ;
        OFF_INTR_HIGH     : o_bus_rdata = 32'(intr_high_q     ) ;
        OFF_INTR_LOW      : o_bus_rdata = 32'(intr_low_q      ) ;
        OFF_PULL_UP       : o_bus_rdata = 32'(pull_up_q         ) ;
        OFF_PULL_DOWN     : o_bus_rdata = 32'(pull_down_q       ) ;
        OFF_VERSION       : o_bus_rdata = {8'(NUM_GPIO), `GPIO_VERSION_MAJOR, `GPIO_VERSION_MINOR, `GPIO_VERSION_PATCH} ;
        OFF_CONFIG        : o_bus_rdata = GPIO_IMPLEMENTED_MASK ;
        OFF_BOOT_MODE     : o_bus_rdata = 32'(boot_mode_q       ) ;
        default           : o_bus_rdata = 32'h0000_0000         ;
    endcase
    if (!bus_read) o_bus_rdata = 32'h0000_0000 ;
end

`ifdef SIM
initial begin : parameter_checks
    if ((NUM_GPIO < 1) || (NUM_GPIO > 32)) $fatal(1, "gpio: NUM_GPIO must be between 1 and 32") ;
end

localparam int unsigned NUM_OFFSET = 30 ;
localparam logic [11:0] ALL_OFFSET [NUM_OFFSET] = '{OFF_DATA_IN, OFF_DATA_OUT, OFF_OUT_SET, OFF_OUT_CLEAR, OFF_OUT_TOGGLE, OFF_OUTPUT_ENABLE,
    OFF_OE_SET, OFF_OE_CLEAR, OFF_OE_TOGGLE, OFF_OPEN_DRAIN, OFF_INPUT_FILTER, OFF_FILTER_DIV, OFF_PINMUX0, OFF_PINMUX1, OFF_PINMUX2,
    OFF_PINMUX3, OFF_INTR_STATE, OFF_INTR_ENABLE, OFF_INTR_ENABLE_SET, OFF_INTR_ENABLE_CLEAR, OFF_INTR_RISING, OFF_INTR_FALLING,
    OFF_INTR_HIGH, OFF_INTR_LOW, OFF_INTR_FORCE, OFF_PULL_UP, OFF_PULL_DOWN, OFF_VERSION, OFF_CONFIG, OFF_BOOT_MODE} ;

initial begin : offset_checks
    for (int i = 0; i < NUM_OFFSET; i++) begin
        if (ALL_OFFSET[i][1:0] != 2'b00) $fatal(1, "gpio: register offset %0d (0x%03h) is not word aligned", i, ALL_OFFSET[i]) ;
        for (int j = i + 1; j < NUM_OFFSET; j++) begin
            if (ALL_OFFSET[i] == ALL_OFFSET[j]) $fatal(1, "gpio: register offsets %0d and %0d collide at 0x%03h", i, j, ALL_OFFSET[i]) ;
        end
    end
end
`endif

endmodule
