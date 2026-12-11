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

static inline int spatz_dma_single_element_test(void) {
    const volatile uint8_t *src = (const volatile uint8_t *)a_u + 1;
    volatile uint8_t *dst = (volatile uint8_t *)b_u + 1;
    unsigned int vl;

    // 4 B element at 9 mod 64 (rs1[2:0] != 0): single-element path.
    asm volatile("vsetvli %0, %1, e32, m1, ta, ma" : "=r"(vl) : "r"(1));
    asm volatile("vle32.v v0, (%0)" : : "r"(src) : "memory");
    asm volatile("vse32.v v0, (%0)" : : "r"(dst) : "memory");
    spatz_dma_wait_all();

    for (unsigned int i = 0; i < 4; i++)
        if (dst[i] != src[i])
            return 0;
    return 1;
}

static void spatz_dma_unaligned(void) {
    unsigned int t0, t1, copy_load, copy_store;

    uintptr_t next = (uintptr_t)snrt_l1_next();
    size_t pad = 64u - (next & 63u);
    (void)snrt_l1_alloc(pad + 8);
    double *local_u =
        (double *)snrt_l1_alloc(n_unaligned * sizeof(double));
    printf("local_u=%08x mod64=%u\r\n",
       (unsigned)(uintptr_t)local_u,
       (unsigned)((uintptr_t)local_u & 63u));
    printf("single-element unaligned test: %s\r\n",
       spatz_dma_single_element_test() ? "PASS" : "FAIL");

#ifdef MICRO
    t0 = snrt_mcycle();
    spatz_dma_load_only(local_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] TCDM unaligned load-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_store_only(local_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] TCDM unaligned store-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_load_only(b_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] DMA unaligned load-only cycles: %u\r\n", t1, t1 - t0);

    t0 = snrt_mcycle();
    spatz_dma_store_only(b_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    printf("[%u] DMA unaligned store-only cycles: %u\r\n", t1, t1 - t0);
#endif

    t0 = snrt_mcycle();
    spatz_dma_start_1d(local_u, a_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    copy_load = t1 - t0;
    printf("[%u] DMA unaligned load cycles: %u\r\n", t1, copy_load);

    t0 = snrt_mcycle();
    spatz_dma_start_1d(b_u, local_u, n_unaligned * sizeof(double));
    spatz_dma_wait_all();
    t1 = snrt_mcycle();
    copy_store = t1 - t0;
    printf("[%u] DMA unaligned store cycles: %u\r\n", t1, copy_store);
}

int main() {
    if (snrt_is_dm_core()) {
        spatz_dma_unaligned();
    }
    return 0;
}

#endif
