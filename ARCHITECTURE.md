# `blink.blood` Architecture (`v0.1.0`)

`blink.blood` is a single-binary (`< 800 KB` pure [Blood](https://blood-lang.org) `0.0.30 --release --opt z --lto full`: `707,880 B` / `708 KB` Linux x86_64, `754,679 B` / `755 KB` macOS arm64; `78/78` unit tests, `0` lint warnings) System-1 decision inference engine, plus an optional C ABI shared library (`libblink.so` `734 KB` / `libblink.dylib` `721 KB`). Instead of autoregressive token generation, `blink` executes a single calibrated forward pass over explicit candidate option slots (`1–52` on `Blink-0.5B` & `Blink-2B`, **`1–255`** natively on `Blink-4B`) and emits bucket-calibrated probabilities with optional Conformal Cascade escalation.

> **Transparent Platform Composition**: **0 lines of C/C++ inference on Linux (`ldd ./blink` = `libc.so.6` only)** — Linux compiles only a thin no-op FFI stub (`src/metal/metal_stub.c`); **macOS acceleration uses a thin Apple Metal Objective-C bridge (`src/metal/metal_bridge.m`) + ARMv9 SME2 `FMOPA` co-processor (`src/metal/metal_sme.c`) + `#embed`-bundled MSL shaders (`src/metal/kernels.metal`, `src/metal/deltanet.metal`)**, linking strictly Apple system `Metal`, `Foundation`, `libSystem`, and `libobjc`.

---

## 1. High-Level System Overview

```text
           +-----------------------------------------------------+
           | CLI: decide | eval (-) | cascade | multilabel       |
           |      shield check/install | inspect  |  C ABI       |
           |   4-Layer Zero-Network Seal (no std.sys.Net)        |
           +--------------------------+--------------------------+
                                      |
           +--------------------------v--------------------------+
           |   Decision, Shield & Calibration Layer              |
           |   (src/decision/, src/cli/{tasks,runner,shield})    |
           |  - Canonical noul / choice / score / 255-opt dialect|
           |  - Embedded GGUF bucketed temps (blink.temp.*)      |
           |  - All-layer --prefix-bidir shared-doc batching     |
           |  - Adaptive depth --loop-tau + Conformal Cascade    |
           +--------------------------+--------------------------+
                                      |
           +--------------------------v--------------------------+
           |   Hybrid Qwen3.5 Engine (src/model/, tokenizer)     |
           |  - Gated DeltaNet SSM + Bidir Full-Attention        |
           |  - 36L RK2 Damped Residual Loop (blocks+steps)      |
           |  - Native sensenova-decision BF16 [2560, 255] head  |
           +--------------------------+--------------------------+
                                      |
           +--------------------------v--------------------------+
           |   Zero-Copy mmap GGUF Loader (src/gguf/)            |
           |   Direct tensor views + Static Reusable Arena       |
           +------------+---------------------------+------------+
                        |                           |
       +----------------v--------+       +----------v------------------+
       |   Pure-Blood CPU SIMD   |       | Apple M4 Metal + ARMv9 SME2 |
       |  - avx512 (VNNI/GFNI)   |       | - 3.41 TFLOPS hoisted GEMMs |
       |  - avx2 (256-bit YMM)   |       | - 2.18 TFLOPS SME2 FMOPA    |
       |  - neon (ARM64 SDOT)    |       | - SLC token-budget batching |
       |  - exact-f32 scalar ref |       | - All-layer prefix_bidir    |
       +-------------------------+       +-----------------------------+
```

---

## 2. Core Engine Innovations

### A. 36-Layer Damped Residual Loop (RK2) & Adaptive `--loop-tau`
- **Virtual Depth at Zero Extra Disk Cost**: `Blink-0.5B` (`326.5 MiB`) and `Blink-2B` (`860.4 MiB`) store 24 physical layers while encoding `qwen35.loop.blocks = [4, 8, 8, 12, 12, 16]` and `qwen35.loop.steps = [0.5, 0.5]` in GGUF metadata. Middle segments `[4..8)`, `[8..12)`, and `[12..16)` execute twice with damped RK2 residual mixing (`0.5 * f(x)` per lap), yielding **36 effective layers** from 24 physical blocks.
- **Confidence-Gated Adaptive Lap 2 (`--loop-tau <F>` / `qwen35.loop.adaptive_tau`)**: When `--loop-tau > 0`, `blink` runs a fast 24L Lap-1 pass (`steps=[1.0]`), computes normalized certainty `c = 1.0 - H(p) / ln(K)`, and returns immediately (`lap2_used: false`) if `c >= tau`. Uncertain inputs fall back to the full 36L RK2 pass (`lap2_used: true`). On `Blink-2B` `Matched-100`, `--loop-tau 0.70` triggers Lap 2 on `24/100` inputs (`p50 400.3 → 370.6 ms [1.08×]` / `mean 475.0 → 453.4 ms [1.05×]`, `133.3 ms` short p50) with **`100/100` exact parity**.
- **GPU Barrier Synchronization**: `encode_looped_forward` explicitly flushes prepacked Metal barriers before snapshotting `off_x -> off_pref_x` at damped segment boundaries (`tau=1.01` vs `tau=0.0` verified `10/10`, `max_prob_diff = 0.000000`).

### B. All-Layer `--prefix-bidir` Shared-Document Engine (Metal + CPU)
- **Two-Stage Shared-Prefix Forward**:
  - **Stage 1 (Prefix)**: Encodes shared context `[0..P-1]` once across all layers with full bidirectional attention and saves the per-layer DeltaNet SSM recurrent state at position `P-1`.
  - **Stage 2 (Isolated Suffix Batch)**: Packs all `B` question suffixes together; `AttnPackedParams.pref_len` masks each suffix `b` to attend strictly to `[0..P-1]` plus its own isolated slice `[start_b..start_b + L_b)`, while DeltaNet forks cleanly from the exact prefix-end SSM state.
- **Near-Exact Dual-Backend Parity**: Verified across CPU (`evaluate_batch_cpu_prefix_bidir`) and Metal FP32 (`--metal-fp32 --prefix-bidir`) on `kol_6.jsonl` (`6/6` agree, **`max_prob_diff = 1e-6`**); Metal FP16+SME2 matches at `max_prob_diff = 0.000328`.
- **SLC-Friendly Token-Budgeted Micro-Batching**: `evaluate_batch_metal` budgets batches to `<= 3,584` tokens (`d <= 1024`) or `<= 2,560` tokens (`d > 1024`), and under `prefix_bidir` budgets by `suf_sum <= tok_budget && (run_p + suf_sum) <= 16384` so 7-rule long `blink shield` payloads execute in a single shared-prefix pass (**`3.60×–4.72×`** speedups on `Blink-4B` Apple M4).
- **Safe Looped Fallback**: When `m.has_loops == true` (`Blink-0.5B` / `Blink-2B`), `forward_batch_packed` cleanly executes the exact looped sequential path (`max_prob_diff = 0.000000`).

### C. Native `sensenova-decision` 255-Option Dialect (`Blink-4B`)
- Auto-detected from GGUF KV keys `qwen35.decision.type = "sensenova-decision"`, `qwen35.embedding_length_out = 255`, `qwen35.pooling_type = 3`, and `qwen35.classifier.output_labels` (255 option codes `A..JT`).
- Projects the final normalized hidden state directly through BF16 `cls.output.weight` (`[2560, 255]`), enabling native **`1–255` option** classification without vocabulary-logit extraction overhead.

### D. Embedded Bucketed Calibration Temperatures (`blink.temp.*`)
- `src/gguf/` parses embedded bucketed temperatures (`default`, `noul`, `score`, `choice_2`, `choice_3_4`, `choice_5p` plus dot-alias keys `choice.{2,3_4,3-4,5p,5+}`).
- When `--temp` is omitted, `blink` selects the bucket matching `qtype` and option count `K` automatically so probabilities stay calibrated across binary, 3–4-way, 5+-way, and ordinal scoring tasks.

---

## 3. Modular Source, Zero-Copy `mmap`, CPU SIMD & Apple M4 Metal + SME2

- **Modular Pure-Blood Codebase**: Organized cleanly across **38 `.blood` files** (`src/gguf/`, `src/model/`, `src/decision/`, `src/metal/`, `src/cli/`, `src/kernels/`, and co-located `src/*_tests.blood` suites — every core, CLI, and test module `<= 567` LOC) with `blood check` (0 err/warn), `blood lint` (`blood-lint.json`, **0 warnings**), and `blood test --guard` (**78/78 PASS**).
- **Zero-Copy `mmap` & Static Arena (`src/gguf/`, `src/model/`)**: Maps GGUF weights read-only (`MAP_SHARED`, `PROT_READ`) and binds them straight into Metal via `newBufferWithBytesNoCopy` + `MTLResidencySet`. Forward scratch arenas are pre-allocated once per workspace (`0 kB` RSS drift across 200 warm requests).
- **CPU SIMD (`src/kernels/{ops,scalar,avx512,avx2,neon}.blood`)**: Pure-Blood AVX-512 VNNI/GFNI (`vpdpbusd %zmm`), 256-bit AVX2 (`VPMADDWD %ymm`), ARM64 NEON (`SDOT`), and exact FP32 reference fallback (`--exact`), scheduled via unified `BoundedTasks(n_threads)`.
- **Apple M4 Heterogeneous Metal + SME2 (`src/metal/`, `metal_bridge.m`, `metal_sme.c`)**: Superblock-hoisted `Q4_K`/`Q6_K` Metal `simdgroup` GEMMs (**`3.41 TFLOPS`**, `93.4%` of Apple MPS dense FP16) run concurrently with an L2-resident 8-strip ring-pipelined ARMv9 SME2 (`FMOPA f16->f32`, **`2.18 TFLOPS`**) co-processor via single-CB `MTLSharedEvent` signaling (**`5.90 TFLOPS`** combined sustained).

---

## 4. `blink shield` & C ABI (`libblink`)

- **`src/cli/shield.blood`**: Implements `blink shield check` (Claude Code 7-rule and Codex CLI 4-rule default packs, custom `--policy`, `--allow-below`, `--prefix-bidir`/`--seq`, `stop_hook_active` anti-loop guard, fail-open on empty/invalid/`> 32 KB`) and `blink shield install --dry-run claude|codex`.
- **`src/capi.blood` & `include/blink.h`**: Exports a zero-dependency C ABI (`libblink.so` `734 KB` / `libblink.dylib` `721 KB`) supporting `--loop-tau`, bucketed temps, and `sensenova-decision` models from C, Rust, Go, Swift, or Python `ctypes` with zero network symbols.

---

## 5. Compile-Time Zero-Network Proof (Blood Typed Effects)

`src/main.blood` provides strictly `{ std.sys.SystemStdio, std.sys.SystemFs, std.sys.SystemProcess, std.sys.SystemEnv, BoundedTasks, MetalSys }` — neither `std.sys.Net` nor `std.sys.Host` exists anywhere in the effect tree. Any accidental socket, DNS, or HTTP call fails compilation immediately, backed by `scripts/check_no_net.sh` Layers 1–4.
