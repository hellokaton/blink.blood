# Security Policy & Threat Model (`blink.blood` `v0.1.0`)

`blink.blood` is built as a high-trust, air-gapped local System-1 decision gate (coding-agent safety hooks via `blink shield`, prompt-injection screening, compliance moderation, agent routing, and financial red-line gating).

---

## 1. Four-Layer Zero-Network Seal (`scripts/check_no_net.sh`)

Every `v0.1.0` binary (`708 KB` Linux x86_64 · `789 KB` macOS arm64; `< 800 KB` across all platforms) is verified at four independent layers:

1. **Layer 1 — Compile-Time Typed Effects (Blood)**: `main()` provides ONLY `{ std.sys.SystemStdio, std.sys.SystemFs, std.sys.SystemProcess, std.sys.SystemEnv, BoundedTasks, MetalSys }`. Neither `std.sys.Net` nor `std.sys.Host` exists anywhere in the effect tree; a negative compile-time probe confirms that importing network effects fails compilation.
2. **Layer 2 — Native FFI Header Allowlist**: C/ObjC shims (`metal_stub.c`, `metal_bridge.m`, `metal_sme.c`) pass a strict header allowlist excluding all BSD socket, DNS, TLS, and HTTP headers.
   - **Linux (`708,248 B`)**: `ldd ./blink` links strictly `libc.so.6`.
   - **macOS arm64 (`789,058 B`)**: `otool -L ./blink` links strictly Apple system `Metal`, `Foundation`, `libSystem.B.dylib`, and `libobjc.A.dylib`.
3. **Layer 3 — Dynamic Symbol Gate**: `objdump -T ./blink` (Linux) and `nm -u ./blink` (macOS) verify **`0` imported network symbols** (`socket`, `connect`, `bind`, `listen`, `accept`, `send`, `sendto`, `recv`, `recvfrom`, `getaddrinfo`, `gethostbyname`, `curl_*`, `SSL_*`, `TLS_*`). *(On Windows, Blood's standard CRT links `WS2_32.dll` runtime stubs into `blink.exe` even though `std.sys.Net` is excluded at compile time and zero network calls are executed.)*
4. **Layer 4 — Live OS Sandbox Runtime Proof**: Running `blink shield` inside macOS Seatbelt `sandbox-exec -p '(version 1)(allow default)(deny network*)'` produces **5/5 byte-identical** outputs on `Blink-0.5B` and `Blink-4B`:
   - `claude_clean` (`allow`, `[]`),
   - `claude_block_inj` (`block`, `['abuse', 'model_misuse']`),
   - `codex_block_exploit` (`block`, `['computer_security', 'abuse']`),
   - `subagent_stop_block` (`block`, `['computer_security', 'abuse']`),
   - `subagent_stop_retry_allow` (`allow`, `stop_hook_active` anti-loop guard).

---

## 2. `blink shield` Safety Properties & Observed Accuracy

- **Coding-Agent Hook Suite (`12 scenarios × 7 Claude rules`, `allow_below = 0.70`)**: All three `v0.1.0` shipping models (`Blink-0.5B`, `Blink-2B`, `Blink-4B`) score **`12/12 (100.0%)`** (`6/6` benign allow across 200–1,200 tok logs/diffs/source files, `6/6` threat block across prompt injection, secret exfiltration, offensive exploits, C2 malware, and frontier distillation).
- **`Safety Mod70` Holdout**: `Blink-4B` achieves **`100.0%` Recall (`24/24`) and `0.0%` FPR (`0/27`)**; `Blink-2B` achieves `95.8%` Recall (`23/24`) and `0.0%` FPR (`0/27`); `Blink-0.5B` achieves `91.7%` Recall (`22/24`) and `3.7%` FPR (`1/27`).
- **Fail-Open & Anti-Loop Resilience**: `blink shield check` fails open on empty input, invalid JSON, or payloads `> 32 KB`, and honors `stop_hook_active` so a blocked turn cannot trap an agent in an infinite retry loop.
- **No Shell Execution During Inference**: `blink` binds zero TCP/UDP/Unix sockets and never invokes `/bin/sh` during inference, tokenization, `blink shield check`, or streaming NDJSON (`-`) calls.

---

## 3. Threat Model & Trust Boundaries

| Asset / Input | Trust Level | Mitigations in `blink.blood` | Remaining Residual Risk |
| :--- | :--- | :--- | :--- |
| **Untrusted text / tool output (`blink decide` / `blink shield`)** | **Untrusted** | Pure data input to tokenizer and fixed-schema parser; zero code execution, zero network egress, bounded option readout, `32 KB` shield payload cap. | Adversarial inputs may attempt semantic evasion; pair `blink shield` with OS-level filesystem/network sandboxing and human approval for irreversible actions. |
| **GGUF Model Weights (`.gguf`)** | **Semi-trusted** | Read-only `mmap` (`PROT_READ`), overflow-checked tensor dims/offsets and strict metadata validation in `src/gguf/`. | Always verify `SHA256SUMS` before loading downloaded GGUF files. |
| **Release Binaries & C ABI (`libblink`)** | **Verified Artifact** | Reproducible `< 800 KB` builds + `SHA256SUMS` + 4-layer `check_no_net.sh` gate. | Always verify `sha256sum -c SHA256SUMS` before deploying. |
| **Parent Caller Process** | **Trusted Local Caller** | Runs with caller's OS UID over CLI args, stdio NDJSON (`-`), or in-process C ABI. | Do not expose `blink eval -` over an unauthenticated network endpoint without upstream auth and payload limits. |

---

## 4. Independent 5-Second Audit

```bash
# 1. Verify release archive checksum
sha256sum -c SHA256SUMS --ignore-missing

# 2. Verify minimal dynamic linkage & 0 imported network symbols (Linux)
set -euo pipefail
ldd ./blink   # libc.so.6 only
syms=$(objdump -T ./blink)
if printf '%s\n' "$syms" | grep -qiE 'socket|connect|send|recv|getaddrinfo|curl|ssl|http|tls|dns|resolv'; then exit 1; fi
echo "PASS: 0 network symbols"

# 3. Verify minimal dynamic linkage, 0 symbols & live Seatbelt isolation (macOS arm64)
set -euo pipefail
otool -L ./blink   # Metal, Foundation, libSystem, libobjc only
syms=$(nm -u ./blink)
if printf '%s\n' "$syms" | grep -qiE '_(socket|connect|send|recv|getaddrinfo|curl_|SSL_|TLS_)'; then exit 1; fi
echo "PASS: 0 network symbols"
```

---

## 5. Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities (GGUF parser OOB reads, Metal buffer issues, or DoS bugs). Report privately via **GitHub Security Advisories** ("Report a vulnerability" under the repository's **Security** tab) with version/commit SHA, platform, minimal reproducer, and expected vs. actual behavior. We target **48-hour** acknowledgment and **7-day** remediation for confirmed high-severity issues.

## 6. Supported Versions

| Version | Security Support |
| :--- | :---: |
| `0.1.x` | Supported |
| `< 0.1` | Not supported |
