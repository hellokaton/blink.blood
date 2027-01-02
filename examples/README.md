# `blink.blood` Examples (`v0.1.0`)

Six public, synthetic, bilingual (`EN + ZH`) JSONL task suites (plus `sample_tasks.jsonl`) covering the core System-1 decision workloads for `blink`. Every file runs directly with `blink bench`, `blink eval`, `blink cascade`, and `blink bench-cascade` using the official checkpoints from [`huggingface.co/hellokaton/blink-models`](https://huggingface.co/hellokaton/blink-models).

| File | Scenario | Task Type | What It Demonstrates |
| :--- | :--- | :---: | :--- |
| [`01_agent_tool_routing.jsonl`](01_agent_tool_routing.jsonl) | Agent tool & intent routing | `choice` | Single-pass 5-way tool selection before invoking a reasoning LLM |
| [`02_safety_prompt_injection.jsonl`](02_safety_prompt_injection.jsonl) | Safety & prompt-injection gate | `noul` | Direct & indirect prompt-injection defense + benign-boundary false-positive tests |
| [`03_multilabel_prefix_fork.jsonl`](03_multilabel_prefix_fork.jsonl) | Long-document multi-label tagging | `noul` | Shared-document prefix-state snapshot fork across consecutive labels |
| [`04_ticket_pr_triage.jsonl`](04_ticket_pr_triage.jsonl) | Support ticket & GitHub PR triage | `choice` | PR risk tiering (`low_docs` to `critical_data_loss`) and support queue routing |
| [`05_quality_rerank_score.jsonl`](05_quality_rerank_score.jsonl) | Ordinal quality & RAG reranking | `score` | Calibrated `0–4` ordinal scoring and continuous expected-score reranking |
| [`06_conformal_cloud_cascade.jsonl`](06_conformal_cloud_cascade.jsonl) | Conformal local-to-strong / cloud cascade | `noul` / `choice` | Local resolution on high-confidence items + `escalate: true` on ambiguous edge cases |
| [`sample_tasks.jsonl`](sample_tasks.jsonl) | Mixed bilingual smoke suite | `noul` / `choice` / `score` | 10-item quick smoke benchmark (`168.7` avg prompt tokens) |

---

## One-Line Commands

Replace `--metal` (Apple Silicon) with `--vnni` / `--avx2` on Linux/Windows x86_64 or `--neon` on Linux ARM64.

### 1. Agent Tool Routing (`choice`)

```bash
./blink bench Blink-0.5B-Q4_K_S.gguf examples/01_agent_tool_routing.jsonl --metal --temp 1.45
```

### 2. Safety & Prompt-Injection Gate (`noul`)

```bash
./blink eval Blink-2B-Q4_K_S.gguf examples/02_safety_prompt_injection.jsonl --metal --temp 2.65
```

### 3. Multi-Label Tagging

Scores each candidate label independently on the shipping bidirectional (`qwen35.attention.causal = false`) checkpoints (CPU backends; causal models automatically reuse document prefix state):

```bash
./blink bench Blink-0.5B-Q4_K_S.gguf examples/03_multilabel_prefix_fork.jsonl --metal --temp 1.45

./blink multilabel Blink-0.5B-Q4_K_S.gguf \
  "Release 4.2 replaces MD5 session signing with HMAC-SHA256, deprecates /legacy-login, and cuts WAL p99 latency." \
  security breaking_change performance billing --temp 1.45
```

### 4. Support Ticket & GitHub PR Risk Triage (`choice`)

```bash
./blink bench Blink-2B-Q4_K_S.gguf examples/04_ticket_pr_triage.jsonl --metal --temp 2.65 --json
```

### 5. Ordinal Quality Scoring & Reranking (`score`)

```bash
./blink eval Blink-2B-Q4_K_S.gguf examples/05_quality_rerank_score.jsonl --metal --temp 2.65
```

### 6. Local Conformal Cascade (`Blink-0.5B` → `Blink-2B`)

```bash
./blink bench-cascade Blink-0.5B-Q4_K_S.gguf Blink-2B-Q4_K_S.gguf \
  examples/06_conformal_cloud_cascade.jsonl --qhat 0.20 --t1-temp 1.45 --t2-temp 2.65 --metal

./blink cascade Blink-0.5B-Q4_K_S.gguf Blink-2B-Q4_K_S.gguf \
  examples/06_conformal_cloud_cascade.jsonl --qhat 0.20 --t1-temp 1.45 --t2-temp 2.65 --metal
```
