PROGRAM_NAME := wrong_path
REFERENCE_TRACE := 0
SRC_MODE     := single
STARTUP_OBJ  := wrong_path

EXT          := i
ZICSR        := 1

OPT          ?= -O0
EXTRA_OPT    ?=

RAM_BASE     := 0x80000000
PROG_START   := 0x80002000
PADSIZE      := 8M

IMEM_ORIGIN  := 0x80002000
IMEM_LENGTH  := 1k
DMEM_ORIGIN  := 0x80200000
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
