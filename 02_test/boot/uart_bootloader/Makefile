CROSS_COMPILE ?= riscv32-unknown-elf-
CC      := $(CROSS_COMPILE)gcc
OBJCOPY := $(CROSS_COMPILE)objcopy
PYTHON  ?= python3

BUILD       := build
COMMONFLAGS := -march=rv32imac_zicsr_zifencei -mabi=ilp32 -Os -g \
               -ffreestanding -fno-builtin -fno-common -fdata-sections \
               -ffunction-sections -msmall-data-limit=0 \
               -Wall -Wextra -Werror
LDFLAGS     := -nostdlib -nostartfiles -Wl,--gc-sections \
               -Wl,--build-id=none -T linker.lds
SOURCES     := src/start.S src/bootloader.c src/boot_media.c

.PHONY: all sim chip clean
all: sim chip

sim: $(BUILD)/uart_bootloader_sim_1b.hex

chip: $(BUILD)/uart_bootloader_chip_1b.hex

$(BUILD)/uart_bootloader_sim.elf: $(SOURCES) src/boot_common.h linker.lds Makefile
	@mkdir -p $(BUILD)
	$(CC) $(COMMONFLAGS) -DBOOT_CLK_HZ=12500000u -DUART_IBRD_VALUE=1 -DUART_FBRD_VALUE=0 \
		-DINDICATOR_ON_TICKS=128u -DINDICATOR_OFF_TICKS=64u \
		-DCOMMAND_IDLE_TICKS=1024u \
		$(SOURCES) $(LDFLAGS) -o $@

$(BUILD)/uart_bootloader_chip.elf: $(SOURCES) src/boot_common.h linker.lds Makefile
	@mkdir -p $(BUILD)
	$(CC) $(COMMONFLAGS) $(SOURCES) $(LDFLAGS) -o $@

$(BUILD)/%.bin: $(BUILD)/%.elf
	$(OBJCOPY) -O binary $< $@

$(BUILD)/%_1b.hex: $(BUILD)/%.bin
	$(PYTHON) ../bin_to_hex.py $< --byte-hex $@ --word-hex $(BUILD)/$*_4b.hex

clean:
	rm -r -f $(BUILD)
