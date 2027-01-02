# `blink.blood` Coding Agent Guide

Repo-local rules for AI coding agents working on `blink.blood`.

## Non-Negotiable Invariants

1. **Zero `.py` files in the public repository**: Never commit or leave `.py` scripts anywhere in `blink.blood` (`find . -path ./.git -prune -o -path ./website/node_modules -prune -o -name "*.py" -print` must be empty).
2. **Compile-time & 4-layer zero-network seal**:
   - `package.blood` `caps` MUST NEVER contain `.Net`.
   - Native C/ObjC files in `src/metal/` MUST import only non-network system headers audited by `scripts/check_no_net.sh`.
   - Release binaries MUST have `0` dynamic network symbols (`nm -u` / `objdump -T`) and produce byte-identical output under `sandbox-exec (deny network*)`.
3. **Binary size budget**: `blood build --offline --release --opt z --lto full` must stay strictly `< 800 KiB` (`< 819,200` B; target `< 760 KB` on Apple M4 and `< 720 KB` on Linux x86_64).
4. **Module size discipline**: Keep all core, CLI, and test `.blood` modules `<= 600` lines each. Do not reintroduce monolithic god files. **Explicit exception:** the 5 single-architecture SIMD/scalar kernel files under `src/kernels/` (`ops.blood`, `scalar.blood`, `avx2.blood`, `avx512.blood`, `neon.blood`) are exempt so hot inner-loop tables stay co-located for inlining and cache locality.
5. **No checked-in binaries or model weights**: Never leave compiled binaries (`blink`, `libblink.so`, `libblink.dylib`) or `*.gguf` files in the repository tree.
6. **Zero-allocation hot path**: Keep `@budget(max_heap_allocs: 0)` passing in `src/budget_tests.blood`.

## Source Layout (All modules share `namespace blink`)

- `src/main.blood` — Thin CLI entrypoint & unified `BoundedTasks` dispatch
- `src/gguf/{types,parser}.blood` — GGUF v2/v3 header, KV metadata (loop & bucketed temps) & checked tensor sizing
- `src/tokenizer.blood` — Pure-Blood BPE tokenizer & special token splitting
- `src/kernels/{ops,scalar,avx2,avx512,neon}.blood` — Pure-Blood SIMD & scalar quantized kernels
- `src/model/{types,loader,forward,loop_exit}.blood` — Qwen3.5 / SenseNova-4B loader, CPU DeltaNet/GQA/FFN, damped residual loops & conformal early-exit
- `src/decision/{types,prompt,eval_cpu,eval_metal,batch,json}.blood` — Prompt templates, MOBIUS bucketed temperatures, PriorCal, PFCOP, LRU prefix caches, SLC-budgeted Metal batch & all-layer `prefix_bidir`
- `src/metal/{types,engine,ops,forward,loop_exit,batch}.blood` + `src/metal/*.{metal,m,c}` — Apple Silicon Metal + SME2 backend
- `src/cli/{tasks,helpers,runner,cascade,shield}.blood` — `decide`, `eval`, `cascade`, `multilabel`, `shield`, `inspect`, `tokenize`
- `src/capi.blood` + `include/blink.h` — C11 shared library ABI (`--emit cdylib`)
- `src/*_tests.blood` — Co-located unit, regression, shield, v4 & `@budget` test suites

## Mandatory Verification Commands

```bash
blood check --offline
blood lint --offline
blood test --guard --offline
blood build --offline --release --opt z --lto full -o /tmp/blink
blood build --offline --release --opt z --lto full --emit cdylib -o /tmp/libblink.so
bash scripts/check_no_net.sh /tmp/blink
```

All commands must pass with **0 errors** and **0 warnings** before handing off work.
