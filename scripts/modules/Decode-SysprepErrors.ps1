param(
    [Parameter(Mandatory = $false)]
    [string]$SysprepDir = ''
)

Set-StrictMode -Version 2.0

# 64-bit powershell.exe cannot resolve %WINDIR%\Sysnative (Microsoft Learn: File System Redirector).
$normalizedSysprepDir = $SysprepDir -replace '\\Sysnative(\\|$)', '\System32$1'
if ([string]::IsNullOrWhiteSpace($normalizedSysprepDir) -or -not (Test-Path $normalizedSysprepDir)) {
    $normalizedSysprepDir = Join-Path $env:WINDIR 'System32\Sysprep'
}

$candidateLogs = @(
    (Join-Path $normalizedSysprepDir 'Panther\setuperr.log'),
    (Join-Path $env:WINDIR 'Panther\setuperr.log'),
    (Join-Path $env:WINDIR 'Panther\UnattendGC\setuperr.log')
)

$errLog = $null
foreach ($candidate in $candidateLogs) {
    if (Test-Path $candidate) {
        $errLog = $candidate
        break
    }
}

if ($null -eq $errLog) {
    Write-Host ('  setuperr.log was not found in ' + ($candidateLogs -join ', ') + '.') -ForegroundColor Yellow
    exit 0
}

$lines = @(Get-Content -Path $errLog -Tail 20 -ErrorAction SilentlyContinue)
$raw = $lines -join "`n"

Write-Host ('--- Recent setuperr.log Entries (' + $errLog + ') ---') -ForegroundColor Yellow
foreach ($line in $lines) {
    Write-Host ('  ' + $line) -ForegroundColor Gray
}
Write-Host ''
Write-Host '--- Automated HRESULT Error Diagnosis ---' -ForegroundColor Cyan

$matchedAny = $false

if ($raw -match '0x80073cf2|0x3cf2|not provisioned for all users') {
    $matchedAny = $true
    Write-Host '  [0x80073cf2 - AppX Package Provisioning Mismatch (KB2769827)]' -ForegroundColor Red
    Write-Host '  A Store or sideloaded app was installed/updated for a user without being provisioned.' -ForegroundColor White
    Write-Host '  FIX: Identify the PackageFullName in setuperr.log above and run:' -ForegroundColor Yellow
    Write-Host '       Remove-AppxPackage -AllUsers -Package "<PackageFullName>"  (Win 10 1809+ / Win 11)' -ForegroundColor Cyan
    Write-Host '       Remove-AppxPackage -Package "<PackageFullName>"            (Win 10 1507-1803)' -ForegroundColor Cyan
}

if ($raw -match '0x80310039|BdeSysprep') {
    $matchedAny = $true
    Write-Host '  [0x80310039 - BitLocker / Automatic Device Encryption Active]' -ForegroundColor Red
    Write-Host '  BdeSysprep.dll detected BitLocker or Automatic Device Encryption on a fixed volume.' -ForegroundColor White
    Write-Host ('  FIX: Run manage-bde -off ' + $env:SystemDrive + ' and wait for 0.0% Fully Decrypted before Sysprep.') -ForegroundColor Yellow
}

if ($raw -match '0x80070005') {
    $matchedAny = $true
    Write-Host '  [0x80070005 - Access Denied]' -ForegroundColor Red
    Write-Host '  Endpoint tamper protection, ACL lock, or non-interactive execution blocked Sysprep.' -ForegroundColor White
    Write-Host '  FIX: Remove third-party AV/EDR agents and run interactively as local Administrator.' -ForegroundColor Yellow
}

if ($raw -match '0x80070020') {
    $matchedAny = $true
    Write-Host '  [0x80070020 - File In Use / Sharing Violation]' -ForegroundColor Red
    Write-Host '  Another process (Windows Update, TiWorker, Explorer, or scanner) held a file lock.' -ForegroundColor White
    Write-Host '  FIX: Reboot into Audit Mode offline and run Run-Sysprep.cmd immediately at login.' -ForegroundColor Yellow
}

if ($raw -match 'Rearm|0xc004d307') {
    $matchedAny = $true
    Write-Host '  [0xC004D307 - Activation Rearm / Generalize Limit]' -ForegroundColor Red
    Write-Host '  The image exceeded its allowed generalization/rearm limit (1,001 times on Win 10/11).' -ForegroundColor White
    Write-Host '  FIX: Rebuild the reference image from a clean Windows 10/11 ISO.' -ForegroundColor Yellow
}

if ($raw -match '0x80070002|Validate_Upgrade') {
    $matchedAny = $true
    Write-Host '  [0x80070002 - Missing Component or Unsupported Upgraded OS]' -ForegroundColor Red
    Write-Host '  Sysprep validation failed due to a missing component or unsupported upgrade path (< Win 10 1607).' -ForegroundColor White
    Write-Host '  FIX: Inspect setupact.log before the error timestamp and rebuild from clean installation media.' -ForegroundColor Yellow
}

if (-not $matchedAny) {
    Write-Host ('  Review the setuperr.log lines above and ' + (Join-Path $normalizedSysprepDir 'Panther\setupact.log') + '.') -ForegroundColor Yellow
}

exit 0
