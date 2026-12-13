/*
 * Filename    : bench_defines.svh
 * Module Name : bench_defines
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Bench configuration macros.
 */

`ifndef BENCH_DEFINES_SVH
`define BENCH_DEFINES_SVH

`include "global_defines.svh"

`ifdef BENCH_COREMARK
`define COREMARK_TEST
`else
`ifdef BENCH_C_PROGRAM
`define C_PROGRAM_TEST
`endif
`endif

`ifndef WAVE
`ifndef NO_WAVE
`define WAVE
`endif
`endif

`ifndef RUNTIME_CYCLES
`define RUNTIME_CYCLES 3_000_000
`endif
`ifndef TB_MEM_LATENCY_MAX
`define TB_MEM_LATENCY_MAX 0
`endif
`ifndef TB_MEM_LATENCY_RAND
`define TB_MEM_LATENCY_RAND 0
`endif

`ifndef SIM_HEARTBEAT_CYCLES
`define SIM_HEARTBEAT_CYCLES 100_000
`endif

`ifndef SIM_STALL_LIMIT
`define SIM_STALL_LIMIT 100_000
`endif

`define COLOR_RESET   "\033[0m"
`define COLOR_RED     "\033[0;31m"
`define COLOR_GREEN   "\033[0;32m"
`define COLOR_YELLOW  "\033[0;33m"
`define COLOR_CYAN    "\033[0;36m"
`define BOLD_RED      "\033[1;31m"
`define BOLD_GREEN    "\033[1;32m"
`define BOLD_YELLOW   "\033[1;33m"

`define SB_XLEN 32

`define SB_FLEN 32

`ifndef TB_SDRAM_CLOCK_HZ
`define TB_SDRAM_CLOCK_HZ 50000000
`endif
`define RAM_ADDR_WIDTH  `SOC_RAM_SIM_SIZE_BITS

`define SIM_HALT_ADDR   32'h1000_FFF0
`define SIM_HALT_MAGIC  32'h0000_00AA

`define SIM_IRQ_ADDR    32'h1000_FFE0

`define SIM_SYSCTL_ADDR 32'h1000_FFD8

`define SIM_STAT_ADDR   32'h1000_FFE8

`define SIM_BUSERR_ADDR 32'h1000_FF00

`define SIM_PAD_ADDR    32'h1000_FFC0

`define SIM_QSPI_ADDR   32'h1000_FFB0

`define SIM_DEAD_ADDR   32'h1000_FF80

`define CLK_DUR     2
`define RST_DUR     10

`define TRACE_CORE_PATH  u_soc.u_core
`define SB_CORE_PATH     u_soc.u_core

`define SB_CSR(name) `SB_CORE_PATH.u_core_execute.u_csr_regfile.u_csr_``name

`define CORE_RETIRE_COUNT(path) ({1'b0, path.instr_retired})

`ifdef ISA_TEST_FP_HALT
`define SB_SKIP_FFLAGS_TAP
`endif

`ifdef ISA_TEST_AUTH_CHANGE
`define SB_SKIP_TRAP_CSR_TAPS
`endif

`ifdef SIM_BOOT_ROM_LOADER
`define TB_RESET_VECTOR `SOC_BOOT_ROM_BASE_ADDR
`else
`define TB_RESET_VECTOR `PROG_START_ADDR
`endif

`ifndef TB_UART_BIT_CLKS
`define TB_UART_BIT_CLKS 16
`endif

`ifndef PROGRAMFILE
`define PROGRAMFILE ""
`endif

`ifndef TRACEFILE
`define TRACEFILE ""
`endif

`ifdef ISA_TEST_WRONG_PATH
`define SPECULATION_TEST
`endif

`ifndef SPECULATION_TEST
`ifndef COREMARK_TEST
`ifndef C_PROGRAM_TEST
`define ISA_TEST
`endif
`endif
`endif

`ifdef COREMARK_TEST
`define SELF_HALTING_TEST
`else
`ifdef C_PROGRAM_TEST
`define SELF_HALTING_TEST
`else
`ifdef SPECULATION_TEST
`define SELF_HALTING_TEST
`endif
`endif
`endif

`endif
