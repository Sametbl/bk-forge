PROGRAM_NAME := semihost_hello
ADD_FLAGS    += -DSH_BAD_MARKER

PLATFORM     := 1
PLAT_EXTRA   := semihost
SRC_MODE     := all

EXT          := imafc
ZICSR        := 1

OPT          := -O1
EXTRA_OPT    := -g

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
