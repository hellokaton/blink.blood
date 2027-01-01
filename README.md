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
  <a href="https://github.com/hellokaton/blink.blood/releases/tag/v0.1.0"><img src="https://img.shields.io/badge/release-v0.1.0-FF2E38?style=flat-square&labelColor=09090B" alt="Release v0.1.0"></a>
  <a href="https://github.com/hellokaton/blink.blood/actions"><img src="https://img.shields.io/badge/tests-78%2F78_passing-16A34A?style=flat-square&labelColor=09090B" alt="78/78 Tests Passing"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-52525B?style=flat-square&labelColor=09090B" alt="Apache-2.0 License"></a>
  <a href="https://huggingface.co/hellokaton/blink-models"><img src="https://img.shields.io/badge/weights-Hugging_Face-F59E0B?style=flat-square&labelColor=09090B" alt="Hugging Face Models"></a>
  <a href="https://blink.hellokaton.me"><img src="https://img.shields.io/badge/website-blink.hellokaton.me-18181B?style=flat-square&labelColor=09090B" alt="Website"></a>
</p>

<p align="center">
  <a href="https://blink.hellokaton.me"><strong>Website</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>Hugging Face Models</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/docs/">Docs</a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/studies/">Field Studies</a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md">Benchmarks</a> &nbsp;·&nbsp;
  <a href="ARCHITECTURE.md">Architecture</a> &nbsp;·&nbsp;
  <a href="SECURITY.md">Security</a> &nbsp;·&nbsp;
  <a href="SKILL.md">Agent Skill</a> &nbsp;·&nbsp;
  <a href="README.zh-CN.md">中文文档</a>
</p>

---

### One forward pass. Zero tokens generated.

Agents spend most of their latency on discrete System-1 calls: blocking prompt injections, routing skills, tagging documents, or gating risky tool calls before they execute.

**`blink.blood` `v0.1.0`** runs those decisions locally inside a single `< 800 KB` pure [Blood](https://blood-lang.org) binary (`708 KB` Linux x86_64 · `755 KB` macOS arm64 · `78/78` tests · `0` lint warnings) — no Python, no `llama.cpp`, and a **4-layer zero-network seal** verified down to live `sandbox-exec (deny network*)`. Pass a prompt and up to **`52` options (`255` on `Blink-4B`)** (English or Chinese), and `blink` reads calibrated probabilities straight off the logits in one forward pass, using embedded bucketed temperatures and flagging uncertain calls with `escalate: true`.

---

## Key Capabilities (`v0.1.0`)

- **Three-Tier Apache-2.0 Model Lineup**:
  - **`Blink-0.5B`** (`326.5 MiB`, 36L effective RK2 loop): `87.67%` all-300 / `86.96%` common-276 on `OpenAI-Mod-300`, `93.5%` on `Bursar-62` raw, `91.49%` `Sem740` (`81.35%` full `Blind890`), `12/12` on `blink shield`.
  - **`Blink-2B`** (`860.4 MiB`, 36L effective RK2 loop): `90.42%` common-355 / `90.00%` all-360 on `JevBench-360`, `92.43%` `Sem740` (`81.24%` full `Blind890`), `97.78%` (`88/90`) on `Unseen90`, `91.0%` Top-1 on `radar_routing_89`, `5/5` Bursar rubric traps, `12/12` on `blink shield`.
  - **`Blink-4B`** (`2,620.9 MiB` / `2.56 GiB`, 32L `sensenova-decision`, `1–255` options natively): **`93.24%`** common-355 / **`92.78%`** all-360 on `JevBench-360`, **`90.77%`** (`659/726` common) / **`90.92%`** (`691/760` all) across combined public suites, `90.00%` `Sem740` (`79.66%` full `Blind890`), **`100%` Recall / `0%` FPR** on `Safety Mod70`, **`73.7` F1** on KOL Atlas consensus, **`61/64` fwd & `59/64` rev** on `evidence-1932`, and **`12/12`** on `blink shield`.
- **`blink shield` (Zero-Network Coding-Agent Hook)**: Drop-in local safety guard for **Claude Code** (7 default rules) and **Codex CLI** (4 default rules) with `stop_hook_active` anti-loop protection, fail-open on empty/invalid/`> 32 KB` inputs, and **5/5 byte-identical** verification under macOS `sandbox-exec (deny network*)`.
- **All-Layer `--prefix-bidir` (`3.60×–4.72×` Shared-Doc Speedup on `Blink-4B`)**: Encodes a shared document prefix once across all layers (near-exact FP32 parity: `6/6` agree, `max_prob_diff = 1e-6`), accelerating `Blink-4B` by **`3.60×`** (`kol_10x6`), **`3.94×`** (`bursar_10x6`, `60/60`), and **`4.72×`** on 7-rule long `blink shield` (`25.55 s → 5.41 s`, `28/28` rule parity; 36L looped `0.5B`/`2B` use exact sequential fallback).
- **Confidence-Gated Adaptive Depth (`--loop-tau`)**: Runs Lap 1 (24L) first and skips Lap 2 (36L) when normalized certainty `1 - H(p)/ln(K) >= tau` — on `Blink-2B` `Matched-100`, `--loop-tau 0.70` runs Lap 2 on only `24/100` uncertain items (`p50 400.3 → 370.6 ms [1.08×]` / `mean 475.0 → 453.4 ms [1.05×]`, `133.3 ms` short p50, **`100/100` exact agreement**).

---

## Install in One Line

**Coding agent** (Claude Code, Codex, OpenCode, Cursor, or Antigravity):

```text
Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

**macOS / Linux** (auto-detects OS/arch, fail-closed SHA-256 verification before extraction):

```bash
curl -fsSL https://blink.hellokaton.me/install.sh | sh
# Also fetch & SHA-256-verify a GGUF model (0.5b, 2b, or 4b):
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b
```

**Windows (PowerShell)** (fail-closed `Get-FileHash` verification before extraction):

```powershell
irm https://blink.hellokaton.me/install.ps1 | iex
```

<details>
<summary><strong>Manual / air-gapped checksum verification &amp; build from source</strong></summary>

```bash
set -euo pipefail
TARGET="macos-arm64" # or linux-x86_64 / linux-arm64
ARCHIVE="blink-v0.1.0-${TARGET}.tar.gz"
BASE="https://github.com/hellokaton/blink.blood/releases/download/v0.1.0"
curl -fLO "${BASE}/${ARCHIVE}"
curl -fLO "${BASE}/SHA256SUMS"
grep "  ${ARCHIVE}$" SHA256SUMS | (sha256sum -c - 2>/dev/null || shasum -a 256 -c -)
tar -xzf "${ARCHIVE}"
cd "blink-v0.1.0-${TARGET}"
./blink --version
```

Build from source with [Blood](https://blood-lang.org) `0.0.30`:

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline     # 78/78 passing
BLOOD_CPU=native blood lint               # 0 warnings
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

</details>

---

## Three-Tier Model Lineup (`v0.1.0`)

All three Apache-2.0 GGUF models embed bucketed calibration temperatures (`blink.temp.{default,noul,score,choice_2,choice_3_4,choice_5p}`) directly inside their GGUF headers — omit `--temp` to auto-select per task type and option count.

| Tier / Model | File (`huggingface.co/hellokaton/blink-models`) | Disk Size | Arch / Options | Apple M4 Metal+SME2 p50 *(short / Matched-100)* | Best For |
| :--- | :--- | :---: | :--- | :---: | :--- |
| **Tier 1 · `Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | 24L / 36L eff RK2 · `1–52` opt | **`82.9 ms`** *(tau 0.70)* / `175.5 ms` *(36L)* · `129.4 ms` *(24L)* | Edge routing, `blink shield` (`12/12`), OpenAI-Mod (`87.67%`), Tier-1 cascade |
| **Tier 2 · `Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | 24L / 36L eff RK2 · `1–52` opt | **`133.3 ms`** *(tau 0.70)* / **`370.6 ms`** *(tau 0.70)* · `290.0 ms` *(24L)* | Balanced workhorse (`92.43%` Sem740 / `81.24%` Blind890 full, `97.78%` Unseen90, `91.0%` routing, `5/5` traps) |
| **Tier 3 · `Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2,620.9 MiB` (`2.56 GiB`) | 32L `sensenova` · **`1–255` opt** | `481.6 ms` / `842.8 ms` · **`140.8 ms`** *(`kol_10x6 --prefix-bidir`, `3.60×`)* | Local flagship (`93.24%` common JevBench, `100%`/`0%` Safety Mod70, `73.7` Atlas F1) |

---

## Fair Dual-Denominator Public Benchmarks

All metrics come from [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json) evaluated on the **exact shipping quantized GGUFs** (`$0` local inference fees).

> **Strict Fair Dual-Denominator Policy**: Cloud `Gemini Decision 2` returned **34 HTTP 400 safety blocks** across the 760 public tasks (`5/360` on `JevBench-360`, `24/300` on `OpenAI-Mod-300`, `5/100` on `Matched-100`). We **never** count an HTTP 400 refusal as a wrong prediction — every suite reports **(a) common valid subset accuracy** (`n=355`, `n=276`, `n=95`, `n=726` where all providers returned valid answers) alongside **(b) end-to-end all-task coverage** (`n=360`, `n=300`, `n=100`, `n=760`) with explicit error counts. *(Note: `Matched-100` is a 100-task stratified subset drawn from `JevBench-360` + `OpenAI-Mod-300`.)*

| Model | Deployment | `JevBench-360` *(common 355 / all 360)* | `OpenAI-Mod-300` *(common 276 / all 300)* | `Matched-100` *(common 95 / all 100)* | **Combined Public** *(common 726 / all 760)* | Errors |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | Local (`2.56 GiB` / `2,620.9 MiB`) | **`93.24%`** / **`92.78%`** | **`86.96%`** / **`88.00%`** | `92.63%` / `93.00%` | **`90.77%`** (`659/726`) / **`90.92%`** (`691/760`) | **`0`** |
| **`Blink-2B`** | Local (`860.4 MiB`) | `90.42%` / `90.00%` | `83.33%` / `84.33%` | `87.37%` / `88.00%` | `87.33%` (`634/726`) / `87.50%` (`665/760`) | **`0`** |
| **`Blink-0.5B`** | Local (`326.5 MiB`) | `83.66%` / `83.33%` | **`86.96%`** / **`87.67%`** | `82.11%` / `83.00%` | `84.71%` (`615/726`) / `85.00%` (`646/760`) | **`0`** |
| Cloud `TypeSafe Jev 1.16.0` | Cloud API | `91.55%` / `91.11%` | `88.77%` / `89.33%` | `93.68%` / `94.00%` | `90.77%` (`659/726`) / `90.79%` (`690/760`) | `0` |
| Cloud `Gemini Decision 2` | Cloud API | `92.39%` / `91.11%` | `85.87%` / `79.00%` | `93.68%` / `89.00%` | `90.08%` (`654/726`) / `86.05%` (`654/760`) | `34` *(HTTP 400)* |

### Production 6-Pillar Highlights (Transparent `Blind890` vs `Sem740`)

| Model | `Bursar-62` Raw / Rubric *(traps)* | `KOL Atlas` 5-Dim F1 *(all-6 Acc)* | `radar_routing_89` Top-1 / Top-2 | `evidence-1932` Fwd / Rev / 4-Way | `Sem740` / `Blind890` Full<sup>1</sup> | `Safety Mod70` Rec / FPR | `blink shield` (`12×7`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | **`93.5%`** / `82.3%` *(`4/5` gated)* | `63.2` (`83.3%`) | `85.4%` / `92.1%` | `73.4%` / `76.6%` / `40.6%` | `91.49%` / `81.35%` | `91.7%` / `3.7%` | **`12/12`** |
| **`Blink-2B`** | `80.6%` / **`85.5%`** *(**`5/5`**)* | `71.4` (`88.1%`) | **`91.0%`** / `95.5%` | `87.5%` / `85.9%` / `62.5%` | **`92.43%`** / `81.24%` | `95.8%` / **`0.0%`** | **`12/12`** |
| **`Blink-4B`** | `90.3%` / **`85.5%`** *(**`5/5`**)* | **`73.7`** (`88.5%`) | **`91.0%`** / **`97.8%`** | **`95.3%`** / **`92.2%`** / **`81.2%`** | `90.00%` / `79.66%` | **`100.0%`** / **`0.0%`** | **`12/12`** |

<sub><sup>1</sup> `Blind890` (`n=890`) includes 150 noisy `real_social_engagement_tier` (viral-bucket) rows downweighted (`sample_weight=0.15`) during training to protect real production semantics; `Sem740` (`n=740`) covers all real semantic tasks excluding those 150 rows. Both are always reported side by side. See [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) for full details including `Unseen90` (`92.22%` / `97.78%` / `94.44%`) and `radar_launch_110` editorial limits.</sub>

---

## Core Workflows

```bash
# 1. Zero-network coding-agent safety hook (Claude Code 7 rules / Codex CLI 4 rules)
./blink shield install --dry-run claude
cat hook_event.json | ./blink shield check Blink-4B-Q4_K_M.gguf \
  --harness claude --prefix-bidir --allow-below 0.70 --metal

# 2. Adaptive-depth 36L eval (Blink-2B Matched-100: p50 400.3 → 370.6 ms [1.08×] / mean 475.0 → 453.4 ms [1.05×], 100/100 agree)
./blink eval Blink-2B-Q4_K_S.gguf tasks.jsonl --metal --loop-tau 0.70

# 3. Shared-document all-layer prefix batching (3.60×–3.94× faster on Blink-4B)
./blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir

# 4. Persistent stdin NDJSON worker & two-tier local cascade (Blink-0.5B -> Blink-4B)
./blink cascade Blink-0.5B-Q4_K_S.gguf Blink-4B-Q4_K_M.gguf - --qhat 0.20 --metal
```

Swap `--metal` for `--vnni` or `--avx2` on x86_64, or `--neon` on Linux ARM64.

---

## 4-Layer Zero-Network Seal (`< 800 KB`)

Every `v0.1.0` binary is sealed against network egress at four independent layers (`scripts/check_no_net.sh`):
1. **Compile-time typed effects**: Blood's effect checker omits `std.sys.Net` and `std.sys.Host` (verified by negative compile-time probe).
2. **FFI header allowlist**: Native shims pass strict header allowlist; Linux links `libc.so.6` only (`708 KB`), macOS links Apple `Metal`, `Foundation`, `libSystem`, and `libobjc` only (`755 KB`).
3. **Dynamic symbol gate**: `objdump -T` (Linux) and `nm -u` (macOS) enforce **`0` imported network symbols**. *(Windows `blink.exe` links Blood's standard CRT `WS2_32.dll` stubs with zero network calls executed.)*
4. **Live OS sandbox proof**: Running `blink shield` under macOS `sandbox-exec -p '(version 1)(allow default)(deny network*)'` produces **5/5 byte-identical** outputs on `Blink-0.5B` and `Blink-4B`.

See [`SECURITY.md`](SECURITY.md) for the full 5-second audit commands and threat model, [`ARCHITECTURE.md`](ARCHITECTURE.md) for the RK2 loop, all-layer `prefix_bidir`, and Metal+SME2 internals, and [`docs/GUIDE.md`](docs/GUIDE.md) for production red-line guides.

---

## License

[Apache License 2.0](LICENSE). Third-party attributions are listed in [NOTICE](NOTICE).
