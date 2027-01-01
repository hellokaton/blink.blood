# Contributing to `blink.blood`

Thank you for contributing to `blink.blood`. This repository follows strict pure-Blood engineering, zero-network security, and reproducible benchmark standards.

## Prerequisites

- **Blood toolchain**: `blood 0.0.30+` (`https://github.com/anomalyco/blood/releases`)
- **C / ObjC toolchain**: `gcc`/`clang` on Linux, Xcode Command Line Tools (`clang` + Metal/Foundation frameworks) on macOS Apple Silicon.
- **Zero Python in the public repository**: Never add `.py` files to `blink.blood`. Offline training, conversion, and analysis scripts live outside the public repo.

## Required Local Checks

Run every check below before opening a PR:

```bash
# 1. Type-check (0 errors, 0 warnings)
blood check --offline

# 2. Static lint with blood-lint.json (0 warnings)
blood lint --offline

# 3. Full unit & zero-heap-allocation @budget test suite with guard pages
blood test --guard --offline

# 4. Size-optimized release binary (hard budget: < 800 KiB)
blood build --offline --release --opt z --lto full -o /tmp/blink
ls -la /tmp/blink

# 5. C11 ABI shared library + example link test
blood build --offline --release --opt z --lto full --emit cdylib -o /tmp/libblink.so   # .dylib on macOS
cc -O2 -Iinclude examples/c_abi_example.c /tmp/libblink.so -o /tmp/blink_c_demo

# 6. 4-layer zero-network security audit (all 4 layers on macOS; L1-L3 on Linux without unshare)
bash scripts/check_no_net.sh /tmp/blink
```

## Code Organization & Engineering Discipline

- **File-size discipline**: Keep core, CLI, and test `.blood` files `<= 600` lines by splitting responsibilities across focused subfolder modules (`src/gguf/`, `src/model/`, `src/decision/`, `src/metal/`, `src/cli/`, `src/*_tests.blood`).
- **Capability discipline**: `package.blood` MUST NEVER include `.Net`. Keep capabilities strictly minimal (`[.Fs, .Env, .Stdio, .Process, .Scheduler]`).
- **Binary budget**: `blood build --release --opt z --lto full` must remain `< 800 KiB` (`819,200` bytes) on Linux and Apple Silicon.
- **C/ObjC header allowlist**: Any native shim under `src/metal/` must pass `scripts/check_no_net.sh` Layer 2 (zero socket, network, or HTTP headers).
- **Zero-allocation hot path**: Preserve `@budget(max_heap_allocs: 0)` in `src/budget_tests.blood`.

## Benchmark Discipline

- Measure on quiescent hardware with thermal cooldowns between sweeps.
- Always report `p50`, `p95`, `mean` latency (ms), effective throughput (`tok/s`), peak RSS / memory footprint, exact prediction parity (`agree`), and `max_prob_diff` against the baseline or exact FP32 reference.
- Never check binaries, model weights (`*.gguf`), or temporary scratch artifacts into git.
