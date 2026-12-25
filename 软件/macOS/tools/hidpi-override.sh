#!/bin/bash
# hidpi-override.sh - inspect, generate (dry-run), install and restore a macOS display override
#                     plist that adds HiDPI modes for the internal eDP panel.
# SPDX-License-Identifier: MIT
#
# Copyright (c) 2026 the kit authors. Provided "as is", without warranty of any kind.
#
# Target machine: TIMI A34R, internal BOE NE140QDM-NX2 (2560x1600, 120 Hz eDP).
# EDID PnP ID BOE0A92 -> vendor 0x09E5 (2533), product 0x0A92 (2706).
# Override path: /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-9e5/DisplayProductID-a92
#
# Subcommands:
#   show      [options]    Print existing override files (no sudo needed).
#   dry-run   [options]    Print the plist that apply would install. Writes nothing.
#   apply     [options]    Install the override (needs sudo). Backs up an existing file first.
#   restore   [options]    Undo the most recent apply (needs sudo).
#
# Options:
#   --vendor  ID           EDID vendor id, decimal or 0x hex (default 0x09E5).
#   --product ID           EDID product id, decimal or 0x hex (default 0x0A92).
#   --looks   WxH[,WxH..]  Logical "looks like" HiDPI resolution(s), default 1280x800.
#                          Allowed: 1024x640 1280x800 1440x900 1600x1000 1680x1050 1920x1200
#                          (the backing resolution is always 2*W x 2*H).
#   --legacy12             Also add 12-byte entries (2W,2H, flag 1).
#   --tahoe-flags          Use flag words 0x00000009 / 0x00A00000 for the 16-byte HiDPI entries
#                          (the values seen in a community Tahoe 26 override for BOE 0x09E5)
#                          instead of the classic 0x00000001 / 0x00200000.
#   --backup  DIR          restore only: backup directory to restore from (default: newest).
#
# scale-resolutions encoding (big-endian 32-bit words):
#   8 bytes : width, height                       plain entry for the backing resolution
#   12 bytes: width, height, 1                    HiDPI flag (classic one-key-hidpi style)
#   16 bytes: width, height, flag1, flag2         HiDPI entry; width/height are the backing
#                                                  pixels (2W x 2H), so macOS offers WxH points.
#
# Notes:
#   - 1280x800 HiDPI uses 2560x1600 backing pixels = native panel pixels, no scaler; it is the
#     tier most likely to keep 120 Hz.
#   - Larger logical tiers (1440x900, 1600x1000, 1680x1050, 1920x1200) need the display scaler
#     and may be limited to lower refresh rates or not accepted by the driver.
#   - This script never touches /System, SIP, NVRAM or EDID. The override is a user file in
#     /Library/Displays/... and is ignored for the current session until you log out / reboot.
#   - If macOS ignores the override, run restore and consider BetterDisplay (external tool).
#
# Written for the bash 3.2 that ships with macOS; uses only built-in tools (xxd, base64, plutil,
# defaults, install, ls, sed).

set -u
umask 022

OVERRIDES_DIR="/Library/Displays/Contents/Resources/Overrides"
BACKUP_ROOT="/Library/Displays/HiDPIOverrideBackups"
PREFS_DOMAIN="/Library/Preferences/com.apple.windowserver"

MODE=""
VENDOR_RAW="0x09E5"
PRODUCT_RAW="0x0A92"
LOOKS=""
LEGACY12=0
TAHOE_FLAGS=0
BACKUP_DIR=""

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

usage() {
    sed -n '2,46p' "$0" | sed 's/^# \{0,1\}//'
}

parse_id() {
    local raw="$1"
    case "$raw" in
        0[xX]*)
            case "$raw" in
                0[xX]*[!0-9A-Fa-f]*) die "invalid id: $raw" ;;
            esac
            printf '%d' "$(( raw ))"
            ;;
        *)
            case "$raw" in
                *[!0-9]*|'') die "invalid id: $raw" ;;
            esac
            printf '%d' "$((10#$raw))"
            ;;
    esac
}

hex_id() {
    printf '%x' "$1"
}

be32() {
    printf '%08x' "$1"
}

hex_to_b64() {
    printf '%s' "$1" | /usr/bin/xxd -r -p | /usr/bin/base64 | tr -d '\n'
}

# Validate and normalise the --looks value into a space-separated list.
parse_looks() {
    local input="$1"
    local out=""
    local item=""
    local old_ifs="$IFS"
    IFS=','
    for item in $input; do
        IFS="$old_ifs"
        case "$item" in
            '' ) die "empty resolution in --looks" ;;
            1024x640|1280x800|1440x900|1600x1000|1680x1050|1920x1200) ;;
            * ) die "unsupported --looks value: $item (allowed: 1024x640 1280x800 1440x900 1600x1000 1680x1050 1920x1200)" ;;
        esac
        case " $out " in
            *" $item "*) ;;
            *) out="${out:+$out }$item" ;;
        esac
        IFS=','
    done
    IFS="$old_ifs"
    printf '%s' "$out"
}

looks_entries() {
    local look=""
    local w=""
    local h=""
    local bw=""
    local bh=""
    local plain=""
    local hidpi=""
    local f1=""
    local f2=""
    for look in $1; do
        w="${look%x*}"
        h="${look#*x}"
        bw=$(( w * 2 ))
        bh=$(( h * 2 ))
        plain="$(be32 "$bw")$(be32 "$bh")"
        printf '        <data>%s</data>\n' "$(hex_to_b64 "$plain")"
        if [ "$LEGACY12" -eq 1 ]; then
            printf '        <data>%s</data>\n' "$(hex_to_b64 "${plain}$(be32 1)")"
        fi
        if [ "$TAHOE_FLAGS" -eq 1 ]; then
            f1="00000009"
            f2="00a00000"
        else
            f1="00000001"
            f2="00200000"
        fi
        hidpi="${plain}${f1}${f2}"
        printf '        <data>%s</data>\n' "$(hex_to_b64 "$hidpi")"
    done
}

emit_plist() {
    local vendor_num="$1"
    local product_num="$2"
    local looks="$3"
    local name="Custom HiDPI Override"
    if [ "$vendor_num" -eq 2533 ] && [ "$product_num" -eq 2706 ]; then
        name="BOE NE140QDM-NX2 (HiDPI)"
    fi
    printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>'
    printf '%s\n' '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    printf '%s\n' '<plist version="1.0">'
    printf '%s\n' '<dict>'
    printf '    <key>DisplayProductID</key>\n    <integer>%s</integer>\n' "$product_num"
    printf '    <key>DisplayProductName</key>\n    <string>%s</string>\n' "$name"
    printf '    <key>DisplayVendorID</key>\n    <integer>%s</integer>\n' "$vendor_num"
    printf '%s\n' '    <key>scale-resolutions</key>'
    printf '%s\n' '    <array>'
    looks_entries "$looks"
    printf '%s\n' '    </array>'
    printf '%s\n' '</dict>'
    printf '%s\n' '</plist>'
}

target_path() {
    printf '%s/DisplayVendorID-%s/DisplayProductID-%s' "$OVERRIDES_DIR" "$1" "$2"
}

cmd_show() {
    local vhex="$1"
    local phex="$2"
    local target=""
    printf 'Overrides root : %s\n' "$OVERRIDES_DIR"
    printf 'Wanted file    : %s\n' "$(target_path "$vhex" "$phex")"
    printf 'Backup root    : %s\n' "$BACKUP_ROOT"
    if [ -d "$OVERRIDES_DIR" ]; then
        printf '\nEntries under DisplayVendorID-%s:\n' "$vhex"
        ls -la "$OVERRIDES_DIR/DisplayVendorID-$vhex" 2>&1 || true
    else
        printf '\n[no %s directory]\n' "$OVERRIDES_DIR"
    fi
    target="$(target_path "$vhex" "$phex")"
    if [ -f "$target" ]; then
        printf '\nCurrent override content (%s):\n' "$target"
        /usr/bin/plutil -p "$target" 2>&1 || true
    else
        printf '\nNo override file at %s\n' "$target"
    fi
    printf '\nDisplayResolutionEnabled preference:\n'
    /usr/bin/defaults read "$PREFS_DOMAIN" DisplayResolutionEnabled 2>&1 || true
    printf '\nRecent backups:\n'
    ls -1d "$BACKUP_ROOT"/20* 2>/dev/null | tail -n 10 || printf '(none)\n'
}

cmd_dry_run() {
    local vendor_num="$1"
    local product_num="$2"
    local vhex="$3"
    local phex="$4"
    local looks="$5"
    printf '# target : %s\n' "$(target_path "$vhex" "$phex")"
    printf '# looks  : %s\n' "$looks"
    printf '# flags  : %s\n' "$( [ "$TAHOE_FLAGS" -eq 1 ] && printf 'tahoe 0x00000009 / 0x00A00000' || printf 'classic 0x00000001 / 0x00200000' )"
    printf '# legacy12: %s\n' "$LEGACY12"
    printf '#\n'
    emit_plist "$vendor_num" "$product_num" "$looks"
}

need_root() {
    if [ "$(id -u)" -ne 0 ]; then
        die "this subcommand needs root: run  sudo bash $0 $MODE ..."
    fi
}

cmd_apply() {
    local vendor_num="$1"
    local product_num="$2"
    local vhex="$3"
    local phex="$4"
    local looks="$5"
    local target=""
    local vdir=""
    local ts=""
    local bk=""
    local had_file=0
    local had_dir=0
    local tmp=""

    need_root
    target="$(target_path "$vhex" "$phex")"
    vdir="$OVERRIDES_DIR/DisplayVendorID-$vhex"
    ts="$(date +%Y%m%d-%H%M%S)"
    bk="$BACKUP_ROOT/$ts"
    mkdir -p "$bk" || die "cannot create backup directory $bk"
    chmod 700 "$bk" 2>/dev/null || true

    if [ -f "$target" ]; then
        had_file=1
        cp -p "$target" "$bk/override.plist" || die "cannot back up $target"
    fi
    if [ -d "$vdir" ]; then
        had_dir=1
    fi
    {
        printf 'TARGET=%s\n' "$target"
        printf 'VENDOR_HEX=%s\n' "$vhex"
        printf 'PRODUCT_HEX=%s\n' "$phex"
        printf 'HAD_FILE=%s\n' "$had_file"
        printf 'HAD_DIR=%s\n' "$had_dir"
        printf 'CREATED=%s\n' "$ts"
    } > "$bk/meta.txt" || die "cannot write $bk/meta.txt"

    mkdir -p "$vdir" || die "cannot create $vdir"
    tmp="$vdir/.DisplayProductID-$phex.tmp.$$"
    emit_plist "$vendor_num" "$product_num" "$looks" > "$tmp" || die "cannot write $tmp"
    /usr/bin/plutil -lint "$tmp" >/dev/null 2>&1 || { rm -f "$tmp"; die "generated plist failed plutil -lint"; }
    chown root:wheel "$vdir" 2>/dev/null || true
    chmod 755 "$vdir" 2>/dev/null || true
    /usr/bin/install -m 0644 -o root -g wheel "$tmp" "$target" || { rm -f "$tmp"; die "cannot install $target"; }
    rm -f "$tmp"

    /usr/bin/defaults write "$PREFS_DOMAIN" DisplayResolutionEnabled -bool YES 2>/dev/null || true

    printf 'Installed : %s\n' "$target"
    printf 'Backup    : %s (meta.txt, override.plist if one existed)\n' "$bk"
    printf 'Looks     : %s\n' "$looks"
    printf 'Plist lint: OK\n'
    printf '\nNext steps:\n'
    printf '  1. Log out and log in again, or reboot (the mode list is read when the display connects).\n'
    printf '  2. Open System Settings > Displays and look for the new resolution(s).\n'
    printf '  3. Check with:  system_profiler SPDisplaysDataType\n'
    printf '  4. If nothing changed or something looks wrong:  sudo bash %s restore\n' "$0"
}

read_meta() {
    local file="$1"
    local key="$2"
    /usr/bin/sed -n "s/^${key}=//p" "$file" 2>/dev/null | head -n 1
}

cmd_restore() {
    local bk="$BACKUP_DIR"
    local target=""
    local had_file=""
    local had_dir=""
    local vdir=""
    local vhex=""
    local phex=""

    need_root
    if [ -z "$bk" ]; then
        bk="$(ls -1d "$BACKUP_ROOT"/20* 2>/dev/null | sort | tail -n 1)"
    fi
    if [ -z "$bk" ] || [ ! -f "$bk/meta.txt" ]; then
        die "no backup found under $BACKUP_ROOT (nothing to restore)"
    fi
    target="$(read_meta "$bk/meta.txt" TARGET)"
    had_file="$(read_meta "$bk/meta.txt" HAD_FILE)"
    had_dir="$(read_meta "$bk/meta.txt" HAD_DIR)"
    vhex="$(read_meta "$bk/meta.txt" VENDOR_HEX)"
    phex="$(read_meta "$bk/meta.txt" PRODUCT_HEX)"

    case "$target" in
        "$OVERRIDES_DIR"/DisplayVendorID-*/DisplayProductID-*) ;;
        *) die "unexpected TARGET in backup metadata: $target" ;;
    esac
    case "$vhex" in
        ''|*[!0-9a-f]*) die "unexpected VENDOR_HEX in backup metadata: $vhex" ;;
    esac
    case "$phex" in
        ''|*[!0-9a-f]*) die "unexpected PRODUCT_HEX in backup metadata: $phex" ;;
    esac
    [ "$target" = "$(target_path "$vhex" "$phex")" ] || die "TARGET does not match VENDOR_HEX/PRODUCT_HEX in backup metadata"

    vdir="$OVERRIDES_DIR/DisplayVendorID-$vhex"
    if [ "$had_file" = "1" ] && [ -f "$bk/override.plist" ]; then
        /usr/bin/install -m 0644 -o root -g wheel "$bk/override.plist" "$target" || die "cannot restore $target"
        printf 'Restored previous override: %s\n' "$target"
    else
        rm -f "$target" || die "cannot remove $target"
        printf 'Removed override: %s\n' "$target"
    fi
    if [ "$had_dir" != "1" ]; then
        rmdir "$vdir" 2>/dev/null || true
    fi
    printf 'Backup used: %s\n' "$bk"
    printf 'Log out and log in again, or reboot, to return to the previous mode list.\n'
    printf 'The DisplayResolutionEnabled preference was left enabled; to clear it:\n'
    printf '  sudo defaults delete %s DisplayResolutionEnabled\n' "$PREFS_DOMAIN"
}

# ---- argument parsing ------------------------------------------------------------------------

if [ "$#" -lt 1 ]; then
    usage
    exit 2
fi
MODE="$1"
shift

case "$MODE" in
    show|dry-run|apply|restore) ;;
    help|-h|--help) usage; exit 0 ;;
    *) die "unknown subcommand: $MODE (use show, dry-run, apply, restore or help)" ;;
esac

while [ "$#" -gt 0 ]; do
    case "$1" in
        --vendor)
            [ "$#" -ge 2 ] || die "--vendor needs a value"
            VENDOR_RAW="$2"; shift 2 ;;
        --product)
            [ "$#" -ge 2 ] || die "--product needs a value"
            PRODUCT_RAW="$2"; shift 2 ;;
        --looks)
            [ "$#" -ge 2 ] || die "--looks needs a value"
            LOOKS="${LOOKS:+$LOOKS,}$2"; shift 2 ;;
        --legacy12)
            LEGACY12=1; shift ;;
        --tahoe-flags)
            TAHOE_FLAGS=1; shift ;;
        --backup)
            [ "$#" -ge 2 ] || die "--backup needs a value"
            BACKUP_DIR="$2"; shift 2 ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            die "unknown option: $1" ;;
    esac
done

[ -n "$LOOKS" ] || LOOKS="1280x800"
VENDOR_HEX_TMP="$(parse_id "$VENDOR_RAW")"
PRODUCT_HEX_TMP="$(parse_id "$PRODUCT_RAW")"
if [ "$VENDOR_HEX_TMP" -lt 0 ] || [ "$VENDOR_HEX_TMP" -gt 65535 ] || [ "$PRODUCT_HEX_TMP" -lt 0 ] || [ "$PRODUCT_HEX_TMP" -gt 65535 ]; then
    die "vendor/product id must be 0..65535"
fi
VHEX="$(hex_id "$VENDOR_HEX_TMP")"
PHEX="$(hex_id "$PRODUCT_HEX_TMP")"
LOOKS="$(parse_looks "$LOOKS")"

case "$MODE" in
    show)    cmd_show "$VHEX" "$PHEX" ;;
    dry-run) cmd_dry_run "$VENDOR_HEX_TMP" "$PRODUCT_HEX_TMP" "$VHEX" "$PHEX" "$LOOKS" ;;
    apply)   cmd_apply "$VENDOR_HEX_TMP" "$PRODUCT_HEX_TMP" "$VHEX" "$PHEX" "$LOOKS" ;;
    restore) cmd_restore ;;
esac
exit 0
