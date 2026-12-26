#!/bin/bash
# check_system_state.sh — Read-only diagnostic collector for the TIMI A34R
# (i7-11390H / Iris Xe 8086:9A49 / MX450 10DE:1F97) macOS graphics experiments.
#
# Reads system state ONLY. Never installs, deletes, or modifies kexts, NVRAM,
# config.plist, or kernel collections. The only file it writes is one report
# saved to your Desktop (or --out DIR) so you can paste it back for analysis.
#
# Bash 3.2 compatible (macOS built-in /bin/bash). Uses only built-in tools.
# Recommended: run WITH sudo so dmesg and kernel unified logs are readable:
#   sudo bash check_system_state.sh
# or without sudo (still prints status + sysctl + ioreg + system_profiler, logs may be limited):
#   bash check_system_state.sh
#
# Options:
#   --out DIR        Directory to write the report into (default: Desktop of console user, else $HOME/Desktop).
#   --last DURATION  Time window for 'log show' fallback (default: 20m).
set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

OUTDIR=""
WIN="20m"
while [ $# -gt 0 ]; do
  case "$1" in
    --out) [ $# -ge 2 ] || { echo "STOP: --out needs a directory" >&2; exit 2; }; OUTDIR=$2; shift 2 ;;
    --last) [ $# -ge 2 ] || { echo "STOP: --last needs a duration like 20m" >&2; exit 2; }; WIN=$2; shift 2 ;;
    *) echo "usage: bash check_system_state.sh [--out DIR] [--last 20m]" >&2; exit 2 ;;
  esac
done

if [ -z "$OUTDIR" ]; then
  CONSOLE_U=$(stat -f %Su /dev/console 2>/dev/null || echo "")
  if [ -n "$CONSOLE_U" ] && [ "$CONSOLE_U" != "root" ] && [ -d "/Users/$CONSOLE_U/Desktop" ]; then
    OUTDIR="/Users/$CONSOLE_U/Desktop"
  elif [ -n "${HOME:-}" ]; then
    OUTDIR="$HOME/Desktop"
  else
    OUTDIR="/tmp"
  fi
fi
mkdir -p "$OUTDIR" 2>/dev/null || OUTDIR="/tmp"

STAMP=$(date +%Y%m%d-%H%M%S)
REPORT="$OUTDIR/MX450-diag-$STAMP.txt"

# Collect everything into a temp stream, then write the report atomically.
TMP=$(mktemp "${TMPDIR:-/tmp}/mx450-diag.XXXXXX") || { echo "STOP: mktemp failed" >&2; exit 1; }
trap 'rm -f "$TMP" "${TMP}.logs" "${TMP}.hints"' EXIT

sec() { printf '\n======== %s ========\n' "$*" >> "$TMP"; }

get_sysctl() { # <name>
  local v
  v=$(sysctl -n "$1" 2>/dev/null)
  if [ -n "$v" ]; then printf '%s' "$v"; else printf 'n/a'; fi
}

{
  echo "MX450 / WhateverXe diagnostic report"
  echo "Generated: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "Collected with sudo: $([ "$(id -u)" = 0 ] && echo yes || echo no)"
} > "$TMP"

sec "1. OS / architecture / SIP / NVRAM"
sw_vers >> "$TMP" 2>&1
uname -a >> "$TMP" 2>&1
echo "uptime: $(uptime)" >> "$TMP"
echo "csrutil status:" >> "$TMP"
csrutil status >> "$TMP" 2>&1 || true
for k in boot-args csr-active-config \
         7C436110-AB2A-4BBB-A880-FE41995C9F82:csr-active-config \
         7C436110-AB2A-4BBB-A880-FE41995C9F82:nullmoth-nv-starts \
         7C436110-AB2A-4BBB-A880-FE41995C9F82:nullmoth-nv-ok \
         7C436110-AB2A-4BBB-A880-FE41995C9F82:nullmoth-remove; do
  printf 'nvram %s -> ' "$k" >> "$TMP"
  nvram "$k" 2>&1 | tr '\n' ' ' >> "$TMP"
  echo >> "$TMP"
done
echo "All nullmoth NVRAM variables:" >> "$TMP"
nvram -p 2>/dev/null | grep -i 'nullmoth' >> "$TMP" || echo "(none)" >> "$TMP"

sec "2. Key sysctls (nullmoth driver state)"
for s in debug.nvaccel_headless debug.nvaccelfb debug.nvaccel_heads_published \
         debug.nvrmfb_guard_cleared debug.nmtrust_routed debug.nmtrust_hashes debug.nmtrust_allowed; do
  printf '%-36s = %s\n' "$s" "$(get_sysctl "$s")" >> "$TMP"
done

sec "3. Loaded kexts (kmutil showloaded)"
KM=$(kmutil showloaded 2>&1)
echo "$KM" | grep -iE 'nullmoth|AppleIntelTGL|AMFIAnchor|AMFIPass|WhateverXe|Lilu' >> "$TMP" || echo "(none matched or kmutil error)" >> "$TMP"
if echo "$KM" | head -5 | grep -qi 'must be root\|permission\|denied'; then
  echo "(kmutil showloaded needs root for full list — re-run with sudo)" >> "$TMP"
fi

sec "4. Current on-disk AuxKC contents (/Library/KernelCollections/AuxiliaryKernelExtensions.kc)"
AUXK=/Library/KernelCollections/AuxiliaryKernelExtensions.kc
if [ -f "$AUXK" ]; then
  ls -la "$AUXK" >> "$TMP" 2>&1
  INS=$(kmutil inspect -a x86_64 -A "$AUXK" 2>&1)
  echo "-- Intel TGL kexts in AuxKC:" >> "$TMP"
  echo "$INS" | grep -E 'AppleIntelTGL' >> "$TMP" || echo "  NONE FOUND (iGPU Metal acceleration will NOT load on next boot!)" >> "$TMP"
  echo "-- NullMoth kexts in AuxKC:" >> "$TMP"
  echo "$INS" | grep -E 'com\.nullmoth\.|NVPrimarySelector' >> "$TMP" || echo "  NONE FOUND" >> "$TMP"
  echo "-- NMXAudio in AuxKC:" >> "$TMP"
  echo "$INS" | grep -E 'NMXAudio' >> "$TMP" || echo "  none" >> "$TMP"
else
  echo "AuxKC not found at $AUXK" >> "$TMP"
fi

sec "5. /Library/Extensions contents (GPU kexts & bundles)"
ls -ld /Library/Extensions/AppleIntelTGL*.kext /Library/Extensions/NV*.kext /Library/Extensions/NM*.kext 2>&1 >> "$TMP" || true
ls -ld /Library/GPUBundles/NVMTLDriver.bundle /Library/GPUBundles/AppleIntelTGL*.bundle /Library/GPUBundles/nvmtl 2>&1 >> "$TMP" || true
if [ -f /Library/GPUBundles/nvmtl-allow.txt ]; then
  echo "nvmtl-allow.txt:" >> "$TMP"
  cat /Library/GPUBundles/nvmtl-allow.txt >> "$TMP" 2>&1
fi

sec "6. AMFIAnchor / AMFI state"
ioreg -r -c AMFIAnchor -l 2>/dev/null | grep -E 'InstallStatus|LoadedAnchors' >> "$TMP" || echo "(AMFIAnchor not found in ioreg)" >> "$TMP"
sysctl kern.osrelease 2>&1 >> "$TMP"

sec "7. NVIDIA MX450 PCI / NVRM / NVRMDisplay properties"
# Print IOKit registry blocks that mention our card (10de / 1f97 / NVRM / NVRMDisplay / nvrm- / nullmoth-).
IOFULL=$(ioreg -l -w0 2>/dev/null)
echo "$IOFULL" | awk '
  /^\+\-o / { block=$0; body=""; keep=0; next }
  { body = body "\n" $0 }
  /10de|1f97|971f|NVRMDisplay|NVRM|nvrm-|nullmoth-|disable-gpu/ { keep=1 }
  /^\| / || /^$/ || /^\+\-o / {
    if (keep && block != last) { print block body; last=block }
    block=""; body=""; keep=0
  }
  END { if (keep && block != "") print block body }
' | grep -E '^\+-o |"model"|"device-id"|"vendor-id"|"compatible"|"nvrm-|"disable-gpu"|"connected-displays"|"gpu-id"|"fb-index"|"VRAM,' | head -90 >> "$TMP"

echo "-- Direct NVRMDisplay nubs (look for connected-displays on each):" >> "$TMP"
ND=$(ioreg -r -c NVRMDisplay -l -w0 2>/dev/null)
if [ -n "$ND" ]; then
  echo "$ND" | grep -E '^\+\-o|"fb-index"|"gpu-id"|"connected-displays"' >> "$TMP"
  CD_COUNT=$(echo "$ND" | grep -c '"connected-displays"' || true)
  NUB_COUNT=$(echo "$ND" | grep -c '^\+\-o' || true)
  echo "Summary: NVRMDisplay nubs=$NUB_COUNT, with connected-displays=$CD_COUNT" >> "$TMP"
else
  echo "(no NVRMDisplay nodes in IORegistry)" >> "$TMP"
fi

echo "-- NVRM service properties & guard latch:" >> "$TMP"
echo "IORegistry root latch: $(ioreg -l -w0 -d1 2>/dev/null | grep -E 'nullmoth-guard-off-this-boot' || echo '(none)')" >> "$TMP"
ioreg -l -w0 2>/dev/null | grep -E '"nvrm-probe"|"nvrm-autogo"|"nvrm-autogo-settle-ms"|"nvrm-boot-hold"|"nvrm-display"|"nvrm-kext-version"' | head -20 >> "$TMP" || true

sec "8. Framebuffers, MetalPluginName, NVAccelHeadless"
ioreg -l -w0 2>/dev/null | grep -E '"IOClass"|"MetalPluginName"|"NVAccelHeadless"|"AppleIntelTGL' | grep -iE 'IOFramebuffer|Framebuffer|MetalPluginName|NVAccelHeadless|AppleIntelTGL' | head -80 >> "$TMP" || true

sec "9. system_profiler SPDisplaysDataType"
system_profiler SPDisplaysDataType 2>&1 >> "$TMP" || true

sec "10. Kernel logs (dmesg + unified log)"
KLOG_FILE="${TMP}.logs"
: > "$KLOG_FILE"
if [ "$(id -u)" = 0 ]; then
  dmesg 2>/dev/null | grep -iE 'NVRM|NVRM-fb|NVAccel|boot guard|AppleIntelTGL|panic' >> "$KLOG_FILE" || true
  # Also include unified log from this boot for NVRM/NVAccel/NVRMFB if dmesg lacks lines or ring wrapped.
  log show --last boot --style compact --predicate 'eventMessage CONTAINS[c] "NVRM" OR eventMessage CONTAINS[c] "NVAccel" OR eventMessage CONTAINS[c] "boot guard"' 2>/dev/null | grep -v '^Timestamp' >> "$KLOG_FILE" || true
  # Deduplicate preserving order
  awk '!seen[$0]++' "$KLOG_FILE" > "${KLOG_FILE}.u" && mv "${KLOG_FILE}.u" "$KLOG_FILE"
  echo "Matching kernel log lines collected (unique): $(wc -l < "$KLOG_FILE" | tr -d ' ')" >> "$TMP"
else
  echo "Running WITHOUT sudo: dmesg is restricted on modern macOS. Log excerpts below may be empty." >> "$TMP"
  echo "For complete logs run: sudo bash \"$0\"" >> "$TMP"
  log show --last "$WIN" --style compact --predicate 'eventMessage CONTAINS[c] "NVRM" OR eventMessage CONTAINS[c] "NVAccel"' 2>/dev/null | tail -n 200 >> "$KLOG_FILE" || true
fi

# Print key log milestones in chronological-looking sections (deduplicated, tail bounded to 300 lines).
tail -n 300 "$KLOG_FILE" >> "$TMP" || true

# ---------------------------------------------------------------------------
# Automatic interpretation hints (never authoritative — cross-check by hand)
# Written to ${TMP}.hints, then appended to both the report and the screen.
# ---------------------------------------------------------------------------
sec "11. Automated branch hints (cross-check against section outputs)"
HINTS="${TMP}.hints"
: > "$HINTS"
{
echo "======== 11. Automated branch hints (cross-check against section outputs) ========"
ALLTXT=$(cat "$TMP")
LOGLINES=$(cat "$KLOG_FILE")

has_log() { echo "$LOGLINES" | grep -qF -- "$1"; }

echo "[iGPU Metal]"
if echo "$ALLTXT" | grep -q 'AppleIntelTGLGraphics.kext' || echo "$ALLTXT" | grep -q 'com.apple.driver.AppleIntelTGLGraphics'; then
  if echo "$ALLTXT" | grep -A1 -- "-- Intel TGL kexts in AuxKC:" | grep -q 'NONE FOUND'; then
    echo "  -> /Library/Extensions has AppleIntelTGL kexts, BUT they are NOT in the current on-disk AuxKC."
    echo "     Next reboot will lose Intel Metal acceleration! Fix AuxKC before rebooting (see tutorial the MX450 tutorial AuxKC branch)."
  else
    echo "  -> AppleIntelTGL kexts appear in AuxKC (check 'kmutil showloaded' above to confirm they are loaded NOW)."
  fi
else
  echo "  -> AppleIntelTGL* kexts were not seen loaded. If you have NOT installed WhateverXe-Graphics-0.4.6.pkg yet, install it in Stage 1 first."
  echo "     If you HAVE installed it and then installed NullMoth, NullMoth may have dropped them from AuxKC."
fi

echo "[NVIDIA driver off switches]"
NVR_OFF=0
for s in $(nvram -p 2>/dev/null | grep -i 'nullmoth-remove' || true); do
  echo "  -> NVRAM flag nullmoth-remove is set: driver is FORCED OFF on every boot until cleared."
  echo "     Clear with: sudo nvram -d 7C436110-AB2A-4BBB-A880-FE41995C9F82:nullmoth-remove"
  NVR_OFF=1
done
echo "$ALLTXT" | grep 'boot-args' | grep -q -- '-nvoff' && { echo "  -> boot-args currently contains -nvoff (driver off for this boot)."; NVR_OFF=1; }
if echo "$LOGLINES" | grep -qiE 'driver off|boot guard.*off|nullmoth-guard-off-this-boot'; then
  echo "  -> Boot log mentions 'driver off' / guard turning driver off. Check nullmoth-nv-starts (>=2 means boot guard tripped)."
  echo "$LOGLINES" | grep -iE 'driver off|boot guard' | head -8 | sed 's/^/     log: /'
fi
echo "  -> nullmoth-nv-starts / nullmoth-nv-ok NVRAM values were printed in section 1."

echo "[RM / GSP initialization]"
if echo "$LOGLINES" | grep -q 'rm_init_adapter'; then
  echo "$LOGLINES" | grep -E 'rm_init_adapter|rm_is_supported_pci_device|PASS 2|RmInitAdapter|GSP|gsp' | tail -n 12 | sed 's/^/  log: /'
else
  echo "  -> No rm_init_adapter line captured (either kexts never loaded, turned off, or logs unavailable without sudo)."
fi

echo "[NVKMS enumeration / our patch marker]"
if has_log "mx450" || has_log "NVKMS enumerated zero display handles on a headless GPU"; then
  echo "  -> PATCH ACTIVE: kernel logged boot guard cleared by the n==0 patch!"
fi
if has_log "ENUMERATED: 0 connected display(s) of 0 handle(s) -- headless nub"; then
  C=$(echo "$LOGLINES" | grep -cF "ENUMERATED: 0 connected display(s) of 0 handle(s) -- headless nub" || true)
  echo "  -> Headless nub marker found ($C line(s)): our patch's n==0 branch RAN (connected-displays=0 written on nubs)."
fi
if has_log "getDisplays: none"; then
  C=$(echo "$LOGLINES" | grep -cF 'getDisplays: none' || true)
  echo "  -> 'getDisplays: none' found ($C line(s)): stock n==0 early-return behavior (patch NOT active in the running NVRMFB)."
fi

echo "[Headless Metal hand-off decision]"
if has_log "MetalPluginName restored WITHOUT arming"; then
  echo "$LOGLINES" | grep 'MetalPluginName restored WITHOUT arming' | tail -n 2 | sed 's/^/  log: /'
  HD=$(get_sysctl debug.nvaccel_headless)
  if [ "$HD" = "1" ]; then
    echo "  -> SUCCESS CONDITION MET: debug.nvaccel_headless = 1. N-card Metal device should be visible to allowed apps."
  else
    echo "  -> Log says MetalPluginName restored, but debug.nvaccel_headless is '$HD' — check NVAccel logs for unload/stop or re-run after desktop settles."
  fi
else
  echo "  -> 'MetalPluginName restored WITHOUT arming' NOT seen. Look at these possible causes:"
  if echo "$LOGLINES" | grep -q 'without a Metal accelerator'; then
    echo "$LOGLINES" | grep 'without a Metal accelerator' | tail -n 3 | sed 's/^/  CAUSE-E log: /'
    echo "  -> BRANCH E: headlessDisplayOwner found a display owner WITHOUT a Metal accelerator."
    echo "     This is an INTEL iGPU Metal problem (WhateverXe/AMFI), NOT a patch problem. Do NOT tweak N-card code."
  fi
  if echo "$LOGLINES" | grep -q 'no other GPU shows the desktop'; then
    echo "$LOGLINES" | grep 'no other GPU shows the desktop' | tail -n 2 | sed 's/^/  CAUSE-E2 log: /'
    echo "  -> Another GPU's framebuffer had not taken over the desktop when checked (or iGPU framebuffer isn't showing the desktop)."
  fi
  if has_log "heads published mask 0x0" || has_log "heads 0 connectors 0"; then
    echo "  -> heads=0 observed. If connected-displays is missing on nubs above, the NVRMFB patch applies to your case."
  fi
fi

echo "[NMTrust readiness (only if NMTrust.kext is in OpenCore Kernel.Add)]"
R=$(get_sysctl debug.nmtrust_routed); H=$(get_sysctl debug.nmtrust_hashes); A=$(get_sysctl debug.nmtrust_allowed)
if [ "$R" = "2" ] && [ "$H" != "n/a" ] && [ "$H" -ge 1 ] 2>/dev/null && [ "$A" != "n/a" ] && [ "$A" -ge 1 ] 2>/dev/null; then
  echo "  -> NMTrust PROVEN (routed=2, hashes=$H, allowed=$A): safe to remove AMFI boot-args and disable AMFIPass (the NMTrust chapter of the MX450 tutorial)."
else
  echo "  -> NMTrust NOT proven yet (routed=$R, hashes=$H, allowed=$A). Do NOT remove amfi_get_out_of_my_way / AMFIPass yet."
fi
} >> "$HINTS" 2>&1

cat "$TMP" "$HINTS" > "$REPORT" || { rm -f "$TMP" "$HINTS"; echo "STOP: could not write report to $REPORT" >&2; exit 1; }
rm -f "$TMP" "$KLOG_FILE"
cat "$HINTS"
rm -f "$HINTS"
chmod 644 "$REPORT" 2>/dev/null || true

echo
echo "Report written to:"
echo "  $REPORT"
echo "You can print the summary section with:"
echo "  sed -n '/======== 11. Automated branch hints/,$p' \"$REPORT\""
