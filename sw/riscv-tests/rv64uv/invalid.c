// Copyright 2026 ETH Zurich and University of Bologna.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
// SPDX-License-Identifier: SHL-0.51
//
// Author: Kai Berszin <kberszin@iis.ee.ethz.ch>

#include "vector_macros.h"
#include "trap.h"

int main(void) {
  RV64UV_CORE_GUARD();
  rv64uv_trap_init();

  __asm__ volatile (".word 0x00000000");

  return 0;
}
