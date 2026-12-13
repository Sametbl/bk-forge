PROGRAM_NAME := sysctl_reset

PLATFORM     := 1

SRC_MODE     := all

EXT          := imafc
ZICSR        := 1
ZIFENCEI     := 1

OPT          := -O2
EXTRA_OPT    := -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las

PROG_START   := 0x80002000
PADSIZE      := 512k

IMEM_ORIGIN  := 0x80002000
IMEM_LENGTH  := 248k
DMEM_ORIGIN  := 0x80040000
DMEM_LENGTH  := 512k

SB_PKG       := 0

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
