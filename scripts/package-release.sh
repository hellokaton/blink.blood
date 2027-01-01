#!/usr/bin/env bash
# 4-platform release packager for blink.blood (v0.1.0)
# Builds and packages self-contained single-binary archives + SHA256SUMS:
#   - blink-<VERSION>-linux-x86_64.tar.gz   (libc.so.6 only, 0 network symbols)
#   - blink-<VERSION>-linux-arm64.tar.gz    (libc.so.6 only, 0 network symbols)
#   - blink-<VERSION>-macos-arm64.tar.gz    (Apple Metal + system frameworks, 0 net symbols)
#   - blink-<VERSION>-windows-x86_64.zip    (Windows x86_64 single-binary ZIP)
#
# Usage:
#   ./scripts/package-release.sh [VERSION] [OUTPUT_DIR]
#   VERSION=v0.1.0 BLOOD_CPU=x86-64-v3 ./scripts/package-release.sh
#
# Environment overrides:
#   BLOOD_BIN      Path to blood compiler binary (default: blood)
#   BLOOD_CPU      Target CPU microarchitecture (default: native on Linux, apple-m1/x86-64-v3 on macOS)
#   SKIP_BUILD     Set to 1 to package an already-built binary (defaults to ./blink or ./blink.exe; override with BIN=...)
#   BIN            Path to prebuilt binary when SKIP_BUILD=1
#   SKIP_TESTS     Set to 1 to skip `blood test --offline` and `blood lint`

set -euo pipefail

VERSION="${1:-${VERSION:-v0.1.0}}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${2:-${ROOT_DIR}/dist}"
BLOOD_BIN="${BLOOD_BIN:-blood}"

UNAME_S="$(uname -s)"
UNAME_M="$(uname -m)"

BIN_EXT=""
ARCHIVE_FMT="tar.gz"

case "${UNAME_S}" in
  Linux)  OS_TAG="linux" ;;
  Darwin) OS_TAG="macos" ;;
  MINGW*|MSYS*|CYGWIN*)
    OS_TAG="windows"
    BIN_EXT=".exe"
    ARCHIVE_FMT="zip"
    ;;
  *)
    echo "error: unsupported OS '${UNAME_S}' (expected Linux, Darwin, or Windows/MSYS)" >&2
    exit 1
    ;;
esac

case "${UNAME_M}" in
  x86_64|amd64) ARCH_TAG="x86_64" ;;
  arm64|aarch64) ARCH_TAG="arm64" ;;
  *)
    echo "error: unsupported arch '${UNAME_M}' (expected x86_64 or arm64)" >&2
    exit 1
    ;;
esac

if [[ -z "${BLOOD_CPU:-}" ]]; then
  if [[ "${OS_TAG}" == "macos" && "${ARCH_TAG}" == "arm64" ]]; then
    BLOOD_CPU="apple-m1"
  elif [[ "${ARCH_TAG}" == "x86_64" ]]; then
    # Override with BLOOD_CPU=native or x86-64-v4 for host-tuned AVX-512 builds
    BLOOD_CPU="x86-64-v3"
  else
    BLOOD_CPU="native"
  fi
fi

PKG_NAME="blink-${VERSION}-${OS_TAG}-${ARCH_TAG}"
BIN_NAME="blink${BIN_EXT}"
STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "${STAGE_DIR}"' EXIT

echo "==> Packaging ${PKG_NAME} (BLOOD_CPU=${BLOOD_CPU})"
mkdir -p "${OUT_DIR}"

cd "${ROOT_DIR}"

if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  if ! command -v "${BLOOD_BIN}" >/dev/null 2>&1; then
    echo "error: '${BLOOD_BIN}' not found in PATH. Install Blood 0.0.28+ or set SKIP_BUILD=1." >&2
    exit 1
  fi

  echo "==> Running blood check --offline"
  BLOOD_CPU="${BLOOD_CPU}" "${BLOOD_BIN}" check --offline

  if [[ "${SKIP_TESTS:-0}" != "1" ]]; then
    echo "==> Running blood test --offline"
    BLOOD_CPU="${BLOOD_CPU}" "${BLOOD_BIN}" test --offline
    echo "==> Running blood lint"
    BLOOD_CPU="${BLOOD_CPU}" "${BLOOD_BIN}" lint
  fi

  echo "==> Building release binary"
  BLOOD_CPU="${BLOOD_CPU}" "${BLOOD_BIN}" build --offline --release --opt z --lto full -o "${STAGE_DIR}/${BIN_NAME}"
else
  SRC_BIN="${BIN:-${ROOT_DIR}/${BIN_NAME}}"
  if [[ ! -x "${SRC_BIN}" ]]; then
    echo "error: SKIP_BUILD=1 set but '${SRC_BIN}' does not exist or is not executable" >&2
    exit 1
  fi
  cp "${SRC_BIN}" "${STAGE_DIR}/${BIN_NAME}"
fi

chmod 0755 "${STAGE_DIR}/${BIN_NAME}"

echo "==> Verifying dynamic linkage & 0-network-symbols gate"
if [[ "${OS_TAG}" == "linux" ]]; then
  LDD_OUT="$(ldd "${STAGE_DIR}/${BIN_NAME}")"
  echo "${LDD_OUT}"
  if echo "${LDD_OUT}" | grep -viE 'linux-vdso|libc\.so\.6|ld-linux|not a dynamic executable' | grep -q '\S'; then
    echo "error: unexpected shared library dependency detected on Linux!" >&2
    exit 1
  fi
  if command -v objdump >/dev/null 2>&1; then
    NET_SYMS="$(objdump -T "${STAGE_DIR}/${BIN_NAME}" | grep -iE '\b(socket|connect|bind|listen|accept|send|sendto|sendmsg|recv|recvfrom|recvmsg|getaddrinfo|gethostbyname|res_query|curl_|SSL_|TLS_|http_)' || true)"
    if [[ -n "${NET_SYMS}" ]]; then
      echo "error: forbidden network dynamic symbols detected on Linux:" >&2
      echo "${NET_SYMS}" >&2
      exit 1
    fi
  fi
  echo "OK: Linux binary links strictly libc.so.6 only with 0 network symbols."
elif [[ "${OS_TAG}" == "macos" ]]; then
  OTOOL_OUT="$(otool -L "${STAGE_DIR}/${BIN_NAME}")"
  echo "${OTOOL_OUT}"
  if echo "${OTOOL_OUT}" | tail -n +2 | grep -vE '^\s*/System/Library/Frameworks/(Metal|Foundation|CoreFoundation)\.framework/|^\s*/usr/lib/libSystem\.B\.dylib|^\s*/usr/lib/libobjc\.A\.dylib' | grep -q '\S'; then
    echo "error: unexpected non-system dylib dependency detected on macOS!" >&2
    exit 1
  fi
  if command -v nm >/dev/null 2>&1; then
    NET_SYMS="$(nm -u "${STAGE_DIR}/${BIN_NAME}" | grep -iE '_(socket|connect|bind|listen|accept|send|sendto|sendmsg|recv|recvfrom|recvmsg|getaddrinfo|gethostbyname|curl_|SSL_|TLS_)' || true)"
    if [[ -n "${NET_SYMS}" ]]; then
      echo "error: forbidden network undefined symbols detected on macOS:" >&2
      echo "${NET_SYMS}" >&2
      exit 1
    fi
  fi
  echo "OK: macOS binary links strictly Apple system frameworks only with 0 network symbols."
else
  echo "OK: Windows target (skipping ELF/Mach-O linkage check)."
fi

echo "==> Verifying CLI smoke (--help & --version)"
"${STAGE_DIR}/${BIN_NAME}" --help >/dev/null
BASE_VER="${VERSION#v}"
BASE_VER="${BASE_VER%-ci}"
EXPECTED_VER="blink ${BASE_VER}"
ACTUAL_VER="$("${STAGE_DIR}/${BIN_NAME}" --version)"
echo "    --version: ${ACTUAL_VER}"
if [[ "${ACTUAL_VER}" != "${EXPECTED_VER}" ]]; then
  echo "error: expected --version '${EXPECTED_VER}', got '${ACTUAL_VER}'" >&2
  exit 1
fi

BUNDLE_DIR="${STAGE_DIR}/${PKG_NAME}"
mkdir -p "${BUNDLE_DIR}"
cp "${STAGE_DIR}/${BIN_NAME}" "${BUNDLE_DIR}/${BIN_NAME}"

for f in README.md README.zh-CN.md ARCHITECTURE.md SECURITY.md LICENSE NOTICE SKILL.md llms.txt; do
  if [[ -f "${ROOT_DIR}/${f}" ]]; then
    cp "${ROOT_DIR}/${f}" "${BUNDLE_DIR}/${f}"
  fi
done

if [[ -d "${ROOT_DIR}/examples" ]]; then
  cp -R "${ROOT_DIR}/examples" "${BUNDLE_DIR}/examples"
fi

ARCHIVE_PATH="${OUT_DIR}/${PKG_NAME}.${ARCHIVE_FMT}"
if [[ "${ARCHIVE_FMT}" == "zip" ]]; then
  (
    cd "${STAGE_DIR}"
    if command -v zip >/dev/null 2>&1; then
      zip -qr "${ARCHIVE_PATH}" "${PKG_NAME}"
    else
      powershell.exe -NoProfile -Command "Compress-Archive -Path '${PKG_NAME}' -DestinationPath '${ARCHIVE_PATH}' -Force"
    fi
  )
else
  tar -C "${STAGE_DIR}" -czf "${ARCHIVE_PATH}" "${PKG_NAME}"
fi

echo "==> Updating SHA256SUMS in ${OUT_DIR}"
(
  cd "${OUT_DIR}"
  shopt -s nullglob
  FILES=(blink-*.tar.gz blink-*.zip)
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${FILES[@]}" | sort -k2 > SHA256SUMS
  else
    shasum -a 256 "${FILES[@]}" | sort -k2 > SHA256SUMS
  fi
)

BIN_BYTES="$(wc -c < "${STAGE_DIR}/${BIN_NAME}" | tr -d ' ')"
ARC_BYTES="$(wc -c < "${ARCHIVE_PATH}" | tr -d ' ')"
echo "==> Done!"
echo "    Binary:   ${BIN_BYTES} bytes"
echo "    Archive:  ${ARCHIVE_PATH} (${ARC_BYTES} bytes)"
echo "    Checksum: ${OUT_DIR}/SHA256SUMS"
cat "${OUT_DIR}/SHA256SUMS"
