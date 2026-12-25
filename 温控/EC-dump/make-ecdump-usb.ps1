# make-ecdump-usb.ps1 - put ecdump.efi on a FAT32 USB drive as \EFI\BOOT\BOOTX64.EFI
# (Windows PowerShell 5.1+; the script text is ASCII-only on purpose)
#
# ecdump.efi is a tiny read-only UEFI application that prints the 256-byte ACPI EC RAM
# (ports 0x62/0x66, standard RD_EC command 0x80 only; it never writes to the EC).
#
# What it does:
#   1. Checks that the target is a removable FAT32 volume.
#   2. Checks that ecdump.efi (next to this script) exists and has the expected SHA-256.
#   3. Refuses to overwrite an existing <drive>:\EFI\BOOT\BOOTX64.EFI unless -Force is given
#      (a bootable OpenCore USB drive has its own BOOTX64.EFI there - use a spare USB drive).
#   4. Copies ecdump.efi -> <drive>:\EFI\BOOT\BOOTX64.EFI and verifies the copy by SHA-256.
#
# It does NOT format, partition, delete or touch anything else on the drive.
# Format a spare USB drive as FAT32 first (Explorer: right click the drive > Format > FAT32).
#
# Usage (this script sits in the EC-dump folder; the folder name does not matter to the script):
#   powershell -ExecutionPolicy Bypass -File "<...>\EC-dump\make-ecdump-usb.ps1" -Drive K
#   ... -Drive K -Force      (replace an existing EFI\BOOT\BOOTX64.EFI on that drive)

param(
    [Parameter(Mandatory = $true)]
    [string]$Drive,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Fail([string]$Message) {
    Write-Host ""
    Write-Host "ERROR: $Message"
    exit 1
}

function Get-Sha256([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLower()
}

# ---- 1. Target drive -------------------------------------------------------------------------

$Drive = $Drive.Trim().TrimEnd(':', '\', '/')
if ($Drive -notmatch '^[A-Za-z]$') {
    Fail "-Drive must be a single drive letter such as K (or K:)."
}
$Drive = $Drive.ToUpper()
$sysDrive = $env:SystemDrive.TrimEnd('\').ToUpper()
if ("${Drive}:" -eq $sysDrive) {
    Fail "${Drive}: is the Windows system drive. Pick the USB drive letter shown in Explorer (This PC)."
}

try {
    $vol = Get-Volume -DriveLetter $Drive -ErrorAction Stop
} catch {
    Fail "drive ${Drive}: not found. Plug in the USB drive, open Explorer > This PC and note its drive letter."
}

Write-Host "Target drive : ${Drive}:  label='$($vol.FileSystemLabel)'  fs=$($vol.FileSystem)  type=$($vol.DriveType)"
Write-Host ("               size={0:N1} MB  free={1:N1} MB" -f ($vol.Size / 1MB), ($vol.SizeRemaining / 1MB))

if ($vol.DriveType -ne 'Removable') {
    Fail "${Drive}: is not reported as a removable drive (type=$($vol.DriveType)). Refusing to write, for safety."
}
if ($vol.FileSystem -ne 'FAT32') {
    Fail "${Drive}: file system is '$($vol.FileSystem)', not FAT32. Format the USB drive as FAT32 first (Explorer: right click > Format > FAT32)."
}

# ---- 2. Source file --------------------------------------------------------------------------

$src = Join-Path $PSScriptRoot 'ecdump.efi'
if (-not (Test-Path -LiteralPath $src)) {
    Fail "ecdump.efi not found next to this script: $src"
}
$expect = '8a26f2effc6c6062f75637017620d6046d82a7f681909c7361d52b85c35429c6'
$srcHash = Get-Sha256 $src
if ($srcHash -ne $expect) {
    Fail "ecdump.efi SHA-256 is $srcHash, expected $expect. The file is damaged or different; do not use it."
}
Write-Host "Source file  : $src"
Write-Host "               SHA-256 $srcHash (OK)"

# ---- 3. Target path --------------------------------------------------------------------------

$dstDir = Join-Path "${Drive}:\" 'EFI\BOOT'
$dst = Join-Path $dstDir 'BOOTX64.EFI'
if (Test-Path -LiteralPath $dst) {
    if (-not $Force) {
        $oldHash = Get-Sha256 $dst
        Fail ("${Drive}:\EFI\BOOT\BOOTX64.EFI already exists (SHA-256 $oldHash).`n" +
              "This is probably another bootable USB drive (for example the OpenCore install USB).`n" +
              "Use a spare USB drive, or re-run with -Force to replace that file (keep a backup of it first).")
    }
    Write-Host "Overwriting existing ${Drive}:\EFI\BOOT\BOOTX64.EFI (-Force)."
}

# ---- 4. Copy and verify ----------------------------------------------------------------------

New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
Copy-Item -LiteralPath $src -Destination $dst -Force
$dstHash = Get-Sha256 $dst
if ($dstHash -ne $expect) {
    Fail "copy verification failed: ${Drive}:\EFI\BOOT\BOOTX64.EFI SHA-256 is $dstHash, expected $expect."
}

Write-Host ""
Write-Host "OK: ${Drive}:\EFI\BOOT\BOOTX64.EFI written and verified."
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Safely eject the USB drive."
Write-Host "  2. Reboot the laptop, press F12 at the logo, choose the USB entry that starts with 'UEFI:'."
Write-Host "  3. The screen clears and shows 16 rows of hex bytes (address 00..FF)."
Write-Host "     Take a photo of the screen (or write the 16 rows down). '??' means a read timeout."
Write-Host "  4. Press any key to exit, then power off."
Write-Host "Details: README.md in the same folder as this script (section 4)."
exit 0
