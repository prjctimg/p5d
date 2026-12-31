#!/usr/bin/env bash
# p5d installer — https://github.com/prjctimg/p5d
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/prjctimg/p5d/main/install.sh | bash
#   install.sh                        # download and install the release for this system
#   install.sh --version 0.1.3        # pin a specific release
#   install.sh --prefix ~/.local      # install under a custom prefix
#
# When run from inside a p5d release archive (the p5d binary sits next to the
# script) the same file installs the bundled binary directly. The standalone
# form is a thin bootstrap: it downloads the per-platform archive, extracts it,
# and installs from it.

set -euo pipefail

REPO="prjctimg/p5d"
BIN_NAME="p5d"

NC='\033[0m'
MUTED='\033[0;2m'
RED='\033[0;31m'
GREEN='\033[0;32m'
BOLD='\033[1m'

usage() {
  cat <<EOF
p5d installer — https://github.com/${REPO}

Usage: install.sh [options]

Options:
  -h, --help            Show this help message
  -v, --version <ver>   Install a specific version (e.g. 0.1.3)
  -p, --prefix <dir>    Install prefix (default: \$HOME/.local)

When run from inside a release archive this file installs the bundled binary.

Examples:
  curl -fsSL https://raw.githubusercontent.com/prjctimg/p5d/main/install.sh | bash
  install.sh --version 0.1.3
  install.sh --prefix /usr/local
EOF
}

info() { printf "${MUTED}%s${NC}\n" "$*" >&2; }
log() { printf "${NC}%s\n" "$*" >&2; }
ok() { printf "${GREEN}✔${NC} %s\n" "$*" >&2; }
die() {
  printf "${RED}%s${NC}\n" "$*" >&2
  exit 1
}
need() {
  command -v "$1" >/dev/null 2>&1 || die "requires '$1' — install it first, or download a release archive manually"
}

stage() { printf "${BOLD}%s${NC}" "$*" >&2; }
stage_ok() { printf " ${GREEN}✔${NC}\n" >&2; }
stage_fail() { printf " ${RED}✘${NC}\n" >&2; }

curl_supports() {
  curl --help all 2>/dev/null | grep -q -- "$1"
}

CURL_WAIT=(--silent --show-error --connect-timeout 10 --max-time 60 --retry 2 --retry-delay 2)
if curl_supports "retry-connrefused"; then
  CURL_WAIT+=(--retry-connrefused)
fi

api_get() {
  curl "${CURL_WAIT[@]}" -fsSL "$1"
}

remote_size() {
  curl -fsSLI --connect-timeout 10 --max-time 30 "$1" 2>/dev/null \
    | awk '/^[Cc]ontent-[Ll]ength:/ { gsub(/\r/, "", $2); n = $2 } END { print n + 0 }'
}

DOWNLOAD_STALL_SECS=90

download_simple() {
  local url="$1" out="$2"
  local curl_common=(-fL --silent --show-error --connect-timeout 15
    --retry 3 --retry-delay 2)

  local tty=0
  if [ -t 2 ]; then tty=1; fi

  local total pid have prev=-1 still=0 last=-1 code=0 killed=0
  total="$(remote_size "$url")"
  curl "${curl_common[@]}" "$url" -o "$out" &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ -f "$out" ]; then
      have="$(wc -c < "$out" 2>/dev/null || echo 0)"
      have="${have:-0}"
    else
      have=0
    fi

    if [ "${have}" -gt "${prev}" ]; then
      still=0
    else
      still=$((still + 1))
      if [ "${still}" -ge "${DOWNLOAD_STALL_SECS}" ]; then
        kill "${pid}" 2>/dev/null || true
        killed=1
        break
      fi
    fi
    prev="${have}"

    if [ "${tty}" -eq 1 ]; then
      if [ "${total}" -gt 0 ] 2>/dev/null; then
        local pct=$((have * 100 / total))
        if [ "${pct}" -gt 100 ]; then pct=100; fi
        if [ "${pct}" -lt "${last}" ]; then pct="${last}"; fi
        if [ "${pct}" -ne "${last}" ]; then
          printf "${MUTED}📥 Downloading: %3d%%   ${NC}\r" "$pct" >&2
          last="${pct}"
        fi
      elif [ "${last}" -lt 0 ]; then
        printf "${MUTED}📥 Downloading…${NC}\r" >&2
        last=0
      fi
    fi
    sleep 1
  done
  wait "${pid}" 2>/dev/null || code=$?

  if [ "${tty}" -eq 1 ]; then
    printf '\r%*s\r' 24 '' >&2
  fi
  if [ "${killed}" -eq 1 ]; then
    return 28
  fi
  return "${code}"
}

VERSION=""
PREFIX="${PREFIX:-$HOME/.local}"
ASSET_URL=""
BOOTSTRAP_TMPDIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    -v | --version)
      if [[ -n "${2:-}" ]]; then
        VERSION="$2"
        shift 2
      else
        die "--version requires a version argument"
      fi
      ;;
    -p | --prefix)
      if [[ -n "${2:-}" ]]; then
        PREFIX="$2"
        shift 2
      else
        die "--prefix requires a directory argument"
      fi
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd 2>/dev/null || true)"
IN_ARCHIVE=0
if [ -n "${SCRIPT_DIR}" ] && { [ -f "${SCRIPT_DIR}/${BIN_NAME}" ] || [ -f "${SCRIPT_DIR}/${BIN_NAME}.exe" ]; }; then
  IN_ARCHIVE=1
fi

OS=""
ARCH=""
PLATFORM=""
EXE_SUFFIX=""

is_termux() {
  [ -n "${TERMUX_VERSION:-}" ] && return 0
  case "${PREFIX:-}" in
    *com.termux*) return 0 ;;
  esac
  return 1
}

detect_platform() {
  OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
  case "${OS}" in
    linux) ;;
    darwin) ;;
    mingw*|msys*|cygwin*) OS="windows" ;;
    *) die "unsupported OS: ${OS} (expected linux, darwin, or windows)" ;;
  esac

  ARCH="$(uname -m)"
  case "${ARCH}" in
    x86_64 | amd64) ARCH="x86_64" ;;
    aarch64 | arm64) ARCH="aarch64" ;;
    *) die "unsupported architecture: ${ARCH} (expected x86_64 or aarch64)" ;;
  esac

  EXE_SUFFIX=""
  if [ "${OS}" = "windows" ]; then
    EXE_SUFFIX=".exe"
    PLATFORM="x86_64-windows"
    return
  fi

  if [ "${OS}" = "darwin" ]; then
    PLATFORM="${ARCH}-darwin"
    return
  fi

  local musl=0
  if [ -f /etc/alpine-release ]; then
    musl=1
  elif command -v ldd >/dev/null 2>&1 && ldd --version 2>&1 | grep -qi musl; then
    musl=1
  elif ls /lib/ld-musl-* >/dev/null 2>&1; then
    musl=1
  fi

  if [ "${musl}" = "1" ]; then
    PLATFORM="${ARCH}-linux-musl"
  else
    PLATFORM="${ARCH}-linux"
  fi

  # Termux (Android/bionic) is not glibc-compatible. Blood has no native
  # Termux toolchain yet; use the aarch64-linux build inside proot-distro.
  if is_termux; then
    if [ "${ARCH}" = "aarch64" ]; then
      PLATFORM="aarch64-linux"
      info "note: Termux detected (bionic). Official p5d builds are glibc aarch64-linux."
      info "run this binary inside a proot-distro glibc distro (e.g. proot-distro install ubuntu && proot-distro login ubuntu)."
    else
      die "Termux is supported only on aarch64 (detected ${ARCH})"
    fi
  fi
}

resolve_latest_stable_tag() {
  local tag
  tag="$(api_get "https://api.github.com/repos/${REPO}/releases/latest" \
    | sed -n 's/.*"tag_name": *"v\([^"]*\)".*/\1/p' || true)"
  [ -n "${tag}" ] || die "could not reach the GitHub API for the latest release (offline, blocked, or rate limited — try: install.sh --version <ver>)"
  echo "${tag}"
}
install_binary() {
  local src="$1"
  local bindir="${BINDIR:-${PREFIX}/bin}"
  local dest="${bindir}/${BIN_NAME}${EXE_SUFFIX}"

  mkdir -p "${bindir}"
  rm -f "${dest}"
  cp "${src}" "${dest}"
  chmod +x "${dest}" 2>/dev/null || true
  ok "installed ${BIN_NAME}${EXE_SUFFIX} to ${dest}"

  # Install bundled assets (types/inject) so the daemon can find them.
  local src_dir
  src_dir="$(cd "$(dirname "${src}")" && pwd)"
  if [ -d "${src_dir}/assets" ]; then
    local share_dir="${PREFIX}/share/p5d"
    mkdir -p "${share_dir}"
    rm -rf "${share_dir}/assets"
    cp -r "${src_dir}/assets" "${share_dir}/assets"
    ok "installed assets to ${share_dir}/assets"
  fi

  case ":${PATH}:" in
    *":${bindir}:"*) ;;
    *)
      info "note: ${bindir} is not in PATH"
      info "add it with: export PATH=\"${bindir}:\$PATH\""
      ;;
  esac
}

install_from_archive() {
  detect_platform
  local src=""
  if [ -n "${SCRIPT_DIR}" ] && [ -f "${SCRIPT_DIR}/${BIN_NAME}${EXE_SUFFIX}" ]; then
    src="${SCRIPT_DIR}/${BIN_NAME}${EXE_SUFFIX}"
  elif [ -n "${SCRIPT_DIR}" ] && [ -f "${SCRIPT_DIR}/${BIN_NAME}" ]; then
    src="${SCRIPT_DIR}/${BIN_NAME}"
  else
    die "could not find ${BIN_NAME} binary next to install.sh"
  fi
  stage "📦 installing ${BIN_NAME}"
  install_binary "${src}"
  stage_ok
}

bootstrap_install() {
  need curl
  need tar

  detect_platform

  local tag
  if [ -n "${VERSION}" ]; then
    tag="v${VERSION#v}"
  else
    stage "🔎 resolving the latest stable release"
    VERSION="$(resolve_latest_stable_tag)"
    tag="v${VERSION}"
    stage_ok
    info "latest stable: v${VERSION}"
  fi

  local ext="tar.gz"
  if [ "${OS}" = "windows" ]; then
    ext="zip"
  fi
  local archive_name="${BIN_NAME}-${PLATFORM}.${ext}"
  local url="https://github.com/${REPO}/releases/download/${tag}/${archive_name}"

  local label="${BIN_NAME} (${tag#v})"

  BOOTSTRAP_TMPDIR="$(mktemp -d)" || die "mktemp failed"
  trap 'exit 130' INT
  trap 'exit 143' TERM
  trap 'rm -rf "${BOOTSTRAP_TMPDIR:?}"' EXIT

  log "⬇️  ${label}"
  if ! download_simple "${url}" "${BOOTSTRAP_TMPDIR}/${archive_name}"; then
    die "download failed: ${url}"
  fi
  ok "downloaded ${BIN_NAME}"

  stage "📂 extracting"
  if [ "${ext}" = "zip" ]; then
    need unzip
    unzip -q "${BOOTSTRAP_TMPDIR}/${archive_name}" -d "${BOOTSTRAP_TMPDIR}" || {
      stage_fail
      die "could not extract ${archive_name} (truncated download?)"
    }
  else
    tar -xzf "${BOOTSTRAP_TMPDIR}/${archive_name}" -C "${BOOTSTRAP_TMPDIR}" || {
      stage_fail
      die "could not extract ${archive_name} (truncated download?)"
    }
  fi
  stage_ok

  local extracted_dir="${BOOTSTRAP_TMPDIR}/${BIN_NAME}-${PLATFORM}"
  local binfile="${BIN_NAME}${EXE_SUFFIX}"
  local src="${extracted_dir}/${binfile}"
  if [ ! -f "${src}" ]; then
    src="$(find "${BOOTSTRAP_TMPDIR}" -type f \( -name "${BIN_NAME}" -o -name "${BIN_NAME}.exe" \) | head -n 1 || true)"
  fi
  [ -n "${src}" ] && [ -f "${src}" ] || die "archive did not contain ${binfile}"

  stage "📦 installing ${BIN_NAME}"
  install_binary "${src}"
  stage_ok

  info "run '${BIN_NAME} --help' to get started"
}

main() {
  if [ "${IN_ARCHIVE}" = "1" ]; then
    install_from_archive
  else
    bootstrap_install
  fi
}

main "$@"
