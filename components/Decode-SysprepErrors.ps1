# ============================================================================
# Component : Decode-SysprepErrors
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Panther setuperr.log HRESULT decoder & Mode [2] pre-generalize cleanup
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmSysprepPantherLogPaths {
    $winDir = $env:SystemRoot
    if ([string]::IsNullOrWhiteSpace($winDir)) { $winDir = 'C:\Windows' }
    # Normalize Sysnative -> System32 for 64-bit PowerShell processes
    $sysprepPanther = (Join-Path $winDir 'System32\Sysprep\Panther\setuperr.log') -replace '(?i)\\Sysnative\\', '\System32\'
    return @(
        $sysprepPanther,
        (Join-Path $winDir 'Panther\setuperr.log'),
        (Join-Path $winDir 'Panther\UnattendGC\setuperr.log')
    )
}

function Test-AmSysprepSealedImageState {
    # True when ImageState shows that Sysprep finished and the next start goes to OOBE:
    # IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE (/oobe) or IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE
    # (/generalize /oobe). Microsoft Learn, "Windows Setup States".
    param(
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$ImageState = ''
    )
    return ($ImageState -match '^IMAGE_STATE_(SPECIALIZE|GENERALIZE)_RESEAL_TO_OOBE$')
}

function Test-AmNewSysprepErrorLog {
    param(
        [Parameter(Mandatory = $true)]
        [datetime]$SinceTime
    )
    foreach ($logPath in (Get-AmSysprepPantherLogPaths)) {
        if (Test-Path -LiteralPath $logPath) {
            try {
                $fi = Get-Item -LiteralPath $logPath -ErrorAction Stop
                if ($fi.Length -gt 0 -and $fi.LastWriteTime -ge $SinceTime.AddSeconds(-2)) {
                    return $true
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmNewSysprepErrorLog: ' + $_.Exception.Message) } }
        }
    }
    return $false
}

function Get-AmSysprepErrorDiagnosis {
    $foundPath = ''
    $lines = @()
    $candidates = @()
    foreach ($logPath in (Get-AmSysprepPantherLogPaths)) {
        if (Test-Path -LiteralPath $logPath) {
            try {
                $fi = Get-Item -LiteralPath $logPath -ErrorAction Stop
                if ($fi.Length -gt 0) {
                    $candidates += $fi
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmSysprepErrorDiagnosis: ' + $_.Exception.Message) } }
        }
    }

    if ($candidates.Count -gt 0) {
        $newest = @($candidates | Sort-Object -Property LastWriteTime -Descending)[0]
        try {
            $foundPath = $newest.FullName
            $lines = @(Get-Content -LiteralPath $newest.FullName -Tail 25 -ErrorAction Stop)
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmSysprepErrorDiagnosis: ' + $_.Exception.Message) } }
    }

    if ([string]::IsNullOrWhiteSpace($foundPath) -or $lines.Count -eq 0) {
        return 'No non-empty Panther setuperr.log found. Inspect %SystemRoot%\System32\Sysprep\Panther\setupact.log.'
    }

    $joined = ($lines -join "`n")
    $notes = @('Log: ' + $foundPath)

    if ($joined -match '0x80073cf2|0x3cf2|not provisioned for all users') {
        $notes += '0x80073cf2 (KB2769827): Per-user Store AppX mismatch. Remove reported PackageFullName or use Mode [1] (/oobe /shutdown) for single-PC Autopilot.'
    }
    if ($joined -match '0x80310039|BdeSysprep|BitLocker') {
        $notes += '0x80310039: BitLocker / Device Encryption active. Run manage-bde -off %SystemDrive% and wait for 0.0% Fully Decrypted.'
    }
    if ($joined -match '0x80070005|Access is denied') {
        $notes += '0x80070005: Access denied (Tamper Protection, third-party antivirus or endpoint security, or non-interactive SYSTEM context).'
    }
    if ($joined -match '0x80070020|sharing violation|used by another process') {
        $notes += '0x80070020: File sharing violation (active Windows Update / TiWorker / AV scanner). Reboot offline in Audit Mode and retry.'
    }
    if ($joined -match '0xc004d307|rearm') {
        $notes += '0xC004D307: Activation rearm / generalize limit exceeded (1,001 times on Windows 10/11). Rebuild from clean ISO.'
    }
    if ($joined -match '0x80070002|Validate_Upgrade|Sysprep_Generalize_Validate') {
        $notes += '0x80070002: Missing component or unsupported upgraded OS (< Windows 10 1607). Inspect setupact.log.'
    }
    if ($notes.Count -eq 1) {
        $lastLine = [string]$lines[$lines.Count - 1]
        $notes += ('Last error line: ' + $lastLine)
    }

    return ($notes -join ' | ')
}

function Test-AmIsProtectedCleanupPath {
    # True when $Path is one of the protected files, or a folder that contains one,
    # so pre-generalize cleanup never deletes this run's own log, transcript,
    # replay file or launcher flag (wherever the log fallback placed them).
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$ProtectedPaths = @()
    )
    try {
        $full = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
    } catch {
        return $false
    }
    foreach ($pp in $ProtectedPaths) {
        if ([string]::IsNullOrWhiteSpace($pp)) { continue }
        try {
            $ppFull = [System.IO.Path]::GetFullPath($pp).TrimEnd('\')
        } catch {
            continue
        }
        if ($ppFull.Equals($full, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
        if ($ppFull.StartsWith(($full + '\'), [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Invoke-AmPreGeneralizeCleanup {
    param(
        [Parameter(Mandatory = $false)]
        [string]$ScriptDir = '',
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$ProtectedPaths = @()
    )

    # 1. Clean PS 7 WinPSCompatSession temp proxies
    Clear-AmPs7AppxProxyTemp

    # 2. Stop Windows Update / Store install services before clearing Download cache
    foreach ($svcName in @('wuauserv', 'bits', 'InstallService', 'UsoSvc', 'WaaSMedicSvc')) {
        try {
            $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
            if ($null -ne $svc -and $svc.Status -eq 'Running') {
                Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
    }

    $winDir = $env:SystemRoot
    if ([string]::IsNullOrWhiteSpace($winDir)) { $winDir = 'C:\Windows' }

    # 3. Clear SoftwareDistribution\Download, %SystemRoot%\Temp, and old Sysprep Panther logs
    $cleanDirs = @(
        (Join-Path $winDir 'SoftwareDistribution\Download'),
        (Join-Path $winDir 'Temp'),
        (Join-Path $winDir 'System32\Sysprep\Panther')
    )
    foreach ($dir in $cleanDirs) {
        if (Test-Path -LiteralPath $dir) {
            $items = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)
            foreach ($it in $items) {
                if (Test-AmIsProtectedCleanupPath -Path $it.FullName -ProtectedPaths $ProtectedPaths) { continue }
                try { Remove-Item -LiteralPath $it.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
            }
        }
    }

    # 4. Guarded %TEMP% cleanup (canonical path boundary check so we never self-delete if launched from %TEMP% or delete active logs)
    if (-not [string]::IsNullOrWhiteSpace($env:TEMP) -and (Test-Path -LiteralPath $env:TEMP)) {
        try {
            $tempFull   = [System.IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
            $scriptFull = if (-not [string]::IsNullOrWhiteSpace($ScriptDir)) { [System.IO.Path]::GetFullPath($ScriptDir).TrimEnd('\') } else { '' }
            $isInsideTemp = (-not [string]::IsNullOrWhiteSpace($scriptFull)) -and (
                $scriptFull.Equals($tempFull, [System.StringComparison]::OrdinalIgnoreCase) -or
                $scriptFull.StartsWith(($tempFull + '\'), [System.StringComparison]::OrdinalIgnoreCase)
            )
            if (-not $isInsideTemp) {
                $tItems = @(Get-ChildItem -LiteralPath $tempFull -Force -ErrorAction SilentlyContinue)
                foreach ($ti in $tItems) {
                    if ($ti.Name -match '^tk_(paused|replay)_' -or $ti.Name -ieq 'Windows-AuditSysprep-Logs') { continue }
                    if (Test-AmIsProtectedCleanupPath -Path $ti.FullName -ProtectedPaths $ProtectedPaths) { continue }
                    try { Remove-Item -LiteralPath $ti.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
                }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
    }
}
