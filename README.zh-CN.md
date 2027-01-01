<p align="center">
  <a href="https://blink.hellokaton.me">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="assets/hero-light.svg">
      <img alt="blink.blood — 一次前向出判断，零 Token 生成" src="assets/hero-dark.svg" width="100%">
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
  <a href="https://blink.hellokaton.me"><strong>官方网站</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>Hugging Face 模型权重</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/docs/">在线文档</a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/studies/">实测专题</a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md">完整评测</a> &nbsp;·&nbsp;
  <a href="ARCHITECTURE.md">系统架构</a> &nbsp;·&nbsp;
  <a href="SECURITY.md">安全模型</a> &nbsp;·&nbsp;
  <a href="SKILL.md">Agent 技能</a> &nbsp;·&nbsp;
  <a href="README.md">English</a>
</p>

---

### 一次前向出判断，零 Token 生成

Agent 日常开销里的大头往往不是写长文，而是高频离散判断：拦截提示词注入、路由技能、给文档打多标签，或在执行高危命令前先过一道安全门控。

**`blink.blood` `v0.1.0`** 用 [Blood](https://blood-lang.org) 从零写成一个 `< 800 KB` 的单文件原生程序（Linux x86_64 `708 KB` · macOS arm64 `755 KB` · `78/78` 单测全绿 · `0` 条 lint 警告）——不装 Python、不靠 `llama.cpp`，并通过**四层离线断网封装**（一直验到 macOS `sandbox-exec (deny network*)` 实机逐字节一致）。传入文本和最多 **`52` 个候选选项（`Blink-4B` 原生支持 `255` 个）**（中 / 英文均可），一次前向直接从 logits 读取校准概率，自动套用 GGUF 内置分桶温度，拿不准的标出 `escalate: true` 交给大模型或人工复核。

---

## 核心能力（`v0.1.0`）

- **三档开源模型矩阵（Apache-2.0）**：
  - **`Blink-0.5B`**（`326.5 MiB`，36 层等效 RK2 阻尼循环）：`OpenAI-Mod-300` 全量 `87.67%` / 公共有效子集 `86.96%`，`Bursar-62` 裸测 `93.5%`，`Sem740` `91.49%`（`Blind890` 全量 `81.35%`），`blink shield` `12/12` 全过。
  - **`Blink-2B`**（`860.4 MiB`，36 层等效 RK2 阻尼循环）：`JevBench-360` 公共有效子集 `90.42%` / 全量 `90.00%`，`Sem740` `92.43%`（`Blind890` 全量 `81.24%`），零样本新业务 `Unseen90` `97.78%`（`88/90`），`radar_routing_89` Top-1 `91.0%`，`Bursar-62` 红线陷阱 **`5/5`** 全拦，`blink shield` `12/12`。
  - **`Blink-4B`**（`2,620.9 MiB` / `2.56 GiB`，32 层 `sensenova-decision` 原生支持 `1–255` 选项）：`JevBench-360` 公共有效子集 **`93.24%`** / 全量 **`92.78%`**，三套公开测试合集的公共有效子集 **`90.77%`**（`659/726`）/ 全量 **`90.92%`**（`691/760`），`Sem740` `90.00%`（`Blind890` 全量 `79.66%`），`Safety Mod70` **`100%` 召回 / `0%` 误报**，KOL 图谱共识 **`73.7` F1**，`evidence-1932` 正向 **`61/64`** / 反向 **`59/64`**，`blink shield` `12/12`。
- **`blink shield` 零联网编程 Agent 安全钩子**：开箱接入 **Claude Code**（7 条默认规则）和 **Codex CLI**（4 条默认规则），自带 `stop_hook_active` 防死循环保护、空输入 / 非法 JSON / 超 `32 KB` 自动 fail-open，在 macOS `sandbox-exec (deny network*)` 下 **5/5 用例逐字节一致**。
- **全层 `--prefix-bidir` 共享前缀加速（`Blink-4B` 提速 `3.60×–4.72×`）**：同一篇文档多道题只编码一次前缀（FP32 近似一致：`6/6` 一致，最大概率差 `1e-6`），`Blink-4B` 在 `kol_10x6` 提速 **`3.60×`**、`bursar_10x6` 提速 **`3.94×`**（`60/60`），Claude 7 规则长文本 `blink shield` 提速 **`4.72×`**（`25.55 s → 5.41 s`，`28/28` 规则一致；36L 循环模型 `0.5B`/`2B` 自动回退逐条循环）。
- **置信度门控自适应深度（`--loop-tau`）**：36 层循环模型先跑第一圈（24 层），当归一化确定度 `1 - H(p)/ln(K) >= tau` 时直接返回——`Blink-2B` 在 `Matched-100` 上仅 `24/100` 触发第二圈（`p50 400.3 → 370.6 ms [1.08×]` / `mean 475.0 → 453.4 ms [1.05×]`，短题 p50 `133.3 ms`），且 **`100/100`** 预测完全一致。

---

## 一行命令安装

**交给 Coding Agent**（Claude Code、Codex、OpenCode、Cursor 或 Antigravity）：

```text
Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

**macOS / Linux**（自动识别架构，解压前在临时目录完成 SHA-256 强校验）：

```bash
curl -fsSL https://blink.hellokaton.me/install.sh | sh
# 追加参数一并下载并校验权重（可选 0.5b / 2b / 4b）：
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b
```

**Windows（PowerShell）**（解压前用 `Get-FileHash` 完成 SHA-256 强校验）：

```powershell
irm https://blink.hellokaton.me/install.ps1 | iex
```

<details>
<summary><strong>手动 / 离线校验安装与源码编译</strong></summary>

```bash
set -euo pipefail
TARGET="macos-arm64" # Linux 请替换为 linux-x86_64 或 linux-arm64
ARCHIVE="blink-v0.1.0-${TARGET}.tar.gz"
BASE="https://github.com/hellokaton/blink.blood/releases/download/v0.1.0"
curl -fLO "${BASE}/${ARCHIVE}"
curl -fLO "${BASE}/SHA256SUMS"
grep "  ${ARCHIVE}$" SHA256SUMS | (sha256sum -c - 2>/dev/null || shasum -a 256 -c -)
tar -xzf "${ARCHIVE}"
cd "blink-v0.1.0-${TARGET}"
./blink --version
```

使用 [Blood](https://blood-lang.org) `0.0.30` 从源码编译：

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline     # 78/78 通过
BLOOD_CPU=native blood lint               # 0 警告
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

</details>

---

## 三档模型一览（`v0.1.0`）

三档 Apache-2.0 权重均在 GGUF 头中内嵌了分桶温度（`blink.temp.{default,noul,score,choice_2,choice_3_4,choice_5p}`），省略 `--temp` 即可按题型与选项数量自动匹配。

| 档位 / 模型 | 权重文件（`huggingface.co/hellokaton/blink-models`） | 磁盘体积 | 架构 / 选项上限 | Apple M4 Metal+SME2 p50 *（短题 / Matched-100）* | 适用位置 |
| :--- | :--- | :---: | :--- | :---: | :--- |
| **一档 · `Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | 24L / 36L 等效 RK2 · `1–52` 项 | **`82.9 ms`** *（tau 0.70）* / `175.5 ms` *（36L）* · `129.4 ms` *（24L）* | 轻量路由、`blink shield`（`12/12`）、OpenAI-Mod（`87.67%`）、一级级联 |
| **二档 · `Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | 24L / 36L 等效 RK2 · `1–52` 项 | **`133.3 ms`** *（tau 0.70）* / **`370.6 ms`** *（tau 0.70）* · `290.0 ms` *（24L）* | 主力均衡档（`Sem740` `92.43%` / `Blind890` 全量 `81.24%`、`Unseen90` `97.78%`、路由 `91.0%`、`5/5` 陷阱） |
| **三档 · `Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2,620.9 MiB`（`2.56 GiB`） | 32L `sensenova` · **`1–255` 项** | `481.6 ms` / `842.8 ms` · **`140.8 ms`** *（`kol_10x6 --prefix-bidir`，`3.60×`）* | 本地旗舰档（JevBench 公共集 `93.24%`、`Safety Mod70` `100%/0%`、KOL 图谱 `73.7` F1） |

---

## 公平双分母公开基准对比

全部数据取自唯一数据来源 [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json)，均在**正式发布的量化 GGUF** 上实测（本地推理零 API 费用）。

> **严格双分母口径**：云端 `Gemini Decision 2` 在 760 道公开题中触发了 **34 次 HTTP 400 安全拦截**（`JevBench-360` `5/360`、`OpenAI-Mod-300` `24/300`、`Matched-100` `5/100`）。我们**绝不**将 HTTP 400 拒答算作模型答错——每张表均同时列出 **（a）公共有效子集准确率**（`n=355`、`n=276`、`n=95`、`n=726`，只比较所有引擎都返回有效答案的同一批题）与 **（b）全题端到端覆盖率**（`n=360`、`n=300`、`n=100`、`n=760`）并单列报错次数。*（注：`Matched-100` 为从 `JevBench-360` 与 `OpenAI-Mod-300` 分层抽取的 100 题子集。）*

| 模型 | 部署方式 | `JevBench-360` *（公共 355 / 全量 360）* | `OpenAI-Mod-300` *（公共 276 / 全量 300）* | `Matched-100` *（公共 95 / 全量 100）* | **公开合集** *（公共 726 / 全量 760）* | 报错数 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`** | 本地（`2.56 GiB` / `2,620.9 MiB`） | **`93.24%`** / **`92.78%`** | **`86.96%`** / **`88.00%`** | `92.63%` / `93.00%` | **`90.77%`**（`659/726`）/ **`90.92%`**（`691/760`） | **`0`** |
| **`Blink-2B`** | 本地（`860.4 MiB`） | `90.42%` / `90.00%` | `83.33%` / `84.33%` | `87.37%` / `88.00%` | `87.33%`（`634/726`）/ `87.50%`（`665/760`） | **`0`** |
| **`Blink-0.5B`** | 本地（`326.5 MiB`） | `83.66%` / `83.33%` | **`86.96%`** / **`87.67%`** | `82.11%` / `83.00%` | `84.71%`（`615/726`）/ `85.00%`（`646/760`） | **`0`** |
| 云端 `TypeSafe Jev 1.16.0` | 云端 API | `91.55%` / `91.11%` | `88.77%` / `89.33%` | `93.68%` / `94.00%` | `90.77%`（`659/726`）/ `90.79%`（`690/760`） | `0` |
| 云端 `Gemini Decision 2` | 云端 API | `92.39%` / `91.11%` | `85.87%` / `79.00%` | `93.68%` / `89.00%` | `90.08%`（`654/726`）/ `86.05%`（`654/760`） | `34` *（HTTP 400）* |

### 六维生产实测总览（并列透明披露 `Blind890` 与 `Sem740`）

| 模型 | `Bursar-62` 裸测 / 红线 *（陷阱）* | `KOL 图谱` 5 维 F1 *（6 维 Acc）* | `radar_routing_89` Top-1 / Top-2 | `evidence-1932` 正 / 反 / 四向 | `Sem740` / `Blind890` 全量<sup>1</sup> | `Safety Mod70` 召回 / 误报 | `blink shield`（`12×7`） |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-0.5B`** | **`93.5%`** / `82.3%` *（门控 `4/5`）* | `63.2`（`83.3%`） | `85.4%` / `92.1%` | `73.4%` / `76.6%` / `40.6%` | `91.49%` / `81.35%` | `91.7%` / `3.7%` | **`12/12`** |
| **`Blink-2B`** | `80.6%` / **`85.5%`** *（**`5/5`**）* | `71.4`（`88.1%`） | **`91.0%`** / `95.5%` | `87.5%` / `85.9%` / `62.5%` | **`92.43%`** / `81.24%` | `95.8%` / **`0.0%`** | **`12/12`** |
| **`Blink-4B`** | `90.3%` / **`85.5%`** *（**`5/5`**）* | **`73.7`**（`88.5%`） | **`91.0%`** / **`97.8%`** | **`95.3%`** / **`92.2%`** / **`81.2%`** | `90.00%` / `79.66%` | **`100.0%`** / **`0.0%`** | **`12/12`** |

<sub><sup>1</sup> `Blind890`（`n=890`）包含 150 条高噪声的社交爆款分桶题（`real_social_engagement_tier`），训练时将其降权（`sample_weight=0.15`）以避免噪声拉低生产语义能力；`Sem740`（`n=740`）为剔除这 150 条后的全部真实语义题，两项口径始终并列披露。完整分项与 `Unseen90`（`92.22%` / `97.78%` / `94.44%`）、`radar_launch_110` 边界见 [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md)。</sub>

---

## 常用工作流

```bash
# 1. 零联网编程 Agent 安全钩子（Claude Code 7 规则 / Codex CLI 4 规则）
./blink shield install --dry-run claude
cat hook_event.json | ./blink shield check Blink-4B-Q4_K_M.gguf \
  --harness claude --prefix-bidir --allow-below 0.70 --metal

# 2. 36 层循环自适应深度推理（Blink-2B Matched-100：p50 400.3 → 370.6 ms [1.08×] / mean 475.0 → 453.4 ms [1.05×]，100/100 一致）
./blink eval Blink-2B-Q4_K_S.gguf tasks.jsonl --metal --loop-tau 0.70

# 3. 同文档多题全层共享前缀批处理（Blink-4B 提速 3.60×–3.94×）
./blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir

# 4. 常驻 stdin NDJSON 与两级本地级联（Blink-0.5B -> Blink-4B）
./blink cascade Blink-0.5B-Q4_K_S.gguf Blink-4B-Q4_K_M.gguf - --qhat 0.20 --metal
```

Linux / Windows x86_64 将 `--metal` 替换为 `--vnni` 或 `--avx2`，Linux ARM64 替换为 `--neon`。

---

## 四层离线断网封装（`< 800 KB`）

每个 `v0.1.0` 二进制都经过四层独立隔离校验（`scripts/check_no_net.sh`）：
1. **编译期代数效应**：Blood 编译器全局排除 `std.sys.Net` 与 `std.sys.Host`（附编译期反证用例）。
2. **FFI 头文件白名单**：原生垫片严格限制头文件；Linux 仅链 `libc.so.6`（`708 KB`），macOS 仅链系统 `Metal`、`Foundation`、`libSystem`、`libobjc`（`755 KB`）。
3. **二进制符号门禁**：Linux（`objdump -T`）与 macOS（`nm -u`）均检出 **`0` 个网络符号导入**。*（Windows `blink.exe` 因标准 CRT 链接了 `WS2_32.dll` 运行时空桩，运行时不做任何网络调用。）*
4. **操作系统沙箱实跑证明**：在 macOS `sandbox-exec -p '(version 1)(allow default)(deny network*)'` 下，`Blink-0.5B` 与 `Blink-4B` 的 **5/5 `blink shield` 用例输出逐字节完全一致**。

完整审计命令与威胁模型见 [`SECURITY.md`](SECURITY.md)，RK2 循环、全层 `prefix_bidir` 与 Metal+SME2 架构见 [`ARCHITECTURE.md`](ARCHITECTURE.md)，生产红线指南见 [`docs/GUIDE.md`](docs/GUIDE.md)。

---

## 协议

[Apache License 2.0](LICENSE)。第三方组件与格式致谢见 [NOTICE](NOTICE)。
