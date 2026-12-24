// Copyright 2026 ETH Zurich and University of Bologna.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

#include <snrt.h>

// Match the upstream exception branch without enabling the parent runtime's
// incomplete global interrupt setup. No asynchronous interrupts are used here.
extern "C" void rv64uv_isr(void) {
  if ((read_csr(mcause) & MCAUSE_INTERRUPT) == 0)
    snrt_exit(0xBAD);
}
