#!/bin/bash
# build_nvrmfb_offline.sh — Build a patched NVRMFB.kext from offline archives and stage a
# complete, self-consistent NullMoth 3.4.1 installer package on APFS (no network needed).
#
# Run on macOS 26 (or macOS 15) as a normal user (NOT sudo). Only --install uses sudo,
# and only to run the official package's own install.sh at the very end.
#
# Pure Bash + base macOS tools (tar, shasum, ditto, plutil, codesign, file, patch).
# Deliberately never calls python3, so macOS will not pop up a Command Line Tools installer
# just to run python3. Compiling NVRMFB itself needs Xcode (xcrun clang++ with kernel headers).
#
# Usage (simplest — run from the folder containing this script's parent MX450-补丁包,
# and point --offline at MX450-离线源码与固件 on the USB stick or on disk):
#   bash build_nvrmfb_offline.sh \
#     --offline /Volumes/MACUSB/MX450-离线源码与固件 \
#     --work    "$HOME/NullMothBuild"
#
# Options:
#   --offline DIR              Folder holding the 4 offline files (see OFFLINE_NAMES below).
#   --patchkit DIR             Folder MX450-补丁包 (default: parent dir of this script's dir).
#   --work DIR                 Working directory on APFS (default: $HOME/NullMothBuild).
#   --method prepatch|patch    How to apply the fix (default: prepatch = copy verified
#                              prepatched/nvrm-fb.cpp; patch = apply unified diff with patch -p1).
#   --minver VER               Deployment target for -mmacosx-version-min (default: 15.0).
#   --allow-extra-warnings     Continue past fb_build.sh exit 4 (warning ceiling exceeded)
#                              ONLY when the logs contain warnings and zero compiler errors.
#   --install                  After building & verifying the staged package, run:
#                              sudo env NULLMOTH_AI=0 NULLMOTH_FW_RUN=<run> ./install.sh
#                              inside the staged pkgroot (your normal shell's cwd is untouched).
set -uo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

die()  { echo "STOP: $*" >&2; exit 1; }
step() { echo; echo "==== $* ===="; }
ok()   { echo "   ok  $*"; }

SRC_TAR_NAME="nvidia-macos-driver-3.4.1-src.tar.gz"
OGKM_TAR_NAME="open-gpu-kernel-modules-620.70.06.tar.gz"
FW_RUN_NAME="NVIDIA-Linux-x86_64-620.70.06.run"
OFF_PKG_NAME="nullmoth-nvidia-3.4.1.tar.gz"

# Pinned SHA-256 values (verified on Windows against the exact downloaded bytes).
SRC_TAR_SHA="2cf6c23a29886dd0a316570d057e8704f6d3e7185f6352ed7ec17aabdaa5f7ab"
OGKM_TAR_SHA="bc9fa156dcdc5e0ed19c3c9ea70cfe2b8c9a0fdc415426af1ba5c3a1f9a7238d"
FW_RUN_SHA="29118e3abd08c07559bcca3d9c76238d039490af0362a2e5bcfcbe7204afd4b1"
OFF_PKG_SHA="10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e"

# Pinned hashes of individual files inside the v3.4.1 source / our patch kit.
PRISTINE_CPP_SHA="3c6276ff507966a8b72c64486a2c3bf5fe3d760aab23aa3019948f66a8c6d9b1"
PREPATCHED_CPP_SHA="494e12884fe6d9d90fc815efa6e43dd3013d28898b1c061c10edc4d6a5c5ffe6"
PATCH_FILE_SHA="5d3b5604a8f6cac374f4e2c24db767314d92d805f205fe964f48cba07f03a9bb"

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
PATCHKIT_DEFAULT=$(cd "$SCRIPT_DIR/.." && pwd)

OFFLINE=""
PATCHKIT="$PATCHKIT_DEFAULT"
WORK="$HOME/NullMothBuild"
METHOD="prepatch"
MINVER="15.0"
ALLOW_WARN=0
DO_INSTALL=0

while [ $# -gt 0 ]; do
  case "$1" in
    --offline) [ $# -ge 2 ] || die "--offline needs a directory"; OFFLINE=$2; shift 2 ;;
    --patchkit) [ $# -ge 2 ] || die "--patchkit needs a directory"; PATCHKIT=$2; shift 2 ;;
    --work) [ $# -ge 2 ] || die "--work needs a directory"; WORK=$2; shift 2 ;;
    --method) [ $# -ge 2 ] || die "--method needs prepatch or patch"; METHOD=$2; shift 2 ;;
    --minver) [ $# -ge 2 ] || die "--minver needs a version"; MINVER=$2; shift 2 ;;
    --allow-extra-warnings) ALLOW_WARN=1; shift ;;
    --install) DO_INSTALL=1; shift ;;
    -h|--help) sed -n '2,36p' "$0"; exit 0 ;;
    *) die "unknown argument: $1 (use --help)" ;;
  esac
done

[ "$(uname -s)" = "Darwin" ] || die "run this script on macOS (XNU kexts cannot be built on Windows)"
[ "$(uname -m)" = "x86_64" ] || die "this driver and build script target x86_64 Intel Macs/Hackintoshes"
[ "$(id -u)" != "0" ] || die "run the build as your normal user, not sudo (only install.sh needs sudo)"

# Never work on FAT32 (breaks permissions/symlinks and has no .DS_Store hygiene guarantees).
mkdir -p "$WORK" || die "cannot create work dir $WORK"
WORK=$(cd "$WORK" && pwd)
FS_TYPE=$(df -T "$WORK" 2>/dev/null | awk 'NR==2 {print $2}')
case "$FS_TYPE" in
  apfs|hfs) ok "work directory filesystem: $FS_TYPE ($WORK)" ;;
  *) die "work directory $WORK is on '$FS_TYPE' — move --work to an APFS volume (e.g. \$HOME/NullMothBuild)" ;;
esac

# ---------------------------------------------------------------------------
step "1. Verify offline inputs by SHA-256"
# ---------------------------------------------------------------------------
[ -n "$OFFLINE" ] || die "pass --offline <dir with the 4 offline files> (e.g. /Volumes/<USB>/MX450-离线源码与固件)"
[ -d "$OFFLINE" ] || die "--offline directory does not exist: $OFFLINE"
OFFLINE=$(cd "$OFFLINE" && pwd)

check_file_sha() { # <path> <expected sha> <label>
  [ -f "$1" ] || die "missing $3: $1"
  local got
  got=$(shasum -a 256 "$1" | awk '{print $1}')
  [ "$got" = "$2" ] || die "$3 SHA-256 mismatch: got $got, expected $2"
  ok "$3 verified ($(stat -f %z "$1" | tr -d ' ') bytes)"
}

check_file_sha "$OFFLINE/$SRC_TAR_NAME"  "$SRC_TAR_SHA"  "driver source tarball"
check_file_sha "$OFFLINE/$OGKM_TAR_NAME" "$OGKM_TAR_SHA" "NVIDIA OGKM 620.70.06 headers tarball"
check_file_sha "$OFFLINE/$FW_RUN_NAME"   "$FW_RUN_SHA"   "NVIDIA firmware source .run (never executed here)"
check_file_sha "$OFFLINE/$OFF_PKG_NAME"  "$OFF_PKG_SHA"  "official NullMoth 3.4.1 release tarball"

PATCH_FILE="$PATCHKIT/patches/0001-nvrmfb-headless-n0.patch"
PREPATCHED_CPP="$PATCHKIT/prepatched/nvrm-fb.cpp"
check_file_sha "$PREPATCHED_CPP" "$PREPATCHED_CPP_SHA" "prepatched nvrm-fb.cpp"
if [ "$METHOD" = "patch" ]; then
  check_file_sha "$PATCH_FILE" "$PATCH_FILE_SHA" "unified diff patch file"
elif [ "$METHOD" = "prepatch" ]; then
  :
else
  die "--method must be 'prepatch' or 'patch'"
fi

# ---------------------------------------------------------------------------
step "2. Check Xcode toolchain (xcrun clang++ + Kernel.framework headers)"
# ---------------------------------------------------------------------------
command -v xcrun >/dev/null 2>&1 || die "xcrun not found — install Xcode (see tutorial Stage 3)"
if ! xcodebuild -version >/dev/null 2>&1; then
  die "xcodebuild is not configured or Xcode license not accepted. Run:
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer   # or Xcode-16.x.app
  sudo xcodebuild -license accept
  sudo xcodebuild -runFirstLaunch
Or, if Xcode 16 is installed side-by-side under /Applications/Xcode-16.4.app:
  export DEVELOPER_DIR=/Applications/Xcode-16.4.app/Contents/Developer
then re-run this script (without sudo)."
fi
XCODE_VER=$(xcodebuild -version 2>/dev/null | awk '/^Xcode /{print $2; exit}')
echo "   active xcodebuild version: ${XCODE_VER:-unknown} (DEVELOPER_DIR=${DEVELOPER_DIR:-unset})"
case "$XCODE_VER" in
  16.*) ok "Xcode 16 matches DEVELOPING.md / NullMoth CI (macos-15 + Xcode 16)" ;;
  "") die "could not read Xcode version" ;;
  *) echo "   NOTE: NullMoth DEVELOPING.md pins Xcode 16; you selected Xcode $XCODE_VER."
     echo "         This is fine to try (it takes 5 seconds to compile). If the link step fails on"
     echo "         -lkmodc++ / kernel headers, install Xcode 16.x from Apple Developer Downloads and run with:"
     echo "         DEVELOPER_DIR=/Applications/Xcode-16.4.app/Contents/Developer bash $0 ..." ;;
esac

SDK_PATH=$(xcrun --show-sdk-path 2>/dev/null || true)
[ -n "$SDK_PATH" ] && [ -d "$SDK_PATH" ] || die "xcrun --show-sdk-path did not return a valid SDK path (run: sudo xcodebuild -runFirstLaunch)"
KHDR="$SDK_PATH/System/Library/Frameworks/Kernel.framework/Headers"
[ -d "$KHDR" ] || die "Kernel.framework/Headers missing in $SDK_PATH — full Xcode with macOS SDK is required (Command Line Tools alone do not ship kernel headers)"

# ---------------------------------------------------------------------------
step "3. Extract fresh source & official package into APFS work area"
# ---------------------------------------------------------------------------
STAGE_ROOT="$WORK/stage-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$STAGE_ROOT/src" "$STAGE_ROOT/ogkm" "$STAGE_ROOT/pkg" "$STAGE_ROOT/build" || die "cannot create $STAGE_ROOT"

tar -xzf "$OFFLINE/$SRC_TAR_NAME" -C "$STAGE_ROOT/src" || die "failed to unpack $SRC_TAR_NAME"
KSRC="$STAGE_ROOT/src/nvidia-macos-driver-3.4.1"
[ -f "$KSRC/kexts/NVRMFB/fb/nvrm-fb.cpp" ] || die "unpacked source tree lacks kexts/NVRMFB/fb/nvrm-fb.cpp"

tar -xzf "$OFFLINE/$OGKM_TAR_NAME" -C "$STAGE_ROOT/ogkm" || die "failed to unpack $OGKM_TAR_NAME"
OGKM_DIR="$STAGE_ROOT/ogkm/open-gpu-kernel-modules-620.70.06"
[ -d "$OGKM_DIR/src/nvidia-modeset/kapi" ] || [ -d "$OGKM_DIR/src/nvidia-modeset" ] || die "unpacked OGKM tree lacks src/nvidia-modeset (wrong archive?)"

# Official package tar contains a single top-level 'pkgroot' directory.
tar -xzf "$OFFLINE/$OFF_PKG_NAME" -C "$STAGE_ROOT/pkg" || die "failed to unpack official $OFF_PKG_NAME"
PKG="$STAGE_ROOT/pkg/pkgroot"
[ -f "$PKG/install.sh" ] && [ -f "$PKG/SHA256SUMS" ] || die "official package root $PKG does not contain install.sh and SHA256SUMS"

(cd "$PKG" && shasum -a 256 --strict -c SHA256SUMS --quiet) || die "official package SHA256SUMS check failed before patching"
bash "$PKG/sums_complete.sh" "$PKG" || die "official package sums_complete.sh failed before patching"
ok "official package pristine integrity check passed (92-file baseline OK)"

# ---------------------------------------------------------------------------
step "4. Apply the n==0 headless patch to NVRMFB"
# ---------------------------------------------------------------------------
CPP="$KSRC/kexts/NVRMFB/fb/nvrm-fb.cpp"
GOT_ORIG=$(shasum -a 256 "$CPP" | awk '{print $1}')
[ "$GOT_ORIG" = "$PRISTINE_CPP_SHA" ] || die "extracted nvrm-fb.cpp hash $GOT_ORIG != expected pristine $PRISTINE_CPP_SHA (not the v3.4.1 tag file?)"

if [ "$METHOD" = "prepatch" ]; then
  cp "$PREPATCHED_CPP" "$CPP" || die "could not copy prepatched nvrm-fb.cpp"
else
  # macOS ships BSD patch (no GNU --no-backup-if-mismatch); -t avoids prompts, -V never suppresses .orig backup
  # so also remove any *.orig left next to the file (not inside pkgroot anyway).
  (cd "$KSRC" && patch -t -p1 < "$PATCH_FILE") || die "patch -p1 failed to apply cleanly"
  rm -f "$CPP.orig"
fi
GOT_NEW=$(shasum -a 256 "$CPP" | awk '{print $1}')
[ "$GOT_NEW" = "$PREPATCHED_CPP_SHA" ] || die "post-patch nvrm-fb.cpp hash $GOT_NEW != expected $PREPATCHED_CPP_SHA"
grep -q "mx450-patch-headless-n0" "$CPP" || die "patch marker missing after patching"
# Hard safety rule: the patch must never assign gNDpy = 0.
ORIG_GNDPY_ASSIGN=$(grep -c "gNDpy = 0" "$KSRC/kexts/NVRMFB/fb/nvrm-fb.cpp" || true)
[ "$ORIG_GNDPY_ASSIGN" = "1" ] || die "unexpected 'gNDpy = 0' assignment count ($ORIG_GNDPY_ASSIGN); refusing to build"
ok "nvrm-fb.cpp patched and hash-verified ($GOT_NEW)"

# ---------------------------------------------------------------------------
step "5. Compile NVRMFB.kext (build/fb_build.sh)"
# ---------------------------------------------------------------------------
cd "$STAGE_ROOT" || die "cannot cd to $STAGE_ROOT"
OGKM="$OGKM_DIR" MINVER="$MINVER" bash "$KSRC/build/fb_build.sh" "$KSRC/kexts" "$STAGE_ROOT/build"
RC=$?
echo "   fb_build.sh exit code: $RC"

FB_ERR="$STAGE_ROOT/build/fb.err"
FB_LD_ERR="$STAGE_ROOT/build/fbld.err"
for L in "$FB_ERR" "$FB_LD_ERR"; do
  if [ -f "$L" ] && grep -q "error:" "$L"; then
    echo "---- compiler/linker errors in $L ----" >&2
    grep "error:" "$L" | head -30 >&2
    die "compile failed with errors (see full log: $L). Source & logs preserved in $STAGE_ROOT"
  fi
done

if [ "$RC" -ne 0 ]; then
  if [ "$RC" -eq 4 ] && [ "$ALLOW_WARN" -eq 1 ]; then
    echo "   NOTE: continuing past warning ceiling (exit 4) because --allow-extra-warnings was given"
    echo "         and no 'error:' lines exist. Warnings that triggered it:"
    [ -f "$FB_ERR" ] && grep ': warning:' "$FB_ERR" | head -10
    [ -f "$FB_LD_ERR" ] && grep -i 'warning' "$FB_LD_ERR" | head -10
  else
    echo "---- tail of fb.err ----" >&2
    [ -f "$FB_ERR" ] && tail -20 "$FB_ERR" >&2
    echo "---- tail of fbld.err ----" >&2
    [ -f "$FB_LD_ERR" ] && tail -20 "$FB_LD_ERR" >&2
    if [ "$RC" -eq 4 ]; then
      die "exit 4 = warning ceiling exceeded (official ceiling is 0). If the warnings are benign SDK/linker notes
       (e.g. libkmod.a version notes reported in issue #649), re-run the same command adding --allow-extra-warnings."
    fi
    die "fb_build.sh failed with exit code $RC (see logs above; kept in $STAGE_ROOT)"
  fi
fi

BUILT_BIN="$STAGE_ROOT/build/NVRMFB.kext/Contents/MacOS/NVRMFB"
[ -f "$BUILT_BIN" ] && [ -s "$BUILT_BIN" ] || die "compiler reported success but binary is missing: $BUILT_BIN"
case "$(file -b "$BUILT_BIN")" in
  *Mach-O*x86_64*) ok "compiled binary is $(file -b "$BUILT_BIN") ($(stat -f %z "$BUILT_BIN" | tr -d ' ') bytes)" ;;
  *) die "built binary is not an x86_64 Mach-O: $(file -b "$BUILT_BIN")" ;;
esac

# ---------------------------------------------------------------------------
step "6. Assemble kext using OFFICIAL Info.plist + ad-hoc codesign"
# ---------------------------------------------------------------------------
# Why official Info.plist instead of the source tree's Info.plist:
# In git source, CFBundleVersion is 0.1; in the release package it is stamped to 3.4.1.
# OSBundleLibraries and IOKitPersonalities must stay identical to what shipped.
SRC_INFO="$KSRC/kexts/NVRMFB/fb/Info.plist"
OFF_INFO="$PKG/Library/Extensions/NVRMFB.kext/Contents/Info.plist"
[ -f "$OFF_INFO" ] || die "official NVRMFB Info.plist missing at $OFF_INFO"

for KEY in OSBundleLibraries CFBundleIdentifier IOKitPersonalities; do
  A=$(plutil -extract "$KEY" xml1 -o - "$SRC_INFO" 2>/dev/null | tr -d '[:space:]' || true)
  B=$(plutil -extract "$KEY" xml1 -o - "$OFF_INFO" 2>/dev/null | tr -d '[:space:]' || true)
  [ -n "$A" ] && [ "$A" = "$B" ] || die "$KEY differs between source Info.plist and official Info.plist — refusing to mix"
done
ok "OSBundleLibraries / CFBundleIdentifier / IOKitPersonalities identical to official 3.4.1"

# Clean bundle: binary + official Info.plist only (let codesign create _CodeSignature fresh).
FINAL_KEXT="$STAGE_ROOT/final-kext/NVRMFB.kext"
rm -rf "$STAGE_ROOT/final-kext"
mkdir -p "$FINAL_KEXT/Contents/MacOS"
cp "$BUILT_BIN" "$FINAL_KEXT/Contents/MacOS/NVRMFB"
cp "$OFF_INFO"  "$FINAL_KEXT/Contents/Info.plist"
chmod 755 "$FINAL_KEXT" "$FINAL_KEXT/Contents" "$FINAL_KEXT/Contents/MacOS"
chmod 644 "$FINAL_KEXT/Contents/Info.plist"
chmod 755 "$FINAL_KEXT/Contents/MacOS/NVRMFB"

codesign --force --sign - "$FINAL_KEXT" || die "ad-hoc codesign failed"
codesign --verify --strict --verbose=2 "$FINAL_KEXT" || die "codesign --verify --strict failed"
ok "ad-hoc signature created and verified"

# ---------------------------------------------------------------------------
step "7. Replace NVRMFB.kext in staged package & update SHA256SUMS"
# ---------------------------------------------------------------------------
rm -rf "$PKG/Library/Extensions/NVRMFB.kext" || die "could not remove old NVRMFB.kext in staged package"
ditto "$FINAL_KEXT" "$PKG/Library/Extensions/NVRMFB.kext" || die "ditto new NVRMFB.kext failed"

# Remove Finder droppings if any, then rebuild the NVRMFB.kext lines in SHA256SUMS.
find "$PKG" -name .DS_Store -type f -delete 2>/dev/null || true

SUMS="$PKG/SHA256SUMS"
NEW_SUMS="$STAGE_ROOT/SHA256SUMS.new"
grep -v -E '^[0-9a-f]{64} [ *](\./)?Library/Extensions/NVRMFB\.kext/' "$SUMS" > "$NEW_SUMS" || die "failed to filter SHA256SUMS"

( cd "$PKG" && find Library/Extensions/NVRMFB.kext -type f | LC_ALL=C sort | while IFS= read -r rel; do
    h=$(shasum -a 256 "$rel" | awk '{print $1}')
    printf '%s  %s\n' "$h" "$rel"
  done ) >> "$NEW_SUMS" || die "failed to compute hashes for new NVRMFB.kext"

mv "$NEW_SUMS" "$SUMS" || die "could not replace SHA256SUMS"

(cd "$PKG" && shasum -a 256 --strict -c SHA256SUMS --quiet) || die "staged package failed 'shasum -c --strict'"
bash "$PKG/sums_complete.sh" "$PKG" || die "staged package failed sums_complete.sh (unlisted file present — do NOT open pkgroot in Finder!)"
ok "patched package passes BOTH official install.sh integrity gates (shasum --strict + sums_complete.sh)"

# Save build logs beside (never inside!) the package for reference.
cp "$FB_ERR" "$STAGE_ROOT/fb.err" 2>/dev/null || true
cp "$FB_LD_ERR" "$STAGE_ROOT/fbld.err" 2>/dev/null || true

# Also put NVIDIA-Linux-x86_64-620.70.06.run into ~/Downloads so fw_fetch.sh finds it
# even if you run install.sh by hand without NULLMOTH_FW_RUN. NEVER inside $PKG.
DL_RUN="$HOME/Downloads/$FW_RUN_NAME"
if [ ! -f "$DL_RUN" ] || [ "$(shasum -a 256 "$DL_RUN" 2>/dev/null | awk '{print $1}')" != "$FW_RUN_SHA" ]; then
  cp "$OFFLINE/$FW_RUN_NAME" "$DL_RUN" && ok "copied firmware source .run to $DL_RUN (outside package)"
fi

# Make a convenience installer launcher OUTSIDE pkgroot (so sums_complete.sh never sees it).
LAUNCHER="$STAGE_ROOT/run_patched_install.sh"
cat > "$LAUNCHER" <<EOF
#!/bin/bash
# Generated by build_nvrmfb_offline.sh — runs the patched package's official install.sh
# with Local AI staging disabled (MX450 has 2 GB VRAM) and explicit offline firmware path.
set -euo pipefail
cd "$PKG"
exec sudo env NULLMOTH_AI=0 NULLMOTH_FW_RUN="$OFFLINE/$FW_RUN_NAME" ./install.sh "\$@"
EOF
chmod 755 "$LAUNCHER"

echo
echo "======================================================================"
echo "BUILD & PACKAGE STAGING COMPLETE"
echo "Patched package dir : $PKG"
echo "Launch wrapper      : $LAUNCHER   (sits OUTSIDE pkgroot, so sums_complete.sh ignores it)"
echo "Original backup     : install.sh creates /Library/NullMoth/backup-* automatically"
echo "======================================================================"
echo
echo "Recommended next commands (copy them into Terminal):"
echo "  # 0) Do NOT open '$PKG' in Finder before installing (Finder adds .DS_Store, which breaks sums_complete.sh)."
echo "  # 1) Read-only preflight (tests kmutil linking of all 4 kexts; writes nothing to /Library):"
echo "     cd \"$PKG\" && sudo env CHECK=1 NULLMOTH_FW_RUN=\"$OFFLINE/$FW_RUN_NAME\" ./install.sh"
echo "  # 2) Real install (Local AI staging disabled for 2 GB MX450):"
echo "     bash \"$LAUNCHER\""
echo "  # 3) When it finishes, reboot (F12 -> U盘 -> EFI-NullMoth):"
echo "     sudo shutdown -r now"
echo

if [ "$DO_INSTALL" -eq 1 ]; then
  step "8. Running official install.sh (--install requested)"
  cd "$PKG" || die "cannot cd to $PKG"
  exec sudo env NULLMOTH_AI=0 NULLMOTH_FW_RUN="$OFFLINE/$FW_RUN_NAME" ./install.sh
fi
