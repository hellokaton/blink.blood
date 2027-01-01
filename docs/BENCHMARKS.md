# `blink.blood` Benchmarks & Methodology (`v0.1.0`)

> **Single Source of Truth**: [`BENCHMARK_MANIFEST.json`](../BENCHMARK_MANIFEST.json)
> **Release Engine (`v0.1.0`, pure Blood `0.0.30 --release --opt z --lto full`)**: `707,880 B` (`691.3 KiB` / `708 KB`) Linux x86_64 · `754,679 B` (`737.0 KiB` / `755 KB`) macOS arm64 · `78/78` unit tests · `0` lint warnings · 4-layer zero-network seal (`objdump -T` / `nm -u` = `0` network symbols + live `sandbox-exec (deny network*)` 5/5 byte-identical proof).
> **Percentile Method**: Linear-interpolated p50 / p95 across all local runs (`0` local errors, `0` NaN, `$0` local inference fees; cloud baseline evaluations incurred separate API evaluation cost).

---

## 1. Fair Evaluation Protocol & Mandatory Disclosures

1. **Strict Dual-Denominator Rule for Cloud Comparisons**:
   - On the public generalization suites (`JevBench-360`, `OpenAI-Mod-300`, `Matched-100` — 760 total evaluations), Cloud `Gemini Decision 2` returned **34 HTTP 400 safety blocks** (`5/360` JevBench, `24/300` OpenAI-Mod, `5/100` Matched-100).
   - **An HTTP 400 safety refusal is never graded as a wrong model prediction.** Every table reports BOTH:
     - **(a) Common valid subset accuracy** (`n=355`, `n=276`, `n=95`, combined `n=726`) over the exact task IDs where all providers returned a valid prediction.
     - **(b) End-to-end all-task coverage** (`n=360`, `n=300`, `n=100`, combined `n=760`) with explicit error counts.
   - Note: `Matched-100` is a 100-task stratified subset drawn from `JevBench-360` (50) and `OpenAI-Mod-300` (50). Both per-suite and combined `726`/`760` numbers are published transparently.
2. **Transparent `Blind890` Full vs `Sem740` Disclosure**:
   - `Blind890` (`n=890`) includes 150 noisy `real_social_engagement_tier` (viral-bucket) rows downweighted (`sample_weight=0.15`) during training so viral-score variance would not degrade real semantic decisions.
   - Accordingly, we always report **`Blind890` full (`n=890`)** alongside **`Sem740` (`n=740`, all real semantic tasks excluding those 150 rows)** and **`Unseen90` (`n=90`, zero-shot unseen business tasks)**.
3. **Quantized Shipping GGUFs Only**:
   - All accuracy and latency numbers are measured directly on the **exact quantized shipping GGUFs** (`Blink-0.5B-Q4_K_S.gguf`, `Blink-2B-Q4_K_S.gguf`, `Blink-4B-Q4_K_M.gguf`) using their embedded GGUF bucketed temperatures (`blink.temp.*`).

---

## 2. Pillar 5 · Public Zero-Shot Generalization (Dual-Denominator)

| Model | Size | `JevBench-360` *(common 355 / all 360)* | `OpenAI-Mod-300` *(common 276 / all 300)* | `Matched-100` *(common 95 / all 100)* | **Combined** *(common 726 / all 760)* | Errors |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | `2,620.9 MiB` (`2.56 GiB`) | **`93.24%`** (`331/355`) / **`92.78%`** (`334/360`) | **`86.96%`** (`240/276`) / **`88.00%`** (`264/300`) | `92.63%` (`88/95`) / `93.00%` (`93/100`) | **`90.77%`** (`659/726`) / **`90.92%`** (`691/760`) | **`0`** |
| **`Blink-2B`** | `860.4 MiB` | `90.42%` (`321/355`) / `90.00%` (`324/360`) | `83.33%` (`230/276`) / `84.33%` (`253/300`) | `87.37%` (`83/95`) / `88.00%` (`88/100`) | `87.33%` (`634/726`) / `87.50%` (`665/760`) | **`0`** |
| **`Blink-0.5B`** | `326.5 MiB` | `83.66%` (`297/355`) / `83.33%` (`300/360`) | **`86.96%`** (`240/276`) / **`87.67%`** (`263/300`) | `82.11%` (`78/95`) / `83.00%` (`83/100`) | `84.71%` (`615/726`) / `85.00%` (`646/760`) | **`0`** |
| Cloud `TypeSafe Jev 1.16.0` | Cloud | `91.55%` (`325/355`) / `91.11%` (`328/360`) | `88.77%` (`245/276`) / `89.33%` (`268/300`) | `93.68%` (`89/95`) / `94.00%` (`94/100`) | `90.77%` (`659/726`) / `90.79%` (`690/760`) | `0` |
| Cloud `Gemini Decision 2` | Cloud | `92.39%` (`328/355`) / `91.11%` (`328/360`) | `85.87%` (`237/276`) / `79.00%` (`237/300`) | `93.68%` (`89/95`) / `89.00%` (`89/100`) | `90.08%` (`654/726`) / `86.05%` (`654/760`) | `34` *(HTTP 400)* |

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
| Cloud `Gemini Decision 2` | `88.1%` *(3 err)* | `21/26` | `3/5` | `64.5%` | `8/27` | `2/5` | `3/5` |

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

### 4.1 Three-Tier Latency & Adaptive Depth (`--loop-tau`)

| Model | Mode | `sample10` p50 / mean *(avg tok)* | `Matched-100` p50 / p95 / mean *(avg tok)* | Lap-2 Rate | Agree vs Full |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | Full 36L (`tau=0.0`) | `112.5` / `123.0 ms` (`168.7`) | `175.5` / `467.6` / `216.4 ms` (`365.5`) | `100%` | `100/100` |
| **`Blink-0.5B`** | Adaptive (`--loop-tau 0.70`) | **`82.9`** / `125.3 ms` (`168.7`) | `188.6` / `573.3` / `243.3 ms` (`365.5`) | `3/10` · `49/100` | **`100/100`** |
| **`Blink-0.5B`** | Lap-1 24L (`--loop-tau 0.001`) | `99.4` / `115.1 ms` (`168.7`) | **`129.4`** / `398.7` / `155.0 ms` (`365.5`) | `0%` · `1/100` | `95/100` |
| **`Blink-2B`** | Full 36L (`tau=0.0`) | `203.1` / `199.0 ms` (`168.7`) | `400.3` / `979.0` / `475.0 ms` (`365.5`) | `100%` | `100/100` |
| **`Blink-2B`** | **Adaptive (`--loop-tau 0.70`)** | **`133.3`** / `208.3 ms` (`168.7`) | **`370.6`** / `867.0` / **`453.4 ms`** (`1.08×` p50 / `1.05×` mean) | **`3/10` · `24/100`** | **`100/100`** |
| **`Blink-2B`** | Lap-1 24L (`--loop-tau 0.001`) | `144.9` / `147.0 ms` (`168.7`) | **`290.0`** / `634.6` / `332.6 ms` (`1.43×`) | `0%` | `96/100` |
| **`Blink-4B`** | 32L (`B=1` / packed) | `481.6` / `505.6 ms` (`239.6`) · `B=5: 456.7 ms` | `842.8` / `1,724.4` / `979.6 ms` (`416.2`) | — | `100/100` |

### 4.2 All-Layer `--prefix-bidir` Shared-Document & `blink shield` Speedups (`Blink-4B`, Apple M4)

Near-exact CPU vs Metal FP32 parity verified on `kol_6.jsonl` (`6/6` agree, `max_prob_diff = 1e-6`; Metal FP16+SME2 `6/6` agree, `max_prob_diff = 0.000328`). On looped 36L `Blink-0.5B` and `Blink-2B`, `--prefix-bidir` takes the exact sequential fallback.

| Workload (`Blink-4B`) | Sequential Mean (`B=1` / `--seq`) | `--prefix-bidir` Mean | Speedup | Parity / RSS |
| :--- | :---: | :---: | :---: | :---: |
| `kol_10x6` (`226.3` tok) | `532.3 ms` | **`147.7 ms`** (`140.8 ms` p50) | **`3.60×`** | `58/60` · `876.9 MiB` RSS |
| `bursar_10x6` (`377.5` tok) | `806.4 ms` | **`204.9 ms`** (`207.8 ms` p50) | **`3.94×`** | **`60/60`** · `924.9 MiB` RSS |
| `blink shield` Claude 7-rule (`1,459` tok) | `25,552.7 ms` | **`5,413.8 ms`** | **`4.72×`** | **`4/4` dec · `28/28` rules** |
| `blink shield` Codex 4-rule (`1,459` tok) | `14,166.6 ms` | **`5,202.0 ms`** | **`2.72×`** | **`4/4` dec · `16/16` rules** |

### 4.3 Apple M4 GPU + ARMv9 SME2 Roofline

- Base 10-core M4 GPU ceiling `3.97 TFLOPS` · Apple MPS FP16 `3.65 TFLOPS` · `blink` hoisted `Q4_K`/`Q6_K` Metal GEMM **`3.41 TFLOPS`** (`93.4%` of MPS) · ARMv9 SME2 `FMOPA` peak **`2.18 TFLOPS`** · combined sustained **`5.90 TFLOPS`**.
