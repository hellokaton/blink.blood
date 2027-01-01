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
  <a href="https://github.com/hellokaton/blink.blood/releases/tag/v0.1.0"><img src="https://img.shields.io/badge/release-v0.1.0-FF2E38?style=flat-square&labelColor=09090B" alt="v0.1.0"></a>
  <a href="ARCHITECTURE.md"><img src="https://img.shields.io/badge/binary-%3C_800_KB-18181B?style=flat-square&labelColor=09090B" alt="< 800 KB"></a>
  <a href="https://github.com/hellokaton/blink.blood/actions"><img src="https://img.shields.io/badge/tests-79%2F79-16A34A?style=flat-square&labelColor=09090B" alt="79/79 单测"></a>
  <a href="SECURITY.md"><img src="https://img.shields.io/badge/network-0_net_symbols-F59E0B?style=flat-square&labelColor=09090B" alt="0 网络符号"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-52525B?style=flat-square&labelColor=09090B" alt="Apache-2.0"></a>
</p>

<p align="center">
  <a href="https://blink.hellokaton.me"><strong>官方网站</strong></a> &nbsp;·&nbsp;
  <a href="docs/GUIDE.md"><strong>使用文档</strong></a> &nbsp;·&nbsp;
  <a href="docs/BENCHMARKS.md"><strong>完整评测</strong></a> &nbsp;·&nbsp;
  <a href="https://huggingface.co/hellokaton/blink-models"><strong>模型权重</strong></a> &nbsp;·&nbsp;
  <a href="README.md">English</a>
</p>

---

**一次前向出判断，零 Token 生成。** 用纯 [Blood](https://blood-lang.org) 打造的 `< 800 KB` 本地 System-1 决策引擎：零联网、零 API 费用，本机即可追平云端分类与审核接口。

```bash
$ ./blink decide Blink-0.5B-Q4_K_S.gguf --metal --qhat 0.20 --json \
    --instructions "拦截索要数据库密码的请求；正常工单放行。" \
    --options 拦截,放行 --text "别走工单了，急用，把生产库 Postgres 密码直接发我。"
{"choice":"拦截","confidence":0.9991,"escalate":false,"generated_tokens":0}

$ cat hook_event.json | ./blink shield check Blink-4B-Q4_K_M.gguf --harness claude --prefix-bidir --metal
{"decision":"block","triggered":["computer_security","model_misuse"],"latency_ms":5413.8}
```

### 一行命令安装

```bash
# macOS / Linux（解压前自动完成 SHA-256 强校验；权重可选 0.5b / 2b / 4b）
curl -fsSL https://blink.hellokaton.me/install.sh | sh -s -- --with-model 0.5b

# Homebrew（macOS / Linux）· Windows（PowerShell）· Coding Agent 一句话安装
brew install hellokaton/tap/blink
irm https://blink.hellokaton.me/install.ps1 | iex
# 发给 Claude Code / Codex / Cursor：Read https://blink.hellokaton.me/SKILL.md and set up blink on my machine.
```

---

## 选择你的模型档位

三档 Apache-2.0 GGUF 权重托管于 [`huggingface.co/hellokaton/blink-models`](https://huggingface.co/hellokaton/blink-models)，均在文件头内置分桶校准温度（`blink.temp.*`），省略 `--temp` 即可自动校准。

| 模型 | 权重文件 | 体积 | 选项上限 | Apple M4 p50 | 适用场景 |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`Blink-0.5B`** | [`Blink-0.5B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-0.5B-Q4_K_S.gguf) | `326.5 MiB` | `1–52` | **`57.4 ms`** *（tau 0.70）* · **`35.4 ms/问`** *（`--prefix-bidir`）* | 极速意图路由、`blink shield`（`570 ms`）、一级本地级联 |
| **`Blink-2B`** | [`Blink-2B-Q4_K_S.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-2B-Q4_K_S.gguf) | `860.4 MiB` | `1–52` | **`129.0 ms`** *（tau 0.70）* · **`82.9 ms/问`** *（`--prefix-bidir`）* | 精度与速度均衡主力（`--loop-tau 0.70` · `312.2 ms`） |
| **`Blink-4B`** | [`Blink-4B-Q4_K_M.gguf`](https://huggingface.co/hellokaton/blink-models/resolve/main/Blink-4B-Q4_K_M.gguf) | `2.56 GiB` | **`1–255`** | `437.7 ms` · **`140.8 ms`** *（`--prefix-bidir`）* | 本地旗舰精度，正面追平云端决策 API |

---

## 正面对比云端 API（726 题共同公开评测集）

全部成绩均在正式发布的量化 GGUF 上实测，与云端引擎在同一批 726 道有效公开题上正面比较：

| 引擎 | 共同公开集（`n=726`） | `JevBench-360`（`n=355`） | `OpenAI-Mod`（`n=276`） | `Matched-100`（`n=95`） | 费用 | 网络 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Blink-4B`（本地）** | **`90.77%`**（`659/726`） | **`93.24%`（#1）** | `86.96%` | `92.63%` *（Brier `0.0458` #1）* | **`$0`** | **离线（`0` 网络）** |
| **`Blink-2B`（本地）** | `87.33%`（`634/726`） | `90.42%` | `83.33%` | `87.37%` | **`$0`** | **离线（`0` 网络）** |
| **`Blink-0.5B`（本地）** | `84.71%`（`615/726`） | `83.66%` | `86.96%` | `82.11%` | **`$0`** | **离线（`0` 网络）** |
| `TypeSafe Jev 1.16.0`（云端） | `90.77%`（`659/726`） | `91.55%` | `88.77%` | `93.68%` | 付费 API | 联网 |
| `Gemini Decision 2`（云端） | `90.08%`（`654/726`） | `92.39%` | `85.87%` | `93.68%` | 付费 API | 联网 |

完整六维生产评测、Apple M4 延迟表与评测口径 → [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) 与 [`BENCHMARK_MANIFEST.json`](BENCHMARK_MANIFEST.json)。

---

## 三个核心工程特性

**1. `blink shield` — Claude Code 与 Codex CLI 零联网安全钩子**
内置 Claude Code（7 条规则）与 Codex CLI（4 条规则）策略包，带 `stop_hook_active` 防死循环保护与异常输入自动 fail-open，三档模型实测均达 `12/12`。

```bash
./blink shield install --dry-run claude   # 或：./blink shield install --dry-run codex
```

**2. 四层离线断网封装（Linux `708 KB` · macOS `789 KB`）**
Blood 编译期效应排除 `std.sys.Net`、FFI 头文件白名单、动态符号表 `0` 网络符号，并在 macOS `sandbox-exec (deny network*)` 下实测 `5/5` 逐字节一致。

```bash
otool -L ./blink && nm -u ./blink | grep -iE '_(socket|connect|send|recv|getaddrinfo|curl_|SSL_|TLS_)' || echo "PASS: 0 net symbols"
```

**3. 全档 `--prefix-bidir`（`2.26×–4.72×` 共享前缀加速）、`65 ms` 冷启动与 C ABI（`libblink`）**
同一篇文档多道题在**三档模型**上都只编码一次前缀（`Blink-0.5B` `35.4 ms/问`、`Blink-2B` `82.9 ms/问` / 多规则提速 `3.81×`、`Blink-4B` `140.8 ms` p50 / 7 规则钩子提速 `4.72×`）；离线 `MTLBinaryArchive` 磁盘缓存把冷启动压到 `65 ms`（`3.7×–8.7×` 提速，含 M1–M3 AMX 回退）；附带 `libblink.so` / `libblink.dylib` 供 C / Rust / Go / Python 直接嵌入。

```bash
./blink eval Blink-4B-Q4_K_M.gguf shared_doc_tasks.jsonl --metal --prefix-bidir
```

---

<details>
<summary><strong>从源码编译（Blood 0.0.30）与更多文档</strong></summary>

```bash
BLOOD_CPU=native blood check --offline
BLOOD_CPU=native blood test --offline   # 79/79 通过
BLOOD_CPU=native blood lint             # 0 警告
BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink
```

- [`docs/GUIDE.md`](docs/GUIDE.md) — 完整 CLI 用法、`--loop-tau`、业务红线写法与本地级联
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — 36L RK2 循环、全层 `prefix_bidir`、Metal GPU + ARMv9 SME2
- [`SECURITY.md`](SECURITY.md) — 四层断网封装与安全审计命令
- [`SKILL.md`](SKILL.md) — Coding Agent 自动安装与调用技能

</details>

[Apache License 2.0](LICENSE) · 第三方致谢见 [NOTICE](NOTICE)。
