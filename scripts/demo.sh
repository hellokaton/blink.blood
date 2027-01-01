#!/usr/bin/env bash
# 15-second terminal showcase for blink.blood (v0.1.0)
# Demonstrates:
#   1. Single-binary linkage & 0-network-symbols proof (Linux libc.so.6 / macOS Apple frameworks)
#   2. Fast local Agent Tool Routing benchmark (blink eval)
#   3. Local 2-tier Conformal Cascade ($0 cloud, escalates only uncertain items)
#   4. Multi-label tagging over one document (blink multilabel)
#
# Usage:
#   ./scripts/demo.sh
#   MODEL_FAST=./Blink-0.5B-Q4_K_S.gguf MODEL_STRONG=./Blink-2B-Q4_K_S.gguf ./scripts/demo.sh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BLINK_BIN="${BLINK_BIN:-${ROOT_DIR}/blink}"
MODEL_FAST="${MODEL_FAST:-Blink-0.5B-Q4_K_S.gguf}"
MODEL_STRONG="${MODEL_STRONG:-Blink-2B-Q4_K_S.gguf}"
EXAMPLES_DIR="${EXAMPLES_DIR:-${ROOT_DIR}/examples}"

if [[ ! -x "${BLINK_BIN}" ]]; then
  echo "error: blink binary not found at '${BLINK_BIN}'. Build with 'BLOOD_CPU=native blood build --offline --release --opt z --lto full -o blink' or set BLINK_BIN." >&2
  exit 1
fi

if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
  ACCEL_FLAG="--metal"
  PLATFORM_NOTE="Apple Silicon Metal GPU + ARMv9 SME2"
else
  ACCEL_FLAG="--vnni"
  PLATFORM_NOTE="Linux x86_64 Pure Blood (0 lines C/C++ inference)"
fi

banner() {
  printf "\n\033[1;36m==> %s\033[0m\n" "$1"
}

banner "1/4 Sub-800 KiB Pure-Blood Binary & 0-Network-Symbols Proof (${PLATFORM_NOTE})"
ls -lh "${BLINK_BIN}"
if [[ "$(uname -s)" == "Darwin" ]]; then
  otool -L "${BLINK_BIN}"
  NET_SYMS="$(nm -u "${BLINK_BIN}" | grep -iE '_(socket|connect|send|recv|getaddrinfo|curl_|SSL_|TLS_)' || true)"
else
  ldd "${BLINK_BIN}"
  NET_SYMS="$(objdump -T "${BLINK_BIN}" | grep -iE '\b(socket|connect|send|recv|getaddrinfo|curl_|SSL_|TLS_|http_)' || true)"
fi
if [[ -z "${NET_SYMS}" ]]; then
  echo "PASS: 0 network symbols in ${BLINK_BIN}"
else
  echo "WARN: unexpected network symbols: ${NET_SYMS}" >&2
fi

if [[ ! -f "${MODEL_FAST}" ]]; then
  echo ""
  echo "Models not found locally (expected '${MODEL_FAST}')."
  echo "Download Blink-0.5B-Q4_K_S.gguf and Blink-2B-Q4_K_S.gguf from https://huggingface.co/hellokaton/blink-models, then re-run:"
  echo "  MODEL_FAST=./Blink-0.5B-Q4_K_S.gguf MODEL_STRONG=./Blink-2B-Q4_K_S.gguf $0"
  exit 0
fi

banner "2/4 Agent Tool Routing (${MODEL_FAST}, ${ACCEL_FLAG})"
"${BLINK_BIN}" eval "${MODEL_FAST}" "${EXAMPLES_DIR}/01_agent_tool_routing.jsonl" \
  "${ACCEL_FLAG}"

if [[ -f "${MODEL_STRONG}" ]]; then
  banner "3/4 Local Conformal Cascade (${MODEL_FAST} -> ${MODEL_STRONG}, qhat=0.20, \$0 cloud)"
  "${BLINK_BIN}" cascade "${MODEL_FAST}" "${MODEL_STRONG}" \
    "${EXAMPLES_DIR}/06_conformal_cloud_cascade.jsonl" \
    --qhat 0.20 "${ACCEL_FLAG}"
fi

banner "4/4 Multi-Label Tagging (1 document -> 4 calibrated tags)"
"${BLINK_BIN}" multilabel "${MODEL_FAST}" \
  "Release 4.2 replaces MD5 session signing with HMAC-SHA256, deprecates /legacy-login, and fixes a WAL p99 latency spike." \
  security breaking_change performance billing
