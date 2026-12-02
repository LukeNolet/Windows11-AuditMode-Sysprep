# ============================================================================
# Component : Check-OsAndAuditState
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1,
#             Toolkit-PendingReboot.ps1 (Get-AmPendingRebootAndServicingState)
# Purpose   : Windows 10/11 OS, Audit Mode, AD/Entra/Intune MDM & Servicing checks
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmOsAndAuditState {
    $cvPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $caption = ''
    $buildStr = ''
    $arch = $env:PROCESSOR_ARCHITECTURE

    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop | Select-Object -First 1
        $caption  = [string](Get-ToolkitSafeProperty -InputObject $os -PropertyName 'Caption' -DefaultValue '')
        $buildStr = [string](Get-ToolkitSafeProperty -InputObject $os -PropertyName 'BuildNumber' -DefaultValue '')
        $osArch   = [string](Get-ToolkitSafeProperty -InputObject $os -PropertyName 'OSArchitecture' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($osArch)) { $arch = $osArch }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmOsAndAuditState: ' + $_.Exception.Message) } }

    if ([string]::IsNullOrWhiteSpace($caption)) {
        $caption = [string](Get-ToolkitRegValue -Path $cvPath -Name 'ProductName' -DefaultValue 'Windows')
    }
    if ([string]::IsNullOrWhiteSpace($buildStr)) {
        $buildStr = [string](Get-ToolkitRegValue -Path $cvPath -Name 'CurrentBuildNumber' -DefaultValue '')
    }
    $buildNum = 0
    if (-not [int]::TryParse($buildStr, [ref]$buildNum)) {
        try { $buildNum = [int][System.Environment]::OSVersion.Version.Build } catch { $buildNum = 0 }
    }

    $displayVersion = [string](Get-ToolkitRegValue -Path $cvPath -Name 'DisplayVersion' -DefaultValue '')
    if ([string]::IsNullOrWhiteSpace($displayVersion)) {
        $displayVersion = [string](Get-ToolkitRegValue -Path $cvPath -Name 'ReleaseId' -DefaultValue '')
    }
    if ([string]::IsNullOrWhiteSpace($displayVersion)) {
        $displayVersion = ('Build ' + $buildNum)
    }

    $editionId = [string](Get-ToolkitRegValue -Path $cvPath -Name 'EditionID' -DefaultValue 'Unknown')
    $osFamily  = if ($buildNum -ge 22000) { 'Windows 11' } elseif ($buildNum -ge 10240) { 'Windows 10' } else { 'Unsupported Windows' }

    # Domain join check with registry fallback
    $partOfDomain = $false
    try {
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop | Select-Object -First 1
        $partOfDomain = [bool](Get-ToolkitSafeProperty -InputObject $cs -PropertyName 'PartOfDomain' -DefaultValue $false)
    } catch {
        $gpDomain = [string](Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\History' -Name 'MachineDomain' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($gpDomain)) { $partOfDomain = $true }
    }

    $imageState   = [string](Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -Name 'ImageState' -DefaultValue 'UNKNOWN')
    $auditBootRaw = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\Setup\Status' -Name 'AuditBoot' -DefaultValue 0
    $auditBoot    = 0
    [void][int]::TryParse([string]$auditBootRaw, [ref]$auditBoot)

    $genRaw   = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -Name 'GeneralizationState' -DefaultValue -1
    $cleanRaw = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -Name 'CleanupState' -DefaultValue -1
    $genState = -1
    $cleanState = -1
    [void][int]::TryParse([string]$genRaw, [ref]$genState)
    [void][int]::TryParse([string]$cleanRaw, [ref]$cleanState)

    $isUpgradedOs = (Test-Path -LiteralPath 'HKLM:\SYSTEM\Setup\Upgrade')
    $isLocalSys   = Test-AmIsLocalSystemContext

    return [PSCustomObject]@{
        Caption             = $caption.Trim()
        OsFamily            = $osFamily
        DisplayVersion      = $displayVersion
        BuildNumber         = $buildNum
        EditionID           = $editionId
        Architecture        = $arch
        PartOfDomain        = $partOfDomain
        ImageState          = $imageState
        AuditBoot           = $auditBoot
        GeneralizationState = $genState
        CleanupState        = $cleanState
        IsUpgradedOs        = $isUpgradedOs
        IsLocalSystem       = $isLocalSys
    }
}

function Test-AmIsInAuditMode {
    param(
        [Parameter(Mandatory = $true)]
        $OsState
    )
    if ($OsState.ImageState -eq 'IMAGE_STATE_COMPLETE') { return $false }
    if ($OsState.AuditBoot -eq 1) { return $true }
    if ($OsState.ImageState -match 'AUDIT') { return $true }
    if ($OsState.ImageState -eq 'IMAGE_STATE_UNDEPLOYABLE' -and $OsState.AuditBoot -gt 0) { return $true }
    return $false
}

function Get-AmEntraAndMdmEnrollmentState {
    $azureAdJoined   = $false
    $domainJoined    = $false
    $workplaceJoined = $false
    $mdmEnrolled     = $false
    $mdmProviders    = @()

    $dsregExe = Join-Path ([Environment]::SystemDirectory) 'dsregcmd.exe'
    if (Test-Path -LiteralPath $dsregExe) {
        $oldEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $out = @(& $dsregExe /status 2>$null)
            foreach ($line in $out) {
                if ($line -match '^\s*AzureAdJoined\s*:\s*YES\b')   { $azureAdJoined = $true }
                if ($line -match '^\s*DomainJoined\s*:\s*YES\b')    { $domainJoined = $true }
                if ($line -match '^\s*WorkplaceJoined\s*:\s*YES\b') { $workplaceJoined = $true }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmEntraAndMdmEnrollmentState: ' + $_.Exception.Message) } } finally {
            $ErrorActionPreference = $oldEap
        }
    } else {
        # Compatibility fallback for Windows 10 1507 / 1511 where dsregcmd.exe may be absent
        $cdjPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo'
        if (Test-Path -LiteralPath $cdjPath) {
            $subKeys = @(Get-ChildItem -LiteralPath $cdjPath -ErrorAction SilentlyContinue)
            if ($subKeys.Count -gt 0) { $azureAdJoined = $true }
        }
    }

    # Check Microsoft Intune / MDM Enrollment registry hives (including Win 11 24H2-26H2+ Autopilot Device Preparation)
    $enrRoot = 'HKLM:\SOFTWARE\Microsoft\Enrollments'
    if (Test-Path -LiteralPath $enrRoot) {
        $enrKeys = @(Get-ChildItem -LiteralPath $enrRoot -ErrorAction SilentlyContinue)
        foreach ($ek in $enrKeys) {
            try {
                $props = Get-ItemProperty -LiteralPath $ek.PSPath -ErrorAction SilentlyContinue
                $state = Get-ToolkitSafeProperty -InputObject $props -PropertyName 'EnrollmentState' -DefaultValue 0
                $upn   = [string](Get-ToolkitSafeProperty -InputObject $props -PropertyName 'UPN' -DefaultValue '')
                $prov  = [string](Get-ToolkitSafeProperty -InputObject $props -PropertyName 'ProviderID' -DefaultValue '')
                $disc  = [string](Get-ToolkitSafeProperty -InputObject $props -PropertyName 'DiscoveryServiceFullURL' -DefaultValue '')
                $type  = Get-ToolkitSafeProperty -InputObject $props -PropertyName 'EnrollmentType' -DefaultValue -1
                $hasIdentity = (-not [string]::IsNullOrWhiteSpace($upn)) -or (-not [string]::IsNullOrWhiteSpace($prov)) -or (-not [string]::IsNullOrWhiteSpace($disc))
                if (([int]$state -eq 1) -and $hasIdentity -and ([int]$type -in @(0, 6, 13, 18, 22, 23, 24, 26, 27))) {
                    $mdmEnrolled = $true
                    $label = if (-not [string]::IsNullOrWhiteSpace($prov)) { $prov } elseif (-not [string]::IsNullOrWhiteSpace($upn)) { $upn } else { 'MDM' }
                    if ($mdmProviders -notcontains $label) { $mdmProviders += $label }
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmEntraAndMdmEnrollmentState: ' + $_.Exception.Message) } }
        }
    }

    return [PSCustomObject]@{
        AzureAdJoined   = $azureAdJoined
        DomainJoined    = $domainJoined
        WorkplaceJoined = $workplaceJoined
        MdmEnrolled     = $mdmEnrolled
        MdmProviders    = @($mdmProviders)
    }
}

function Get-AmPendingRebootAndServicingState {
    # Pending restart and servicing locks come from the shared Get-ToolkitPendingReboot
    # (components/shared/Toolkit-PendingReboot.ps1): CBS RebootPending / RebootInProgress /
    # PackagesPending, Windows Update RebootRequired, WinSxS\pending.xml and a pending
    # computer rename, read from the 64-bit registry view. PendingFileRenameOperations is only
    # counted (it does not block). Free space on the system drive stays tool-local.
    $pr = Get-ToolkitPendingReboot
    $reasons = @($pr.Reasons)
    $pendingCbs = (@($reasons | Where-Object { [string]$_ -like 'Component Based Servicing*' }).Count -gt 0)
    $pendingWu  = (@($reasons | Where-Object { [string]$_ -like 'Windows Update*' }).Count -gt 0)
    $pendingXml = (@($reasons | Where-Object { [string]$_ -like '*pending.xml*' }).Count -gt 0)
    $hasPfro = ([int]$pr.PendingFileRenameCount -gt 0)
    $activeLocks = @($pr.ActiveServicing)

    # Dynamic SystemDrive free space check (Tier 1 PSDrive -> Tier 2 .NET DriveInfo)
    $sysDrive = Get-AmSystemDriveRoot
    $driveLetter = $sysDrive.TrimEnd(':')
    $freeGb = -1.0
    try {
        $psd = Get-PSDrive -Name $driveLetter -PSProvider FileSystem -ErrorAction Stop
        $freeBytes = Get-ToolkitSafeProperty -InputObject $psd -PropertyName 'Free' -DefaultValue $null
        if ($null -ne $freeBytes) {
            $freeGb = [Math]::Round(([double]$freeBytes / 1GB), 2)
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmPendingRebootAndServicingState: ' + $_.Exception.Message) } }
    if ($freeGb -lt 0) {
        try {
            $di = New-Object System.IO.DriveInfo($sysDrive + '\')
            $freeGb = [Math]::Round(([double]$di.AvailableFreeSpace / 1GB), 2)
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmPendingRebootAndServicingState: ' + $_.Exception.Message) } }
    }

    return [PSCustomObject]@{
        RebootPending        = [bool]$pr.RebootPending
        PendingReasons       = [string[]]$reasons
        PendingCbs           = $pendingCbs
        PendingWu            = $pendingWu
        PendingXml           = $pendingXml
        HasPendingFileRename = $hasPfro
        ActiveLocks          = @($activeLocks)
        SystemDrive          = $sysDrive
        FreeSpaceGb          = $freeGb
    }
}

function Get-AmSysprepAnswerFileState {
    # Read-only. Windows Setup looks for an answer file in a fixed order (Microsoft Learn,
    # "Windows Setup Automation Overview", implicit answer file search order): the
    # HKLM\SYSTEM\Setup UnattendFile value, %WINDIR%\Panther\Unattend, %WINDIR%\Panther
    # (the cached copy of the file used to install Windows), %WINDIR%\System32\Sysprep
    # and the root of %SYSTEMDRIVE%. A file left there is used again after Sysprep. One
    # that contains <Reseal><Mode>Audit</Mode> sends the PC back to Audit Mode instead
    # of OOBE. Learn also says to delete the cached Panther copy before delivery.
    param(
        [Parameter(Mandatory = $false)]
        [string]$WinDir = $env:SystemRoot,
        [Parameter(Mandatory = $false)]
        [string]$SystemDrive = ''
    )
    if ([string]::IsNullOrWhiteSpace($WinDir)) { $WinDir = 'C:\Windows' }
    if ([string]::IsNullOrWhiteSpace($SystemDrive)) { $SystemDrive = Get-AmSystemDriveRoot }
    $candidates = @()
    $regFile = [string](Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\Setup' -Name 'UnattendFile' -DefaultValue '')
    if (-not [string]::IsNullOrWhiteSpace($regFile)) { $candidates += [Environment]::ExpandEnvironmentVariables($regFile) }
    $candidates += @(
        (Join-Path $WinDir 'Panther\Unattend\Unattend.xml'),
        (Join-Path $WinDir 'Panther\Unattend\Autounattend.xml'),
        (Join-Path $WinDir 'Panther\Unattend.xml'),
        (Join-Path $WinDir 'Panther\Autounattend.xml'),
        (Join-Path $WinDir 'System32\Sysprep\Unattend.xml'),
        (Join-Path $WinDir 'System32\Sysprep\Autounattend.xml'),
        (Join-Path ($SystemDrive + '\') 'Unattend.xml'),
        (Join-Path ($SystemDrive + '\') 'Autounattend.xml')
    )
    $found = @()
    $resealToAudit = @()
    $seen = @{}
    foreach ($c in $candidates) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        $key = $c.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        if (-not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
        $found += $c
        try {
            $text = [System.IO.File]::ReadAllText($c)
            # <Reseal> ... <Mode>Audit</Mode> ... </Reseal> (namespace prefixes allowed)
            if ($text -match '(?is)<(\w+:)?Reseal\b[^>]*>.*?<(\w+:)?Mode>\s*Audit\s*</(\w+:)?Mode>.*?</(\w+:)?Reseal>') {
                $resealToAudit += $c
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmSysprepAnswerFileState: ' + $_.Exception.Message) } }
    }
    return [PSCustomObject]@{
        Files         = @($found)
        ResealToAudit = @($resealToAudit)
    }
}
