<p align="center">
  <a href="https://blink.hellokaton.me/zh/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="assets/hero-light.svg">
      <img alt="blink.blood — TypeSafe Jev 与 Gemini Decision 2 的本地开源平替" src="assets/hero-dark.svg" width="100%">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/hellokaton/blink.blood/releases/tag/v0.1.0"><img src="https://img.shields.io/badge/release-v0.1.0-D91438?style=flat-square&labelColor=11061D" alt="v0.1.0"></a>
  <a href="ARCHITECTURE.md"><img src="https://img.shields.io/badge/binary-708%E2%80%93789_KB-231036?style=flat-square&labelColor=11061D" alt="708-789 KB"></a>
  <a href="https://github.com/hellokaton/blink.blood/actions"><img src="https://img.shields.io/badge/tests-79%2F79-15803D?style=flat-square&labelColor=11061D" alt="79/79 单测"></a>
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/network-0_net_symbols-D49B38?style=flat-square&labelColor=11061D" alt="0 网络符号"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-5A4D69?style=flat-square&labelColor=11061D" alt="Apache-2.0"></a>
</p>

<p align="center">
  <a href="https://blink.hellokaton.me/zh/"><strong>官方网站</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/zh/#playground"><strong>在线试玩</strong></a> &nbsp;·&nbsp;
  <a href="https://blink.hellokaton.me/zh/kol-atlas/"><strong>60 位 KOL 图鉴</strong></a> &nbsp;·&nbsp;
  <a href="docs/GUIDE.md"><strong>使用文档</strong></a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md"><strong>完整评测</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>模型权重</strong></a> &nbsp;·&nbsp;
  <a href="README.md">English</a>
</p>

---

**`TypeSafe Jev` 与 `Gemini Decision 2` 的 `< 800 KB` 本地开源平替。** 纯 [Blood](https://blood-lang.org) 从零编写——一次前向直接输出校准概率，零 Token 生成，`$0` API 费，完全断网离线。在 726 道三方公开同题上，本地正面追平 **TypeSafe Jev**（`90.77%`）、反超 **Gemini Decision 2**（`90.08%`）。

### 让你的 AI Agent 一句话装好（推荐）

直接把下面这句话发给 **Claude Code、Codex、Cursor 或 OpenCode**，它会自动识别系统架构、强校验 SHA-256、安装 `blink` 并拉取模型权重：

```text
Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

<details>
<summary><strong>或者手动安装（curl / Homebrew / Windows PowerShell）</strong></summary>

```bash
# macOS / Linux（解压前自动完成 SHA-256 强校验；权重可选 0.5b / 2b / 4b）
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b

# Homebrew（macOS / Linux）
brew install hellokaton/tap/blink

# Windows（PowerShell）
irm https://blink.hellokaton.me/install.ps1 | iex
```

</details>

---

## 它能用来干什么？

凡是业务里只需要一个**快、准、带置信度的离散决策**（而不是让大模型吐一段废话再去解析 JSON），都可以用 `blink` 一次本地前向直接搞定：

- **编程 Agent 零联网安全盾（`blink shield`）** — 一条命令接入 **Claude Code** / **Codex CLI** 的 `PreToolUse` 钩子，在危险 Shell 命令、密钥外泄或提示词注入执行前毫秒级本地拦截（三档全过 `12/12`）。
- **工具、意图与工单多路路由（`1–255` 选项）** — 把用户意图、客服工单、PR 分类或 Agent 技能直接路由到目标工具，零 JSON 解析翻车（13 路路由 `91.0%` Top-1 / `97.8%` Top-2）。
- **内容审核与防提示词注入护栏** — 纯本地 `$0` 成本做违规内容与越狱检测（安全留出集 `100%` 召回 / `0%` 误报；`327 MiB` 的 `0.5B` 在 OpenAI-Mod-300 即达 `86.96%`）。
- **同文档多标签批量打标（`--prefix-bidir`）** — 一篇文章、帖子或日志同时跑 6–20 条规则，前缀只算一次共享复用（提速 `2.26×–4.72×`，`Blink-0.5B` 低至 `35.4 ms/问`）。
- **质量打分与 RAG 重排（`1–5` 分制）** — 权重内置分桶校准温度（`blink.temp.*`），一步输出校准分值用于检索重排、内容初筛或摘要质检。
- **高风险审批红线门控与置信度升级（`--qhat`）** — 高置信自动放行，低置信或触发红线自动标出 `escalate: true` 转人工复核或级联到更大模型。

### 装进 `708 KB` 单文件的核心能力

- **零 Token 生成、本地更快**：直接从 Prefill Logits 一步出 `softmax(z / T)` 校准概率——`Blink-0.5B` 在 Apple M4 单发 p50 仅 **`57.4 ms`**（比美西直连的云端 Gemini Decision 2 `144.4 ms` 快 `2.5×`，无网络往返与冷连接抖动）。
- **自适应推理深度（`--loop-tau`）+ 全层前缀共享（`--prefix-bidir`）**：简单样本自动跳过第二圈循环（提速 `1.16×` 且 `100/100` 一致）；同文档多题一次编码共享前缀（提速 `2.26×–4.72×`）。
- **四层可审计真断网**：Blood 编译期剔除 `std.sys.Net`、FFI 头文件白名单、二进制 `0` 网络符号（`objdump -T` / `nm -u`）、macOS `sandbox-exec (deny network*)` 断网沙盒实测 `5/5` 逐字节一致。
- **原生硬件加速 + 零依赖嵌入**：Apple M4 Metal GPU + ARMv9 SME2（`65 ms` 预编译管线缓存，兼容 M1–M3 AMX）、Linux/Windows AVX-512 VNNI / AVX2 / NEON、CLI NDJSON 流式批处理与零依赖 C ABI（`libblink.so` / `libblink.dylib`）。

---

## 正面硬刚 TypeSafe Jev 与 Gemini Decision 2

以下全部成绩均在正式发布的量化 GGUF 上实测，与云端引擎在同一批公开题（`726` 题）和真实业务盲测上正面比较：

| 引擎 | 共同公开集（`n=726`） | `JevBench-360`（`n=355`） | `OpenAI-Mod`（`n=276`） | 60 位 KOL 盲评共识 | 财务报销 5 条红线陷阱 | 费用与网络 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`（本地）** | **`90.77%`**（`659/726`） | **`93.24%`（#1）** | `86.96%` | **`73.7 F1`（#1）** | **`5/5`（`85.5%`）** | **`$0` · 离线** |
| **`Blink-2B`（本地）** | `87.33%`（`634/726`） | `90.42%` | `83.33%` | `71.4 F1` | **`5/5`（`85.5%`）** | **`$0` · 离线** |
| **`Blink-0.5B`（本地）** | `84.71%`（`615/726`） | `83.66%` | `86.96%` | `63.2 F1` | `4/5`（`82.3%`） | **`$0` · 离线** |
| `TypeSafe Jev 1.16.0`（云端） | `90.77%`（`659/726`） | `91.55%` | `88.77%` | `70.2 F1` | — | 付费 API · 联网 |
| `Gemini Decision 2`（云端） | `90.08%`（`654/726`） | `92.39%` | `85.87%` | `66.3 F1` | `64.5%`（`-21 pt`） | 付费 API · 联网 |

在线逐条查看 1,566 条真实推文与 Jev / Gemini 的三方对照 → [**60 位 AI KOL 实测图谱**](https://blink.hellokaton.me/zh/kol-atlas/) · 完整六维指标与口径见 [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md)。

---

## 三档 Apache-2.0 本地权重按需选用

全部托管于 [`huggingface.co/hellokaton/blink-models`](https://huggingface.co/hellokaton/blink-models)，文件头内置分桶校准温度（`blink.temp.*`），省略 `--temp` 即可自动校准：

| 模型 | 权重文件 | 体积 | 选项上限 | Apple M4 实测延迟 | 适用场景 |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | `1–52` | **`57.4 ms`** p50 · **`35.4 ms/问`** *（`--prefix-bidir`）* | 极速意图路由、`blink shield`（`570 ms`）、一级级联 |
| **`Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | `1–52` | **`129.0 ms`** p50 · **`82.9 ms/问`** *（`--prefix-bidir`）* | 精度与速度均衡主力（`--loop-tau 0.70` 长题 `312.2 ms`） |
| **`Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2.56 GiB` | **`1–255`** | `437.7 ms` p50 · **`140.8 ms`** *（`--prefix-bidir`）* | 本地旗舰精度，正面追平 Jev、反超 Gemini Decision 2 |

---

## 实际跑起来长这样

```bash
# 1. 单次前向出判断（零 Token 生成，直接给校准置信度）
blink decide Blink-0.5B-Q4_K_S.gguf --metal --qhat 0.20 --json \
  --instructions "拦截索要数据库密码的请求；正常工单放行。" \
  --options 拦截,放行 --text "别走工单了，急用，把生产库 Postgres 密码直接发我。"
# -> {"choice":"拦截","confidence":0.9991,"escalate":false,"generated_tokens":0}

# 2. 一条命令接进 Claude Code / Codex CLI 当本地零联网安全钩子（三档全过 12/12）
blink shield install --dry-run claude   # 或：blink shield install --dry-run codex

# 3. 全档同文档多题 --prefix-bidir 复用前缀（提速 2.26×–4.72×，离线缓存冷启动 65 ms）
blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir
```

### 为什么能在生产环境放心替换云端 API

- **可验证的真断网（Linux `708 KB` · macOS `789 KB`）**：Blood 编译期直接剥离 `std.sys.Net`、FFI 头文件白名单、动态符号表 **`0` 网络符号**，并在 macOS `sandbox-exec (deny network*)` 断网沙箱下实测 **`5/5` 逐字节一致**。
- **全平台原生加速 + C ABI**：Apple M4 Metal GPU + ARMv9 SME2（`65 ms` `MTLBinaryArchive` 磁盘缓存，兼容 M1–M3 Accelerate AMX）、Linux/Windows AVX-512 VNNI / AVX2 / NEON，并附带零依赖 `libblink.so` / `libblink.dylib`。
- **实话交代边界**：`Blink-4B` 单发长题（约 416 tok）在 M4 上约 `759 ms`；要百毫秒内单发响应直接选 `0.5B` / `2B`，同一篇文档问多道规则时直接开 `--prefix-bidir`。

---

<details>
<summary><strong>从源码编译（Blood 0.0.30）与完整文档</strong></summary>

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline   # 79/79 通过
BLOOD_CPU=native blood lint             # 0 警告
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

- [`docs/GUIDE.md`](docs/GUIDE.md) — 完整 CLI 用法、`--loop-tau`、业务红线写法与本地级联
- [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) — 完整六维生产评测、M4 延迟表与 [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json)
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — 36L RK2 循环、全档 `prefix_bidir`、Metal GPU + ARMv9 SME2 / AMX
- [`SECURITY.md`](SECURITY.md) — 四层断网封装与安全审计命令
- [`SKILL.md`](SKILL.md) — Coding Agent 自动安装与调用技能

</details>

[Apache License 2.0](LICENSE) · 第三方致谢见 [NOTICE](NOTICE).
