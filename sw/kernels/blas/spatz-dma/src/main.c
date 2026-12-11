// Copyright 2026 ETH Zurich and University of Bologna.
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

#include <snrt.h>
#include <stdint.h>
#include <stdio.h>

#include "data.h"

#define MICRO 1
#ifndef SNRT_SUPPORTS_VECTOR
int main() { return 0; }
#else

static inline void spatz_dma_wait_all(const uint32_t ch = 0) {
    asm volatile("fence" ::: "memory");
}

static inline void spatz_dma_start_1d(volatile void *dst, volatile void *src,
                                     size_t size, uint32_t ch = 0) {
    unsigned int vl;
    unsigned int avl = size / sizeof(uint64_t);
    uint64_t *d = (uint64_t *)dst;
    uint64_t *s = (uint64_t *)src;
    do {
        asm volatile("vsetvli %0, %1, e64, m8, ta, ma" : "=r"(vl) : "r"(avl));
        asm volatile("vle64.v v0, (%0)" : : "r"(s));
        asm volatile("vse64.v v0, (%0)" : : "r"(d));
        s += vl;
        d += vl;
        avl -= vl;
    } while (avl > 0);
}

static inline void spatz_dma_load_only(const volatile void *src, size_t size) {
    unsigned int vl;
    unsigned int avl = size / sizeof(uint64_t);
    const uint64_t *s = (const uint64_t *)src;
    do {
        asm volatile("vsetvli %0, %1, e64, m8, ta, ma" : "=r"(vl) : "r"(avl));
        asm volatile("vle64.v v0, (%0)" : : "r"(s) : "memory");
        s += vl;
        avl -= vl;
    } while (avl > 0);
}

static inline void spatz_dma_store_only(volatile void *dst, size_t size) {
    unsigned int vl;
    unsigned int avl = size / sizeof(uint64_t);
    uint64_t *d = (uint64_t *)dst;
    do {
        asm volatile("vsetvli %0, %1, e64, m8, ta, ma" : "=r"(vl) : "r"(avl));
        asm volatile("vse64.v v0, (%0)" : : "r"(d) : "memory");
        d += vl;
        avl -= vl;
    } while (avl > 0);
}


static void spatz_dma_aligned(void) {
    unsigned int t0, t1;
    double *local = (double *)snrt_l1_alloc_cluster_local(n * sizeof(double), 4096);

#if MICRO
    t0 = snrt_mcycle();
    spatz_dma_load_only(local, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] TCDM load-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_store_only(local, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] TCDM store-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_load_only(b, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] AXI load-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_store_only(b, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] AXI store-only cycles: %u\r\n", t1, t1 - t0);
#endif

    //t0 = snrt_mcycle();
    //spatz_dma_start_1d(local, a, 8 * 8 * sizeof(double));
    //spatz_dma_wait_all();
    //spatz_dma_start_1d(local, a + 8, 8 * 8 * sizeof(double));
    //spatz_dma_wait_all();
    //t1 = snrt_mcycle();
    //printf("[%u] DMA test cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_start_1d(local, a, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] DMA load cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_start_1d(a, local, n * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] DMA store cycles: %u\r\n", t1, t1 - t0);
}

int main() {
    if (snrt_is_dm_core()) {
        spatz_dma_aligned();
    }
    return 0;
}


#endif
