Set-StrictMode -Version 2.0

function Test-ServicingAndDiskGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode,
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    $driveName = $OsInfo.SystemDrive.TrimEnd(':')
    $freeBytes = $null
    try {
        $drv = Get-PSDrive -Name $driveName -ErrorAction Stop
        $freeBytes = $drv.Free
    } catch {
        $di = New-Object System.IO.DriveInfo($OsInfo.SystemDrive)
        $freeBytes = $di.AvailableFreeSpace
    }
    $freeGB = [math]::Round($freeBytes / 1GB, 2)

    if ($freeGB -lt 5) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Low free space on ' + $OsInfo.SystemDrive + ' (' + $freeGB + ' GB free; minimum 5 GB required).')
        Write-Host '          REMEDIATION : Free at least 5 GB on the OS volume before continuing.' -ForegroundColor Yellow
        return 5
    }

    $servicingProcs = @(Get-Process -Name 'TiWorker', 'TrustedInstaller' -ErrorAction SilentlyContinue)
    if ($servicingProcs.Count -gt 0) {
        if ($Mode -eq 'PreSysprep') {
            Write-GateStatus -Level 'BLOCKED' -Message 'Windows Modules Installer (TiWorker / TrustedInstaller) is actively running.'
            Write-Host '          REMEDIATION : Wait 5-10 minutes for background servicing to finish, then re-run.' -ForegroundColor Yellow
            return 5
        } else {
            Write-GateStatus -Level 'WARN' -Message 'TiWorker / TrustedInstaller is actively running. Let servicing finish before Sysprep.'
        }
    }

    $rebootKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    )
    foreach ($rk in $rebootKeys) {
        if (Test-Path $rk) {
            if ($Mode -eq 'PreSysprep') {
                Write-GateStatus -Level 'BLOCKED' -Message ('Pending OS reboot detected (' + $rk + ').')
                Write-Host '          REMEDIATION : Reboot in Audit Mode (staying offline) to finalize updates/drivers, then re-run.' -ForegroundColor Yellow
                return 5
            } else {
                Write-GateStatus -Level 'WARN' -Message ('Pending OS reboot detected (' + $rk + '). Reboot in Audit Mode offline before Sysprep.')
            }
        }
    }

    $smProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction SilentlyContinue
    $pfro = Get-SafeProperty -InputObject $smProp -PropertyName 'PendingFileRenameOperations' -DefaultValue $null
    $pfroItems = if ($null -ne $pfro) { @($pfro | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }) } else { @() }
    if ($pfroItems.Count -gt 0) {
        if ($Mode -eq 'PreSysprep') {
            Write-GateStatus -Level 'WARN' -Message 'PendingFileRenameOperations entries exist (common after driver/MSI installs).'
            Write-Host '       RECOMMENDED: Reboot once in Audit Mode offline before Sysprep so staged files commit cleanly.' -ForegroundColor Gray
        } else {
            Write-GateStatus -Level 'INFO' -Message 'PendingFileRenameOperations entries present in registry.'
        }
    }

    Write-GateStatus -Level 'PASS' -Message ('Free disk space: ' + $freeGB + ' GB on ' + $OsInfo.SystemDrive + '; servicing/reboot checks complete.')
    return 0
}
