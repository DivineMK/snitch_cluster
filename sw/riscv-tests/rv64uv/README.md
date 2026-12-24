# Spatz RV64UV tests for snitch_cluster

The initial 114 imported sources are the `add_snitch_test` entries from
`spatz_vpu` commit `3392eb19f0a561cae87648fe6a603ab87b2a82ca`. Twenty additional
sources (`scalar`, `vcompress`, `vfdiv`, `vfsqrt`, `vluxei`, `vmseq`, `vmsgt`,
`vmsgtu`, `vmsle`, `vmsleu`, `vmslt`, `vmsltu`, `vmsne`, `vsadd`, `vsaddu`,
`vsetivli`, `vsetvl`, `vsoxei`, `vssub`, and `vssubu`) come from parent Spatz
`2972061ddb4b51666ae5f3b2a5399a78c32f2ef1`. Nineteen files are byte-identical;
`vcompress.c` differs only by trimming upstream trailing whitespace to pass the
repository diff check. Together these are
that parent revision's complete 134-test `riscvTests/CMakeLists.txt` manifest.
Temporary or unregistered files from the Spatz working checkout are not part of
this directory's globbed suite. Keep this directory free of experimental `.c`
files if you want globbing to select them.

## Build and core mode

```sh
make CFG_OVERRIDE=cfg/spatz.json sn-riscv-tests -j
```

This builds both the stock and Spatz ISA test suites without also building
unrelated kernels that may require ISA extensions absent from `cfg/spatz.json`.
For only this suite on the remote build mirror, the absolute targets in
`RV64UV_TEST_ELFS` are also available.

`rv64uv.mk` is included unconditionally, but tests build only when the
configuration's generated toolchain march contains `rv32imafdv`. `ELEN` defaults
to 64 and switches to the Spatz rv32/64 compile and link options. The names
`SPATZ_MARCH_SCALAR`, `SPATZ_MARCH_VECTOR`, `SPATZ_MARCH_ENCODE_ALL`,
`SPATZ_MABI`, and `ELEN` mirror `sw/cmake/toolchain-llvm.cmake`.

- Default (`RV64UV_TEST_ALL_CORES=0`): tests run only on the compute core.
- Set `RV64UV_TEST_ALL_CORES=1`: `INIT_CHECK` uses a symmetric barrier so both
  vector-capable cores execute the tests. Use this only on configurations where
  both cores have Spatz and verify the shared allocator behavior there.

The shared `VSET` and `VSETMAX` macros retain upstream's `ta, ma` policy;
there are no per-test mask-policy overrides.

The parent `snRuntime` is used, not the temporary `rvv_shim.h` or `spatz-cc-c`
wrapper. `vector_macros.h` maps the Spatz allocator name to `snrt_l1_alloc`.

## Run manifest

Regenerate the run list after adding or removing stable sources:

```sh
uv run python sw/riscv-tests/rv64uv/generate_manifest.py
```

This writes `test/rv64uv_isa.yaml`. Each test can be run through
`just vsim-run <absolute-elf> cfg/spatz.json`. Use a 90 s command cap for the
complete suite: `vlseg` passes its 164 checks but exceeds a 30 s cap.

`invalid.c` remains imported and built, but is omitted from this normal-pass
manifest because upstream marks it `WILL_FAIL`. The optional trap suite below
gives it explicit expected-trap semantics. `vill.c` uses the configured
compute/all-core mode and intentionally issues a vector instruction with
`vtype.vill=1`; it remains in the normal manifest pending its classification.

## Optional expected-trap suite

`support/trap.S` derives the exception handler from upstream Spatz
`snRuntime/src/start.S.in` and keeps trap handling local to `vill.c` and
`invalid.c`. It uses `snrt_exit(0xBAD)`, so these tests deliberately terminate
with application return code 2989.

The optional `test/rv64uv_trap_isa.yaml` declares both tests with `retcode: 2989`.
`invalid` is omitted from the normal manifest, while `vill` remains there until
its policy is decided. Run only the trap suite through the stock YAML runner:

```sh
cd test
uv run python ../util/experiments/run.py rv64uv_trap_isa.yaml \
  --simulator vsim -j --run-dir runs/rv64uv-trap-v1
```

The normal manifest does not become an expected-failure suite by accepting a
timeout or any nonzero exit code.

## Original 114-test cfg/spatz.json baseline

At parent `281d64c05b7c9c464190902cf9a9f8952042d55a` and compiled Spatz
`c1af76cb9b4e17c133922acfcdcfc195bc4330ad` (both working trees dirty), all 114
ELFs built. The full sweep passed 100 tests at a 30 s cap; `vlseg` then passed at
90 s, giving **101/113 passing tests with 12 unresolved**. The remaining
functional mismatches and the `vill` trap are preserved rather than marked as
expected failures. Exact per-test logs and source qualifications are archived
in `tests_scripts/rv64uv-port/results/full-spatz-v1/` in the shared scripts
workspace. No other configuration has been validated.
