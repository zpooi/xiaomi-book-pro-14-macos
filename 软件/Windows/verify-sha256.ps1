# verify-sha256.ps1 - check SHA-256 hashes of downloaded files (Windows PowerShell 5.1+)
#
# Single file (stage 1: the USB drive uses the route-1 EFI; -Expected must be the full 64 hex digits):
#   powershell -ExecutionPolicy Bypass -File verify-sha256.ps1 -File "K:\EFI\OC\config.plist" -Expected cce642459faa8f47c948cc9bd78fa7834e81fc16bd59274134ac33196c0396b1
#   (after the stage-3 EFI swap, K:\EFI\OC\config.plist must be 88adb1b2debddb4069e967f4ad3f220c9d1cb0ac2bedb5591445fa8d8d132f94)
#
# Whole manifest (same format as sha256sum, lines: "<64-hex> *<relative path>" or "<64-hex>  <relative path>"):
#   powershell -ExecutionPolicy Bypass -File verify-sha256.ps1 -Manifest "D:\Desktop\黑苹果\EFI-NullMoth-SHA256.txt" -BaseDir "D:\Desktop\黑苹果"
#   powershell -ExecutionPolicy Bypass -File verify-sha256.ps1 -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "D:\Desktop\黑苹果\软件"

param(
    [string]$File,
    [string]$Expected,
    [string]$Manifest,
    [string]$BaseDir = "."
)

function Get-Sha256([string]$p) {
    (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
}

if ($File) {
    if (-not $Expected) {
        Write-Host "Missing -Expected <sha256>"
        exit 2
    }
    if (-not (Test-Path -LiteralPath $File)) {
        Write-Host "MISSING: $File"
        exit 2
    }
    $h = Get-Sha256 $File
    $e = $Expected.Trim().ToLower()
    if ($h -eq $e) {
        Write-Host "OK       $h  $File"
        exit 0
    } else {
        Write-Host "MISMATCH $File"
        Write-Host "  file: $h"
        Write-Host "  want: $e"
        exit 1
    }
}

if ($Manifest) {
    if (-not (Test-Path -LiteralPath $Manifest)) {
        Write-Host "MISSING manifest: $Manifest"
        exit 2
    }
    $ok = 0; $bad = 0; $miss = 0
    foreach ($line in Get-Content -LiteralPath $Manifest -Encoding UTF8) {
        if ($line -match '^\s*$') { continue }
        if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
            $exp = $Matches[1].ToLower()
            $rel = $Matches[2].Trim()
            $p = Join-Path $BaseDir $rel
            if (-not (Test-Path -LiteralPath $p)) {
                Write-Host "MISSING  $rel"
                $miss++
                continue
            }
            $h = Get-Sha256 $p
            if ($h -eq $exp) {
                Write-Host "OK       $rel"
                $ok++
            } else {
                Write-Host "MISMATCH $rel"
                Write-Host "  file: $h"
                Write-Host "  want: $exp"
                $bad++
            }
        } else {
            Write-Host "SKIP bad line: $line"
        }
    }
    Write-Host ""
    Write-Host "Summary: OK=$ok MISMATCH=$bad MISSING=$miss"
    if ($bad -or $miss) { exit 1 } else { exit 0 }
}

Write-Host "Usage:"
Write-Host "  verify-sha256.ps1 -File <path> -Expected <sha256>"
Write-Host "  verify-sha256.ps1 -Manifest <SHA256SUMS.txt> [-BaseDir <dir>]"
exit 2
