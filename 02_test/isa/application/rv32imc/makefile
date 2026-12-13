PROGRAM_NAME   := rv32imc
REFERENCE_TRACE := 1
OPT            ?= -O3
EXTRA_OPT      ?= -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las
EXT            := imc
SRC_MODE       := all
SPIKE_MEM      := 0x80000000:0x800000

RODATA_ORIGIN  := 0x00018000

TEST_COMMON := $(firstword $(wildcard \
    ../common/test_common.mk             \
    ../../common/test_common.mk          \
    ../../../common/test_common.mk       \
    ../../../../common/test_common.mk    \
    ../../../../../common/test_common.mk))
ifeq ($(TEST_COMMON),)
$(error no common/test_common.mk found above $(CURDIR))
endif
include $(TEST_COMMON)
