# BK-Forge SoC

BK-Forge is a 32-bit RISC-V microcontroller SoC built around a single-issue, in-order core.
This repository holds the RTL, the SoC testbench and the test programs for review.

## Features

- **Core:** single-issue in-order RISC-V, RV32IMAFC + Zicsr + Zifencei, Machine mode, PMP, performance counters
- **Memory:** 8 KB instruction cache, 8 KB data cache, on-chip RAM, boot ROM
- **Interconnect:** TileLink-UH crossbar with a general-purpose DMA controller
- **Interrupts:** PLIC and CLINT
- **Debug:** RISC-V debug module over JTAG (OpenOCD compatible)
- **Peripherals:** 4 UART, 4 timers, 2 QSPI, 2 SPI, 2 I2C, GPIO with pin multiplexing, CRC, video interface,
  system control with watchdog
- **Boot:** from UART, SPI flash (with microSD fallback), I2C EEPROM, or held for JTAG


## Benchmarks

| Benchmark | Result |
|---|---|
| CoreMark | 3.32 CoreMark/MHz |
| Dhrystone 2.1 | 1.59 DMIPS/MHz |
| Embench-IoT | cycle counts in `04_report/benchmark/embench.csv` |
| Synthesis (core only, SMIC 28 nm, ss corner) | about 688 MHz, 133,480 um^2 cell area |
| FPGA prototype (DE10, Cyclone V 5CSXFC6) | 34,631 ALMs (83 %), 401 RAM blocks, Fmax 18.96 MHz |

Benchmarks were simulated with GCC 15.1 `-O3` and zero memory latency. Reports are in `04_report/`.

## Layout

| Folder | Contents |
|---|---|
| `00_src/` | RTL, file list `00_src/rtl.f` |
| `01_bench/` | SoC testbench, device models and bus checkers, file list `01_bench/bench.f` |
| `02_test/` | Test programs, prebuilt images, build script |
| `03_sim/` | `run.sh` and the case list |
| `04_report/` | Synthesis, FPGA (Quartus) and benchmark reports |
| `05_fpga/de10/` | DE10 (Cyclone V) Quartus 18.1 project, board wrapper, memory cells, bitstream and Quartus reports (`output_files/`) |

## Running

Xcelium is required.

```
cd 03_sim
./run.sh FIBONACCI      # one test
./run.sh                # all tests
LIST=1 ./run.sh         # list the tests
```

Rebuilding the test programs needs a RISC-V GCC toolchain: `cd 02_test && ./build.sh`.
