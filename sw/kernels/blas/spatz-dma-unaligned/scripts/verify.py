#!/usr/bin/env python3
# Copyright 2026 ETH Zurich and University of Bologna.
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

import sys

from snitch.util.sim.verif_utils import Verifier


class SpatzDmaUnalignedVerifier(Verifier):
    OUTPUT_UIDS = ['b_u']

    def get_actual_results(self):
        return self.get_output_from_symbol('b_u', 'double')

    def get_expected_results(self):
        return self.get_input_from_symbol('a_u', 'double')

    def check_results(self, *args):
        return super().check_results(*args, atol=0)


if __name__ == '__main__':
    sys.exit(SpatzDmaUnalignedVerifier().main())
