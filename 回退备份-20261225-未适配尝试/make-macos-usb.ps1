# make-macos-usb.ps1 - copy the macOS install-USB files to a FAT32 USB drive and verify every file
# (Windows PowerShell 5.1+; the script text is ASCII-only on purpose)
#
# What it does:
#   1. Checks that the target is a removable FAT32 volume with enough free space.
#   2. Checks that the source files exist in D:\Desktop\... (two levels above this script)
#      and that BaseSystem.dmg / BaseSystem.chunklist match their known SHA-256.
#   3. Copies, into the root of the target drive:
#        EFI\                          -> <drive>:\EFI\            (route-1 EFI)
#        com.apple.recovery.boot\      -> BaseSystem.dmg + BaseSystem.chunklist
#        <software>\                    -> <drive>:\<software>\      (unless -SkipSoftware)
#   4. Re-hashes every copied file (source vs. destination) and reports any mismatch.
#
# It does NOT format, partition or resize anything. Format the USB drive as FAT32 first
# (see the tutorial, section 5.3: Explorer / Rufus / DiskGenius / diskpart).
#
# Usage (this script sits in <source root>\<software>\Windows\; <source root> is the folder
# that contains EFI\ and macOS-Tahoe-26.7.5-Recovery\; by default the script uses the folder
# two levels above itself as <source root>):
#   powershell -ExecutionPolicy Bypass -File "<source root>\<software>\Windows\make-macos-usb.ps1" -Drive K
#   ... -Drive K -SkipSoftware       (do not copy the software folder; leave any existing one on the USB alone)
#   ... -Drive K -Force              (delete the existing folders that are about to be copied first)
#   ... -Drive K -SourceRoot "<source root>"   (if the script was moved away from its folder)

param(
    [Parameter(Mandatory = $true)]
    [string]$Drive,
    [string]$SourceRoot = "",
    [switch]$Force,
    [switch]$SkipSoftware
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
$DriveLetter = $Drive
$sysDrive = $env:SystemDrive.TrimEnd('\').ToUpper()
if ("${Drive}:" -eq $sysDrive) {
    Fail "${Drive}: is the Windows system drive. Pick the USB drive letter shown in Explorer (This PC)."
}

try {
    $vol = Get-Volume -DriveLetter $DriveLetter -ErrorAction Stop
} catch {
    Fail "drive ${Drive}: not found. Plug in the USB drive, open Explorer > This PC and note its drive letter."
}

Write-Host "Target drive : ${Drive}:  label='$($vol.FileSystemLabel)'  fs=$($vol.FileSystem)  type=$($vol.DriveType)"
Write-Host ("               size={0:N1} MB  free={1:N1} MB" -f ($vol.Size / 1MB), ($vol.SizeRemaining / 1MB))

if ($vol.DriveType -ne 'Removable') {
    Fail "${Drive}: is not reported as a removable drive (type=$($vol.DriveType)). Refusing to write, for safety. Use a USB flash drive, or copy the files manually with Explorer (tutorial section 5.4.1)."
}
if ($vol.FileSystem -ne 'FAT32') {
    Fail "${Drive}: file system is '$($vol.FileSystem)', not FAT32. Format it as FAT32 first (tutorial section 5.3)."
}

# ---- 2. Source files -------------------------------------------------------------------------

if (-not $SourceRoot) {
    $SourceRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
if (-not (Test-Path -LiteralPath $SourceRoot)) {
    Fail "source folder not found: $SourceRoot`nUse -SourceRoot <folder containing EFI\ and macOS-Tahoe-26.7.5-Recovery\>."
}
$SourceRoot = (Resolve-Path -LiteralPath $SourceRoot).Path

$softName = -join ([char[]](0x8F6F, 0x4EF6))   # the software folder name (spelled with char codes to keep this file ASCII)
$srcEfi = Join-Path $SourceRoot 'EFI'
$srcRecoveryDir = Join-Path $SourceRoot 'macOS-Tahoe-26.7.5-Recovery'
$srcSoft = Join-Path $SourceRoot $softName

foreach ($p in @(
        (Join-Path $srcEfi 'BOOT\BOOTx64.efi'),
        (Join-Path $srcEfi 'OC\config.plist'),
        (Join-Path $srcRecoveryDir 'BaseSystem.dmg'),
        (Join-Path $srcRecoveryDir 'BaseSystem.chunklist'))) {
    if (-not (Test-Path -LiteralPath $p)) {
        Fail "required source file not found: $p`nUse -SourceRoot <folder containing EFI\ and macOS-Tahoe-26.7.5-Recovery\>."
    }
}
if (-not $SkipSoftware) {
    foreach ($p in @(
            (Join-Path $srcSoft 'macOS\WhateverXe-Graphics-0.4.6.pkg'),
            (Join-Path $srcSoft 'Windows\verify-sha256.ps1'))) {
        if (-not (Test-Path -LiteralPath $p)) {
            Fail "required source file not found: $p`nUse -SourceRoot ..., or add -SkipSoftware to skip the $softName folder."
        }
    }
}

$ExpectBaseSystem = 'edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e'
$ExpectChunklist = '06f7c498f856341f467ba1faedf2717fb2c172ae0aff4658a1467cbf46b711f9'
$ExpectRoute1Config = 'cce642459faa8f47c948cc9bd78fa7834e81fc16bd59274134ac33196c0396b1'

Write-Host "Source folder: $SourceRoot"
Write-Host "Checking source recovery image (about 916 MB, takes a few seconds) ..."
if ((Get-Sha256 (Join-Path $srcRecoveryDir 'BaseSystem.dmg')) -ne $ExpectBaseSystem) {
    Fail "BaseSystem.dmg SHA-256 is not the expected macOS Tahoe 26.7.5 value. The source file is damaged or different; do not copy it."
}
if ((Get-Sha256 (Join-Path $srcRecoveryDir 'BaseSystem.chunklist')) -ne $ExpectChunklist) {
    Fail "BaseSystem.chunklist SHA-256 is not the expected value. The source file is damaged or different; do not copy it."
}
$cfgHash = Get-Sha256 (Join-Path $srcEfi 'OC\config.plist')
if ($cfgHash -ne $ExpectRoute1Config) {
    Write-Host "WARNING: EFI\OC\config.plist hash differs from the delivered route-1 config."
    Write-Host "  got : $cfgHash"
    Write-Host "  want: $ExpectRoute1Config"
    Write-Host "  Continuing, but make sure this is the EFI folder you really want on the USB drive."
}

# ---- 3. Build the copy list and check space --------------------------------------------------

$items = New-Object System.Collections.ArrayList

$dstEfi = Join-Path "${Drive}:\" 'EFI'
$dstBoot = Join-Path "${Drive}:\" 'com.apple.recovery.boot'
$dstSoft = Join-Path "${Drive}:\" $softName

function Add-Tree([string]$SrcDir, [string]$DstDir, [string]$RelPrefix) {
    Get-ChildItem -LiteralPath $SrcDir -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($SrcDir.Length).TrimStart('\')
        [void]$items.Add([pscustomobject]@{
                Src  = $_.FullName
                Dst  = (Join-Path $DstDir $rel)
                Rel  = (Join-Path $RelPrefix $rel)
                Size = $_.Length
            })
    }
}

Add-Tree $srcEfi $dstEfi 'EFI'
foreach ($f in @('BaseSystem.dmg', 'BaseSystem.chunklist')) {
    [void]$items.Add([pscustomobject]@{
            Src  = (Join-Path $srcRecoveryDir $f)
            Dst  = (Join-Path $dstBoot $f)
            Rel  = (Join-Path 'com.apple.recovery.boot' $f)
            Size = (Get-Item -LiteralPath (Join-Path $srcRecoveryDir $f)).Length
        })
}
if (-not $SkipSoftware) {
    Add-Tree $srcSoft $dstSoft $softName
}

$totalBytes = ($items | Measure-Object -Property Size -Sum).Sum
$need = $totalBytes + 32MB
Write-Host ("Files to copy: {0}  ({1:N1} MB); free space needed including margin: {2:N1} MB" -f $items.Count, ($totalBytes / 1MB), ($need / 1MB))

$targets = @($dstEfi, $dstBoot)
if (-not $SkipSoftware) { $targets += $dstSoft }
$existing = @()
foreach ($p in $targets) {
    if (Test-Path -LiteralPath $p) { $existing += $p }
}
$reclaim = 0.0
if ($existing.Count -gt 0) {
    if (-not $Force) {
        Write-Host ""
        Write-Host "These folders already exist on ${Drive}:"
        $existing | ForEach-Object { Write-Host "  $_" }
        Fail "target folders already exist. Format the drive first, or re-run with -Force to delete and replace them."
    }
    $oldFiles = @(Get-ChildItem -LiteralPath $existing -Recurse -File -ErrorAction SilentlyContinue)
    $oldSum = ($oldFiles | Measure-Object -Property Length -Sum).Sum
    if ($oldSum) { $reclaim = [double]$oldSum }
    Write-Host ("Existing folders to delete (-Force): {0} files, {1:N1} MB" -f $oldFiles.Count, ($reclaim / 1MB))
}
if (([double]$vol.SizeRemaining + $reclaim) -lt [double]$need) {
    Fail ("not enough free space on ${Drive}: free {0:N1} MB (plus {1:N1} MB reclaimable), need about {2:N1} MB. Format the drive again or free space." -f ($vol.SizeRemaining / 1MB), ($reclaim / 1MB), ($need / 1MB))
}
if ($existing.Count -gt 0) {
    Write-Host "Removing existing folders (-Force) ..."
    foreach ($p in $existing) {
        Remove-Item -LiteralPath $p -Recurse -Force
    }
    $volAfter = Get-Volume -DriveLetter $DriveLetter -ErrorAction SilentlyContinue
    if ($volAfter -and ([double]$volAfter.SizeRemaining -lt [double]$need)) {
        Fail ("not enough free space on ${Drive} after deleting the old folders: free {0:N1} MB, need about {1:N1} MB. Format the drive again or free space." -f ($volAfter.SizeRemaining / 1MB), ($need / 1MB))
    }
}

# ---- 4. Copy ---------------------------------------------------------------------------------

$sw = [System.Diagnostics.Stopwatch]::StartNew()

Write-Host ""
Write-Host "[1/3] Copying EFI ..."
New-Item -ItemType Directory -Path $dstEfi -Force | Out-Null
$efiCount = 0
foreach ($it in $items) {
    if ($it.Rel -like 'EFI\*') {
        $parent = Split-Path -Parent $it.Dst
        if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
        Copy-Item -LiteralPath $it.Src -Destination $it.Dst -Force
        $efiCount++
    }
}

Write-Host "[2/3] Copying recovery image (BaseSystem.dmg 916 MB + chunklist) ..."
New-Item -ItemType Directory -Path $dstBoot -Force | Out-Null
foreach ($it in $items) {
    if ($it.Rel -like 'com.apple.recovery.boot\*') {
        Copy-Item -LiteralPath $it.Src -Destination $it.Dst -Force
    }
}

if (-not $SkipSoftware) {
    Write-Host "[3/3] Copying $softName ..."
    New-Item -ItemType Directory -Path $dstSoft -Force | Out-Null
    foreach ($it in $items) {
        if ($it.Rel.StartsWith("$softName\")) {
            $parent = Split-Path -Parent $it.Dst
            if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
            Copy-Item -LiteralPath $it.Src -Destination $it.Dst -Force
        }
    }
} else {
    Write-Host "[3/3] Skipping $softName (-SkipSoftware)"
}
Write-Host ("Copy finished in {0:N0} s." -f $sw.Elapsed.TotalSeconds)

# ---- 5. Verify every copied file -------------------------------------------------------------

Write-Host ""
Write-Host "Verifying every copied file (SHA-256, source vs destination) ..."
$ok = 0; $bad = 0; $miss = 0
$dstHash = @{}
foreach ($it in $items) {
    if (-not (Test-Path -LiteralPath $it.Dst)) {
        Write-Host "MISSING  $($it.Rel)"
        $miss++
        continue
    }
    try {
        $hs = Get-Sha256 $it.Src
        $hd = Get-Sha256 $it.Dst
    } catch {
        Write-Host "READ ERROR $($it.Rel): $($_.Exception.Message)"
        $bad++
        continue
    }
    $dstHash[$it.Rel] = $hd
    if ($hs -eq $hd) {
        $ok++
    } else {
        Write-Host "MISMATCH $($it.Rel)"
        Write-Host "  source: $hs"
        Write-Host "  usb   : $hd"
        $bad++
    }
}

Write-Host ""
Write-Host "Key files on the USB drive:"
foreach ($k in @(
        @{ Rel = (Join-Path 'EFI' 'OC\config.plist'); Label = "${Drive}:\EFI\OC\config.plist" },
        @{ Rel = (Join-Path 'com.apple.recovery.boot' 'BaseSystem.dmg'); Label = "${Drive}:\com.apple.recovery.boot\BaseSystem.dmg" })) {
    if ($dstHash.ContainsKey($k.Rel)) {
        Write-Host ("  {0,-48} {1}" -f $k.Label, $dstHash[$k.Rel])
    } else {
        Write-Host ("  {0,-48} (missing or unreadable)" -f $k.Label)
    }
}
Write-Host ""
Write-Host "Summary: OK=$ok MISMATCH=$bad MISSING=$miss  (verified $($items.Count) files, $([math]::Round($totalBytes / 1MB, 1)) MB)"

if ($bad -or $miss) {
    Write-Host ""
    Write-Host "FAILED: the copy on the USB drive does not match the source. Do NOT boot from it."
    Write-Host "Re-format the USB drive as FAT32 and run this script again (or replace the USB drive)."
    exit 1
}

Write-Host ""
Write-Host "ALL CHECKS PASSED. The USB drive is ready: safely eject it, then boot from it (tutorial section 5.6)."
exit 0
