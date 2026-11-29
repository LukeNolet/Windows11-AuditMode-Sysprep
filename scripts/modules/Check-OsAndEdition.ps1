Set-StrictMode -Version 2.0

function Test-OsAndEditionGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode,
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    Write-Host ('      - Detected OS      : ' + $OsInfo.Caption + ' (' + $OsInfo.FeatureVersion + ', Build ' + $OsInfo.BuildNumber + ', ' + $OsInfo.Architecture + ')')
    Write-Host ('      - EditionID        : ' + $OsInfo.EditionID)

    # Verify Windows 10 (10240+) or Windows 11 (22000+)
    if ($OsInfo.BuildNumber -lt 10240) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Unsupported Windows build detected (Build ' + $OsInfo.BuildNumber + '). Requires Windows 10 (1507+) or Windows 11.')
        return 3
    }

    # Check in-place upgrade marker (Microsoft Learn: unsupported before Windows 10 version 1607 / Build 14393)
    $isUpgraded = (Test-Path 'HKLM:\SYSTEM\Setup\Upgrade')
    if ($isUpgraded) {
        if ($OsInfo.BuildNumber -lt 14393) {
            Write-GateStatus -Level 'BLOCKED' -Message ('Upgraded OS detected on Build ' + $OsInfo.BuildNumber + '. Sysprep /generalize is unsupported on upgraded installations earlier than Windows 10 version 1607 (Build 14393).')
            Write-Host '          ACTION REQUIRED  : Rebuild the reference image from clean installation media (ISO).' -ForegroundColor Yellow
            return 3
        } else {
            Write-GateStatus -Level 'WARN' -Message 'In-place OS upgrade marker detected (HKLM\SYSTEM\Setup\Upgrade).'
            Write-Host '       NOTE: Supported for reference image capture starting with Windows 10 1607, but clean ISO is recommended.' -ForegroundColor Gray
        }
    }

    # Windows Home/Core handling: Sysprep itself is supported, but Windows Autopilot and Store AutoDownload GPO are NOT.
    if ($OsInfo.EditionID -match 'Home|Core') {
        Write-GateStatus -Level 'WARN' -Message ('Windows Home/Core edition detected (' + $OsInfo.EditionID + ').')
        Write-Host '       IMPORTANT 1 : Windows Autopilot is NOT supported on Windows 10/11 Home editions.' -ForegroundColor Yellow
        Write-Host '       IMPORTANT 2 : WindowsStore AutoDownload=2 Group Policy is ignored on Home; keep device strictly offline.' -ForegroundColor Yellow
        $reply = Read-Host '       Continue non-Autopilot Home Sysprep workflow? [Y/N]'
        if ($reply -notmatch '^[Yy]$') {
            Write-GateStatus -Level 'BLOCKED' -Message 'Operator aborted on Windows Home/Core edition. Upgrade to Pro/Enterprise/Education for Autopilot.'
            return 3
        }
        Write-GateStatus -Level 'PASS' -Message ('Operator acknowledged Home/Core limitations (' + $OsInfo.EditionID + ').')
        return 0
    }

    if ($OsInfo.EditionID -match 'EnterpriseS') {
        Write-GateStatus -Level 'PASS' -Message ('Edition (' + $OsInfo.EditionID + ' / LTSC) verified for Windows 10/11 Sysprep and Autopilot.')
        return 0
    }

    Write-GateStatus -Level 'PASS' -Message ('Edition (' + $OsInfo.EditionID + ') verified for Windows 10/11 Sysprep and Autopilot.')
    return 0
}
