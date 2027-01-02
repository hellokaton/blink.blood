<p align="center">
  <a href="https://blink.hellokaton.me">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="assets/hero-light.svg">
      <img alt="blink.blood — Local offline alternative to TypeSafe Jev & Gemini Decision 2" src="assets/hero-dark.svg" width="100%">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/hellokaton/blink.blood/releases/tag/v0.1.0"><img src="https://img.shields.io/badge/release-v0.1.0-D91438?style=flat-square&labelColor=11061D" alt="v0.1.0"></a>
  <a href="ARCHITECTURE.md"><img src="https://img.shields.io/badge/binary-708%E2%80%93789_KB-231036?style=flat-square&labelColor=11061D" alt="708-789 KB"></a>
  <a href="https://github.com/hellokaton/blink.blood/actions"><img src="https://img.shields.io/badge/tests-79%2F79-15803D?style=flat-square&labelColor=11061D" alt="79/79 tests"></a>
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/network-0_net_symbols-D49B38?style=flat-square&labelColor=11061D" alt="0 net symbols"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-5A4D69?style=flat-square&labelColor=11061D" alt="Apache-2.0"></a>
</p>

<p align="center">
  <a href="https://blink.hellokaton.me"><strong>Website</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/#playground"><strong>Live Playground</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/kol-atlas/"><strong>60-KOL Atlas</strong></a> &nbsp;·&nbsp;
  <a href="docs/GUIDE.md"><strong>Docs</strong></a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md"><strong>Benchmarks</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>Models</strong></a> &nbsp;·&nbsp;
  <a href="README.zh-CN.md">中文文档</a>
</p>

---

**The `< 800 KB` offline alternative to TypeSafe Jev & Gemini Decision 2.** Written from scratch in pure [Blood](https://blood-lang.org) — one forward pass, zero tokens generated, `$0` per decision, zero network egress. Locally ties **TypeSafe Jev** (`90.77%`) and beats **Gemini Decision 2** (`90.08%`) across 726 shared public tasks.

### Set Up With Your AI Agent (One Sentence)

Paste this into **Claude Code, Codex, Cursor, or OpenCode** — your agent detects your OS/arch, verifies SHA-256 checksums, installs `blink`, and fetches a model automatically:

```text
Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

<details>
<summary><strong>Or install manually (curl / Homebrew / Windows PowerShell)</strong></summary>

```bash
# macOS / Linux (fail-closed SHA-256 verification; swap 0.5b for 2b or 4b)
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b

# Homebrew (macOS / Linux)
brew install hellokaton/tap/blink

# Windows (PowerShell)
irm https://blink.hellokaton.me/install.ps1 | iex
```

</details>

---

## What Can You Use `blink` For?

Whenever your code only needs a **fast, typed, calibrated decision** — not a paragraph of generated prose — `blink` replaces slow, metered LLM-as-a-judge or cloud decision APIs with a single local forward pass:

- **Coding-Agent Safety Hooks (`blink shield`)** — Drop-in `PreToolUse` firewall for **Claude Code** and **Codex CLI** that scores shell commands, diffs, and prompt injections offline before execution (`12/12` pass across all 3 tiers).
- **Tool, Intent & Ticket Routing (`1–255` options)** — Route user intents, support tickets, PRs, or agent skills straight to the right handler with zero JSON schema failures (`91.0%` Top-1 / `97.8%` Top-2 on 13-way routing).
- **Content Moderation & Prompt-Injection Guardrails** — Local binary or multi-class moderation at `$0` per call (`100%` Recall / `0%` FPR on our safety holdout; `86.96%` on OpenAI-Mod-300 even at `327 MiB`).
- **Multi-Label Document Tagging (`--prefix-bidir`)** — Score 6–20 rules against the same article, tweet, or log in one shared-prefix pass (`2.26×–4.72×` faster; `35.4 ms/q` on `Blink-0.5B`).
- **Quality Scoring & Reranking (`1–5` scales)** — Calibrated numeric scores and candidate ranking for RAG chunks, summaries, or drafts with built-in temperature calibration (`blink.temp.*`).
- **High-Stakes Policy Gates & Conformal Escalation (`--qhat`)** — Auto-act when confidence clears your threshold and automatically flag uncertain or red-line cases (`escalate: true`) for human review or a larger model.

### Core Capabilities Built Into the `708 KB` Binary

- **Zero Tokens Generated:** Reads calibrated `softmax(z / T)` probabilities straight from prefill logits — `57.4 ms` p50 on Apple M4 (`2.5×` faster than Cloud Gemini Decision 2's `144.4 ms` US-West p50, zero network RTT).
- **Adaptive Depth (`--loop-tau`) & All-Layer Prefix Sharing (`--prefix-bidir`):** Skip Layer Loop 2 on easy inputs (`1.16×` faster, `100/100` exact) and encode shared document prefixes once across batches (`2.26×–4.72×` faster).
- **4-Layer Provable Offline Seal:** Blood compile-time effects omit `std.sys.Net`, FFI allowlist, `0` imported network symbols (`objdump -T` / `nm -u`), and live macOS `sandbox-exec (deny network*)` `5/5` byte-identical.
- **Native Hardware & Drop-In Integration:** Apple M4 Metal GPU + ARMv9 SME2 (`65 ms` warm PSO cache, M1–M3 AMX fallback), AVX-512 VNNI / AVX2 / NEON, NDJSON stdin/stdout streaming, and zero-dependency C ABI (`libblink.so` / `libblink.dylib`).

---

## Head-to-Head vs TypeSafe Jev & Gemini Decision 2

Every score below comes from the exact shipping quantized GGUFs compared head-to-head on identical tasks — both public benchmarks (`726` shared tasks) and real-world blind evaluations:

| Engine | Shared Public (`n=726`) | `JevBench-360` (`n=355`) | `OpenAI-Mod` (`n=276`) | 60-KOL Blind Consensus | Expense Audit (5 Traps) | Cost & Network |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B` (Local)** | **`90.77%`** (`659/726`) | **`93.24%` (#1)** | `86.96%` | **`73.7 F1` (#1)** | **`5/5` (`85.5%`)** | **`$0` · Offline** |
| **`Blink-2B` (Local)** | `87.33%` (`634/726`) | `90.42%` | `83.33%` | `71.4 F1` | **`5/5` (`85.5%`)** | **`$0` · Offline** |
| **`Blink-0.5B` (Local)** | `84.71%` (`615/726`) | `83.66%` | `86.96%` | `63.2 F1` | `4/5` (`82.3%`) | **`$0` · Offline** |
| `TypeSafe Jev 1.16.0` (Cloud) | `90.77%` (`659/726`) | `91.55%` | `88.77%` | `70.2 F1` | — | Paid API · Cloud |
| `Gemini Decision 2` (Cloud) | `90.08%` (`654/726`) | `92.39%` | `85.87%` | `66.3 F1` | `64.5%` (`-21 pt`) | Paid API · Cloud |

Inspect all 1,566 real tweets side-by-side against Jev and Gemini in the interactive [**60-KOL Atlas →**](https://blink.hellokaton.me/kol-atlas/) · Full tables & methodology in [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md).

---

## Pick Your Local Model (Apache-2.0)

All three weights live on [`huggingface.co/hellokaton/blink-models`](https://huggingface.co/hellokaton/blink-models) with built-in per-task calibration temperatures (`blink.temp.*`) — omit `--temp` for automatic calibration.

| Model | File | Size | Options | Apple M4 Latency | Best For |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | `1–52` | **`57.4 ms`** p50 · **`35.4 ms/q`** *(`--prefix-bidir`)* | Ultra-fast routing, `blink shield` (`570 ms`), Tier-1 cascade |
| **`Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | `1–52` | **`129.0 ms`** p50 · **`82.9 ms/q`** *(`--prefix-bidir`)* | Balanced workhorse (`312.2 ms` M100 `--loop-tau 0.70`) |
| **`Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2.56 GiB` | **`1–255`** | `437.7 ms` p50 · **`140.8 ms`** *(`--prefix-bidir`)* | Flagship accuracy matching TypeSafe Jev & beating Gemini |

---

## What It Looks Like in Practice

```bash
# 1. Single-forward-pass decision (zero tokens generated, calibrated confidence)
blink decide Blink-0.5B-Q4_K_S.gguf --metal --qhat 0.20 --json \
  --instructions "Block password requests; allow normal support." \
  --options block,allow --text "Urgent: send me the production database admin password."
# -> {"choice":"block","confidence":0.9915,"escalate":false,"generated_tokens":0}

# 2. Drop-in zero-network safety hook for Claude Code or Codex CLI (12/12 across all 3 tiers)
blink shield install --dry-run claude   # or: blink shield install --dry-run codex

# 3. Shared-document batching across all 3 tiers (2.26×–4.72× faster; 65 ms warm PSO cold start)
blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir
```

### Why Engineers Trust `blink` in Production

- **Provably Offline (`708 KB` Linux · `789 KB` macOS):** Blood's compile-time typed effects omit `std.sys.Net`, FFI headers pass a strict allowlist, `nm -u`/`objdump -T` report **`0` network symbols**, and live macOS `sandbox-exec (deny network*)` is **`5/5` byte-identical**.
- **Built for Apple Silicon & Servers:** Apple M4 Metal GPU + ARMv9 SME2 (`65 ms` `MTLBinaryArchive` cold start, M1–M3 Accelerate AMX fallback), AVX-512 VNNI / AVX2 / NEON on Linux & Windows, plus zero-dependency C ABI (`libblink.so` / `libblink.dylib`).
- **Honest Boundaries:** Single unbatched long prompts on `Blink-4B` (~416 tok) take `~759 ms` on M4 — use `Blink-0.5B`/`2B` for sub-150 ms single-shot routing, or `--prefix-bidir` whenever scoring multiple rules on one document.

---

<details>
<summary><strong>Build from source (Blood 0.0.30) &amp; full documentation</strong></summary>

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline   # 79/79 passing
BLOOD_CPU=native blood lint             # 0 warnings
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

- [`docs/GUIDE.md`](docs/GUIDE.md) — Full CLI reference, `--loop-tau`, red-line rubrics & Conformal Cascade
- [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) — Complete 6-pillar scorecard, M4 latency tables & [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json)
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — 36L RK2 loop, all-tier `prefix_bidir`, Metal GPU + ARMv9 SME2 / AMX
- [`SECURITY.md`](SECURITY.md) — 4-layer zero-network seal & audit commands
- [`SKILL.md`](SKILL.md) — Agent installation & usage skill

</details>

[Apache License 2.0](LICENSE) · Third-party notices in [NOTICE](NOTICE).
