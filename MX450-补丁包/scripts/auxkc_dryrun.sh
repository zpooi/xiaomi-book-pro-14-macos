#!/bin/bash
# auxkc_dryrun.sh — Dry-run AuxKC build experiments into a TEMP directory only.
# NEVER replaces, moves, or deletes /Library/KernelCollections/AuxiliaryKernelExtensions.kc.
#
# What it answers (before OR after installing NullMoth):
# WhateverXe-Graphics 0.4.6 installs 3 kexts into /Library/Extensions:
#   org.b00t0x.AppleIntelTGLCompat             (AppleIntelTGLCompat.kext)
#   com.apple.driver.AppleIntelTGLGraphics     (AppleIntelTGLGraphics.kext, depends on Compat)
#   com.apple.driver.AppleIntelTGLGraphicsFramebuffer (AppleIntelTGLGraphicsFramebuffer.kext, depends on Compat)
# NullMoth's install.sh (lines 436, 644) builds AuxKC WITHOUT -x; its comment at line 44 says
# "From a repository alone kmutil leaves out kexts with Apple identifiers (measured on macOS 26.7.1)".
# When that drops AppleIntelTGLGraphics/Framebuffer (com.apple.*), install.sh:666 calls die and
# rolls everything back. Meanwhile WhateverXe-Graphics 0.4.6's OWN postinstall builds AuxKC WITH
# -x and explicit -p for EVERY kext in /Library/Extensions (and -B -S, NO -L, --no-authentication).
#
# This script stages a private copy in a temp dir and tests THREE official parameter sets side by side:
#   A = NullMoth stock      (no -x, --repository only)
#   B = NullMoth fallback   (no -x, --repository + explicit -p for every kext)
#   C = WhateverXe postinst (-x -V release -r repo, explicit -p for every kext, --no-authentication, NO -L)
#
# Usage:
#   # Dry-run with whatever is CURRENTLY in /Library/Extensions:
#   sudo bash auxkc_dryrun.sh
#   # Pre-flight BEFORE installing NullMoth — include NullMoth's 4 kexts from an extracted official pkgroot:
#   sudo bash auxkc_dryrun.sh --pkgroot "$HOME/NullMothInstall/pkgroot"
#   # If kmutil says "Missing Developer Kit", pass the matching KDK directory explicitly:
#   sudo bash auxkc_dryrun.sh --pkgroot ... --kdk /Library/Developer/KDKs/KDK_<version>_<build>.kdk
set -uo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

OUT=""
REPO="/Library/Extensions"
PKGROOT=""
KDK=""
KERNEL="/System/Library/Kernels/kernel"
KB="/System/Library/KernelCollections/BootKernelExtensions.kc"
KS="/System/Library/KernelCollections/SystemKernelExtensions.kc"

while [ $# -gt 0 ]; do
  case "$1" in
    --out) [ $# -ge 2 ] || { echo "STOP: --out needs a directory" >&2; exit 2; }; OUT=$2; shift 2 ;;
    --repo) [ $# -ge 2 ] || { echo "STOP: --repo needs a directory" >&2; exit 2; }; REPO=$2; shift 2 ;;
    --pkgroot) [ $# -ge 2 ] || { echo "STOP: --pkgroot needs a directory" >&2; exit 2; }; PKGROOT=$2; shift 2 ;;
    --kdk) [ $# -ge 2 ] || { echo "STOP: --kdk needs a .kdk path" >&2; exit 2; }; KDK=$2; shift 2 ;;
    -h|--help) sed -n '2,34p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

[ "$(uname -s)" = "Darwin" ] || { echo "STOP: run on macOS" >&2; exit 1; }
[ -d "$REPO" ] || { echo "STOP: --repo not a directory: $REPO" >&2; exit 1; }

if [ -z "$OUT" ]; then
  CONSOLE_U=$(stat -f %Su /dev/console 2>/dev/null || echo "")
  if [ -n "$CONSOLE_U" ] && [ "$CONSOLE_U" != "root" ] && [ -d "/Users/$CONSOLE_U" ]; then
    HOME_DIR="/Users/$CONSOLE_U"
  else
    HOME_DIR="$HOME"
  fi
  OUT="$HOME_DIR/auxkc-dryrun-$(date +%Y%m%d-%H%M%S)"
fi
mkdir -p "$OUT" || { echo "STOP: cannot create $OUT" >&2; exit 1; }
chmod 755 "$OUT"

# macOS 26 kmutil skips kexts not owned by root ("No binaries or codeless kexts were provided").
# Mirror install.sh:427-435 exactly.
STAGE_REPO="$OUT/repo"
echo "Staging private repository copy from $REPO -> $STAGE_REPO ..."
for k in "$REPO"/*.kext; do
  [ -d "$k" ] || continue
  ditto "$k" "$STAGE_REPO/$(basename "$k")" || { echo "STOP: ditto $k failed" >&2; exit 1; }
done

if [ -n "$PKGROOT" ]; then
  [ -d "$PKGROOT/Library/Extensions/NVRM.kext" ] || { echo "STOP: $PKGROOT is not a valid NullMoth pkgroot (no NVRM.kext)" >&2; exit 1; }
  MAJ=$(sw_vers -productVersion | cut -d. -f1)
  VACCEL="$PKGROOT/Library/NullMoth/kexts/$MAJ/NVAccel.kext"
  [ -d "$VACCEL" ] || VACCEL="$PKGROOT/Library/NullMoth/kexts/26/NVAccel.kext"
  [ -d "$VACCEL" ] || { echo "STOP: NVAccel for macOS $MAJ not found under $PKGROOT/Library/NullMoth/kexts" >&2; exit 1; }
  echo "Also staging NullMoth 4 kexts from $PKGROOT (NVAccel from macOS $MAJ folder)..."
  for k in "$PKGROOT/Library/Extensions/NVRM.kext" \
           "$VACCEL" \
           "$PKGROOT/Library/Extensions/NVRMFB.kext" \
           "$PKGROOT/Library/Extensions/NVRMAGDC.kext"; do
    rm -rf "$STAGE_REPO/$(basename "$k")"
    ditto "$k" "$STAGE_REPO/$(basename "$k")" || { echo "STOP: ditto $k failed" >&2; exit 1; }
  done
fi

if [ "$(id -u)" -eq 0 ]; then
  chown -R root:wheel "$STAGE_REPO"
fi
chmod -R go-w "$STAGE_REPO" 2>/dev/null || true

KARG=(--allow-missing-kdk)
[ -f "$KERNEL" ] && KARG+=(--kernel "$KERNEL")
[ -n "$KDK" ] && KARG+=(--kdk "$KDK")

PARGS=()
for x in "$STAGE_REPO"/*.kext; do
  [ -d "$x" ] && PARGS+=(-p "$x")
done

# Expected bundle IDs: all com.nullmoth.NVRM* / NVAccel present in STAGE_REPO + the 3 TGL bundle IDs.
EXPECTED_IDS="com.nullmoth.NVRM com.nullmoth.NVAccel com.nullmoth.NVRMFB com.nullmoth.NVRMAGDC org.b00t0x.AppleIntelTGLCompat com.apple.driver.AppleIntelTGLGraphics com.apple.driver.AppleIntelTGLGraphicsFramebuffer"
for k in "$STAGE_REPO"/*.kext; do
  [ -f "$k/Contents/Info.plist" ] || continue
  bid=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$k/Contents/Info.plist" 2>/dev/null || true)
  case "$bid" in
    com.nullmoth.*|org.b00t0x.AppleIntelTGLCompat)
      case " $EXPECTED_IDS " in *" $bid "*) ;; *) EXPECTED_IDS="$EXPECTED_IDS $bid" ;; esac ;;
  esac
done

run_case() {
  local tag=$1; shift
  local kc="$OUT/$tag.kc"
  local log="$OUT/$tag.log"
  local ins="$OUT/$tag.inspect.txt"
  rm -f "$kc"
  echo
  echo "======================================================================"
  echo "CASE $tag"
  kmutil "$@" -A "$kc" > "$log" 2>&1
  local rc=$?
  echo "exit code: $rc (full log: $log)"
  if [ $rc -ne 0 ] || [ ! -s "$kc" ]; then
    echo "-- last 20 lines of log:"
    tail -n 20 "$log" | sed 's/^/   /'
    echo "-- RESULT: BUILD FAILED"
    return 1
  fi
  kmutil inspect -a x86_64 -A "$kc" > "$ins" 2>/dev/null || true
  echo "-- target bundle IDs in this collection:"
  local missing=0
  local id
  for id in $EXPECTED_IDS; do
    if grep -Fwq -- "$id" "$ins"; then
      echo "   [OK]      $id"
    else
      echo "   [MISSING] $id"
      missing=$((missing + 1))
    fi
  done
  echo "-- all kexts from $STAGE_REPO NOT in this collection (check for surprises):"
  local dropped=0
  for x in "$STAGE_REPO"/*.kext; do
    [ -f "$x/Contents/Info.plist" ] || continue
    id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$x/Contents/Info.plist" 2>/dev/null || true)
    [ -n "$id" ] || continue
    if ! grep -Fwq -- "$id" "$ins"; then
      echo "   - $(basename "$x") ($id)"
      dropped=$((dropped + 1))
    fi
  done
  [ "$dropped" -eq 0 ] && echo "   (none — every staged kext is in the collection)"
  if [ "$missing" -eq 0 ]; then
    echo "-- SUMMARY $tag: PASS (all 4 NullMoth + all 3 TGL kexts present)."
    return 0
  else
    echo "-- SUMMARY $tag: FAIL ($missing target kext(s) missing)."
    return 1
  fi
}

RC_A=0; RC_B=0; RC_C=0
run_case A-stock-nullmoth create -n aux --volume-root / "${KARG[@]}" -B "$KB" -S "$KS" --repository "$STAGE_REPO" -z || RC_A=$?
run_case B-nullmoth-all-p create -n aux --volume-root / "${KARG[@]}" -B "$KB" -S "$KS" --repository "$STAGE_REPO" "${PARGS[@]}" -z || RC_B=$?
run_case C-wex-official-x create -n aux -x -z -V release -r "$STAGE_REPO" "${KARG[@]}" "${PARGS[@]}" -B "$KB" -S "$KS" --no-authentication || RC_C=$?

echo
echo "======================================================================"
echo "RESULT MATRIX (0 = PASS, non-zero = fail/missing): A=$RC_A  B=$RC_B  C=$RC_C"
echo "Dry-run finished. NOTHING in /Library/KernelCollections was changed."
echo "Inspect logs & .kc files are in: $OUT"
if [ "$RC_A" -eq 0 ]; then
  echo "-> Case A PASSED: official NullMoth install.sh should build a good AuxKC on its own."
elif [ "$RC_B" -eq 0 ]; then
  echo "-> Case B PASSED (A failed): NullMoth's own explicit -p retry (install.sh:652-660) may rescue it."
elif [ "$RC_C" -eq 0 ]; then
  echo "-> ONLY Case C PASSED (both NullMoth non-'-x' recipes drop AppleIntelTGL*):"
  echo "   Use the safe two-installer choreography in the MX450 tutorial (AuxKC / Branch B section) (no hand-patched install.sh,"
  echo "   no manual cp of .kc): park the 3 TGL kexts out of /Library/Extensions -> run official NullMoth install.sh"
  echo "   -> run official 'sudo installer -pkg WhateverXe-Graphics-0.4.6.pkg -target /' (its postinstall runs Case C,"
  echo "      whose -p loop picks up BOTH WhateverXe and already-installed NullMoth kexts) -> inspect AuxKC -> reboot."
else
  echo "-> ALL THREE CASES FAILED: the two stacks cannot link into one AuxKC with these flags on this build."
  echo "   Check the logs in $OUT for dependency (Unable to resolve dependencies) or symbol errors. Do NOT force it."
fi
