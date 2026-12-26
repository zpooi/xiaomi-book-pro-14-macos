#!/usr/bin/env bash
# fetch_offline_files.sh — Download/prepare the 4 offline archives for build_nvrmfb_offline.sh
# and verify every one against SHA256SUMS.txt.
#
# Why these 4 files are not committed to the Git repo:
#   - NVIDIA-Linux-x86_64-620.70.06.run is ~525 MiB (> GitHub's 100 MB non-LFS file limit).
#   - nullmoth-nvidia-3.4.1.tar.gz is already in this repo under 软件/macOS/ (via Git LFS).
#   All 4 files are fetched byte-for-byte from their official upstream URLs below and MUST
#   pass the pinned SHA-256 checks before this script reports success.
#
# Usage:
#   bash fetch_offline_files.sh                          # fill MX450-离线源码与固件/ next to this script
#   bash fetch_offline_files.sh --out ~/NullMothWork     # fill another folder instead
#   bash fetch_offline_files.sh --repo /path/to/repo     # where to look for 软件/macOS/nullmoth-nvidia-3.4.1.tar.gz
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OUT="$HERE"
REPO=$(cd "$HERE/.." && pwd)

while [ $# -gt 0 ]; do
  case "$1" in
    --out)  [ $# -ge 2 ] || { echo "--out needs a directory" >&2; exit 1; }; OUT=$2; shift 2 ;;
    --repo) [ $# -ge 2 ] || { echo "--repo needs a directory" >&2; exit 1; }; REPO=$2; shift 2 ;;
    -h|--help) sed -n '2,18p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 1 ;;
  esac
done

mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
SUMS="$HERE/SHA256SUMS.txt"
[ -f "$SUMS" ] || { echo "missing $SUMS" >&2; exit 1; }

# Pick a sha256 tool (macOS: shasum; Linux / Git Bash: sha256sum)
if command -v shasum >/dev/null 2>&1; then
  sha_file() { shasum -a 256 "$1" | awk '{print $1}'; }
  check_sums() { (cd "$1" && shasum -a 256 -c "$SUMS"); }
elif command -v sha256sum >/dev/null 2>&1; then
  sha_file() { sha256sum "$1" | awk '{print $1}'; }
  check_sums() { (cd "$1" && sha256sum -c "$SUMS"); }
else
  echo "ERROR: neither shasum nor sha256sum found in PATH" >&2
  exit 1
fi

expected_sha() { # <filename> -> expected hex digest from SHA256SUMS.txt
  awk -v f="$1" '$2 == f {print $1; exit}' "$SUMS"
}

need_file() { # <filename> -> 0 if missing or hash mismatch, 1 if already good
  local dst="$OUT/$1" exp got
  exp=$(expected_sha "$1")
  [ -n "$exp" ] || { echo "ERROR: $1 not listed in $SUMS" >&2; exit 1; }
  if [ -f "$dst" ]; then
    got=$(sha_file "$dst")
    if [ "$got" = "$exp" ]; then
      echo "[OK] already present and hash-verified: $dst"
      return 1
    fi
    echo "[WARN] $dst exists but SHA-256 mismatch (will fetch a clean copy; old file left as .bad)" >&2
    mv -f "$dst" "$dst.bad"
  fi
  return 0
}

fetch_to() { # <url> <filename>
  local url="$1" name="$2" dst="$OUT/$2" tmp="$OUT/$2.part" exp got
  exp=$(expected_sha "$name")
  echo "[GET] $name"
  echo "      $url"
  curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$tmp" "$url"
  got=$(sha_file "$tmp")
  if [ "$got" != "$exp" ]; then
    echo "ERROR: SHA-256 mismatch for downloaded $name" >&2
    echo "       got:      $got" >&2
    echo "       expected: $exp" >&2
    rm -f "$tmp"
    exit 1
  fi
  mv -f "$tmp" "$dst"
  echo "[OK] downloaded and hash-verified: $dst"
}

command -v curl >/dev/null 2>&1 || { echo "ERROR: curl not found in PATH" >&2; exit 1; }

# 1. NullMoth driver source (v3.4.1 tag archive; GitHub tag tarballs are deterministic)
if need_file "nvidia-macos-driver-3.4.1-src.tar.gz"; then
  fetch_to "https://github.com/nullmoth/nvidia-macos-driver/archive/refs/tags/v3.4.1.tar.gz" \
           "nvidia-macos-driver-3.4.1-src.tar.gz"
fi

# 2. NVIDIA Open GPU Kernel Modules 620.70.06 (headers for compiling NVRMFB)
if need_file "open-gpu-kernel-modules-620.70.06.tar.gz"; then
  fetch_to "https://github.com/NVIDIA/open-gpu-kernel-modules/archive/refs/tags/620.70.06.tar.gz" \
           "open-gpu-kernel-modules-620.70.06.tar.gz"
fi

# 3. NVIDIA Linux .run (ONLY a data carrier for GSP firmware — NEVER execute it!)
if need_file "NVIDIA-Linux-x86_64-620.70.06.run"; then
  fetch_to "https://download.nvidia.com/XFree86/Linux-x86_64/620.70.06/NVIDIA-Linux-x86_64-620.70.06.run" \
           "NVIDIA-Linux-x86_64-620.70.06.run"
fi

# 4. Official NullMoth 3.4.1 binary package — reuse the LFS copy already in this repo when present
if need_file "nullmoth-nvidia-3.4.1.tar.gz"; then
  LOCAL_PKG="$REPO/软件/macOS/nullmoth-nvidia-3.4.1.tar.gz"
  EXP_PKG=$(expected_sha "nullmoth-nvidia-3.4.1.tar.gz")
  if [ -f "$LOCAL_PKG" ] && [ "$(sha_file "$LOCAL_PKG")" = "$EXP_PKG" ]; then
    echo "[COPY] reusing repo LFS file: $LOCAL_PKG"
    cp "$LOCAL_PKG" "$OUT/nullmoth-nvidia-3.4.1.tar.gz"
  else
    fetch_to "https://github.com/nullmoth/nvidia-macos-driver/releases/download/v3.4.1/nullmoth-nvidia-3.4.1.tar.gz" \
             "nullmoth-nvidia-3.4.1.tar.gz"
  fi
fi

echo
echo "=== Final SHA256SUMS.txt check in $OUT ==="
check_sums "$OUT"
echo
echo "ALL 4 OFFLINE FILES VERIFIED."
echo "Reminder: NEVER execute NVIDIA-Linux-x86_64-620.70.06.run — it is unpacked as data only."
echo "Next step (on macOS, with full Xcode installed):"
echo "  bash MX450-补丁包/scripts/build_nvrmfb_offline.sh --offline \"$OUT\" --work \"\$HOME/NullMothBuild\""
