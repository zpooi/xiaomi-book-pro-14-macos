#!/bin/bash
# nmtrust_amfi.sh — Two-step AMFI enablement helper for EFI-NullMoth + NullMoth 3.4.1.
# Mirrors the logic of 1401's nullmoth-setup.sh (lines 152-211, 1943-2007, 3053-3057),
# WITHOUT installing 1401, touching WhateverXe, or touching any other OC entry.
#
# WHY TWO STEPS (read this before running):
# WhateverXe's AMFIAnchor README asks for AMFI enabled, but NullMoth's WindowServer Metal plugin
# needs AMFI relaxed UNTIL NMTrust.kext is loaded and proven. Jumping straight to AMFI-on without
# proof causes WindowServer "Library Validation failed" / black screen (measured by 1401, comments
# at nullmoth-setup.sh:1635-1638).
#   Step 1 (--add):  Copy NMTrust.kext from the official package into <EFI>/OC/Kexts and insert
#                    it into Kernel.Add right after Lilu.kext. boot-args are NOT changed yet.
#                    Reboot once with the existing AMFI args still active, and confirm sysctl:
#                      debug.nmtrust_routed == 2, debug.nmtrust_hashes >= 1, debug.nmtrust_allowed >= 1
#   Step 2 (--on):   Refuses to run unless Step 1's kernel proof is present RIGHT NOW. Then backs
#                    up config.plist, removes ONLY these three boot-args:
#                      amfi_get_out_of_my_way=0x1  amfi=0x80  ipc_control_port_options=0
#                    (keeps other args such as -amfipassbeta in boot-args, matching official:
#                    with AMFIPass.kext disabled, -amfipassbeta does nothing) and sets
#                    AMFIPass.kext Enabled = false. Keeps csr-active-config (0x0A43) UNCHANGED
#                    so /Library/Extensions & AuxKC remain writable.
#   Rollback (--off): Puts the 3 boot-args back in config.plist (and NVRAM if writable) and turns
#                    AMFIPass.kext back on. If you CANNOT reach a desktop after --on:
#                    do NOT press Space to edit boot-args (OpenCore 1.0.5 cannot edit boot-args
#                    in the picker — Space only shows hidden auxiliary entries). Instead, boot
#                    into Windows and copy the backup file config.plist.mx450-codesign-on-*.bak
#                    over EFI\OC\config.plist on the USB (exact 1-step restore of boot-args AND
#                    AMFIPass Enabled=true). See the message printed at the end of --on.
#   Status (--status): Read-only print of sysctl proof and config state.
#   Remove (--remove-kext): Removes NMTrust.kext from Kernel.Add and EFI/OC/Kexts (only after --off).
#
# IMPORTANT USAGE NOTES:
# - Pass --efi-oc pointing at the OC folder OF THE USB EFI THAT ACTUALLY BOOTS THIS MAC.
#   On macOS, FAT32 USB EFI is normally NOT mounted by default. Either:
#     (a) Mount it first (replace disk0s1 with your USB's EFI partition identifier — CHECK WITH
#         `diskutil list` FIRST! Never guess on a disk containing Windows):
#         sudo diskutil mount diskXs1
#         ls /Volumes/EFI/OC/config.plist
#     (b) Or run this script on the copy of EFI-NullMoth on another machine/disk and swap via Windows.
# - Always reboot after --add, --on, --off, or --remove-kext for OpenCore to load the change.

set -uo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

B="7C436110-AB2A-4BBB-A880-FE41995C9F82"
AMFI_ARGS="amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0"
# Expected official v3.4.1 hashes (from package SHA256SUMS).
NMTRUST_BIN_SHA="2b7f9bd7e72fafbb5b209be0983c29853fd8548e5928c7a48bfa1ea46e694195"
NMTRUST_PLIST_SHA="59fe8e8334cb56b566f3fce0fca6b25c9e31edb9bfdbdc0c79d99ba7ea3cf0a4"

die()  { echo "STOP: $*" >&2; exit 1; }
note() { echo "   $*"; }
ok()   { echo "   ok  $*"; }

CMD=""
EFI_OC=""
PKGROOT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --add|--on|--off|--status|--remove-kext)
      [ -z "$CMD" ] || die "give only one action"
      CMD=${1#--}; shift ;;
    --efi-oc) [ $# -ge 2 ] || die "--efi-oc needs a path"; EFI_OC=$2; shift 2 ;;
    --pkgroot) [ $# -ge 2 ] || die "--pkgroot needs a path"; PKGROOT=$2; shift 2 ;;
    -h|--help) sed -n '2,50p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

[ -n "$CMD" ] || die "give one of --add --on --off --status --remove-kext (see --help)"

nmtrust_n() {
  local v
  v=$(sysctl -n "debug.nmtrust_$1" 2>/dev/null)
  case "$v" in ''|*[!0-9]*) echo 0 ;; *) echo "$v" ;; esac
}
nmtrust_proven() {
  [ "$(nmtrust_n routed)" = "2" ] && [ "$(nmtrust_n hashes)" -ge 1 ] && [ "$(nmtrust_n allowed)" -ge 1 ]
}

get_raw() { plutil -extract "$1" raw -o - "$C" 2>/dev/null; }
has_key() { plutil -extract "$1" raw -o - "$C" >/dev/null 2>&1; }
kpos() {
  local want=$1 j=0 p
  while p=$(get_raw "Kernel.Add.$j.BundlePath"); do
    [ "$p" = "$want" ] && { echo "$j"; return 0; }
    j=$((j + 1))
  done
  return 1
}

print_status() {
  echo "NMTrust sysctl state on this running system:"
  echo "  debug.nmtrust_routed  = $(nmtrust_n routed)   (need 2 for in-place)"
  echo "  debug.nmtrust_hashes  = $(nmtrust_n hashes)   (need >=1 for installer list)"
  echo "  debug.nmtrust_allowed = $(nmtrust_n allowed)  (need >=1 for proven-on-this-boot)"
  if nmtrust_proven; then ok "NMTrust PROVEN on this boot (safe to run --on)"; else echo "   NOT proven yet"; fi
  if [ -n "$EFI_OC" ] && [ -f "$EFI_OC/config.plist" ]; then
    C="$EFI_OC/config.plist"
    local ba ti ai
    ba=$(get_raw "NVRAM.Add.$B.boot-args")
    echo "  config boot-args: $ba"
    ti=$(kpos "NMTrust.kext"); ai=$(kpos "AMFIPass.kext")
    if [ -n "$ti" ]; then
      echo "  NMTrust.kext in Kernel.Add at index $ti, Enabled=$(get_raw "Kernel.Add.$ti.Enabled")"
    else
      echo "  NMTrust.kext NOT in Kernel.Add"
    fi
    [ -n "$ai" ] && echo "  AMFIPass.kext at index $ai, Enabled=$(get_raw "Kernel.Add.$ai.Enabled")"
  fi
}

if [ "$CMD" = "status" ] && [ -z "$EFI_OC" ]; then print_status; exit 0; fi
[ -n "$EFI_OC" ] || die "pass --efi-oc <path to OC folder of the booting USB EFI>, e.g. /Volumes/EFI/OC"
[ -f "$EFI_OC/config.plist" ] || die "config.plist not found at $EFI_OC/config.plist"
C="$EFI_OC/config.plist"
KDIR="$EFI_OC/Kexts"
[ -d "$KDIR" ] || die "Kexts folder not found at $KDIR"

# Guard against editing a non-target folder: OpenCore config must have Kernel.Add with Lilu.

kpos "Lilu.kext" >/dev/null || die "Lilu.kext not found in $C Kernel.Add — refusing to edit non-target config"

# Refuse root-level accidental writes of the whole EFI if user runs with sudo: preserve ownership/permissions.
set_nvram_boot_args() {
  local v=$1
  if nvram "${B}:boot-args=$v" 2>/dev/null; then
    ok "updated live NVRAM boot-args too"
  else
    note "NOTE: macOS refused 'nvram boot-args' write (known issue #590 on some Tahoe PCs)."
    note "      Safe here because your OpenCore config.plist has boot-args under NVRAM.Delete: OpenCore"
    note "      will write the new config's boot-args into NVRAM automatically at next boot."
  fi
}

case "$CMD" in
  status)
    print_status
    ;;

  add)
    [ -n "$PKGROOT" ] || die "--add needs --pkgroot pointing at an extracted official 3.4.1 pkgroot"
    SRC_K="$PKGROOT/Library/NullMoth/kexts/NMTrust.kext"
    [ -f "$SRC_K/Contents/MacOS/NMTrust" ] && [ -f "$SRC_K/Contents/Info.plist" ] || die "NMTrust.kext not found inside $SRC_K"
    GB=$(shasum -a 256 "$SRC_K/Contents/MacOS/NMTrust" | awk '{print $1}')
    GP=$(shasum -a 256 "$SRC_K/Contents/Info.plist" | awk '{print $1}')
    [ "$GB" = "$NMTRUST_BIN_SHA" ] || die "NMTrust binary hash mismatch: $GB (expected official v3.4.1 $NMTRUST_BIN_SHA)"
    [ "$GP" = "$NMTRUST_PLIST_SHA" ] || die "NMTrust Info.plist hash mismatch: $GP"
    ok "NMTrust.kext verified against official 3.4.1 pinned hashes"

    BK="$C.mx450-nmtrust-add-$(date +%Y%m%d-%H%M%S).bak"
    cp -p "$C" "$BK" || die "could not back up config.plist"
    cp -R "$SRC_K" "$KDIR/NMTrust.kext.new" || die "cp -R NMTrust.kext failed (is the USB mounted read-write?)"
    rm -rf "$KDIR/NMTrust.kext"
    mv "$KDIR/NMTrust.kext.new" "$KDIR/NMTrust.kext" || die "mv NMTrust.kext failed"

    ti=$(kpos "NMTrust.kext" || true)
    if [ -z "$ti" ]; then
      lp=$(kpos "Lilu.kext") || die "Lilu index lookup failed"
      J='{"Arch":"x86_64","BundlePath":"NMTrust.kext","Comment":"NullMoth: code signing stays on, only the driver files are let through","Enabled":true,"ExecutablePath":"Contents/MacOS/NMTrust","MaxKernel":"25.99.99","MinKernel":"25.0.0","PlistPath":"Contents/Info.plist"}'
      plutil -insert "Kernel.Add.$((lp + 1))" -json "$J" "$C" || { cp -p "$BK" "$C"; die "plutil insert failed; config restored from $BK"; }
      ok "inserted NMTrust.kext at Kernel.Add index $((lp + 1)) (right after Lilu.kext, matching official 1401)"
    else
      plutil -replace "Kernel.Add.$ti.Enabled" -bool true "$C" || { cp -p "$BK" "$C"; die "enable failed; restored"; }
      ok "NMTrust.kext already existed at index $ti; ensured Enabled=true"
    fi
    plutil -lint "$C" >/dev/null || { cp -p "$BK" "$C"; die "plutil lint failed; restored"; }
    echo
    echo "Step 1 DONE. boot-args and AMFIPass were deliberately NOT changed."
    echo "Next: reboot with the SAME USB EFI (F12 -> U盘), log in, and verify proof:"
    echo "  sudo bash \"$0\" --status --efi-oc \"$EFI_OC\""
    echo "Only after it says 'NMTrust PROVEN on this boot', run:"
    echo "  sudo bash \"$0\" --on --efi-oc \"$EFI_OC\""
    ;;

  on)
    MAJ=$(sw_vers -productVersion | cut -d. -f1)
    [ "$MAJ" = "26" ] || die "code signing on is for macOS 26 only (you are on $(sw_vers -productVersion)); nothing changed"
    ti=$(kpos "NMTrust.kext" || true)
    [ -n "$ti" ] && [ "$(get_raw "Kernel.Add.$ti.Enabled")" = "true" ] || die "OpenCore config does not have NMTrust.kext enabled; run --add first and reboot"
    if ! nmtrust_proven; then
      die "NMTrust has NOT proven itself on this running system:
       routed=$(nmtrust_n routed) (need 2), hashes=$(nmtrust_n hashes) (need >=1), allowed=$(nmtrust_n allowed) (need >=1).
       Nothing was changed. Reboot once after running --add, or check whether NMTrust loaded from the booting EFI."
    fi

    BK="$C.mx450-codesign-on-$(date +%Y%m%d-%H%M%S).bak"
    cp -p "$C" "$BK" || die "could not back up config.plist"
    REC="$EFI_OC/.mx450-codesign-record"
    : > "$REC.tmp" || die "cannot write $REC.tmp"

    OLD=$(get_raw "NVRAM.Add.$B.boot-args")
    NEW=""
    for a in $OLD; do
      keep=1
      for t in $AMFI_ARGS; do [ "$a" = "$t" ] && keep=0; done
      if [ $keep -eq 1 ]; then NEW="$NEW $a"; else echo "ARG=$a" >> "$REC.tmp"; fi
    done
    NEW=${NEW# }
    has_key "NVRAM.Add.$B.boot-args" || die "NVRAM.Add.$B.boot-args missing in config"
    plutil -replace "NVRAM.Add.$B.boot-args" -string "$NEW" "$C" || { cp -p "$BK" "$C"; rm -f "$REC.tmp"; die "boot-args edit failed; restored"; }

    ai=$(kpos "AMFIPass.kext" || true)
    if [ -n "$ai" ] && [ "$(get_raw "Kernel.Add.$ai.Enabled")" = "true" ]; then
      plutil -replace "Kernel.Add.$ai.Enabled" -bool false "$C" || {
        cp -p "$BK" "$C"; rm -f "$REC.tmp"; die "AMFIPass disable failed; config restored";
      }
      echo "AMFIPASS=off" >> "$REC.tmp"
      ok "disabled AMFIPass.kext in OpenCore config"
    fi

    mv "$REC.tmp" "$REC" || { cp -p "$BK" "$C"; die "could not save rollback record"; }
    chmod 600 "$REC" 2>/dev/null || true
    plutil -lint "$C" >/dev/null || { cp -p "$BK" "$C"; die "plutil lint failed; restored"; }
    set_nvram_boot_args "$NEW" || true

    echo
    echo "Step 2 staged in $C (backup: $BK)."
    echo "AMFI will be fully ON at the next boot (NMTrust will allow only the listed driver files in /Library/GPUBundles)."
    echo "csr-active-config was left untouched (still $(get_raw "NVRAM.Add.$B.csr-active-config" 2>/dev/null || echo 'see config'))."
    echo "Now restart:  sudo shutdown -r now"
    echo "If the next boot fails to reach a desktop (e.g., black screen from WindowServer), do NOT rely on"
    echo "Space in OpenCore (in OpenCore 1.0.5 Space only shows hidden entries; it CANNOT edit boot-args)."
    echo "Use EITHER verified rescue method below:"
    echo
    echo "  Rescue 1 (30-second exact restore in Windows):"
    echo "    Shut down -> boot into Windows (F12 -> Windows Boot Manager, or remove USB) -> open"
    echo "    the USB's EFI/OC/ folder -> copy this newest backup:"
    echo "        $BK"
    echo "    over:"
    echo "        $C"
    echo "    Restart F12 -> UEFI: <USB>. It restores BOTH original boot-args and AMFIPass Enabled=true."
    echo
    echo "  Rescue 2 (boot desktop on this same EFI, then undo):"
    echo "    In Windows, edit $C -> boot-args and append ' -nvoff' (and nothing else), save."
    echo "    Boot F12 -> UEFI: <USB> into macOS (NVIDIA kexts stay off; NMXAudio if present is not gated by -nvoff"
    echo "    but is harmless). Then run:"
    echo "        sudo bash \"$0\" --off --efi-oc \"$EFI_OC\""
    echo "    Reboot once more, then remove ' -nvoff' from config.plist in Windows (or keep it while testing)."

    ;;

  off)
    BK="$C.mx450-codesign-off-$(date +%Y%m%d-%H%M%S).bak"
    cp -p "$C" "$BK" || die "could not back up config.plist"
    OLD=$(get_raw "NVRAM.Add.$B.boot-args")
    NEW="$OLD"
    for t in $AMFI_ARGS; do
      case " $NEW " in
        *" $t "*) ;;
        *) NEW="$NEW $t" ;;
      esac
    done
    # Also restore -amfipassbeta if not present (harmless, matches original EFI-NullMoth).
    case " $NEW " in *" -amfipassbeta "*) ;; *) NEW="$NEW -amfipassbeta" ;; esac
    # Normalize spaces
    NEW=$(echo $NEW)
    plutil -replace "NVRAM.Add.$B.boot-args" -string "$NEW" "$C" || { cp -p "$BK" "$C"; die "boot-args restore failed"; }

    ai=$(kpos "AMFIPass.kext" || true)
    if [ -n "$ai" ] && [ "$(get_raw "Kernel.Add.$ai.Enabled")" != "true" ]; then
      plutil -replace "Kernel.Add.$ai.Enabled" -bool true "$C" || { cp -p "$BK" "$C"; die "AMFIPass re-enable failed"; }
      ok "re-enabled AMFIPass.kext"
    fi
    rm -f "$EFI_OC/.mx450-codesign-record"
    plutil -lint "$C" >/dev/null || { cp -p "$BK" "$C"; die "lint failed; restored"; }
    set_nvram_boot_args "$NEW" || true
    ok "rolled back to AMFI-relaxed boot-args + AMFIPass enabled. Restart: sudo shutdown -r now"
    ;;

  remove-kext)
    ti=$(kpos "NMTrust.kext" || true)
    if [ -n "$ti" ]; then
      OLD=$(get_raw "NVRAM.Add.$B.boot-args")
      case " $OLD " in
        *" amfi_get_out_of_my_way=0x1 "*|*" amfi=0x80 "*)
          : # safe: AMFI args already present
          ;;
        *)
          die "boot-args in config do NOT contain amfi_get_out_of_my_way=0x1 / amfi=0x80. Run --off and reboot FIRST before removing NMTrust, or you will lose WindowServer on next boot."
          ;;
      esac
      BK="$C.mx450-nmtrust-remove-$(date +%Y%m%d-%H%M%S).bak"
      cp -p "$C" "$BK" || die "backup failed"
      plutil -remove "Kernel.Add.$ti" "$C" || { cp -p "$BK" "$C"; die "plutil remove failed"; }
      rm -rf "$KDIR/NMTrust.kext"
      ok "removed NMTrust.kext from Kernel.Add and Kexts"
    else
      echo "NMTrust.kext was not in Kernel.Add (nothing to do)."
    fi
    ;;
esac
