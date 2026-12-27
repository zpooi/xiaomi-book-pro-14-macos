#requires -Version 5.1
<#
.SYNOPSIS
  Safely copy the install-only OpenCore EFI (and optionally Recovery BaseSystem and/or InstallAssistant.pkg)
  onto ALREADY-FORMATTED USB volumes. Copy-only: this script NEVER formats, partitions, resizes, or modifies
  BCD / BitLocker / the registry / firmware boot entries.

.DESCRIPTION
  Windows PowerShell 5.1 compatible (and PowerShell 7 compatible).
  This file contains ASCII-only text and UTF-8 BOM, so PowerShell 5.1 never misdecodes paths.
  Default mode is ALWAYS a DRY RUN (no files or directories written) unless -Run is given without -WhatIf.

  Real copy requires BOTH:
    -TargetDrive <DriveLetter:>   AND   -Run

  For testing only, -AllowDirectoryTarget permits targets strictly inside the current user's %TEMP% folder.

  Examples (run in PowerShell yourself - review every drive letter first):
    # 1) Dry run (no writes at all):
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -WhatIf

    # 2) Copy EFI + Recovery BaseSystem to FAT32 USB stick E:
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -Run

    # 3) Also copy InstallAssistant.pkg to exFAT USB stick F: labelled NMINSTALL:
    powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -ExfatTargetDrive F: -PkgSource D:\Download\InstallAssistant.pkg -Run
#>
[CmdletBinding()]
param(
    [string]$EfiSource = '',
    [string]$TargetDrive = '',
    [string]$Sha256Manifest = '',
    [switch]$WithRecovery,
    [string]$RecoverySource = '',
    [string]$PkgSource = '',
    [string]$ExfatTargetDrive = '',
    [switch]$Force,
    [switch]$WhatIf,
    [switch]$Run,
    [switch]$AllowDirectoryTarget,
    [switch]$SkipUsbBusCheck
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$ExpectedPkgSize = [int64]18389700804
$ExpectedBaseSystemDmgSize = [int64]960530321
$ExpectedBaseSystemChunklistSize = [int64]3604

# Resolve defaults inside body (NOT in param()) so WinPS 5.1 '-File' invocation always has $PSScriptRoot set.
$ScriptBaseDir = Split-Path -Parent $PSScriptRoot
if (-not $EfiSource) {
    $EfiSource = Join-Path $ScriptBaseDir 'EFI-Install\EFI'
}
if (-not $Sha256Manifest) {
    $Sha256Manifest = Join-Path $ScriptBaseDir 'EFI-Install\SHA256SUMS.txt'
}
if (-not $RecoverySource) {
    $RecoverySource = Join-Path $ScriptBaseDir 'macOS-Tahoe-26.7.5-Recovery'
}

# Single source of truth for dry-run: -Run without -WhatIf is the ONLY way to write anything.
$Script:DryRun = ($WhatIf -or -not $Run)

function Write-Step([string]$Msg) {
    Write-Host "[Copy-InstallEFI] $Msg"
}

function Resolve-TargetRoot {
    param(
        [Parameter(Mandatory=$true)][string]$Spec,
        [ValidateSet('EFI', 'ExFAT')][string]$Kind
    )
    $trimmed = $Spec.Trim()
    if ($trimmed -match '^[A-Za-z]$' -or $trimmed -match '^[A-Za-z]:\\?$') {
        $letter = $trimmed.Substring(0, 1).ToUpperInvariant()
        if ($letter -eq 'C' -or $letter -eq 'D') {
            throw "REFUSED: drive ${letter}: is a protected system/data drive. Never use C: or D:."
        }
        $root = "${letter}:\"
        $vol = Get-Volume -DriveLetter $letter -ErrorAction SilentlyContinue
        if ($null -eq $vol) {
            throw "Cannot read volume info for ${letter}: (drive not mounted or no access)."
        }
        $fs = [string]$vol.FileSystem
        if (-not $fs) { $fs = [string]$vol.FileSystemType }
        if ($Kind -eq 'EFI' -and $fs.ToUpperInvariant() -ne 'FAT32') {
            throw "REFUSED: ${letter}: filesystem is '$fs', expected FAT32. Format the USB FAT32 yourself in Windows Explorer first."
        }
        if ($Kind -eq 'ExFAT' -and $fs.ToUpperInvariant() -ne 'EXFAT') {
            throw "REFUSED: ${letter}: filesystem is '$fs', expected exFAT (FAT32 cannot hold the 18.39 GB InstallAssistant.pkg)."
        }
        if (-not $SkipUsbBusCheck) {
            try {
                $part = Get-Partition -DriveLetter $letter -ErrorAction Stop | Select-Object -First 1
            } catch {
                throw "Could not query partition for ${letter}: to verify USB bus type ($($_.Exception.Message)). Re-run PowerShell as Administrator, or pass -SkipUsbBusCheck after confirming it is a USB stick."
            }
            if ($null -eq $part) {
                throw "Cannot determine partition for drive ${letter}: to verify USB bus type. Re-run as Administrator, or pass -SkipUsbBusCheck after confirming it is a USB stick."
            }
            try {
                $disk = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
            } catch {
                throw "Could not query disk for ${letter}: ($($_.Exception.Message)). Re-run PowerShell as Administrator, or pass -SkipUsbBusCheck after confirming it is a USB stick."
            }
            if ([string]$disk.BusType -ne 'USB') {
                throw "REFUSED: ${letter}: is on a non-USB disk (BusType=$($disk.BusType), DiskNumber=$($disk.DiskNumber)). Use a USB flash drive, never an internal disk."
            }
        }
        $free = [int64]$vol.SizeRemaining
        return @{ Root = $root; FreeBytes = $free; Mode = 'Drive'; Letter = $letter }
    }

    # Directory branch is ONLY for tests / staging inside %TEMP%.
    $full = [System.IO.Path]::GetFullPath($trimmed)
    if ($full -match '^[A-Za-z]:\\$') {
        throw "REFUSED: '$full' is a drive root; pass -TargetDrive 'E:' form for real drives (C:/D: are always blocked)."
    }
    if (-not $AllowDirectoryTarget) {
        throw "REFUSED: '$full' is a directory path, not a drive letter. -AllowDirectoryTarget is only for temp tests inside %TEMP%."
    }
    $tempFull = [System.IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') + '\'
    $fullWithSep = $full.TrimEnd('\') + '\'
    if (-not $fullWithSep.StartsWith($tempFull, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "REFUSED: -AllowDirectoryTarget only allows folders inside %TEMP% ($tempFull) for safe testing. For real U drives use a drive letter like -TargetDrive E:."
    }

    # Never create directories in dry-run mode.
    if (-not $Script:DryRun -and -not (Test-Path -LiteralPath $full -PathType Container)) {
        New-Item -ItemType Directory -Path $full -Force | Out-Null
    }
    return @{ Root = $fullWithSep; FreeBytes = [int64]::MaxValue; Mode = 'Directory'; Letter = '' }
}

function Assert-SafeEfiDestination {
    param([Parameter(Mandatory=$true)][hashtable]$TargetInfo, [Parameter(Mandatory=$true)][string]$EfiSrcFull)
    $root = $TargetInfo.Root
    $dstEfi = Join-Path $root 'EFI'
    $efiMicrosoft = Join-Path $dstEfi 'Microsoft'
    $nestedEfi = Join-Path $dstEfi 'EFI'
    if (Test-Path -LiteralPath $efiMicrosoft) {
        throw "REFUSED: '$efiMicrosoft' exists - this looks like an internal Windows ESP (Windows Boot Manager). Refusing to touch it."
    }
    if (Test-Path -LiteralPath $nestedEfi) {
        throw "REFUSED: '$nestedEfi' exists (nested EFI\EFI layout). Clean the USB yourself or choose an empty FAT32 volume."
    }
    if ($TargetInfo.Mode -eq 'Directory') {
        $rootFull = [System.IO.Path]::GetFullPath($root).TrimEnd('\') + '\'
        $srcFull = [System.IO.Path]::GetFullPath($EfiSrcFull).TrimEnd('\') + '\'
        if ($rootFull.StartsWith($srcFull, [System.StringComparison]::OrdinalIgnoreCase) -or
            $srcFull.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "REFUSED: destination '$rootFull' overlaps source '$srcFull'."
        }
    }
}

function Read-AndValidateManifest {
    param([string]$ManifestPath)
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw "SHA256 manifest not found: $ManifestPath (refusing to copy unverified EFI files)."
    }
    $lines = Get-Content -LiteralPath $ManifestPath -Encoding ASCII
    $efiCount = 0
    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line -notmatch '^([0-9a-fA-F]{64})\s{2}(.+)$') {
            throw "Malformed line in SHA256SUMS.txt: $line"
        }
        $rel = $Matches[2].Replace('/', '\')
        if ($rel -eq 'SHA256SUMS.txt') { continue }
        if ($rel.StartsWith('EFI\')) { $efiCount++ }
    }
    if ($efiCount -le 0) {
        throw "SHA256 manifest '$ManifestPath' contains 0 EFI entries - refusing to continue."
    }
    return $efiCount
}

function Invoke-CopyItemChecked {
    param([string]$Source, [string]$Destination, [switch]$IsDirectory)
    if ($Script:DryRun) {
        Write-Step "[DRY-RUN] Would copy '$Source' -> '$Destination'"
        return
    }
    if ($IsDirectory) {
        if (-not (Test-Path -LiteralPath $Destination)) {
            New-Item -ItemType Directory -Path $Destination -Force | Out-Null
        }
        Get-ChildItem -LiteralPath $Source -Force | Copy-Item -Destination $Destination -Recurse -Force
    } else {
        $parent = Split-Path -Parent $Destination
        if (-not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        Copy-Item -LiteralPath $Source -Destination $Destination -Force
    }
}

function Test-Sha256ManifestOnTarget {
    param([string]$ManifestPath, [string]$TargetRoot)
    $lines = Get-Content -LiteralPath $ManifestPath -Encoding ASCII
    $checked = 0
    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line -notmatch '^([0-9a-fA-F]{64})\s{2}(.+)$') {
            throw "Malformed line in SHA256SUMS.txt: $line"
        }
        $expected = $Matches[1].ToLowerInvariant()
        $rel = $Matches[2].Replace('/', '\')
        if ($rel -eq 'SHA256SUMS.txt') { continue }
        if (-not $rel.StartsWith('EFI\')) { continue }
        $destFile = Join-Path $TargetRoot $rel
        if (-not (Test-Path -LiteralPath $destFile -PathType Leaf)) {
            throw "Copied file missing on target: $destFile"
        }
        $actual = (Get-FileHash -LiteralPath $destFile -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actual -ne $expected) {
            throw "SHA-256 mismatch after copy: $destFile (got $actual, expected $expected)"
        }
        $checked++
    }
    if ($checked -eq 0) {
        throw "SHA256 manifest contained 0 EFI entries to verify on target!"
    }
    Write-Step "Manifest verification OK: $checked EFI files match SHA256SUMS.txt on target."
}

function Invoke-Main {
    if ($WhatIf -and $Run) {
        Write-Warning "Both -WhatIf and -Run were given; -WhatIf (dry run) wins and nothing will be written."
    }
    $dryRun = $Script:DryRun

    $efiSrcFull = (Resolve-Path -LiteralPath $EfiSource -ErrorAction Stop).ProviderPath
    if (-not (Test-Path -LiteralPath (Join-Path $efiSrcFull 'BOOT\BOOTx64.efi') -PathType Leaf) -or
        -not (Test-Path -LiteralPath (Join-Path $efiSrcFull 'OC\config.plist') -PathType Leaf)) {
        throw "EfiSource '$efiSrcFull' does not look like an EFI folder (missing BOOT\BOOTx64.efi or OC\config.plist)."
    }

    # Validate SHA256 manifest BEFORE writing a single file to target
    $null = Read-AndValidateManifest -ManifestPath $Sha256Manifest

    if (-not $TargetDrive) {
        throw "Missing -TargetDrive (e.g. -TargetDrive E:). Refusing to guess a drive."
    }
    $targetInfo = Resolve-TargetRoot -Spec $TargetDrive -Kind 'EFI'
    Assert-SafeEfiDestination -TargetInfo $targetInfo -EfiSrcFull $efiSrcFull

    $needBytes = [int64]0
    Get-ChildItem -LiteralPath $efiSrcFull -Recurse -File | ForEach-Object { $needBytes += $_.Length }

    if ($WithRecovery) {
        $bsDmg = Join-Path $RecoverySource 'BaseSystem.dmg'
        $bsCl = Join-Path $RecoverySource 'BaseSystem.chunklist'
        if (-not (Test-Path -LiteralPath $bsDmg -PathType Leaf) -or -not (Test-Path -LiteralPath $bsCl -PathType Leaf)) {
            throw "Recovery files missing in '$RecoverySource' (need BaseSystem.dmg and BaseSystem.chunklist)."
        }
        $szDmg = (Get-Item -LiteralPath $bsDmg).Length
        $szCl = (Get-Item -LiteralPath $bsCl).Length
        if ($szDmg -ne $ExpectedBaseSystemDmgSize -or $szCl -ne $ExpectedBaseSystemChunklistSize) {
            throw "Recovery file sizes wrong: BaseSystem.dmg=$szDmg (expected $ExpectedBaseSystemDmgSize), chunklist=$szCl (expected $ExpectedBaseSystemChunklistSize)."
        }
        $needBytes += ($szDmg + $szCl)
    }

    $pkgTargetInfo = $null
    $pkgSrcFull = ''
    if ($PkgSource) {
        $pkgSrcFull = (Resolve-Path -LiteralPath $PkgSource -ErrorAction Stop).ProviderPath
        $pkgLen = (Get-Item -LiteralPath $pkgSrcFull).Length
        if ($pkgLen -ne $ExpectedPkgSize) {
            throw "PkgSource size is $pkgLen bytes, expected exactly $ExpectedPkgSize bytes. Re-download/resume the pkg before copying to USB."
        }
        if ($ExfatTargetDrive) {
            $pkgTargetInfo = Resolve-TargetRoot -Spec $ExfatTargetDrive -Kind 'ExFAT'
        } elseif ($AllowDirectoryTarget) {
            $pkgTargetInfo = Resolve-TargetRoot -Spec $TargetDrive -Kind 'ExFAT'
        } else {
            throw "Refusing to copy 18.39 GB pkg to FAT32 EFI volume. Pass -ExfatTargetDrive <exFAT drive:> (the exFAT volume letter can be a second partition on the same physical USB stick)."
        }
    } elseif ($ExfatTargetDrive) {
        $pkgTargetInfo = Resolve-TargetRoot -Spec $ExfatTargetDrive -Kind 'ExFAT'
    }

    Write-Step ("Mode: " + $(if ($dryRun) { 'DRY-RUN (no writes)' } else { 'REAL COPY (-Run given)' }))
    Write-Step "EFI source : $efiSrcFull"
    Write-Step "EFI target : $($targetInfo.Root) (Free: $($targetInfo.FreeBytes) bytes)"

    if ($targetInfo.FreeBytes -lt ($needBytes + 64MB)) {
        throw "Not enough free space on EFI target $($targetInfo.Root) (need ~$needBytes bytes + margin, free $($targetInfo.FreeBytes))."
    }

    # 1. Copy EFI
    Invoke-CopyItemChecked -Source $efiSrcFull -Destination (Join-Path $targetInfo.Root 'EFI') -IsDirectory
    if (-not $dryRun) {
        Test-Sha256ManifestOnTarget -ManifestPath $Sha256Manifest -TargetRoot $targetInfo.Root
    }

    # 2. Recovery BaseSystem into com.apple.recovery.boot (FAT32 target)
    if ($WithRecovery) {
        $recDestDir = Join-Path $targetInfo.Root 'com.apple.recovery.boot'
        Invoke-CopyItemChecked -Source (Join-Path $RecoverySource 'BaseSystem.dmg') -Destination (Join-Path $recDestDir 'BaseSystem.dmg')
        Invoke-CopyItemChecked -Source (Join-Path $RecoverySource 'BaseSystem.chunklist') -Destination (Join-Path $recDestDir 'BaseSystem.chunklist')
        if (-not $dryRun) {
            $ok1 = (Get-Item -LiteralPath (Join-Path $recDestDir 'BaseSystem.dmg')).Length -eq $ExpectedBaseSystemDmgSize
            $ok2 = (Get-Item -LiteralPath (Join-Path $recDestDir 'BaseSystem.chunklist')).Length -eq $ExpectedBaseSystemChunklistSize
            if (-not ($ok1 -and $ok2)) {
                throw "BaseSystem copy verification failed (size mismatch on target)."
            }
            $hSrc = (Get-FileHash -LiteralPath (Join-Path $RecoverySource 'BaseSystem.dmg') -Algorithm SHA256).Hash
            $hDst = (Get-FileHash -LiteralPath (Join-Path $recDestDir 'BaseSystem.dmg') -Algorithm SHA256).Hash
            if ($hSrc -ne $hDst) { throw "BaseSystem.dmg SHA-256 mismatch after copy." }
            Write-Step "Recovery BaseSystem.dmg + chunklist copied and SHA-256 verified at $recDestDir"
        }
    }

    # 3. InstallAssistant.pkg -> exFAT target via .part -> rename -> SHA-256 read-back
    if ($PkgSource) {
        $exRoot = $pkgTargetInfo.Root
        $finalPath = Join-Path $exRoot 'InstallAssistant.pkg'
        $partPath = Join-Path $exRoot 'InstallAssistant.pkg.part'
        if ($pkgTargetInfo.FreeBytes -lt ($ExpectedPkgSize + 64MB)) {
            throw "Not enough free space on exFAT target $exRoot for InstallAssistant.pkg ($ExpectedPkgSize bytes; free $($pkgTargetInfo.FreeBytes))."
        }
        if (-not $dryRun -and (Test-Path -LiteralPath $finalPath) -and -not $Force) {
            throw "InstallAssistant.pkg already exists at '$finalPath' (use -Force to replace it). Refusing to overwrite."
        }
        if ($dryRun) {
            Write-Step "[DRY-RUN] Would copy '$pkgSrcFull' -> '$partPath', check size ($ExpectedPkgSize), rename to 'InstallAssistant.pkg', verify SHA-256"
        } else {
            Write-Step "Copying InstallAssistant.pkg to $partPath (18.39 GB - takes several minutes)..."
            if (Test-Path -LiteralPath $partPath) { Remove-Item -LiteralPath $partPath -Force }
            Copy-Item -LiteralPath $pkgSrcFull -Destination $partPath -Force
            $partLen = (Get-Item -LiteralPath $partPath).Length
            if ($partLen -ne $ExpectedPkgSize) {
                throw "Copied .part size is $partLen, expected $ExpectedPkgSize - aborting before rename."
            }
            if (Test-Path -LiteralPath $finalPath) { Remove-Item -LiteralPath $finalPath -Force }
            Rename-Item -LiteralPath $partPath -NewName 'InstallAssistant.pkg'
            Write-Step "Computing SHA-256 of source and target pkg to verify copy integrity..."
            $hSrc = (Get-FileHash -LiteralPath $pkgSrcFull -Algorithm SHA256).Hash
            $hDst = (Get-FileHash -LiteralPath $finalPath -Algorithm SHA256).Hash
            if ($hSrc -ne $hDst) {
                throw "SHA-256 mismatch on InstallAssistant.pkg after copy (source $hSrc, target $hDst). Re-copy."
            }
            Write-Step "InstallAssistant.pkg copied and SHA-256 verified at $finalPath"
        }
    }

    Write-Step ("Done (" + $(if ($dryRun) { 'dry run - 0 files written' } else { 'real copy completed and verified' }) + ").")
}

Invoke-Main
