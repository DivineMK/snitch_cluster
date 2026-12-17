SIM_PATH := "target/sim/build/bin"
# Every simulation recipe passes CFG_OVERRIDE to every make invocation so a
# host-local cfg/lru.json cannot select a different configuration. Override the
# default by passing cfg after elf, e.g. `just vsim-verify elf cfg/spatz.json`.
# verilator recipes
vlt cfg:
        make CFG_OVERRIDE={{cfg}} verilator

# Run a prebuilt ELF (no verifier).
vlt-run elf cfg="cfg/spatz_dma_single_vlsu.json":
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        cd test && {{absolute_path(SIM_PATH)}}/snitch_cluster.vlt "{{absolute_path(elf)}}"

vlt-dbg elf cfg="cfg/spatz_dma_single_vlsu.json":
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        make CFG_OVERRIDE={{cfg}} verilator DEBUG=ON
        cd test && {{absolute_path(SIM_PATH)}}/snitch_cluster.vlt "{{absolute_path(elf)}}" --fst
vlt-verify elf cfg="cfg/spatz_dma_single_vlsu.json" verify_py="" sim_dir="test":
        make CFG_OVERRIDE={{cfg}} verilator DEBUG=ON
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        cd test && "{{absolute_path(if verify_py == '' { parent_directory(parent_directory(elf))/'scripts/verify.py' } else { verify_py })}}" {{absolute_path(SIM_PATH)}}/snitch_cluster.vlt "{{absolute_path(elf)}}" --fst
# vsim recipes
vsim cfg:
        make CFG_OVERRIDE={{cfg}} vsim -j

# Run a prebuilt ELF (no verifier).
vsim-run elf cfg="cfg/spatz_dma_single_vlsu.json":
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        make CFG_OVERRIDE={{cfg}} vsim-run BINARY="{{absolute_path(elf)}}" SIM_DIR=test

vsim-dbg elf cfg="cfg/spatz_dma_single_vlsu.json":
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        make CFG_OVERRIDE={{cfg}} vsim DEBUG=ON
        make CFG_OVERRIDE={{cfg}} vsim-run BINARY="{{absolute_path(elf)}}" SIM_DIR=test

vsim-gui elf cfg="cfg/spatz_dma_single_vlsu.json":
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        make CFG_OVERRIDE={{cfg}} clean-vsim
        make CFG_OVERRIDE={{cfg}} vsim DEBUG=ON
        make CFG_OVERRIDE={{cfg}} vsim-run BINARY="{{absolute_path(elf)}}" SIM_DIR=test DEBUG=ON

# Run a prebuilt ELF and check its results against the kernel's verify.py.
vsim-verify elf cfg="cfg/spatz_dma_single_vlsu.json" verify_py="" sim_dir="test":
        make CFG_OVERRIDE={{cfg}} vsim DEBUG=ON
        make CFG_OVERRIDE={{cfg}} "{{file_stem(elf)}}" DEBUG=ON
        make CFG_OVERRIDE={{cfg}} vsim-run BINARY="{{absolute_path(elf)}}" SIM_DIR="{{sim_dir}}" VERIFY_PY="{{absolute_path(if verify_py == '' { parent_directory(parent_directory(elf))/'scripts/verify.py' } else { verify_py })}}"
