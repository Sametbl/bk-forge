set root [file normalize [file join [file dirname [info script]] ../..]]
set_global_assignment -name VERILOG_MACRO FPGA_DE10
set_global_assignment -name SEARCH_PATH [file join $root 00_src include]
set_global_assignment -name SYSTEMVERILOG_FILE rtl/soc_de10_bkforce_wrapper.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/vga_timing.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/vga_framebuffer.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/vga_peripheral.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/soc_boot_rom_de10_tl.sv
set fh [open [file join $root 00_src rtl.f] r]
foreach line [split [read $fh] "\n"] {
    set line [string trim $line]
    if {[regexp {^\$BKF_ROOT/(00_src/.*\.sv)$} $line match rel]} {
        set_global_assignment -name SYSTEMVERILOG_FILE [file join $root $rel]
    }
}
close $fh
unset root fh
