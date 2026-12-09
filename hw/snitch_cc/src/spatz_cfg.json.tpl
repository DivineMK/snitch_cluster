// Copyright 2026 ETH Zurich and University of Bologna.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
// SPDX-License-Identifier: SHL-0.51

<%!
    import dataclasses
    import json

    def _default(obj):
        if dataclasses.is_dataclass(obj):
            return dataclasses.asdict(obj)
        return vars(obj)
%>\
<%
    cores = cfg['cluster']['cores']
    rvv_cores = [c for c in cores if c['isa_parsed'].v] or [cores[0]]
    spatz_cores = [{**c['spatz'], 'dual_vlsu': c['spatz_dual_vlsu']} for c in rvv_cores]
%>\
${json.dumps(
    {'spatz_cores': spatz_cores},
    indent=4,
    default=_default
)}
