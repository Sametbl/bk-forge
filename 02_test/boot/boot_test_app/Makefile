CROSS_COMPILE ?= riscv32-unknown-elf-
CC      := $(CROSS_COMPILE)gcc
OBJCOPY := $(CROSS_COMPILE)objcopy

COMMONFLAGS := -march=rv32imac_zicsr_zifencei -mabi=ilp32 -Os -g \
               -ffreestanding -fno-builtin -fno-common -fdata-sections \
               -ffunction-sections -msmall-data-limit=0 -Wall -Wextra -Werror
LDFLAGS     := -nostdlib -nostartfiles -Wl,--gc-sections -Wl,--build-id=none -T linker.lds
SOURCES     := src/start.S src/app.c

.PHONY: all clean
all: build/boot_test_app_sim.bin

build/boot_test_app_sim.elf: $(SOURCES) src/test_table.h linker.lds Makefile
	@mkdir -p build
	$(CC) $(COMMONFLAGS) -DSIM_HALT $(SOURCES) $(LDFLAGS) -o $@

build/%.bin: build/%.elf
	$(OBJCOPY) -O binary $< $@

clean:
	rm -r -f build
