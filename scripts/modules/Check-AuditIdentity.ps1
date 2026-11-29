Set-StrictMode -Version 2.0

function Test-AuditAndIdentityGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode,
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    # 1. Block NT AUTHORITY\SYSTEM execution (breaks modern shell / XAML / AppX registration on Win 11 24H2/25H2/26H2)
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    if ($currentUser -match '^NT AUTHORITY\\SYSTEM$') {
        Write-GateStatus -Level 'BLOCKED' -Message 'Running as NT AUTHORITY\SYSTEM.'
        Write-Host '          EXPLANATION : Microsoft documentation prohibits running Sysprep under LocalSystem' -ForegroundColor Gray
        Write-Host '                        because modern shell, XAML, and AppX registration fail (especially Win 11 24H2-26H2).' -ForegroundColor Gray
        Write-Host '          REMEDIATION : Log into the interactive Audit Mode Administrator desktop and re-run.' -ForegroundColor Yellow
        return 1
    }

    # 2. Block Active Directory domain-joined devices (Tier 1: CIM, Tier 2: Registry fallback)
    $isDomainJoined = $false
    try {
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $isDomainJoined = [bool](Get-SafeProperty -InputObject $cs -PropertyName 'PartOfDomain' -DefaultValue $false)
    } catch {
        $gpHist = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\History' -ErrorAction SilentlyContinue
        $machDomain = [string](Get-SafeProperty -InputObject $gpHist -PropertyName 'MachineDomain' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($machDomain)) {
            $isDomainJoined = $true
        }
    }
    if ($isDomainJoined) {
        Write-GateStatus -Level 'BLOCKED' -Message 'Machine is joined to an Active Directory domain.'
        Write-Host '          REMEDIATION : Disjoin from Active Directory (Workgroup only) and reboot before Sysprep.' -ForegroundColor Yellow
        return 4
    }

    # 3. Block Microsoft Entra ID (Azure AD) joined devices (Tier 1: dsregcmd /status, Tier 2: CloudDomainJoin registry fallback)
    $entraChecked = $false
    try {
        $dsregExe = Join-Path $env:WINDIR 'System32\dsregcmd.exe'
        if (Test-Path $dsregExe) {
            $dsOut = (& $dsregExe /status 2>&1) | Out-String
            $entraChecked = $true
            if ($dsOut -match 'AzureAdJoined\s*:\s*YES') {
                Write-GateStatus -Level 'BLOCKED' -Message 'Device is joined to Microsoft Entra ID (AzureAdJoined : YES).'
                Write-Host '          EXPLANATION : Microsoft prohibits generalizing Entra ID-joined or MDM-enrolled devices' -ForegroundColor Gray
                Write-Host '                        because machine certificates and device IDs clone across endpoints.' -ForegroundColor Gray
                Write-Host '          REMEDIATION : Rebuild from clean ISO in a Workgroup; join Entra ID post-OOBE via Autopilot.' -ForegroundColor Yellow
                return 4
            }
            if ($dsOut -match 'WorkplaceJoined\s*:\s*YES') {
                Write-GateStatus -Level 'WARN' -Message 'WorkplaceJoined : YES detected in dsregcmd /status.'
                Write-Host '       ACTION: Disconnect work/school accounts before generalizing.' -ForegroundColor Gray
            }
        }
    } catch {
        $entraChecked = $false
    }

    if (-not $entraChecked) {
        $joinInfoPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo'
        if (Test-Path $joinInfoPath) {
            $joinKeys = @(Get-ChildItem -Path $joinInfoPath -ErrorAction SilentlyContinue)
            if ($joinKeys.Count -gt 0) {
                Write-GateStatus -Level 'BLOCKED' -Message 'Microsoft Entra ID join metadata detected in CloudDomainJoin\JoinInfo.'
                Write-Host '          REMEDIATION : Rebuild from clean ISO in a Workgroup; join Entra ID post-OOBE via Autopilot.' -ForegroundColor Yellow
                return 4
            }
        }
    }

    # 4. Verify Audit Mode (AuditBoot / ImageState)
    $auditProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status' -ErrorAction SilentlyContinue
    $auditBoot = Get-SafeProperty -InputObject $auditProp -PropertyName 'AuditBoot' -DefaultValue $null

    $imgProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -ErrorAction SilentlyContinue
    $imgState = [string](Get-SafeProperty -InputObject $imgProp -PropertyName 'ImageState' -DefaultValue '')

    if ($imgState -eq 'IMAGE_STATE_COMPLETE') {
        Write-GateStatus -Level 'BLOCKED' -Message 'ImageState is IMAGE_STATE_COMPLETE (OOBE was already completed).'
        Write-Host '          REMEDIATION : Re-enter Audit Mode (sysprep /audit) or redeploy from a clean base ISO.' -ForegroundColor Yellow
        return 4
    }

    if ($Mode -eq 'PreSysprep') {
        if ($auditBoot -ne 1 -and $imgState -notmatch 'AUDIT') {
            Write-GateStatus -Level 'BLOCKED' -Message ('System is NOT in Audit Mode (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
            Write-Host '          EXPLANATION : Generalizing outside Audit Mode captures active user profile state.' -ForegroundColor Gray
            Write-Host '          REMEDIATION : Reboot to OOBE and press Ctrl+Shift+F3 to enter Audit Mode.' -ForegroundColor Yellow
            return 4
        }
    } else {
        if ($auditBoot -ne 1 -and $imgState -notmatch 'AUDIT|UNDEPLOYABLE') {
            Write-GateStatus -Level 'WARN' -Message ('Unexpected setup state (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
        }
    }

    # 5. Verify SysprepStatus CleanupState and GeneralizationState
    $spStat = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -ErrorAction SilentlyContinue
    $cleanupState = Get-SafeProperty -InputObject $spStat -PropertyName 'CleanupState' -DefaultValue $null
    $genState = Get-SafeProperty -InputObject $spStat -PropertyName 'GeneralizationState' -DefaultValue $null

    if ($null -ne $cleanupState -and $cleanupState -ne 2) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Prior incomplete Sysprep detected (CleanupState=' + $cleanupState + ', expected 2).')
        Write-Host '          REMEDIATION : Do NOT re-run Sysprep on a broken state. Restore VM snapshot or clean ISO.' -ForegroundColor Yellow
        return 4
    }
    if ($null -ne $genState -and $genState -ne 7) {
        if ($Mode -eq 'PreSysprep') {
            Write-GateStatus -Level 'BLOCKED' -Message ('Incomplete Sysprep GeneralizationState detected (GeneralizationState=' + $genState + ', expected 7).')
            Write-Host '          REMEDIATION : Do NOT re-run Sysprep on a broken state. Restore VM snapshot or clean ISO.' -ForegroundColor Yellow
            return 4
        } else {
            Write-GateStatus -Level 'WARN' -Message ('Non-standard Sysprep GeneralizationState detected (GeneralizationState=' + $genState + ', normal=7).')
            Write-Host '       NOTE: Verify prior generalization logs in %WINDIR%\System32\Sysprep\Panther before proceeding.' -ForegroundColor Gray
        }
    }

    # 6. Warn on stray user folders under %SystemDrive%\Users
    $usersPath = Join-Path $OsInfo.SystemDrive 'Users'
    $standardFolders = @('Administrator', 'Default', 'Default User', 'Public', 'All Users')
    $stray = @(
        Get-ChildItem -Path $usersPath -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notin $standardFolders }
    )
    if ($stray.Count -gt 0) {
        $names = ($stray | ForEach-Object { $_.Name }) -join ', '
        Write-GateStatus -Level 'WARN' -Message ('Extra user profile folders detected in ' + $usersPath + ': ' + $names)
        Write-Host '       ACTION: Delete unused local accounts via sysdm.cpl -> User Profiles before Sysprep.' -ForegroundColor Gray
    }

    Write-GateStatus -Level 'PASS' -Message ('Interactive Admin, Workgroup, Audit Mode, and Sysprep health verified (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
    return 0
}
