PROGRAM_NAME   := c_branch
REFERENCE_TRACE := 1
OPT            ?= -O3
EXTRA_OPT      ?= -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las
EXT            := imc
SRC_MODE       := all

SB_GUARD       := ISA_TEST_COMPRESS_BRANCH

IMEM_LENGTH    := 128k
DMEM_ORIGIN  := 0x80200000
DMEM_LENGTH    := 128k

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
