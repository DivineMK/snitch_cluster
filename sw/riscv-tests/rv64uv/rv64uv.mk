# Copyright 2026 ETH Zurich and University of Bologna.
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

# Spatz RV64UV tests. Source selection is deliberately globbed: this directory
# must contain only the tests to build. Do not put experimental sources here.
# The initial import tracks 114 tests from spatz_vpu 3392eb19. Twenty further
# tests come from parent Spatz 2972061d, for its complete 134-test manifest.

RV64UV_DIR := $(SN_ROOT)/sw/riscv-tests/rv64uv
RV64UV_BUILDDIR ?= $(RV64UV_DIR)/build
RV64UV_ENABLED ?= $(if $(findstring -march=rv32imafdv,$(SN_RISCV_CFLAGS)),1,0)
RV64UV_TEST_ALL_CORES ?= 0

# Match upstream Spatz's toolchain-llvm.cmake. These names intentionally stay
# identical to the upstream CMake variables so the configuration can be
# compared directly rather than maintained as a second flag set.
ELEN ?= 64
ifeq ($(ELEN),32)
SPATZ_MARCH_SCALAR ?= rv32imaf_zfh_xdma_xsmallfloatb_xsmallfloath_xrrpost_xvfx_xvfwdotp
SPATZ_MARCH_VECTOR ?= rv32imaf_zve32f_zfh_xdma_xsmallfloatb_xsmallfloath_xrrpost_xvfx_xvfwdotp
SPATZ_MABI ?= ilp32f
else ifeq ($(ELEN),64)
SPATZ_MARCH_SCALAR ?= rv32imafd_zfh_xdma_xsmallfloatb_xsmallfloath_xrrpost_xvfx_xvfwdotp
SPATZ_MARCH_VECTOR ?= rv32imafdv_zfh_xdma_xsmallfloatb_xsmallfloath_xrrpost_xvfx_xvfwdotp
SPATZ_MABI ?= ilp32d
else
$(error RV64UV: unsupported ELEN=$(ELEN))
endif
SPATZ_MARCH_ENCODE_ALL ?= rv32imafdv_zfh_xdma_xsmallfloatb_xsmallfloath_xrrpost_xvfx_xvfwdotp

RV64UV_CXX = $(SN_RISCV_CXX)
RV64UV_CFLAGS = -O3 -g -ffunction-sections
RV64UV_CFLAGS += -mcmodel=small -ffast-math -fno-builtin-printf -fno-common -falign-loops=16
RV64UV_CFLAGS += -Wextra -static -mno-relax -mno-implicit-float
RV64UV_CFLAGS += -fno-vectorize -fno-slp-vectorize -mllvm -scalable-vectorization=off
RV64UV_CFLAGS += -mllvm -combiner-store-merging=false -mllvm -disable-vector-combine
RV64UV_CFLAGS += -march=$(SPATZ_MARCH_ENCODE_ALL) -mabi=$(SPATZ_MABI) -DELEN=$(ELEN)
# snRuntime's C++ default arguments require a C++ driver, but these upstream C
# tests intentionally use C's implicit narrowing in constant initializers.
RV64UV_CFLAGS += -Wno-c++11-narrowing -Wno-narrowing
RV64UV_CFLAGS += $(addprefix -I,$(SN_RUNTIME_INCDIRS) $(RV64UV_DIR)/include $(SN_ROOT)/sw/deps/riscv-opcodes)
ifneq ($(RV64UV_TEST_ALL_CORES),0)
RV64UV_CFLAGS += -DRV64UV_TEST_ALL_CORES=1
endif

RV64UV_LDFLAGS = -static -mcmodel=small -fuse-ld=$(SN_RISCV_LD) -nostartfiles
RV64UV_LDFLAGS += -march=$(SPATZ_MARCH_SCALAR) -mabi=$(SPATZ_MABI) -nostdlib++
RV64UV_LDFLAGS += -ffast-math -fno-common -fno-builtin-printf --rtlib=compiler-rt
RV64UV_LDFLAGS += -Wl,-z,norelro -Wl,--gc-sections -Wl,--no-relax -lm

SN_RUNTIME_BASE_LD = $(SN_RUNTIME_DIR)/base.ld
SN_RUNTIME_MEMORY_LD ?= $(SN_RUNTIME_SRCDIR)/memory.ld
RV64UV_RUNTIME_LDFLAGS = -L$(dir $(SN_RUNTIME_MEMORY_LD)) -T$(SN_RUNTIME_BASE_LD)
RV64UV_RUNTIME_LDFLAGS += -L$(SN_RUNTIME_BUILDDIR) -lsnRuntime

RV64UV_SOURCES = $(wildcard $(RV64UV_DIR)/*.c)
RV64UV_TEST_NAMES = $(basename $(notdir $(RV64UV_SOURCES)))
RV64UV_TEST_ELFS = $(addprefix $(RV64UV_BUILDDIR)/,$(addsuffix .elf,$(RV64UV_TEST_NAMES)))
RV64UV_TEST_DEPS = $(addprefix $(RV64UV_BUILDDIR)/,$(addsuffix .d,$(RV64UV_TEST_NAMES)))
RV64UV_TEST_DUMPS = $(addprefix $(RV64UV_BUILDDIR)/,$(addsuffix .dump,$(RV64UV_TEST_NAMES)))
RV64UV_TEST_OUTPUTS = $(RV64UV_TEST_ELFS)
ifeq ($(DEBUG),ON)
RV64UV_TEST_OUTPUTS += $(RV64UV_TEST_DUMPS)
endif

RV64UV_MACRO_HEADERS = $(wildcard $(RV64UV_DIR)/include/*.h)
RV64UV_RUNTIME_LD_DEPS = $(SN_RUNTIME_MEMORY_LD) $(SN_RUNTIME_BASE_LD) $(SN_RUNTIME_LIB)
RV64UV_TRAP_OBJECTS = $(RV64UV_BUILDDIR)/trap.o $(RV64UV_BUILDDIR)/trap_asm.o

ifeq ($(RV64UV_ENABLED),1)
.PHONY: $(RV64UV_TEST_NAMES)
$(RV64UV_TEST_NAMES): %: $(RV64UV_BUILDDIR)/%.elf | $(RV64UV_BUILDDIR)

sn-riscv-tests: $(RV64UV_TEST_OUTPUTS)
endif
sn-clean-riscv-tests: clean-rv64uv

.PHONY: clean-rv64uv
clean-rv64uv:
	rm -rf $(RV64UV_BUILDDIR)

$(RV64UV_BUILDDIR):
	mkdir -p $@

$(RV64UV_BUILDDIR)/%.d: $(RV64UV_DIR)/%.c $(SN_TOOLCHAIN_MK) $(RV64UV_MACRO_HEADERS) | $(RV64UV_BUILDDIR)
	$(RV64UV_CXX) $(RV64UV_CFLAGS) -MM -MT '$(SN_ROOT)/sw/riscv-tests/rv64uv/build/$(@F:.d=.elf)' -x c++ $< > $@

$(RV64UV_BUILDDIR)/%.o: $(RV64UV_DIR)/%.c $(RV64UV_BUILDDIR)/%.d $(RV64UV_MACRO_HEADERS) | $(RV64UV_BUILDDIR)
	$(RV64UV_CXX) $(RV64UV_CFLAGS) -x c++ -c $< -o $@

$(RV64UV_BUILDDIR)/trap.o: $(RV64UV_DIR)/support/trap.c $(RV64UV_MACRO_HEADERS) | $(RV64UV_BUILDDIR)
	$(RV64UV_CXX) $(RV64UV_CFLAGS) -x c++ -c $(RV64UV_DIR)/support/trap.c -o $@

$(RV64UV_BUILDDIR)/trap_asm.o: $(RV64UV_DIR)/support/trap.S | $(RV64UV_BUILDDIR)
	$(RV64UV_CXX) $(RV64UV_CFLAGS) -x assembler-with-cpp -c $(RV64UV_DIR)/support/trap.S -o $@

# Object compilation uses SPATZ_MARCH_ENCODE_ALL. Linking follows upstream and
# uses SPATZ_MARCH_SCALAR, so the two march values must not be conflated.
$(RV64UV_BUILDDIR)/%.elf: $(RV64UV_BUILDDIR)/%.o $(RV64UV_RUNTIME_LD_DEPS) $(RV64UV_TRAP_OBJECTS) | $(RV64UV_BUILDDIR) sn-runtime
	$(RV64UV_CXX) $(RV64UV_LDFLAGS) $(RV64UV_RUNTIME_LDFLAGS) $< $(RV64UV_TRAP_OBJECTS) -o $@

$(RV64UV_BUILDDIR)/%.dump: $(RV64UV_BUILDDIR)/%.elf | $(RV64UV_BUILDDIR)
	$(SN_RISCV_OBJDUMP) $(SN_RISCV_OBJDUMP_FLAGS) $< > $@

$(RV64UV_TEST_DEPS): | $(SN_RUNTIME_HAL_HDRS)
SN_DEPS += $(RV64UV_TEST_DEPS)
