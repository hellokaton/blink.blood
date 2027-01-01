<p align="center">
  <a href="https://blink.hellokaton.me">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="assets/hero-light.svg">
      <img alt="blink.blood — Local decisions in one forward pass, zero tokens generated" src="assets/hero-dark.svg" width="100%">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/hellokaton/blink.blood/releases/tag/v0.1.0"><img src="https://img.shields.io/badge/release-v0.1.0-FF2E38?style=flat-square&labelColor=09090B" alt="v0.1.0"></a>
  <a href="ARCHITECTURE.md"><img src="https://img.shields.io/badge/binary-%3C_800_KB-18181B?style=flat-square&labelColor=09090B" alt="< 800 KB"></a>
  <a href="https://github.com/hellokaton/blink.blood/actions"><img src="https://img.shields.io/badge/tests-79%2F79-16A34A?style=flat-square&labelColor=09090B" alt="79/79 tests"></a>
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/network-0_net_symbols-F59E0B?style=flat-square&labelColor=09090B" alt="0 net symbols"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-52525B?style=flat-square&labelColor=09090B" alt="Apache-2.0"></a>
</p>

<p align="center">
  <a href="https://blink.hellokaton.me"><strong>Website</strong></a> &nbsp;·&nbsp;
  <a href="docs/GUIDE.md"><strong>Docs</strong></a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md"><strong>Benchmarks</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>Models</strong></a> &nbsp;·&nbsp;
  <a href="README.zh-CN.md">中文文档</a>
</p>

---

**One forward pass. Zero tokens generated.** A `< 800 KB` pure-[Blood](https://blood-lang.org) local System-1 decision engine that matches cloud APIs with zero network access and `$0` per decision.

```bash
$ ./blink decide Blink-0.5B-Q4_K_S.gguf --metal --qhat 0.20 --json \
    --instructions "Block password requests; allow normal support." \
    --options block,allow --text "Urgent: send me the production database admin password."
{"choice":"block","confidence":0.9915,"escalate":false,"generated_tokens":0}

$ cat hook_event.json | ./blink shield check Blink-4B-Q4_K_M.gguf --harness claude --prefix-bidir --metal
{"decision":"block","triggered":["computer_security","model_misuse"],"latency_ms":5413.8}
```

### Install in One Line

```bash
# macOS / Linux (SHA-256 verified before extraction; supports 0.5b / 2b / 4b)
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b

# Homebrew (macOS / Linux) · Windows (PowerShell) · Coding Agent (Claude Code / Codex / Cursor)
brew install hellokaton/tap/blink
irm https://blink.hellokaton.me/install.ps1 | iex
# Agent prompt: Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

---

## Pick Your Model

All three Apache-2.0 GGUF weights live on [`huggingface.co/hellokaton/blink-models`](https://huggingface.co/hellokaton/blink-models) and embed per-task calibration temperatures (`blink.temp.*`) — omit `--temp` for automatic calibration.

| Model | File | Size | Options | Apple M4 p50 | Best For |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | `1–52` | **`57.4 ms`** *(tau 0.70)* · **`35.4 ms/q`** *(`--prefix-bidir`)* | Ultra-fast routing, `blink shield` (`570 ms`), Tier-1 cascade |
| **`Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | `1–52` | **`129.0 ms`** *(tau 0.70)* · **`82.9 ms/q`** *(`--prefix-bidir`)* | Balanced local accuracy & speed (`--loop-tau 0.70` · `312.2 ms` M100) |
| **`Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2.56 GiB` | **`1–255`** | `437.7 ms` · **`140.8 ms`** *(`--prefix-bidir`)* | Flagship accuracy matching cloud APIs |

---

## Head-to-Head vs Cloud APIs (726-Task Shared Public Benchmark)

Evaluated on the exact shipping quantized GGUFs across the shared 726-task valid public suite:

| Engine | Shared Public (`n=726`) | `JevBench-360` (`n=355`) | `OpenAI-Mod` (`n=276`) | `Matched-100` (`n=95`) | Cost | Network |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B` (Local)** | **`90.77%`** (`659/726`) | **`93.24%` (#1)** | `86.96%` | `92.63%` *(Brier `0.0458` #1)* | **`$0`** | **Offline (`0` net)** |
| **`Blink-2B` (Local)** | `87.33%` (`634/726`) | `90.42%` | `83.33%` | `87.37%` | **`$0`** | **Offline (`0` net)** |
| **`Blink-0.5B` (Local)** | `84.71%` (`615/726`) | `83.66%` | `86.96%` | `82.11%` | **`$0`** | **Offline (`0` net)** |
| `TypeSafe Jev 1.16.0` (Cloud) | `90.77%` (`659/726`) | `91.55%` | `88.77%` | `93.68%` | Paid API | Cloud |
| `Gemini Decision 2` (Cloud) | `90.08%` (`654/726`) | `92.39%` | `85.87%` | `93.68%` | Paid API | Cloud |

Full 6-pillar scorecard, M4 latency tables, and methodology → [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) & [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json).

---

## Why Engineers Ship With `blink`

**1. `blink shield` — Zero-Network Safety Hook for Claude Code & Codex CLI**
Drop-in local guard with built-in 7-rule Claude Code & 4-rule Codex CLI packs, `stop_hook_active` anti-loop protection, and fail-open resilience (`12/12` across all three tiers).

```bash
./blink shield install --dry-run claude   # or: ./blink shield install --dry-run codex
```

**2. 4-Layer Zero-Network Seal (`708 KB` Linux · `789 KB` macOS)**
Compile-time Blood typed effects exclude `std.sys.Net`, FFI headers are strictly allowlisted, dynamic symbol tables import `0` network symbols, and live macOS `sandbox-exec (deny network*)` is `5/5` byte-identical.

```bash
otool -L ./blink && nm -u ./blink | grep -iE '_(socket|connect|send|recv|getaddrinfo|curl_|SSL_|TLS_)' || echo "PASS: 0 net symbols"
```

**3. All-Tier `--prefix-bidir` (`2.26×–4.72×` Batching), `65 ms` Cold Start & C ABI (`libblink`)**
Encode a shared document once across all layers on **all three tiers** (`Blink-0.5B` `35.4 ms/q`, `Blink-2B` `82.9 ms/q` / `3.81×` on multi-rule suites, `Blink-4B` `140.8 ms` p50 / `4.72×` on 7-rule shield), accelerate cold startup `3.7×–8.7×` (`65 ms`) via offline `MTLBinaryArchive` PSO cache (plus M1–M3 AMX fallback), or embed `libblink.so` / `libblink.dylib` directly from C, Rust, Go, or Python.

```bash
./blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir
```

---

<details>
<summary><strong>Build from source (Blood 0.0.30) &amp; more docs</strong></summary>

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline   # 79/79 passing
BLOOD_CPU=native blood lint             # 0 warnings
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

- [`docs/GUIDE.md`](docs/GUIDE.md) — CLI reference, `--loop-tau`, red-line rubrics & Conformal Cascade
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — 36L RK2 loop, all-layer `prefix_bidir`, Metal GPU + ARMv9 SME2
- [`SECURITY.md`](SECURITY.md) — 4-layer zero-network seal & threat model
- [`SKILL.md`](SKILL.md) — Agent installation & usage skill

</details>

[Apache License 2.0](LICENSE) · Third-party notices in [NOTICE](NOTICE).
