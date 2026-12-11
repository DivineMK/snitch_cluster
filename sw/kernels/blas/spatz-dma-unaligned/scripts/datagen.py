#!/usr/bin/env python3
# Copyright 2026 ETH Zurich and University of Bologna.
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

import sys

import numpy as np
import snitch.util.sim.data_utils as du


class SpatzDmaUnalignedDataGen(du.DataGen):
    def validate(self, **kwargs):
        assert kwargs['n_unaligned'] > 0
        du.validate_tcdm_footprint(kwargs['n_unaligned'] * 8 + 8 * 2)

    def emit_header(self, **kwargs):
        header = [super().emit_header()]
        self.validate(**kwargs)

        n_u = kwargs['n_unaligned']
        a_u = du.generate_random_array(n_u, prec="FP64", seed=2)
        b_u = du.generate_random_array(n_u, prec="FP64", seed=3)
        header += [du.format_scalar_definition(
            'extern const uint32_t', 'n_unaligned', n_u)]

        # A 64 B-aligned 8 B pad makes the next array start at 8 mod 64.
        # `aligned(8)` alone is only a minimum, so without the pad the linker
        # can still place the array on a 64 B boundary.
        header += [du.format_array_definition(
            'char', 'a_u_pad', np.ones(8, dtype=np.int8),
            alignment=64, section=kwargs['section'])]
        header += [du.format_array_definition(
            'double', 'a_u', a_u, alignment=8,
            section=kwargs['section'])]
        header += [du.format_array_definition(
            'char', 'b_u_pad', np.ones(8, dtype=np.int8),
            alignment=64, section=kwargs['section'])]
        header += [du.format_array_definition(
            'double', 'b_u', b_u, alignment=8,
            section=kwargs['section'])]
        return '\n\n'.join(header)


if __name__ == '__main__':
    sys.exit(SpatzDmaUnalignedDataGen().main())
