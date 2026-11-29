@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version: 3.0.0 (Compatibility Standalone - Windows 11 24H2 and Older / All Windows 10)
:: Target : Windows 10 (1507-22H2 / LTSB 2015-2016 / LTSC 2019-2021) &
::          Windows 11 (21H2-24H2 / LTSC 2024) [Builds 10240-26100] (x64 / x86 / ARM64)
:: Note   : For Windows 11 25H2 (Build 26200) and newer, use the Main Standalone scripts in scripts\.

:: Capture script paths before enabling delayed expansion so paths containing "!" stay intact
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"

setlocal EnableDelayedExpansion

:: ============================================================================
::  0. RESOLVE NATIVE 64-BIT / 32-BIT SYSTEM PATHS & PROMPTED UAC ELEVATION
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

set "IS_ADMIN=0"
fltmc >nul 2>&1
if !errorlevel! equ 0 (
    set "IS_ADMIN=1"
) else (
    net session >nul 2>&1
    if !errorlevel! equ 0 set "IS_ADMIN=1"
)

if "!IS_ADMIN!" neq "1" (
    echo [WARNING] This script was NOT launched as Administrator.
    echo           Administrator privileges are required to lock the Microsoft Store
    echo           AutoDownload policy and inspect Windows 10 / 11 (24H2 and older) readiness.
    echo.
    choice /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N]: "
    if errorlevel 2 (
        echo.
        echo [ABORTED] Elevation declined or timed out. Right-click the script and select
        echo           "Run as administrator" when ready.
        pause
        exit /b 1
    )
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
      "Set-StrictMode -Version 2.0; try { Start-Process -FilePath $env:SCRIPT_PATH -Verb RunAs } catch { exit 1 }"
    if !errorlevel! neq 0 (
        echo [ERROR] UAC elevation prompt was cancelled or failed.
        pause
        exit /b 1
    )
    exit /b 0
)

pushd "!SCRIPT_DIR!" >nul 2>&1

title RUN IMMEDIATELY - NO INTERNET - AUDIT MODE START (Compat 24H2 & Older v3.0.0)
echo ============================================================================
echo  [RUN IMMEDIATELY] [NO INTERNET ALLOWED] AUDIT MODE STARTUP CHECK (v3.0.0)
echo  Track   : Compatibility Standalone - Win 10 (1507-22H2) ^& Win 11 (21H2-24H2)
echo  Builds  : 10240-26100 (x64 / x86 / ARM64 / LTSB / LTSC)
echo ============================================================================
echo.

call :RunPayload AuditStart
set "CHECK_EXIT=!errorlevel!"
if "!CHECK_EXIT!" neq "0" (
    popd >nul 2>&1
    pause
    exit /b !CHECK_EXIT!
)

echo.
echo ============================================================================
echo  [STEP 8/8] AUDIT MODE STARTUP CHECK COMPLETE - RECOMMENDED WORKFLOW:
echo ============================================================================
echo  1. Store AutoDownload (2) and temporary CloudContent consumer lock (1) are set.
echo  2. You may now connect Ethernet/Wi-Fi ONLY to run Windows Update and install
echo     OEM drivers (do NOT sign into Microsoft Store or install RMM/AV agents).
echo  3. Reboot as needed in Audit Mode to finish all updates and driver installs.
echo  4. Once finished, DISCONNECT Ethernet/Wi-Fi completely.
echo  5. Run Run-Sysprep-24H2-And-Older.cmd from USB to generalize.
echo ============================================================================
echo.
popd >nul 2>&1
pause
exit /b 0

:RunPayload
set "PS_ACTION=%~1"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { $c=[IO.File]::ReadAllText($env:SCRIPT_PATH); $b='::===PS_'+'PAYLOAD_BEGIN==='; $e='::===PS_'+'PAYLOAD_END==='; $i=$c.IndexOf($b); $j=$c.IndexOf($e); if ($i -lt 0 -or $j -le $i) { throw 'Embedded payload markers not found.' }; $code=$c.Substring($i+$b.Length,$j-$i-$b.Length); & ([scriptblock]::Create($code)) -Action $env:PS_ACTION } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
exit /b !errorlevel!

::===PS_PAYLOAD_BEGIN===
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('AuditStart')]
    [string]$Action
)

Set-StrictMode -Version 2.0

function Get-SafeProperty {
    param(
        [Parameter(Mandatory = $false)] $InputObject,
        [Parameter(Mandatory = $true)] [string]$PropertyName,
        [Parameter(Mandatory = $false)] $DefaultValue = $null
    )
    if ($null -eq $InputObject) { return $DefaultValue }
    $prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -ne $prop -and $null -ne $prop.Value) { return $prop.Value }
    return $DefaultValue
}

function Write-GateStatus {
    param(
        [Parameter(Mandatory = $true)] [ValidateSet('PASS', 'WARN', 'BLOCKED', 'INFO', 'ERROR')] [string]$Level,
        [Parameter(Mandatory = $true)] [string]$Message
    )
    $color = switch ($Level) {
        'PASS'    { 'Green' }
        'WARN'    { 'Yellow' }
        'BLOCKED' { 'Red' }
        'ERROR'   { 'Red' }
        'INFO'    { 'Gray' }
    }
    Write-Host ('[' + $Level + '] ' + $Message) -ForegroundColor $color
}

function Get-OsVersionInfo {
    $cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $os = $null
    try { $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop } catch { $os = $null }

    $caption = [string](Get-SafeProperty -InputObject $os -PropertyName 'Caption' -DefaultValue '')
    if ([string]::IsNullOrWhiteSpace($caption)) {
        $caption = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ProductName' -DefaultValue 'Microsoft Windows')
    }
    $editionId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'EditionID' -DefaultValue 'Unknown')
    $displayVer = [string](Get-SafeProperty -InputObject $cv -PropertyName 'DisplayVersion' -DefaultValue '')
    $releaseId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ReleaseId' -DefaultValue '')
    $cimBuild = [string](Get-SafeProperty -InputObject $os -PropertyName 'BuildNumber' -DefaultValue ([string][System.Environment]::OSVersion.Version.Build))
    $buildStr = [string](Get-SafeProperty -InputObject $cv -PropertyName 'CurrentBuildNumber' -DefaultValue $cimBuild)
    $buildInt = 0
    if (-not [int]::TryParse($buildStr, [ref]$buildInt)) {
        $buildInt = [System.Environment]::OSVersion.Version.Build
    }
    # 3-Tier OS feature version fallback: DisplayVersion (20H2+) -> ReleaseId (1507-2004) -> Build
    $featureVersion = if (-not [string]::IsNullOrWhiteSpace($displayVer)) {
        $displayVer
    } elseif (-not [string]::IsNullOrWhiteSpace($releaseId)) {
        $releaseId
    } else {
        'Build-' + $buildInt
    }
    $arch = [string](Get-SafeProperty -InputObject $os -PropertyName 'OSArchitecture' -DefaultValue $env:PROCESSOR_ARCHITECTURE)

    return [PSCustomObject]@{
        Caption        = $caption
        EditionID      = $editionId
        FeatureVersion = $featureVersion
        BuildNumber    = $buildInt
        Architecture   = $arch
        SystemDrive    = $env:SystemDrive
    }
}

$osInfo = Get-OsVersionInfo

# STEP 1: Immediate Store & CloudContent lock
Write-Host '[STEP 1/8] Blocking Microsoft Store automatic updates (AutoDownload = 2)...'
try {
    $storeKey = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'
    if (-not (Test-Path $storeKey)) { New-Item -Path $storeKey -Force | Out-Null }
    New-ItemProperty -Path $storeKey -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force | Out-Null
    $verify = (Get-ItemProperty -Path $storeKey -Name 'AutoDownload' -ErrorAction Stop).AutoDownload
    if ($verify -ne 2) { throw 'WindowsStore AutoDownload value did not persist after write.' }

    $ccKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
    if (-not (Test-Path $ccKey)) { New-Item -Path $ccKey -Force | Out-Null }
    New-ItemProperty -Path $ccKey -Name 'DisableWindowsConsumerFeatures' -Value 1 -PropertyType DWord -Force | Out-Null
    Write-GateStatus -Level 'PASS' -Message 'Locked WindowsStore\AutoDownload = 2 and temporary CloudContent consumer lock = 1.'
} catch {
    Write-GateStatus -Level 'ERROR' -Message ('Failed to lock WindowsStore AutoDownload policy: ' + $_.Exception.Message)
    exit 1
}

# STEP 2: Offline Network Gate (3-Tier Fallback: NetAdapter/NetRoute -> CIM -> .NET NetworkInterface)
Write-Host '[STEP 2/8] Verifying network is disconnected (NO INTERNET / NO ROUTED IP)...'
$localSwitchPattern = 'vEthernet|Hyper-V Virtual Ethernet|WSL|Loopback|VirtualBox Host-Only|VMware Network Adapter VMnet'
$activeBlockers = New-Object System.Collections.Generic.List[string]
$allAdapters = @()
try { $allAdapters = @(Get-NetAdapter -ErrorAction Stop) } catch { $allAdapters = @() }

$adapterByIndex = @{}
foreach ($adapter in $allAdapters) {
    $idx = Get-SafeProperty -InputObject $adapter -PropertyName 'ifIndex' -DefaultValue $null
    if ($null -eq $idx) { $idx = Get-SafeProperty -InputObject $adapter -PropertyName 'InterfaceIndex' -DefaultValue $null }
    if ($null -ne $idx) { $adapterByIndex[[int]$idx] = $adapter }
}

try {
    foreach ($nic in @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })) {
        $desc = [string](Get-SafeProperty -InputObject $nic -PropertyName 'InterfaceDescription' -DefaultValue '')
        $activeBlockers.Add('Physical NIC Up: ' + $nic.Name + ' (' + $desc + ')')
    }
} catch { }

$checkedRoutes = $false
try {
    $routes = @(
        Get-NetRoute -ErrorAction Stop | Where-Object {
            ($_.DestinationPrefix -eq '0.0.0.0/0' -or $_.DestinationPrefix -eq '::/0') -and
            $_.NextHop -ne '0.0.0.0' -and $_.NextHop -ne '::'
        }
    )
    $checkedRoutes = $true
    foreach ($route in $routes) {
        $ifIdx = [int](Get-SafeProperty -InputObject $route -PropertyName 'InterfaceIndex' -DefaultValue -1)
        $alias = [string](Get-SafeProperty -InputObject $route -PropertyName 'InterfaceAlias' -DefaultValue '')
        $desc = ''
        $isUp = $true
        if ($adapterByIndex.ContainsKey($ifIdx)) {
            $ad = $adapterByIndex[$ifIdx]
            $alias = [string]$ad.Name
            $desc = [string](Get-SafeProperty -InputObject $ad -PropertyName 'InterfaceDescription' -DefaultValue '')
            $isUp = ($ad.Status -eq 'Up')
        }
        if (-not $isUp) { continue }
        if (($alias -match $localSwitchPattern -or $desc -match $localSwitchPattern) -and $route.NextHop -match '^(127\.|169\.254\.|fe80:)') { continue }
        $activeBlockers.Add('Routed Gateway (' + $route.DestinationPrefix + ' -> ' + $route.NextHop + ') via ' + $alias + $(if ($desc) { ' (' + $desc + ')' } else { '' }))
    }
} catch { $checkedRoutes = $false }

$checkedCim = $false
if (-not $checkedRoutes) {
    try {
        $cimConfigs = @(
            Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = True' -ErrorAction Stop |
                Where-Object { $null -ne $_.DefaultIPGateway -and @($_.DefaultIPGateway).Count -gt 0 }
        )
        $checkedCim = $true
        foreach ($cfg in $cimConfigs) {
            $activeBlockers.Add('Default IP Gateway (' + (@($cfg.DefaultIPGateway) -join ', ') + ') via ' + $cfg.Description)
        }
    } catch { $checkedCim = $false }
}

if (-not $checkedRoutes -and -not $checkedCim) {
    try {
        foreach ($ni in @([System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces())) {
            if ($ni.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
            if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback -or
                $ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Tunnel) { continue }
            $gws = @($ni.GetIPProperties().GatewayAddresses | ForEach-Object { $_.Address.ToString() } | Where-Object { $_ -ne '0.0.0.0' -and $_ -ne '::' })
            if ($gws.Count -gt 0) {
                if (($ni.Name -match $localSwitchPattern -or $ni.Description -match $localSwitchPattern) -and
                    (@($gws | Where-Object { $_ -notmatch '^(127\.|169\.254\.|fe80:)' }).Count -eq 0)) { continue }
                $activeBlockers.Add('Active Gateway (' + ($gws -join ', ') + ') via ' + $ni.Name + ' (' + $ni.Description + ')')
            }
        }
    } catch {
        Write-GateStatus -Level 'WARN' -Message 'Unable to query network adapters via NetTCPIP, CIM, or .NET; verify disconnect manually.'
    }
}

if ($activeBlockers.Count -gt 0) {
    Write-GateStatus -Level 'BLOCKED' -Message 'Active network connection or routed gateway detected! Disconnect BEFORE proceeding.'
    foreach ($item in @($activeBlockers | Select-Object -Unique)) { Write-Host ('          - ' + $item) -ForegroundColor Yellow }
    exit 2
}
Write-GateStatus -Level 'PASS' -Message 'Network is disconnected (no active physical NIC or routed default gateway).'

# STEP 3: Compatibility Build Range (10240-26100), Upgrade Eligibility & Edition Gate
Write-Host '[STEP 3/8] Verifying Windows 10 (1507-22H2) / Windows 11 (21H2-24H2) build & upgrade rules...'
Write-Host ('      - Detected OS      : ' + $osInfo.Caption + ' (' + $osInfo.FeatureVersion + ', Build ' + $osInfo.BuildNumber + ', ' + $osInfo.Architecture + ')')
Write-Host ('      - EditionID        : ' + $osInfo.EditionID)

if ($osInfo.BuildNumber -lt 10240) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Unsupported Windows build (' + $osInfo.BuildNumber + '). Requires Windows 10 1507 (10240) or newer.')
    exit 3
}

if ($osInfo.BuildNumber -ge 26200) {
    Write-GateStatus -Level 'WARN' -Message ('Windows 11 25H2+ detected (Build ' + $osInfo.BuildNumber + ', ' + $osInfo.FeatureVersion + ').')
    Write-Host '       RECOMMENDED : Use the Main Standalone script in scripts\RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd.' -ForegroundColor Cyan
    $contNew = Read-Host '       Continue using the 24H2-and-older compatibility script anyway? [Y/N]'
    if ($contNew -notmatch '^[Yy]$') {
        Write-GateStatus -Level 'BLOCKED' -Message 'Operator opted to switch to Main 25H2+ Standalone script.'
        exit 3
    }
}

if (Test-Path 'HKLM:\SYSTEM\Setup\Upgrade') {
    if ($osInfo.BuildNumber -lt 14393) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Upgraded OS detected on Build ' + $osInfo.BuildNumber + '. Sysprep /generalize is unsupported on upgraded images < Windows 10 1607 (14393).')
        exit 3
    } else {
        Write-GateStatus -Level 'WARN' -Message 'In-place OS upgrade marker detected (HKLM\SYSTEM\Setup\Upgrade). Supported >= 1607, but clean ISO is recommended.'
    }
}

if ($osInfo.EditionID -match 'Home|Core') {
    Write-GateStatus -Level 'WARN' -Message ('Windows Home/Core edition detected (' + $osInfo.EditionID + '). Autopilot & Store AutoDownload GPO are unsupported.')
    $reply = Read-Host '       Continue non-Autopilot Home Sysprep workflow? [Y/N]'
    if ($reply -notmatch '^[Yy]$') {
        Write-GateStatus -Level 'BLOCKED' -Message 'Operator aborted on Windows Home/Core edition.'
        exit 3
    }
    Write-GateStatus -Level 'PASS' -Message ('Operator acknowledged Home/Core limitations (' + $osInfo.EditionID + ').')
} else {
    Write-GateStatus -Level 'PASS' -Message ('Edition (' + $osInfo.EditionID + ') verified for Compatibility Track (Build ' + $osInfo.BuildNumber + ').')
}

# STEP 4: Interactive Admin, AD/Entra ID (with Registry Fallbacks), Audit Mode, BitLocker & AppX
Write-Host '[STEP 4/8] Checking interactive Admin, Workgroup/Entra ID, Audit Mode, BitLocker, Profiles & AppX...'

$currentUser = [Security.Principal.WindowsIdentity]::GetCurrent().Name
if ($currentUser -match '^NT AUTHORITY\\SYSTEM$') {
    Write-GateStatus -Level 'BLOCKED' -Message 'Running as NT AUTHORITY\SYSTEM. Log into interactive Audit Mode Administrator desktop.'
    exit 1
}

$isDomainJoined = $false
try {
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
    $isDomainJoined = [bool](Get-SafeProperty -InputObject $cs -PropertyName 'PartOfDomain' -DefaultValue $false)
} catch {
    $gpHist = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\History' -ErrorAction SilentlyContinue
    if (-not [string]::IsNullOrWhiteSpace([string](Get-SafeProperty -InputObject $gpHist -PropertyName 'MachineDomain' -DefaultValue ''))) { $isDomainJoined = $true }
}
if ($isDomainJoined) {
    Write-GateStatus -Level 'BLOCKED' -Message 'Machine is joined to an Active Directory domain. Disjoin to Workgroup and reboot.'
    exit 4
}

$entraChecked = $false
try {
    $dsregExe = Join-Path $env:WINDIR 'System32\dsregcmd.exe'
    if (Test-Path $dsregExe) {
        $dsOut = (& $dsregExe /status 2>&1) | Out-String
        $entraChecked = $true
        if ($dsOut -match 'AzureAdJoined\s*:\s*YES') {
            Write-GateStatus -Level 'BLOCKED' -Message 'Device is joined to Microsoft Entra ID (AzureAdJoined : YES).'
            exit 4
        }
        if ($dsOut -match 'WorkplaceJoined\s*:\s*YES') {
            Write-GateStatus -Level 'WARN' -Message 'WorkplaceJoined : YES detected. Disconnect work/school accounts before generalizing.'
        }
    }
} catch { $entraChecked = $false }
if (-not $entraChecked -and (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo')) {
    if (@(Get-ChildItem -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CloudDomainJoin\JoinInfo' -ErrorAction SilentlyContinue).Count -gt 0) {
        Write-GateStatus -Level 'BLOCKED' -Message 'Microsoft Entra ID join metadata detected in CloudDomainJoin\JoinInfo.'
        exit 4
    }
}

$auditProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status' -ErrorAction SilentlyContinue
$auditBoot = Get-SafeProperty -InputObject $auditProp -PropertyName 'AuditBoot' -DefaultValue $null
$imgProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -ErrorAction SilentlyContinue
$imgState = [string](Get-SafeProperty -InputObject $imgProp -PropertyName 'ImageState' -DefaultValue '')
if ($imgState -eq 'IMAGE_STATE_COMPLETE') {
    Write-GateStatus -Level 'BLOCKED' -Message 'ImageState is IMAGE_STATE_COMPLETE (OOBE already completed).'
    exit 4
}
if ($auditBoot -ne 1 -and $imgState -notmatch 'AUDIT|UNDEPLOYABLE') {
    Write-GateStatus -Level 'WARN' -Message ('Unexpected setup state (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
}

$spStat = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -ErrorAction SilentlyContinue
$cleanupState = Get-SafeProperty -InputObject $spStat -PropertyName 'CleanupState' -DefaultValue $null
$genState = Get-SafeProperty -InputObject $spStat -PropertyName 'GeneralizationState' -DefaultValue $null
if ($null -ne $cleanupState -and $cleanupState -ne 2) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Prior incomplete Sysprep detected (CleanupState=' + $cleanupState + ', expected 2). Restore clean VM snapshot.')
    exit 4
}
if ($null -ne $genState -and $genState -ne 7) {
    Write-GateStatus -Level 'WARN' -Message ('Non-standard Sysprep GeneralizationState detected (GeneralizationState=' + $genState + ', normal=7).')
}

$usersPath = Join-Path $osInfo.SystemDrive 'Users'
$standardFolders = @('Administrator', 'Default', 'Default User', 'Public', 'All Users')
$stray = @(Get-ChildItem -Path $usersPath -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $standardFolders })
if ($stray.Count -gt 0) {
    Write-GateStatus -Level 'WARN' -Message ('Extra user profile folders in ' + $usersPath + ': ' + ((@($stray | ForEach-Object { $_.Name })) -join ', '))
} else {
    Write-GateStatus -Level 'PASS' -Message ('Interactive Admin, Workgroup, Audit Mode, and Sysprep health verified (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
}

# BitLocker 3-Tier Gate (empty-array safe)
$sysDrive = $osInfo.SystemDrive
$tier1Done = $false
try {
    Import-Module BitLocker -ErrorAction Stop
    $vols = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object { $_.VolumeType -eq 'OperatingSystem' -or $_.VolumeType -eq 'FixedData' })
    if ($vols.Count -gt 0) {
        $tier1Done = $true
        foreach ($v in $vols) {
            $volStatus = [string](Get-SafeProperty -InputObject $v -PropertyName 'VolumeStatus' -DefaultValue 'Unknown')
            $protStatus = [string](Get-SafeProperty -InputObject $v -PropertyName 'ProtectionStatus' -DefaultValue 'Unknown')
            $pct = [double](Get-SafeProperty -InputObject $v -PropertyName 'EncryptionPercentage' -DefaultValue 0)
            $mp = [string](Get-SafeProperty -InputObject $v -PropertyName 'MountPoint' -DefaultValue $sysDrive)
            if ($volStatus -ne 'FullyDecrypted' -or $pct -gt 0 -or ($protStatus -ne 'Off' -and $protStatus -ne '0')) {
                Write-GateStatus -Level 'BLOCKED' -Message ('Volume ' + $mp + ' is NOT FullyDecrypted (Status=' + $volStatus + ', Encrypted=' + $pct + '%, Protection=' + $protStatus + ').')
                Write-Host ('          REMEDIATION : Run manage-bde -off ' + $mp + ' and wait for 0.0% Fully Decrypted.') -ForegroundColor Yellow
                exit 3
            }
        }
        Write-GateStatus -Level 'PASS' -Message 'All fixed volumes are FullyDecrypted (0.0%, Protection Off) via Get-BitLockerVolume.'
    }
} catch { $tier1Done = $false }

$fixedDrives = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction SilentlyContinue | ForEach-Object { $_.DeviceID })
if ($fixedDrives.Count -eq 0) { $fixedDrives = @($sysDrive) }

$tier2Done = $false
if (-not $tier1Done) {
    try {
        $allEncVols = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -ErrorAction Stop)
        $encVols = @($allEncVols | Where-Object {
            $vt = Get-SafeProperty -InputObject $_ -PropertyName 'VolumeType' -DefaultValue $null
            $volDrive = [string](Get-SafeProperty -InputObject $_ -PropertyName 'DriveLetter' -DefaultValue '')
            if ($null -ne $vt) { ([int]$vt -eq 0 -or [int]$vt -eq 1) } else { ($volDrive -in $fixedDrives) }
        })
        if ($encVols.Count -gt 0) {
            $tier2Done = $true
            foreach ($ev in $encVols) {
                $convRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetConversionStatus' -ErrorAction Stop
                $protRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetProtectionStatus' -ErrorAction Stop
                $convStatus = [int](Get-SafeProperty -InputObject $convRes -PropertyName 'ConversionStatus' -DefaultValue 1)
                $encPct = [int](Get-SafeProperty -InputObject $convRes -PropertyName 'EncryptionPercentage' -DefaultValue 0)
                $protStatus = [int](Get-SafeProperty -InputObject $protRes -PropertyName 'ProtectionStatus' -DefaultValue 1)
                $dl = [string](Get-SafeProperty -InputObject $ev -PropertyName 'DriveLetter' -DefaultValue '')
                if ([string]::IsNullOrWhiteSpace($dl)) { $dl = [string](Get-SafeProperty -InputObject $ev -PropertyName 'DeviceID' -DefaultValue $sysDrive) }
                if ($convStatus -ne 0 -or $encPct -gt 0 -or $protStatus -ne 0) {
                    Write-GateStatus -Level 'BLOCKED' -Message ('Fixed volume ' + $dl + ' is encrypted or protected (ConversionStatus=' + $convStatus + ', Encrypted=' + $encPct + '%, ProtectionStatus=' + $protStatus + ').')
                    Write-Host ('          REMEDIATION : Run manage-bde -off ' + $dl + ' and verify 0.0% Fully Decrypted via manage-bde -status.') -ForegroundColor Yellow
                    exit 3
                }
            }
            Write-GateStatus -Level 'PASS' -Message 'All fixed volumes verified FullyDecrypted via Win32_EncryptableVolume CIM.'
        }
    } catch { $tier2Done = $false }
}

if (-not $tier1Done -and -not $tier2Done) {
    $bdeExe = Join-Path $env:WINDIR 'System32\manage-bde.exe'
    if (-not (Test-Path $bdeExe)) {
        Write-GateStatus -Level 'WARN' -Message 'BitLocker module, CIM provider, and manage-bde.exe unavailable; verify decryption manually.'
    } else {
        $encPattern = 'Fully Encrypted|Used Space Only Encrypted|Encryption in Progress|Decryption in Progress|Encryption Paused|Decryption Paused|Waiting for Activation|Protection On'
        foreach ($dl in $fixedDrives) {
            $bdeOut = (& $bdeExe -status $dl 2>&1) | Out-String
            if ($LASTEXITCODE -ne 0) {
                Write-GateStatus -Level 'WARN' -Message ('manage-bde -status ' + $dl + ' returned exit code ' + $LASTEXITCODE + '; verify manually.')
                continue
            }
            if ($bdeOut -match $encPattern) {
                Write-GateStatus -Level 'BLOCKED' -Message ('BitLocker / Device Encryption detected on ' + $dl + ' via manage-bde.')
                exit 3
            }
        }
        Write-GateStatus -Level 'PASS' -Message 'No active BitLocker encryption detected on fixed drives (manage-bde verified).'
    }
}

# AppX Parity Check (Build-aware KB2769827 syntax for < 17763 vs >= 17763, LTSC-safe)
Import-Module Appx -ErrorAction SilentlyContinue
Import-Module Dism -ErrorAction SilentlyContinue
$prov = @{}
$appxOk = $true
try {
    foreach ($p in @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)) {
        $dn = [string](Get-SafeProperty -InputObject $p -PropertyName 'DisplayName' -DefaultValue '')
        $vs = [string](Get-SafeProperty -InputObject $p -PropertyName 'Version' -DefaultValue '')
        $v = $null
        if (-not [string]::IsNullOrWhiteSpace($dn) -and [Version]::TryParse($vs, [ref]$v)) {
            if (-not $prov.ContainsKey($dn) -or $v -gt $prov[$dn]) { $prov[$dn] = $v }
        }
    }
    $allPkgs = @(Get-AppxPackage -AllUsers -ErrorAction Stop)
} catch {
    $appxOk = $false
    Write-GateStatus -Level 'WARN' -Message ('Could not query AppX packages: ' + $_.Exception.Message)
}
if ($appxOk) {
    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($pkg in $allPkgs) {
        if ([bool](Get-SafeProperty -InputObject $pkg -PropertyName 'IsFramework' -DefaultValue $false) -or
            [bool](Get-SafeProperty -InputObject $pkg -PropertyName 'NonRemovable' -DefaultValue $false)) { continue }
        $sigKind = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'SignatureKind' -DefaultValue '')
        if ($sigKind -notin @('Store', 'Developer', 'Enterprise')) { continue }
        $isInstalled = $false
        foreach ($u in @(Get-SafeProperty -InputObject $pkg -PropertyName 'PackageUserInformation' -DefaultValue @())) {
            if ($null -eq $u) { continue }
            $instState = [string](Get-SafeProperty -InputObject $u -PropertyName 'InstallState' -DefaultValue '')
            if ($instState -match '^Installed' -or $u.ToString() -match '\[Installed') { $isInstalled = $true; break }
        }
        if (-not $isInstalled) { continue }
        $pkgName = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'Name' -DefaultValue '')
        $fullName = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'PackageFullName' -DefaultValue $pkgName)
        $pkgVer = $null
        [void][Version]::TryParse([string](Get-SafeProperty -InputObject $pkg -PropertyName 'Version' -DefaultValue ''), [ref]$pkgVer)
        if (-not $prov.ContainsKey($pkgName)) {
            $bad.Add($fullName + ' [' + $sigKind + ': Installed for user only - not provisioned]')
        } elseif ($null -ne $pkgVer -and $pkgVer -gt $prov[$pkgName]) {
            $bad.Add($fullName + ' [' + $sigKind + ': User version ' + $pkgVer + ' > Provisioned ' + $prov[$pkgName] + ']')
        }
    }
    if ($bad.Count -gt 0) {
        $remCmd = if ($osInfo.BuildNumber -ge 17763) {
            'Remove-AppxPackage -AllUsers -Package "<PackageFullName>"'
        } else {
            'Remove-AppxPackage -Package "<PackageFullName>" (Windows 10 < 1809 does not support -AllUsers)'
        }
        Write-GateStatus -Level 'WARN' -Message 'Pre-existing AppX mismatch detected (will block Sysprep with 0x80073cf2):'
        foreach ($b in @($bad | Select-Object -Unique)) { Write-Host ('          - ' + $b) -ForegroundColor Yellow }
        Write-Host ('          REMEDIATION : ' + $remCmd) -ForegroundColor Cyan
    } else {
        Write-GateStatus -Level 'PASS' -Message 'All user-installed removable AppX packages match the provisioned baseline.'
    }
}

# STEP 5: Servicing, Reboots & Disk Space
Write-Host '[STEP 5/8] Checking servicing locks, pending reboots, and free disk space...'
$driveName = $osInfo.SystemDrive.TrimEnd(':')
try { $freeBytes = (Get-PSDrive -Name $driveName -ErrorAction Stop).Free } catch { $freeBytes = (New-Object System.IO.DriveInfo($osInfo.SystemDrive)).AvailableFreeSpace }
$freeGB = [math]::Round($freeBytes / 1GB, 2)
if ($freeGB -lt 5) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Low free space on ' + $osInfo.SystemDrive + ' (' + $freeGB + ' GB free; minimum 5 GB required).')
    exit 5
}
if (@(Get-Process -Name 'TiWorker', 'TrustedInstaller' -ErrorAction SilentlyContinue).Count -gt 0) {
    Write-GateStatus -Level 'WARN' -Message 'TiWorker / TrustedInstaller is actively running. Let servicing finish before Sysprep.'
}
foreach ($rk in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')) {
    if (Test-Path $rk) { Write-GateStatus -Level 'WARN' -Message ('Pending OS reboot detected (' + $rk + '). Reboot offline before Sysprep.') }
}
$smProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction SilentlyContinue
$pfro = Get-SafeProperty -InputObject $smProp -PropertyName 'PendingFileRenameOperations' -DefaultValue $null
if ($null -ne $pfro -and @($pfro | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count -gt 0) {
    Write-GateStatus -Level 'INFO' -Message 'PendingFileRenameOperations entries present in registry.'
}
Write-GateStatus -Level 'PASS' -Message ('Free disk space: ' + $freeGB + ' GB on ' + $osInfo.SystemDrive + '; servicing/reboot checks complete.')

# STEP 6: UEFI Secure Boot / Legacy BIOS & TPM 1.2 / 2.0
Write-Host '[STEP 6/8] Verifying UEFI Secure Boot (or Legacy BIOS) and TPM SpecVersion (1.2 / 2.0)...'
Import-Module SecureBoot -ErrorAction SilentlyContinue
$sbEnabled = $false
$uefiSupported = $true
try {
    $sbEnabled = [bool](Confirm-SecureBootUEFI -ErrorAction Stop)
} catch {
    $sbReg = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue
    $sbRegVal = Get-SafeProperty -InputObject $sbReg -PropertyName 'UEFISecureBootEnabled' -DefaultValue $null
    if ($null -ne $sbRegVal) {
        $sbEnabled = ([int]$sbRegVal -eq 1)
    } else {
        $uefiSupported = $false
        Write-GateStatus -Level 'WARN' -Message 'Secure Boot unsupported or Legacy/CSM BIOS detected.'
        if ($osInfo.BuildNumber -ge 22000) {
            Write-Host '       ACTION: Switch firmware to UEFI Native + Secure Boot for Windows 11.' -ForegroundColor Gray
        } else {
            Write-Host '       NOTE  : Windows 10 supports Legacy BIOS, though UEFI Native + Secure Boot is recommended for Autopilot.' -ForegroundColor Gray
        }
    }
}
if ($uefiSupported) {
    if ($sbEnabled) { Write-GateStatus -Level 'PASS' -Message 'UEFI Secure Boot is ENABLED.' }
    else { Write-GateStatus -Level 'WARN' -Message 'Secure Boot is DISABLED in UEFI firmware.' }
    try {
        $smVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
        $smBytes = if ($null -ne $smVar) { @(Get-SafeProperty -InputObject $smVar -PropertyName 'Bytes' -DefaultValue @()) } else { @() }
        if ($smBytes.Count -gt 0 -and $smBytes[0] -ne 0) {
            Write-GateStatus -Level 'WARN' -Message 'UEFI SetupMode = 1 (Keys not in User/Deployed mode).'
        }
    } catch { }
    try {
        $dbBytes = (Get-SecureBootUEFI -Name db -ErrorAction Stop).Bytes
        $dbText = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes)
        $has2011 = $dbText -match 'Microsoft Windows Production PCA 2011'
        $has2023 = $dbText -match 'Windows UEFI CA 2023'
        Write-Host ('      - 2011 Cert : ' + $(if ($has2011) { 'PRESENT' } else { 'MISSING' })) -ForegroundColor $(if ($has2011) { 'Green' } else { 'Yellow' })
        Write-Host ('      - 2023 Key  : ' + $(if ($has2023) { 'PRESENT' } else { 'MISSING (Enroll 2023 key on target hardware)' })) -ForegroundColor $(if ($has2023) { 'Green' } else { 'Yellow' })
    } catch { Write-GateStatus -Level 'WARN' -Message 'Could not read UEFI db signature database.' }
    $sbServ = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing' -ErrorAction SilentlyContinue
    $ca2023 = [string](Get-SafeProperty -InputObject $sbServ -PropertyName 'UEFICA2023Status' -DefaultValue '')
    if (-not [string]::IsNullOrWhiteSpace($ca2023)) { Write-Host ('      - CA2023 Reg: UEFICA2023Status=' + $ca2023) -ForegroundColor Gray }
}

$specVersion = 'None'
try {
    $cimTpm = Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftTpm' -ClassName 'Win32_Tpm' -ErrorAction Stop
    if ($null -ne $cimTpm) {
        $rawSpec = [string](Get-SafeProperty -InputObject $cimTpm -PropertyName 'SpecVersion' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($rawSpec)) {
            $parts = @($rawSpec -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
            if ($parts.Count -gt 0) { $specVersion = $parts[0] }
        }
    }
} catch { }
try {
    $tpm = Get-Tpm -ErrorAction Stop
    $tpmOk = ($tpm.TpmPresent -and $tpm.TpmReady -and $specVersion -like '2.0*')
    Write-Host ('      - TPM Info  : SpecVersion=' + $specVersion + ' | Present=' + $tpm.TpmPresent + ' | Ready=' + $tpm.TpmReady) -ForegroundColor $(if ($tpmOk) { 'Green' } else { 'Yellow' })
    if (-not $tpmOk) { Write-Host '       NOTE: TPM 2.0 is required for Windows 11 and Autopilot attestation (TPM 1.2 is legacy Windows 10 only).' -ForegroundColor Gray }
} catch {
    Write-Host ('      - TPM Info  : SpecVersion=' + $specVersion + ' (Get-Tpm unavailable)') -ForegroundColor Yellow
}

# STEP 7: Third-party endpoint security agents
Write-Host '[STEP 7/8] Checking for third-party endpoint security agents...'
$foundAv = New-Object System.Collections.Generic.List[string]
$builtInDefender = @('Windows Defender', 'Microsoft Defender Antivirus')
try {
    foreach ($prod in @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)) {
        $name = [string](Get-SafeProperty -InputObject $prod -PropertyName 'displayName' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($name) -and ($name -notin $builtInDefender)) { $foundAv.Add($name) }
    }
} catch { }
if ($foundAv.Count -gt 0) {
    Write-GateStatus -Level 'WARN' -Message ('Third-party endpoint security agent(s) detected: ' + ((@($foundAv | Select-Object -Unique)) -join ', '))
    Write-Host '          ACTION : Uninstall third-party AV/EDR/RMM agents before Sysprep; deploy via MDM.' -ForegroundColor Cyan
} else {
    Write-GateStatus -Level 'PASS' -Message 'No third-party AV/EDR security agents detected in golden image.'
}
$tpProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -ErrorAction SilentlyContinue
$tp = Get-SafeProperty -InputObject $tpProp -PropertyName 'TamperProtection' -DefaultValue $null
if ($tp -eq 5 -or $tp -eq 1) {
    Write-GateStatus -Level 'INFO' -Message 'Built-in Defender Tamper Protection is active (normal; does not block Sysprep).'
}
exit 0
::===PS_PAYLOAD_END===
