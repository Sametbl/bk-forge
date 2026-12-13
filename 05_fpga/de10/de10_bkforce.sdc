create_clock -name CLOCK_50 -period 20.000 [get_ports {CLOCK_50}]

create_generated_clock -name SOC_CLK -source [get_ports {CLOCK_50}] -divide_by 4 \
    [get_pins -hierarchical {*soc_clock_divider_q[1]|q}]

create_generated_clock -name VGA_PIXEL_CLK -source [get_ports {CLOCK_50}] -divide_by 2 \
    [get_pins -hierarchical {*vga_clock_divider_q|q}]

create_generated_clock -name VGA_DAC_CLK \
    -source [get_pins -hierarchical {*vga_clock_divider_q|q}] -invert \
    [get_ports {VGA_CLK}]

if {[get_collection_size [get_ports {DRAM_CLK}]] > 0} {
    create_generated_clock -name SDRAM_CLK -source [get_pins -hierarchical {*soc_clock_divider_q[1]|q}] \
        -invert [get_ports {DRAM_CLK}]
    set_output_delay -clock SDRAM_CLK -max 7.000 \
        [get_ports {DRAM_ADDR[*] DRAM_BA[*] DRAM_CAS_N DRAM_CKE DRAM_CS_N DRAM_LDQM DRAM_RAS_N DRAM_UDQM DRAM_WE_N DRAM_DQ[*]}]
    set_output_delay -clock SDRAM_CLK -min -2.000 \
        [get_ports {DRAM_ADDR[*] DRAM_BA[*] DRAM_CAS_N DRAM_CKE DRAM_CS_N DRAM_LDQM DRAM_RAS_N DRAM_UDQM DRAM_WE_N DRAM_DQ[*]}]
    set_input_delay -clock SDRAM_CLK -max 15.000 [get_ports {DRAM_DQ[*]}]
    set_input_delay -clock SDRAM_CLK -min 0.000 [get_ports {DRAM_DQ[*]}]
}
set_output_delay -clock VGA_DAC_CLK -max 5.000 \
    [get_ports {VGA_R[*] VGA_G[*] VGA_B[*] VGA_BLANK_N VGA_HS VGA_VS VGA_SYNC_N}]
set_output_delay -clock VGA_DAC_CLK -min 0.000 \
    [get_ports {VGA_R[*] VGA_G[*] VGA_B[*] VGA_BLANK_N VGA_HS VGA_VS VGA_SYNC_N}]

set_clock_groups -asynchronous -group [get_clocks {SOC_CLK}] \
    -group [get_clocks {VGA_PIXEL_CLK VGA_DAC_CLK}]

set_false_path -from [get_ports {KEY[*]}]
set_false_path -from [get_ports {SW[*]}]
set_false_path -from [get_ports {GPIO[*]}]

create_clock -name JTAG_TCK -period 100.000 [get_ports {GPIO[32]}]
set_clock_groups -asynchronous -group [get_clocks {SOC_CLK}] -group [get_clocks {JTAG_TCK}]
set_false_path -to [get_ports {GPIO[35]}]
