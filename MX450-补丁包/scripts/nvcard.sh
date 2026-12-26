#!/bin/bash
# nvcard.sh — Turn the NullMoth NVIDIA driver OFF or back ON across reboots WITHOUT
# touching Intel WhateverXe (-wexoff is NEVER used).
#
# Why NVRAM variable `nullmoth-remove` instead of `-nvoff` in boot-args:
# - EFI-NullMoth's config.plist lists `boot-args` under NVRAM.Delete, and OpenCore
#   runs OcLoadNvramSupport (NVRAM.Delete -> NVRAM.Add) BEFORE the boot picker appears.
#   So `sudo nvram boot-args="... -nvoff"` gets wiped on the next restart.
# - `nullmoth-remove` is NOT in NVRAM.Delete, so it survives reboots until you clear it.
#   nvrm_off.h (`nvrm_driver_off()`, line 62-75) checks for its mere PRESENCE in /options
#   (alongside -nvoff and the boot guard), and NVRM/NVAccel/NVRMFB all call nvrm_driver_off().
#
# IMPORTANT FACTS verified against v3.4.1 source:
# - DeviceProperties `disable-gpu` (used by route-1 EFI) is handled by WhateverGreen calling
#   Lilu DeviceInfo::processSwitchOff(). This machine's route-1 EFI loads NO WhateverGreen and
#   sets no fake class-code on the MX450, so `disable-gpu` alone does NOT terminate it.
#   NVRM does NOT read `disable-gpu`. Without `nullmoth-remove` or `-nvoff`, the NVRM main
#   kext in /Library/Extensions will STILL claim the MX450, start auto-go and increment
#   nullmoth-nv-starts even when you boot route-1 EFI (NVRMFB/NVAccel still refuse to start
#   because route-1 boot-args lack `nvfb=1` / `nvaccel`, so the desktop stays on Intel).
# - OpenCore 1.0.5's built-in Picker does NOT have a "press Space to edit boot-args" feature.
#   Space only toggles Show Auxiliary Entries (`OC_INPUT_MORE`). Never rely on Space to type flags.

set -uo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

V="7C436110-AB2A-4BBB-A880-FE41995C9F82"

show_status() {
  echo "NVRAM variables (7C436110-...):"
  nvram -p 2>/dev/null | grep -i "nullmoth-" || echo "  (no nullmoth-* variables currently stored)"
  echo "boot-args: $(nvram boot-args 2>/dev/null | cut -f2-)"
  echo "IORegistry root latch (nullmoth-guard-off-this-boot):"
  ioreg -l -w0 -d1 2>/dev/null | grep -E 'nullmoth-guard-off-this-boot' || echo "  (not set)"
  echo "NVRM probe verdict on PCI device (nvrm-probe):"
  ioreg -l -w0 2>/dev/null | grep -E '"nvrm-probe"' | head -4 || echo "  (no nvrm-probe property — NVRM not offered/loaded)"
  echo "Loaded NullMoth kexts right now:"
  kmutil showloaded 2>/dev/null | grep -i "com.nullmoth\|org.hackintosh.experimental.NVPrimarySelector" || echo "  (none loaded)"
}

print_recovery_guide() {
  cat <<EOF
================ How to turn off the NVIDIA driver for real ================

[A] You can still reach a macOS desktop:
    sudo bash "$0" off
    Then restart. The driver stays OFF on every subsequent boot (survives reboots)
    until you run:  sudo bash "$0" on
    TIP: ALWAYS run this BEFORE switching to route-1 EFI (EFI-route1) or uninstalling,
         while booted under EFI-NullMoth (csr-active-config=0x0A43 has the 0x40 NVRAM-write
         bit). Route-1 EFI uses 0x0803 (lacks 0x40), where userspace nvram writes may be
         refused with 'Operation not permitted' (and issue #590 can refuse them anywhere).

[B] You CANNOT reach a macOS desktop (black screen / panic / stuck before login):
    Method 1 (best: turn NVIDIA off in NVRAM from macOS Recovery or by config edit):
      1. Shut down. Boot into Windows (F12 -> Windows Boot Manager, or remove USB).
      2. Plug in the FAT32 USB stick. Open EFI\\OC\\config.plist on the USB in a text
         editor (Notepad is fine) or ProperTree.
      3. Find:  <key>boot-args</key>  -> next line <string>...</string>.
         Append " -nvoff" (one leading space, inside </string>) to the END of the string.
      4. Save, reboot, press F12 -> UEFI: <USB>. Because boot-args is listed in
         NVRAM.Delete, OpenCore writes this string into real NVRAM on every boot,
         so -nvoff reaches the kernel even if macOS is never able to run 'nvram'.
      5. Once inside macOS, run: sudo bash "$0" off   (or run uninstall.sh).
         Then remove " -nvoff" from config.plist in Windows (or set it back).

    Method 2 (boot into a clean desktop to repair/uninstall):
      Switch the USB root folder EFI with EFI-route1 (see tutorial), AND make sure
      Method 1 (-nvoff in that config's boot-args) OR flag nullmoth-remove is active.
      Remember: route-1's 'disable-gpu' property alone does NOT stop NVRM on this
      machine (route-1 loads no WhateverGreen to act on it, and NVRM never reads it).
      Only nvrm_driver_off() (-nvoff / nullmoth-remove / guard) stops the main kext.
      If 'nvram' fails on route-1 with Operation not permitted, edit config.plist's
      boot-args on Windows to add/remove -nvoff (always applied via NVRAM.Delete).

[C] If NVRAM boot-guard self-locked (nullmoth-nv-starts >= 2) and 'sudo nvram -d' fails:
    - Boot with -nvoff once (Method B1) OR in OpenCore Picker press SPACE ONCE to show
      hidden auxiliary entries, highlight the "Reset NVRAM" entry and press RETURN (Enter).
      Reset NVRAM clears nullmoth-remove,
      nullmoth-nv-starts and nullmoth-nv-ok in UEFI NVRAM. Then re-enable SIP bits if needed
      (OpenCore will re-add csr-active-config and boot-args from config.plist anyway).
    - Never use 1401's "Start once without NVIDIA driver": it may also add -wexoff and
      disable Intel WhateverXe along with the N-card driver.
EOF
}

case "${1:-}" in
  off)
    [ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash $0 off" >&2; exit 1; }
    echo "Setting ${V}:nullmoth-remove ..."
    ERR=$(nvram "${V}:nullmoth-remove=%01" 2>&1)
    RC=$?
    if [ $RC -ne 0 ]; then
      echo "FAILED to write NVRAM: $ERR"
      echo
      echo "Your Mac refused a userspace NVRAM write (macOS 26 issue #590, or SIP NVRAM protection when csr-active-config lacks 0x40, e.g. route-1 0x0803)."
      echo "Use Method B from the guide below instead (edit boot-args in config.plist on Windows,"
      echo "or use OpenCore -> Space -> Reset NVRAM to clear a stuck boot-guard counter):"
      echo
      print_recovery_guide
      exit 1
    fi
    if nvram -p 2>/dev/null | grep -q "nullmoth-remove"; then
      echo "OK: nullmoth-remove is SET in NVRAM. It persists across reboots (not in NVRAM.Delete)."
      echo "Next boot the NVIDIA driver (NVRM, NVAccel, NVRMFB, NVRMAGDC) will stay completely OFF;"
      echo "Intel WhateverXe and the desktop stay ON."
      echo "To turn the driver back ON later:  sudo bash $0 on"
      echo "IMPORTANT: before running official uninstall.sh, run 'sudo bash $0 on' first"
      echo "(uninstall.sh does NOT delete nullmoth-remove)."
    else
      echo "Write seemed to succeed but read-back did not show nullmoth-remove (firmware NVRAM behavior?)."
      nvram -p 2>/dev/null | grep -i nullmoth || true
      exit 1
    fi
    ;;
  on)
    [ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash $0 on" >&2; exit 1; }
    nvram -d "${V}:nullmoth-remove" 2>/dev/null || true
    nvram -d "${V}:nullmoth-nv-starts" 2>/dev/null || true
    nvram -d "${V}:nullmoth-ws-loop" 2>/dev/null || true
    echo "Cleared nullmoth-remove (and stale boot-guard counters, where NVRAM writes are permitted)."
    if nvram -p 2>/dev/null | grep -q "nullmoth-remove"; then
      echo "WARNING: nullmoth-remove is STILL present after delete (your Mac may block userspace NVRAM"
      echo "deletes, issue #590). Use OpenCore -> Space -> Reset NVRAM once to clear it, then re-check."
      exit 1
    fi
    echo "OK: nullmoth-remove is absent. The NVIDIA driver will be enabled on the next boot"
    echo "(provided -nvoff is not in config.plist boot-args and nullmoth-nv-starts is below 2)."
    nvram -p 2>/dev/null | grep -i "nullmoth-nv-starts" && {
      echo "NOTE: nullmoth-nv-starts is still non-zero (shown above). If it is >= 2 the boot guard"
      echo "will still turn the driver off next boot. Clear it from Recovery/Reset NVRAM or"
      echo "pass -nvoff once. See: bash $0 howto"
    } || true
    ;;
  status)
    show_status
    ;;
  howto|--help|-h|help|once-off)
    print_recovery_guide
    ;;
  *)
    echo "usage: sudo bash $0 {off|on}   |   bash $0 {status|howto}" >&2
    exit 2
    ;;
esac
