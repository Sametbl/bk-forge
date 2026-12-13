PROGRAM_NAME   := lr_sc
REFERENCE_TRACE := 1
OPT            ?= -O3
EXTRA_OPT      ?= -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las
EXT            := ima
PADSIZE        := 1024k
SPIKE_MEM      := 0x80000000:0x800000

SB_GUARD       := ISA_TEST_ATOMIC_LR_SC

IMEM_LENGTH    := 1016k
DMEM_LENGTH    := 1024k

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
