PROGRAM_NAME   := float_load_store
REFERENCE_TRACE := 1
OPT            ?= -O3
EXTRA_OPT      ?= -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las
EXT            := imf_zca
PADSIZE        := 1024k

SB_FLEN        := 32
SPIKE_ARCH     := rv32imf_zca
SPIKE_PRIV     := m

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
