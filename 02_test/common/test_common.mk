COMMON_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))

PROGRAM_NAME ?= $(notdir $(CURDIR))
REFERENCE_TRACE ?= 0

XLEN  ?= 32
EXT   ?= i
ZICSR ?= 1
BITMANIP ?= 0
VLEN  ?= 256

ABI := ilp32
TOOLCHAIN_PREFIX := riscv32-unknown-elf-

ARCH := rv$(XLEN)$(EXT)
ifeq ($(ZICSR),1)
  ARCH := $(ARCH)_zicsr
endif
ifeq ($(ZIFENCEI),1)
  ARCH := $(ARCH)_zifencei
endif
ifeq ($(BITMANIP),1)
  ARCH := $(ARCH)_zba_zbb_zbs
endif

RAM_BASE   ?= 0x80000000
PROG_START ?= 0x80002000
PADSIZE    ?= 512k
HEX_PAD_PREFIX ?= $$(( $(PROG_START) - $(RAM_BASE) ))

STARTUP_OBJ   ?= $(PROGRAM_NAME)
IMEM_ORIGIN   ?= 0x80002000
IMEM_LENGTH   ?= 448k
DMEM_ORIGIN   ?= 0x80200000
DMEM_LENGTH   ?= 512k
RODATA_ORIGIN ?= 0x00008000

CC       := $(TOOLCHAIN_PREFIX)gcc
OBJCOPY  := $(TOOLCHAIN_PREFIX)objcopy
STRIPELF := $(TOOLCHAIN_PREFIX)strip

SPIKE           ?= spike
SPIKE_PRIV      ?= msu
SPIKE_RAM_SIZE  ?= 0x800000
SPIKE_MEM       ?= $(RAM_BASE):$(SPIKE_RAM_SIZE)
SPIKE_ARCH      ?= $(ARCH)
SPIKE_INSTRS    ?= 1000000
SPIKE_FLAGS     := --isa=$(SPIKE_ARCH) --priv=$(SPIKE_PRIV) -m$(SPIKE_MEM) --log-commits
ifneq ($(SPIKE_INSTRS),)
SPIKE_FLAGS += --instructions=$(SPIKE_INSTRS)
endif

ROOT_DIR  := .
SRC_DIR   := $(ROOT_DIR)/src
BUILD_DIR := $(ROOT_DIR)/build

INC_DIRS  := $(ROOT_DIR)/
INC_DIRS  += $(shell find $(SRC_DIR) -type d 2>/dev/null)
INC_FLAGS := $(addprefix -I,$(INC_DIRS))

PLATFORM ?= 0
ifeq ($(PLATFORM),1)
  PLAT_DIR  := $(COMMON_DIR)/platform
  PLAT_OBJS := $(BUILD_DIR)/platform/crt0.o        \
               $(BUILD_DIR)/platform/bkf_soc.o     \
               $(BUILD_DIR)/platform/bkf_printf.o
  PLAT_OBJS += $(foreach p,$(PLAT_EXTRA),$(BUILD_DIR)/platform/$(p).o)
  INC_FLAGS += -I$(PLAT_DIR)
  ADD_FLAGS += -fno-math-errno
  ADD_FLAGS += -msmall-data-limit=0
  ADD_FLAGS += '-DBKF_ARCH_STR="$(ARCH)"'
  ADD_FLAGS += '-DBKF_OPT_STR="$(strip $(OPT) $(EXTRA_OPT))"'
  ADD_FLAGS += -DCLOCK_FREQ_HZ=$(CLOCK_FREQ_HZ)
  STACK_SIZE ?= 32768
endif

CLOCK_FREQ_HZ ?= 500000000
STACK_SIZE    ?= 16384

SRC_MODE ?= single
ifeq ($(SRC_MODE),all)
  SRCS = $(shell find ./src -name '*.c' -or -name '*.S' 2>/dev/null)
  OBJS = $(patsubst .%.c, $(BUILD_DIR)%.o, \
         $(patsubst .%.S, $(BUILD_DIR)%.o, $(SRCS)))
else
  SRCS = $(SRC_DIR)/$(PROGRAM_NAME).S
  OBJS = $(BUILD_DIR)/src/$(PROGRAM_NAME).o
endif
OBJS += $(PLAT_OBJS)

LDS_LOCAL := $(wildcard $(SRC_DIR)/*.lds)
ifeq ($(PLATFORM),1)
  LDS_TMPL := $(COMMON_DIR)/platform/soc.lds.in
else
  LDS_TMPL := $(COMMON_DIR)/linker.lds.in
endif
ifeq ($(LDS_LOCAL),)
  LDS := $(BUILD_DIR)/linker.lds
else
  LDS := $(LDS_LOCAL)
endif

ASM_MACRO ?= -D__ASSEMBLY__=1

ifeq ($(origin OPT),undefined)
  $(error OPT must be defined before including test_common.mk)
endif
ifeq ($(origin EXTRA_OPT),undefined)
  $(error EXTRA_OPT must be defined before including test_common.mk)
endif

COMMON_FLAGS := $(strip $(OPT) $(EXTRA_OPT))
FLAGS_STR     = "$(COMMON_FLAGS)"

CFLAGS += $(COMMON_FLAGS) -g -fverbose-asm
CFLAGS += -static -std=gnu99 -fno-common -fno-builtin-printf -DTCM=$(TCM)
CFLAGS += -march=$(ARCH) -mabi=$(ABI) -Wa,-march=$(ARCH)
CFLAGS += -DFLAGS_STR=\"$(FLAGS_STR)\"
CFLAGS += -DVLEN=$(VLEN) -DXLEN=$(XLEN)
CFLAGS += -DITERATIONS=$(ITERATIONS) -DPERFORMANCE_RUN=1 -DBARE_METAL=1
CFLAGS += $(ADD_FLAGS)

ASFLAGS := -g -static -march=$(ARCH) -mabi=$(ABI) -Wa,-march=$(ARCH)
ASFLAGS += -DVLEN=$(VLEN) -DXLEN=$(XLEN)

LDFLAGS ?= -nostartfiles -nostdlib -lc -lgcc -march=$(ARCH) -mabi=$(ABI)

VPATH += $(ROOT_DIR) $(SRC_DIR) $(INC_DIRS)

SB_FLOAT ?= 1
SB_FLEN  ?= 32
ifeq ($(SB_FLOAT),0)
  SB_FLOAT_ARGS := --no-float
endif
SB_STOP_AT_EXCEPTION ?= 1
ifeq ($(SB_STOP_AT_EXCEPTION),0)
  SB_EXC_ARGS := --no-stop-at-exception
endif

BUILD_PRODUCTS := $(BUILD_DIR)/$(PROGRAM_NAME)_1b.hex
ifeq ($(REFERENCE_TRACE),1)
BUILD_PRODUCTS += $(BUILD_DIR)/$(PROGRAM_NAME).trace
endif

.PHONY: all build clean trace
all: clean build

build: $(BUILD_PRODUCTS)

clean:
	@rm -r -f $(BUILD_DIR)

trace: $(BUILD_DIR)/$(PROGRAM_NAME).trace

$(BUILD_DIR)/$(PROGRAM_NAME)_spike.log: $(BUILD_DIR)/$(PROGRAM_NAME)_dbg.elf
	$(SPIKE) $(SPIKE_FLAGS) -l $< 2> $@

$(BUILD_DIR)/$(PROGRAM_NAME)_trace.txt: $(BUILD_DIR)/$(PROGRAM_NAME)_spike.log
	python3 $(COMMON_DIR)/spike_log_to_csv.py $< $@ --skip-boot 5 --xlen $(XLEN) --csr-allow 'all' --csr-deny ''

$(BUILD_DIR)/$(PROGRAM_NAME).trace: $(BUILD_DIR)/$(PROGRAM_NAME)_trace.txt
	python3 $(COMMON_DIR)/spike_to_scoreboard.py $< runtime_trace $@ \
	        --runtime-trace --progname isa_test_$(PROGRAM_NAME) \
	        --xlen $(XLEN) --flen $(SB_FLEN) --csr-allow 'all' --csr-deny '' \
	        $(SB_FLOAT_ARGS) $(SB_EXC_ARGS)

$(BUILD_DIR)/linker.lds: $(LDS_TMPL)
	@mkdir -p $(dir $@)
	@sed -e 's|@STARTUP_OBJ@|$(STARTUP_OBJ)|g'     \
	     -e 's|@IMEM_ORIGIN@|$(IMEM_ORIGIN)|g'     \
	     -e 's|@IMEM_LENGTH@|$(IMEM_LENGTH)|g'     \
	     -e 's|@DMEM_ORIGIN@|$(DMEM_ORIGIN)|g'     \
	     -e 's|@DMEM_LENGTH@|$(DMEM_LENGTH)|g'     \
	     -e 's|@RODATA_ORIGIN@|$(RODATA_ORIGIN)|g' \
	     -e 's|@STACK_SIZE@|$(STACK_SIZE)|g'       \
	     $< > $@

$(BUILD_DIR)/%.o : %.S
	@mkdir -p $(dir $@)
	$(CC) $(ASFLAGS) $(ASM_MACRO) $(INC_FLAGS) -c $< -o $@

$(BUILD_DIR)/%.o : %.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(INC_FLAGS) -c $< -o $@

$(BUILD_DIR)/platform/%.o : $(PLAT_DIR)/%.S
	@mkdir -p $(dir $@)
	$(CC) $(ASFLAGS) $(ASM_MACRO) $(INC_FLAGS) -c $< -o $@

$(BUILD_DIR)/platform/%.o : $(PLAT_DIR)/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(INC_FLAGS) -c $< -o $@

$(BUILD_DIR)/$(PROGRAM_NAME)_dbg.elf : $(LDS) $(OBJS)
	@mkdir -p $(dir $@)
	$(CC) -o $@ -T $^ $(LDFLAGS)

$(BUILD_DIR)/$(PROGRAM_NAME).elf : $(BUILD_DIR)/$(PROGRAM_NAME)_dbg.elf
	cp $< $@
	$(STRIPELF) $@

$(BUILD_DIR)/$(PROGRAM_NAME).bin: $(BUILD_DIR)/$(PROGRAM_NAME).elf
	$(OBJCOPY) -O binary $^ $@

$(BUILD_DIR)/$(PROGRAM_NAME)_padded.bin: $(BUILD_DIR)/$(PROGRAM_NAME).bin
	dd if=/dev/zero bs=1 count=$$(( $(HEX_PAD_PREFIX) )) of=$(BUILD_DIR)/tmp.bin
	cat $< >> $(BUILD_DIR)/tmp.bin
	dd if=/dev/zero bs=$(PADSIZE) count=1 >> $(BUILD_DIR)/tmp.bin
	dd if=$(BUILD_DIR)/tmp.bin bs=$(PADSIZE) count=1 > $@
	rm -f $(BUILD_DIR)/tmp.bin

$(BUILD_DIR)/$(PROGRAM_NAME)_1b.hex: $(BUILD_DIR)/$(PROGRAM_NAME)_padded.bin
	hexdump -v -e '1/1 "%02x" "\n"' $< > $@
