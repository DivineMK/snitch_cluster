#!/usr/bin/env python3
# Copyright 2026 ETH Zurich and University of Bologna.
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

import sys

import snitch.util.sim.data_utils as du


class SpatzDmaDataGen(du.DataGen):
    BURST_ALIGNMENT = 4096

    def validate(self, **kwargs):
        assert kwargs['n'] > 0
        du.validate_tcdm_footprint(kwargs['n'] * 8)

    def emit_header(self, **kwargs):
        header = [super().emit_header()]
        self.validate(**kwargs)

        n = kwargs['n']
        #pattern = np.repeat(np.arange(4, dtype=np.float64), 8)
        #values = np.tile(pattern, n // pattern.size)
        #values_b = values + 4.0

        a = du.generate_random_array(n, prec="FP64", seed=0)
        b = du.generate_random_array(n, prec="FP64", seed=1)
        header += [du.format_scalar_definition(
            'extern const uint32_t', 'n', n)]

        header += [du.format_array_definition(
            'double', 'a', a, alignment=self.BURST_ALIGNMENT,
            section=kwargs['section'])]
        header += [du.format_array_definition(
            'double', 'b', b, alignment=self.BURST_ALIGNMENT,
            section=kwargs['section'])]
        return '\n\n'.join(header)


if __name__ == '__main__':
    sys.exit(SpatzDmaDataGen().main())
