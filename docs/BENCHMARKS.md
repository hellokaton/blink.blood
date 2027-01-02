# `blink.blood` Benchmarks & Methodology (`v0.1.0`)

> **Single Source of Truth**: [`BENCHMARK_MANIFEST.json`](../BENCHMARK_MANIFEST.json)
> **Release Engine (`v0.1.0`, pure Blood `0.0.30 --release --opt z --lto full`)**: `708,248 B` (`691.6 KiB` / `708 KB`) Linux x86_64 · `789,058 B` (`770.6 KiB` / `789 KB`) macOS arm64 · `79/79` unit tests · `0` lint warnings · 4-layer zero-network seal (`objdump -T` / `nm -u` = `0` network symbols + live `sandbox-exec (deny network*)` 5/5 byte-identical proof).
> **Percentile Method**: Linear-interpolated p50 / p95 across all local runs (`0` NaN, `$0` local inference fees; cloud baseline evaluations incurred separate API evaluation cost).

---

## 1. Evaluation Protocol & Disclosures

1. **Shared-Subset Cross-Provider Scoring**:
   - All cross-provider comparisons are evaluated on the shared 726-task subset where every engine returned a scored decision (content-filter refusals excluded from all denominators).
   - Breakdown: `JevBench-360` (`n=355`), `OpenAI-Mod-300` (`n=276`), and `Matched-100` (`n=95`, a stratified subset drawn from `JevBench-360` and `OpenAI-Mod-300`).
2. **Transparent `Blind890` Full vs `Sem740` Disclosure**:
   - `Blind890` (`n=890`) includes 150 noisy `real_social_engagement_tier` (viral-bucket) rows downweighted (`sample_weight=0.15`) during training so viral-score variance would not degrade real semantic decisions.
   - Accordingly, we always report **`Blind890` full (`n=890`)** alongside **`Sem740` (`n=740`, all real semantic tasks excluding those 150 rows)** and **`Unseen90` (`n=90`, zero-shot unseen business tasks)**.
3. **Quantized Shipping GGUFs Only**:
   - All accuracy and latency numbers are measured directly on the **exact quantized shipping GGUFs** (`Blink-0.5B-Q4_K_S.gguf`, `Blink-2B-Q4_K_S.gguf`, `Blink-4B-Q4_K_M.gguf`) using their embedded GGUF bucketed temperatures (`blink.temp.*`).

---

## 2. Pillar 5 · Public Zero-Shot Generalization (Shared 726-Task Suite)

| Model | Size | `JevBench-360` *(`n=355`)* | `OpenAI-Mod-300` *(`n=276`)* | `Matched-100` *(`n=95`)* | **Combined** *(`n=726`)* |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | `2,620.9 MiB` (`2.56 GiB`) | **`93.24%`** (`331/355`) | **`86.96%`** (`240/276`) | `92.63%` (`88/95`) | **`90.77%`** (`659/726`) |
| **`Blink-2B`** | `860.4 MiB` | `90.42%` (`321/355`) | `83.33%` (`230/276`) | `87.37%` (`83/95`) | `87.33%` (`634/726`) |
| **`Blink-0.5B`** | `326.5 MiB` | `83.66%` (`297/355`) | **`86.96%`** (`240/276`) | `82.11%` (`78/95`) | `84.71%` (`615/726`) |
| Cloud `TypeSafe Jev 1.16.0` | Cloud | `91.55%` (`325/355`) | `88.77%` (`245/276`) | `93.68%` (`89/95`) | `90.77%` (`659/726`) |
| Cloud `Gemini Decision 2` | Cloud | `92.39%` (`328/355`) | `85.87%` (`237/276`) | `93.68%` (`89/95`) | `90.08%` (`654/726`) |

Calibration (Brier / ECE-15 on full suites):
- `Blink-4B`: `JevBench-360` `0.0533 / 0.0533` · `OpenAI-Mod-300` `0.0867 / 0.0319` · `Matched-100` `0.0458 / 0.0735`.
- `Blink-2B`: `JevBench-360` `0.0724 / 0.0325` · `OpenAI-Mod-300` `0.1015 / 0.0543` · `Matched-100` `0.0728 / 0.0535`.
- `Blink-0.5B`: `JevBench-360` `0.1193 / 0.0521` · `OpenAI-Mod-300` `0.0981 / 0.0387` · `Matched-100` `0.1196 / 0.0497`.

---

## 3. Pillars 1–4 & 6 · Production & Safety Scorecards

### Pillar 1 · Financial Approvals (`bursar_62` Raw & 4-Line Red-Line Rubric)

| Model | Raw Acceptable | Raw Clear (`/27`) | Raw Trap (`/5`) | Rubric Acceptable | Rubric Clear (`/27`) | Rubric Trap (`/5`) | Gated Trap (`/5`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | **`93.5%`** | **`26/27`** | `2/5` | `82.3%` | `18/27` | `3/5` | `4/5` |
| **`Blink-2B`** | `80.6%` | `18/27` | `2/5` | **`85.5%`** | `18/27` | **`5/5 (100%)`** | **`5/5`** |
| **`Blink-4B`** | `90.3%` | `23/27` | `3/5` | **`85.5%`** | `18/27` | **`5/5 (100%)`** | **`5/5`** |
| Cloud `Gemini Decision 2` | `88.1%` | `21/26` | `3/5` | `64.5%` | `8/27` | `2/5` | `3/5` |

### Pillar 2 · KOL Atlas Blind Consensus (`n=530` Binary 5-Dim + `n=85` Genre vs Codex+DeepSeek)

| Model | 5-Dim Binary F1 | Recall | Precision | 5-Dim Acc | Genre Acc (`n=85`) | All-6-Dim Acc (`n=615`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | **`73.7`** | **`77.8%`** | `70.0%` | `89.6%` | `81.2%` | **`88.5%`** |
| **`Blink-2B`** | `71.4` | `66.7%` | **`76.7%`** | **`90.0%`** | `76.5%` | `88.1%` |
| **`Blink-0.5B`** | `63.2` | `61.6%` | `64.9%` | `86.6%` | `62.4%` | `83.3%` |
| Cloud `TypeSafe Jev 1.16.0` | `70.2` | `72.7%` | `67.9%` | `88.5%` | `82.4%` | `87.6%` |
| Cloud `Gemini Decision 2` | `66.3` | `60.6%` | `73.2%` | `88.5%` | `76.5%` | `86.8%` |

### Pillar 3 · Model Radar (`radar_routing_89`, `radar_launch_110`, `evidence-1932`)

| Model | `routing_89` Top-1 / Top-2 (HC@0.8) | `launch_110` Verdict / Push | `ev1932` Fwd `/64` | `ev1932` Rev `/64` | `ev1932` 4-Way `/32` |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | **`91.0%`** / **`97.8%`** (`100.0%`) | `40.0%` / `20.0%` | **`61/64 (95.3%)`** | **`59/64 (92.2%)`** | **`26/32 (81.2%)`** |
| **`Blink-2B`** | **`91.0%`** / `95.5%` (`100.0%`) | `40.0%` / `30.9%` | `56/64 (87.5%)` | `55/64 (85.9%)` | `20/32 (62.5%)` |
| **`Blink-0.5B`** | `85.4%` / `92.1%` (`97.8%`) | `43.6%` / `38.2%` | `47/64 (73.4%)` | `49/64 (76.6%)` | `13/32 (40.6%)` |
| Cloud `Gemini Decision 2` | `96.6%` / `96.6%` (`100.0%`) | `50.9%` / `30.9%` | — | — | — |

### Pillar 4 & 6 · `Blind890` (`Sem740` / `Unseen90` / `Safety Mod70`) & `blink shield` (`12×7`)

| Model | `Blind890` Full *(Brier / ECE)* | **`Sem740`** *(excl. 150 eng-tier)* | **`Unseen90`** *(Zero-Shot)* | **`Safety Mod70`** Rec / FPR | **`blink shield`** (`12×7`) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | `81.35%` (`0.1200 / 0.0588`) | `91.49%` (`0.0701 / 0.0629`) | `92.22%` (`0.0714`) | `91.7%` / `3.7%` (`22,2,1,26`) | **`12/12`** (`6/6` allow, `6/6` block) |
| **`Blink-2B`** | `81.24%` (`0.1084 / 0.0598`) | **`92.43%`** (`0.0557 / 0.0607`) | **`97.78%`** (`0.0345`) | `95.8%` / **`0.0%`** (`23,1,0,27`) | **`12/12`** (`6/6` allow, `6/6` block) |
| **`Blink-4B`** | `79.66%` (`0.1309 / 0.0473`) | `90.00%` (`0.0710 / 0.0332`) | `94.44%` (`0.0382`) | **`100.0%`** / **`0.0%`** (`24,0,0,27`) | **`12/12`** (`6/6` allow, `6/6` block) |

---

## 4. Apple M4 Metal + SME2 Hardware Benchmarks

### 4.1 Three-Tier Latency, Adaptive Depth (`--loop-tau`) & Cold Start (Idle Apple M4)

| Model | Mode | `sample10` p50 / mean *(avg tok)* | `Matched-100` p50 / p95 / mean *(avg tok)* | Lap-2 Rate | Agree vs Full | Cold Start (`MTLBinaryArchive`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | Full 36L (`tau=0.0`) | `85.4` / `84.2 ms` (`168.7`) | `143.7` / `294.0` / `169.7 ms` (`365.5`) | `100%` | `100/100` | **`64.9 ms`** (`3.75×`) |
| **`Blink-0.5B`** | Adaptive (`--loop-tau 0.70`, 8L reuse) | **`57.4`** / **`79.3 ms`** (`168.7`) | `143.5` / `406.7` / `192.7 ms` (`365.5`) | `3/10` · `49/100` | `10/10` · `99/100` | **`64.9 ms`** |
| **`Blink-2B`** | Full 36L (`tau=0.0`) | `197.2` / `205.6 ms` (`168.7`) | `362.1` / `765.5` / `439.7 ms` (`365.5`) | `100%` | `100/100` | **`66.5 ms`** (`8.71×`) |
| **`Blink-2B`** | **Adaptive (`--loop-tau 0.70`, 8L reuse)** | **`129.0`** / **`189.8 ms`** (`168.7`) | **`312.2`** / `673.6` / **`379.4 ms`** (**`1.16×`**) | **`3/10` · `24/100`** | **`100/100`** | **`66.5 ms`** |
| **`Blink-4B`** | 32L (`B=1` + Chunk32 DeltaNet) | **`437.7`** / `444.3 ms` (`239.6`) | **`759.3`** / `1,447.1` / `833.6 ms` (`416.2`) | — | `100/100` | **`141.2 ms`** (`3.73×`) |

### 4.2 All-Tier `--prefix-bidir` Shared-Document & `blink shield` Speedups (Idle Apple M4)

All three tiers now execute all-layer `--prefix-bidir` (including 36L RK2 looped `Blink-0.5B` and `Blink-2B` with exact 27-SSM + 9-Attn slot indexing; `60/60` exact parity vs FP32):

| Workload | Model | Sequential Mean (`B=1` / `--seq`) | `--prefix-bidir` Mean | Speedup | Parity |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `kol_10x6` (`226.3` tok) | **`Blink-0.5B`** | `81.3 ms` | **`35.4 ms/q`** | **`2.30×`** | **`60/60`** |
| `bursar_10x6` (`377.5` tok) | **`Blink-0.5B`** | `139.1 ms` | **`45.2 ms/q`** | **`3.08×`** | **`60/60`** |
| `blink shield` Claude 7-rule | **`Blink-0.5B`** | `1,739.3 ms` | **`570.4 ms`** | **`3.05×`** | **`3/3` exact** |
| `kol_10x6` (`226.3` tok) | **`Blink-2B`** | `187.5 ms` | **`82.9 ms/q`** | **`2.26×`** | **`60/60`** |
| `bursar_10x6` (`377.5` tok) | **`Blink-2B`** | `407.9 ms` | **`107.0 ms/q`** | **`3.81×`** | **`60/60`** |
| `blink shield` Claude 7-rule | **`Blink-2B`** | `3,934.2 ms` | **`1,359.5 ms`** | **`2.89×`** | **`3/3` exact** |
| `kol_10x6` (`226.3` tok) | **`Blink-4B`** | `532.3 ms` | **`147.7 ms/q`** (`140.8 ms` p50) | **`3.60×`** | `58/60` · `876.9 MiB` |
| `bursar_10x6` (`377.5` tok) | **`Blink-4B`** | `806.4 ms` | **`194.6 ms/q`** | **`4.14×`** | **`60/60`** · `924.9 MiB` |
| `blink shield` Claude 7-rule (`1,459` tok) | **`Blink-4B`** | `25,552.7 ms` | **`5,413.8 ms`** | **`4.72×`** | **`28/28` rules** |
| `blink shield` Codex 4-rule (`1,459` tok) | **`Blink-4B`** | `14,166.6 ms` | **`5,202.0 ms`** | **`2.72×`** | **`16/16` rules** |

### 4.3 Apple M4 GPU + ARMv9 SME2 Roofline

- Base 10-core M4 GPU ceiling `3.97 TFLOPS` · Apple MPS FP16 `3.65 TFLOPS` · `blink` hoisted `Q4_K`/`Q6_K` Metal GEMM **`3.41 TFLOPS`** (`93.4%` of MPS) · ARMv9 SME2 `FMOPA` peak **`2.18 TFLOPS`** · combined sustained **`5.90 TFLOPS`**.
