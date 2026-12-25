#!/bin/bash
# oc-postinstall-diag.sh - read-only post-install diagnostic report for the TIMI A34R hackintosh kit
# SPDX-License-Identifier: MIT
#
# Copyright (c) 2026 the kit authors. Provided "as is", without warranty of any kind.
#
# What it does:
#   Collects touchpad, display, audio (SimpleHDA/AppleHDA and the IntelSSTDMIC DMIC kext), Bluetooth,
#   sleep, USB, fingerprint-device and thermal (SSDT-PL1/SSDT-PL2, pmset therm, XCPM/SMC) facts
#   from a running macOS into one text report on the Desktop.
#   It only reads state with built-in macOS tools.
#
# What it does NOT do:
#   No sudo, no network access, no NVRAM writes, no changes to /System or /Library.
#   Missing commands or permission errors are recorded and the report continues.
#
# Usage:
#   bash oc-postinstall-diag.sh                 # report -> ~/Desktop/oc-postinstall-report-<time>.txt
#   bash oc-postinstall-diag.sh /path/report.txt
#
# The script is written for the bash 3.2 that ships with macOS.

set -u
umask 077

STAMP=$(date +%Y%m%d-%H%M%S 2>/dev/null || date +%Y%m%d)
OUT="${1:-$HOME/Desktop/oc-postinstall-report-$STAMP.txt}"
OUT_DIR=$(dirname "$OUT")
[ -d "$OUT_DIR" ] || mkdir -p "$OUT_DIR" 2>/dev/null || OUT="$HOME/oc-postinstall-report-$STAMP.txt"

FILTER_KEXT='Lilu|WhateverXe|AMFIAnchor|AMFIPass|VirtualSMC|SMCBattery|SMCLight|SMCProcessor|SMCSuperIO|X86PlatformPlugin|X86PlatformShim|ACPI_SMC_PlatformPlugin|AppleIntelCPUPowerManagement|Voodoo|IntelBluetooth|BTLEAdv|BlueToolFixup|ForbiddenItlwm|AppleALC|SimpleHDA|IntelSSTDMIC|NMXAudio|NVRM|NVMTL|NVAccel|NVRMFB|AppleHDA|HfsPlus|OpenRuntime'
FILTER_LOG='VoodooI2C|VoodooGPIO|VoodooInput|I2C|SSCN|FMCN|BusConfig|GPIO controller|polling|Precision Touchpad|IODisplay|IGFB|TGL|EDID|BTLEAdv|IntelBTPatch|BlueTool|ForbiddenItlwm|NMXAudio|SimpleHDA|AppleHDA|IntelSSTDMIC|sstdmic|SSTDMIC|IMic|TglDspAudioEngine|DspActive|HookRoute|LayoutId|CreateError|nvrm|NVRM|NVMTL|NVAccel|panic|stolen|CDCLK|CD clock|SMCProcessor|SMCSuperIO|X86Platform|ACPI_SMC|ThermL1|ThermL2|ZPSS0001|ZPSS0002|ZTHM|ZTH2|PPL1|PWRU|ACPICA|ACPI Error|ACPI Exception|HWP|hwp'

have() { command -v "$1" >/dev/null 2>&1; }

hdr() {
    printf '\n\n########## %s ##########\n' "$*"
}

sub() {
    printf '\n--- %s ---\n' "$*"
}

# Show the command line first, then run it, keeping at most $3 lines (default 160).
run_show() {
    local limit="$1"
    local label="$2"
    shift 2
    sub "$label"
    printf '$ %s\n' "$*"
    if ! have "$1"; then
        printf '[command not found: %s]\n' "$1"
        return 0
    fi
    "$@" 2>&1 | head -n "$limit"
    return 0
}

body() {
    hdr "Header"
    printf 'report      : %s\n' "$OUT"
    printf 'generated   : %s\n' "$(date 2>/dev/null)"
    printf 'script      : %s\n' "$0"
    printf 'user        : %s (uid %s)\n' "${USER:-?}" "$(id -u 2>/dev/null)"
    printf 'hostname    : %s\n' "$(hostname 2>/dev/null)"
    sub "sw_vers"
    sw_vers 2>&1
    sub "uname -a"
    uname -a 2>&1
    sub "CPU brand"
    sysctl -n machdep.cpu.brand_string 2>&1

    hdr "1. Boot arguments and NVRAM (read-only)"
    run_show 40 "nvram -p (selected keys)" sh -c "nvram -p 2>/dev/null | grep -E '^(boot-args|revpatch|revcpu|revcpuname|csr-active-config|prev-lang:kbd|bluetoothExternalDongleFailed)[[:space:]]'"
    for k in boot-args revpatch revcpu revcpuname csr-active-config prev-lang:kbd; do
        sub "nvram $k"
        if have nvram; then
            nvram "$k" 2>&1 | head -n 5
        else
            echo "[command not found: nvram]"
        fi
    done
    run_show 40 "csrutil status" csrutil status

    hdr "2. Loaded kexts (filtered)"
    sub "kmutil showloaded | grep -E '$FILTER_KEXT'"
    if have kmutil; then
        kmutil showloaded 2>&1 | grep -E "$FILTER_KEXT" | head -n 80
    elif have kextstat; then
        kextstat 2>&1 | grep -E "$FILTER_KEXT" | head -n 80
    else
        echo "[neither kmutil nor kextstat found]"
    fi

    hdr "3. ACPI devices: GPI0, TPD0, ZTHM (SSDT-PL1) and ZTH2 (SSDT-PL2)"
    for dev in GPI0 TPD0 ZTHM ZTH2; do
        sub "ioreg -p IOACPIPlane -r -n $dev -lw0"
        if have ioreg; then
            ioreg -p IOACPIPlane -r -n "$dev" -lw0 2>&1 | head -n 140
        else
            echo "[command not found: ioreg]"
        fi
    done

    hdr "4. Touchpad driver chain (IOService)"
    sub "VoodooI2CControllerDriver BusConfig (TGL-LP target: SS_HCNT=513 SS_LCNT=599 FS_HCNT=105 FS_LCNT=191 SDA_HOLD=65564)"
    if have ioreg; then
        ioreg -lw0 -p IOService -r -c VoodooI2CControllerDriver 2>&1 | grep -E '^\+-o |^  \+-o |BusConfig|SS_HCNT|SS_LCNT|FS_HCNT|FS_LCNT|SDA_HOLD|IOClass|IOPCIMatch|I2CClkRate|I2CSdaHoldTimeNs' | head -n 60
    else
        echo "[command not found: ioreg]"
    fi
    for cls in VoodooI2CPCIController VoodooI2CControllerNub VoodooI2CControllerDriver VoodooI2CDeviceNub VoodooI2CHIDDevice VoodooI2CPrecisionTouchpadHIDEventDriver VoodooI2CMultitouchInterface VoodooI2CNativeEngine VoodooInput VoodooInputSimulatorDevice AppleMultitouchTrackpadHIDEventDriver AppleMultitouchDevice; do
        sub "ioreg -p IOService -r -c $cls (key properties)"
        if have ioreg; then
            ioreg -lw0 -p IOService -r -c "$cls" 2>&1 | grep -E '^\+-o |^  \+-o |IOClass|IOProbeScore|ProductID|VendorID|compatible|IOProviderClass|CFBundleIdentifier|VoodooInput|VoodooInputSupported|LogicalMax|PhysicalMax|MT2|Transport|Interrupt Mode|Polling|HIDDefault|PrimaryUsage|PrimaryUsagePage|ReportInterval|MaxInputReportSize|BusConfig|SS_HCNT|SS_LCNT|FS_HCNT|FS_LCNT|SDA_HOLD' | head -n 60
        else
            echo "[command not found: ioreg]"
        fi
    done
    run_show 150 "ioreg HIDEventDriver / AppleMultitouch summary" sh -c "ioreg -lw0 -p IOService 2>/dev/null | grep -E 'AppleMultitouch|VoodooI2CHID|VoodooI2CPrecision|VoodooInput|IOHIDDevice.*(Product|Vendor)|ProductID|VendorID' | head -n 150"

    hdr "5. Display: system_profiler, framebuffer, IODisplay, overrides"
    if have system_profiler; then
        run_show 140 "system_profiler SPDisplaysDataType" system_profiler SPDisplaysDataType
    else
        echo "[command not found: system_profiler]"
    fi
    sub "AppleIntelTGLFrameBuffer (selected keys)"
    if have ioreg; then
        ioreg -lw0 -r -c AppleIntelTGLFrameBuffer 2>&1 | grep -E 'TGLStolenMemory|TGLTopology|TGLBootDepth|TGLRetainedDepth|TGLPanelDepth|TGLWEGPort|IODisplayEDID|IOClass|IOAccel|Metal|Depth|Refresh|Link|Lane|CDCLK|CD clock|stolen|IGFB' | head -n 160
    else
        echo "[command not found: ioreg]"
    fi
    sub "IODisplay (selected keys)"
    if have ioreg; then
        ioreg -lw0 -r -c IODisplay 2>&1 | grep -E 'IODisplayEDID|DisplayProductID|DisplayVendorID|IODisplayPrefsKey|IOClass|IODisplayConnectFlags|DisplayProductName' | head -n 100
    else
        echo "[command not found: ioreg]"
    fi
    sub "Display overrides on disk"
    if [ -d /Library/Displays/Contents/Resources/Overrides ]; then
        ls -laR /Library/Displays/Contents/Resources/Overrides 2>&1 | head -n 120
        for f in /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-*/DisplayProductID-*; do
            [ -f "$f" ] || continue
            case "$f" in
                *.tiff|*.icns|*.png|*.bmp) continue ;;
            esac
            printf '\n>>> plutil -p %s\n' "$f"
            if have plutil; then
                plutil -p "$f" 2>&1 | head -n 60
            else
                head -n 60 "$f" 2>&1
            fi
        done
    else
        echo "[no /Library/Displays/Contents/Resources/Overrides directory]"
    fi

    hdr "6. Audio: codecs, SimpleHDA / AppleHDA state, IntelSSTDMIC (DMIC), system_profiler"
    sub "ioreg audio keys"
    if have ioreg; then
        ioreg -lw0 2>/dev/null | grep -E 'SimpleHDA|AppleHDA|AppleHDACodec|alc-layout-id|layout-id|IOHDACodecAddress|HDEF|IOAudio|AppleGFXHDA' | head -n 100
    else
        echo "[command not found: ioreg]"
    fi
    if have system_profiler; then
        run_show 120 "system_profiler SPAudioDataType" system_profiler SPAudioDataType
    fi
    sub "IntelSSTDMIC 1.0.8 (internal DMIC kext; route-1 EFI): ioreg status"
    if have ioreg; then
        ioreg -lw0 -r -c IntelSSTDMIC 2>&1 | grep -E '^\+-o |^  \+-o |LayoutId|LayoutName|EngineClass|CreateError|LayoutDisabled|DspActive|DspAlive|Streaming|SetupDone|LastError|Ready|ImicTag|ImicStreams|HookFills|HookFrames|HookRouteOk|HookRouteEngine|HookEngineOurs|HookSoleClaim|HookFillFail|HookFillOk|HookSolveError|InputEngineCount|UnclaimedEngineDesc|UnclaimedEngineUid|Log' | head -n 90
    else
        echo "[command not found: ioreg]"
    fi
    run_show 20 "kmutil showloaded | grep -i IntelSSTDMIC" sh -c "kmutil showloaded 2>&1 | grep -iE 'IntelSSTDMIC' || true"
    if have ioreg; then
        sub "HDEF layout keys (AppleALC layout 13 = 0x0D)"
        ioreg -lw0 -p IOService -r -n HDEF 2>&1 | grep -E 'layout-id|alc-layout-id|IOClass|compatible' | head -n 20
    fi

    hdr "7. Bluetooth"
    if have system_profiler; then
        run_show 100 "system_profiler SPBluetoothDataType" system_profiler SPBluetoothDataType
    fi

    hdr "8. Power, battery, thermal, USB"
    run_show 60 "pmset -g" pmset -g
    run_show 30 "pmset -g batt" pmset -g batt
    run_show 40 "pmset -g assertions (head)" pmset -g assertions
    run_show 20 "pmset -g therm" pmset -g therm
    run_show 60 "pmset -g thermlog (head)" sh -c "pmset -g thermlog 2>&1 | head -n 60"
    run_show 10 "pmset -g lowpowermode" sh -c "pmset -g 2>&1 | grep -iE 'lowpowermode'"
    run_show 60 "sysctl xcpm / hwp / thermal" sh -c "sysctl -a 2>/dev/null | grep -iE 'xcpm|hwp|thermal'"
    sub "ioreg SMCProcessor / thermal keys (expected TC0P/TC0C/PCPT/PCPR/PC0R if readable; no FNum/fan keys; ZTHM/ZTH2 only if the SSDTs loaded)"
    if have ioreg; then
        ioreg -lw0 2>/dev/null | grep -iE 'SMCProcessor|TC0P|TC0C|TC1C|PCPT|PCPR|PC0R|F0Ac|F0Tg|FNum|ThermL1|ThermL2|ZPSS0001|ZPSS0002|ZTHM|ZTH2|PWRU' | head -n 60
    else
        echo "[command not found: ioreg]"
    fi
    if have system_profiler; then
        run_show 120 "system_profiler SPUSBDataType" system_profiler SPUSBDataType
    fi

    hdr "9. Fingerprint reader (expected: Goodix USB 27C6:581A; info only - no macOS driver)"
    sub "system_profiler SPUSBDataType | grep -i -B4 -A14 '27c6|581a|goodix|fingerprint'"
    if have system_profiler; then
        system_profiler SPUSBDataType 2>/dev/null | grep -i -B4 -A14 -E '27c6|581a|goodix|fingerprint' | head -n 90
    else
        echo "[command not found: system_profiler]"
    fi
    sub "ioreg IOUSBHostDevice (names / ids)"
    if have ioreg; then
        ioreg -lw0 -p IOService -r -c IOUSBHostDevice 2>/dev/null | grep -E '^\+-o |^  \+-o |"USB Product Name"|"USB Vendor Name"|"idVendor"|"idProduct"|"USB Serial Number"|IOClass' | head -n 120
    else
        echo "[command not found: ioreg]"
    fi
    sub "kmutil showloaded | grep -iE 'finger|biometric|goodix|touchid' (none expected)"
    if have kmutil; then
        kmutil showloaded 2>&1 | grep -iE 'finger|biometric|goodix|touchid' | head -n 20
    fi

    hdr "10. Kernel log (filtered, last boot; tail 200)"
    sub "log show --last boot --predicate 'process == \"kernel\"'"
    if have log; then
        ( log show --last boot --style compact --predicate 'process == "kernel"' 2>/dev/null || log show --last 15m --style compact --predicate 'process == "kernel"' 2>/dev/null ) | grep -iE "$FILTER_LOG" | tail -n 200
    else
        echo "[command not found: log]"
    fi

    hdr "Quick reading guide"
    cat <<'GUIDE'
Touchpad:
  - TPD0 should show _STA = 0x0F, _HID = ELAN230D, _CID = PNP0C50. If _STA is 0 (TPD0 missing from
    IOACPIPlane), check OSYS (expect 0x7DF from SSDT-XOSI), TPMD=1, TPTP=2 or 4 and the TPD0 _STA
    method in the firmware SSDT-08; do not add a new SSDT-TPD0 blindly. Existing SSDT-GPI0.aml
    (ACPI/Add) + _STA->XSTA patch should already be loaded; check GPI0 shows _STA=0x0F.
  - Chain expected: VoodooI2CPCIController (A0E9) -> VoodooI2CControllerNub ->
    VoodooI2CControllerDriver -> VoodooI2CDeviceNub -> VoodooI2CHIDDevice (PNP0C50) ->
    VoodooI2CPrecisionTouchpadHIDEventDriver -> VoodooI2CMultitouchInterface ->
    VoodooI2CNativeEngine -> VoodooInput -> VoodooInputSimulatorDevice (VID 0x5AC, PID 0x281 = 641
    at runtime) -> IOHIDInterface -> AppleMultitouchTrackpadHIDEventDriver. Note: VoodooI2C.kext's
    "Custom MT2 Personality" filters ProductIDArray [628] and names AppleTopCaseHIDEventDriver, so
    the Apple driver node is the one that proves the binding; 628 is a matching filter, not the
    runtime Simulator PID (0x281).
  - BusConfig (published by VoodooI2CControllerDriver): TGL-LP target values are SS_HCNT=513,
    SS_LCNT=599, FS_HCNT=105, FS_LCNT=191, SDA_HOLD=65564 (0x1001c); the generic H values are
    552/652/100/200/65542 (0x10006). The driver does NOT log the timing values. If BusConfig shows
    the generic values (or anything other than the LP set), ACPI SSCN/FMCN (firmware DSDT, only
    present when USTP=1 and GNVS fields are non-zero) overrode VoodooI2C's Info.plist timing.
    If the log says "SSCN/FMCN not implemented in ACPI tables", the Info.plist/fallback timing
    (120 MHz / 230 ns hold) is the one in use.
  - VoodooI2CDeviceNub "Interrupt Mode" should read Polling (or the log should contain "Forced
    polling mode, skipping GPIO interrupts") because VoodooGPIO 1.1 has no Tiger Lake class.
    Log should contain "Got bus configuration values" and VoodooI2CHID's "Putting device into
    Precision Touchpad Mode"; there must be no "Could not find GPIO controller" and no I2C
    timeout/NAK.
Display:
  - system_profiler should list the internal BOE panel as 2560 x 1600 and show the refresh rates
    offered by macOS. 120 Hz / 90 Hz are only usable if the mode list contains them.
  - TGLStolenMemoryApplied is expected to be 62914560 (60 MiB) when -igfxdvmt / 0x03C00000 are used.
  - 1280x800 HiDPI uses the native 2560x1600 backing pixels (no scaler); other HiDPI tiers need
    scaling and a 2x backing of 1920x1200 or larger may exceed the 60 MiB stolen budget.
Audio:
  - SimpleHDAState / SimpleHDABackend show what SimpleHDA restored; AppleHDA should be loaded.
  - Route-2 EFI-NullMoth uses NMXAudio instead of SimpleHDA (never enable both; -shdaoff disables).
  - IntelSSTDMIC 1.0.8 (route-1 EFI, boot-arg -sstdmiclayout=1) feeds the Intel SST DMIC array into
    AppleHDA's input engine. It should be in kmutil showloaded and ioreg -c IntelSSTDMIC. Healthy
    while recording from the internal mic: EngineClass = TglDspAudioEngine, DspActive = Yes,
    SetupDone/Streaming = Yes, HookRouteOk = 1, HookFills/HookFrames rising, LastError = OK FW_READY.
    Layout 1 = Tiger Lake 2-mic stereo; layout 3 = mono mix (change -sstdmiclayout=1 to 3 to try it).
    CreateError set or EngineClass = native means the DSP path did not start and AppleHDA stays on
    its native path (audio unchanged, internal mic silent). -sstdmiclayout=0 or -sstdmicoff disables.
    Record test: QuickTime Player > New Audio Recording, or Voice Memos; pick the input AppleHDA
    creates from AppleALC layout 13 (pin 0xA7). If SPAudioDataType lists no input at all, layout 13
    did not create an input engine (check HDEF layout-id 0x0D and that -sstdmiclayout is present).
Bluetooth:
  - IntelBTPatcher.kext is disabled (expected NOT loaded); BTLEAdvFixup, IntelBluetoothFirmware
    and BlueToolFixup should be loaded. boot-args should contain -btleadv.
Fingerprint:
  - The internal Goodix reader (USB 27C6:581A, "FingerPrint") may appear in SPUSBDataType /
    IOUSBHostDevice when attached to the A0ED xHCI controller. macOS has no driver for it and
    no Touch ID without Apple Secure Enclave hardware; expected result is "listed as a USB
    device, no driver bound, no biometric login". See section 5.10 in the guide.
Thermal:
  - SSDT-PL1.aml (ACPI/Add, OEM ID ZPSS, table ThermL1) adds \_SB.ZTHM (_HID ZPSS0001). IOACPIPlane
    should list ZTHM with _STA = 0x0F. On Darwin only, its _INI reads the RAPL power-unit exponent
    \PWRU (MCHBAR+0x5938 bits 3:0; OEM DSDT field at CPWR offset 0x938) and lowers the CPU package
    PL1 register (MCHBAR+0x59A0, MSR 0x610 layout: bits 14:0 limit, 15 enable, 16 clamp) to
    25 W << \PWRU (raw 0xC8 at n=3, 1/8 W units) when \_SB.PC00.MHEN=1, MHBR!=0, \PWRU is 1..6
    and the current raw PL1 is 0 (unconfigured) or between the target and 375 W << \PWRU.
    It never raises PL1 and never touches PL2, voltage, fan or EC. Swap EFI/OC/ACPI/SSDT-PL1.aml
    with SSDT-PL1-15W/20W/30W/35W.aml (same folder) to change the cap; no config edit needed.
    "ZTHM missing / ACPI Error ThermL1" in log show would mean the table did not load.
  - SSDT-PL2.aml (ACPI/Add, OEM ID ZPSS, table ThermL2) adds \_SB.ZTH2 (_HID ZPSS0002). IOACPIPlane
    should list ZTH2 with _STA = 0x0F. On Darwin only, its _INI caps the PL2 dword at
    MCHBAR+0x59A4 (high half of the same 64-bit RAPL limit register mirrored from MSR 0x610) at
    35 W << \PWRU under the same guards, plus: only when the lock bit (bit 31) is clear. It uses
    read-modify-write on the whole dword, keeps the time-window bits 31:17 and sets enable
    (bit 15) + clamp (bit 16). Swap EFI/OC/ACPI/SSDT-PL2.aml with
    SSDT-PL2-25W/30W/35W/40W/45W/50W.aml to change the PL2 cap. "ZTH2 missing / ACPI Error ThermL2"
    in log show would mean that table did not load.
  - Expected thermal signals: pmset -g therm / thermlog show CPU_Speed_Limit, CPU_Available_CPUs,
    CPU_Scheduler_Limit, Thermal_Level, CPU_Power_Limit; sysctl machdep.xcpm.cpu_thermal_level is 0
    when cool. SMCProcessor (loaded) should publish TC0P/TC0C/PCPT/PCPR/PC0R if Tiger Lake MSRs are
    readable; SMCSuperIO is disabled on purpose (no SuperIO, no FNum/fan keys).
  - No fan RPM or fan control exists in macOS here: the EC fan is firmware-autonomous. The full OEM
    tables are now in the kit (guide 5.11; 温控/ACPI-全表): the DTT fan device TFN1 (INTC1044) has
    an empty _FSL (no ACPI fan set path), PTID (INT340E) is telemetry stubs only, and no
    ACPI-declared EC RAM field holds a fan duty/speed register.
  - Optional levers outside the EFI: sudo pmset -a lowpowermode 1 (revert 0) asks macOS to prefer
    power saving and stacks with the PL1/PL2 caps. With sudo only: powermetrics --samplers thermal
    -n 1 -i 1000 prints CPU die temperature / fan data if AppleSMC exposes it.
GUIDE
}

{
    body
    printf '\n\nReport saved to: %s\n' "$OUT"
} 2>&1 | tee "$OUT"
exit 0
