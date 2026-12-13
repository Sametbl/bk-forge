PROGRAM_NAME   := rand_pairs
REFERENCE_TRACE := 1
OPT            ?= -O2
EXTRA_OPT      ?=
EXT            := imc
SRC_MODE       := all
SPIKE_MEM      := 0x80000000:0x800000
SPIKE_INSTRS   := 200000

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
