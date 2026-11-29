@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version: 3.0.0 (Compatibility Standalone - Windows 11 24H2 and Older / All Windows 10)
:: Target : Windows 10 (1507-22H2 / LTSB 2015-2016 / LTSC 2019-2021) &
::          Windows 11 (21H2-24H2 / LTSC 2024) [Builds 10240-26100] (x64 / x86 / ARM64)
:: Note   : For Windows 11 25H2 (Build 26200) and newer, use scripts\Run-Sysprep.cmd.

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
set "SYSPREP_DIR=%SYS_DIR%\Sysprep"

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
    echo           Administrator privileges are required to validate system readiness,
    echo           clean update caches, and run sysprep.exe /generalize /oobe /shutdown.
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

title Windows 10 / 11 (24H2 & Older) Sysprep Pre-Flight & Generalize (Compat v3.0.0)
echo ============================================================================
echo  Windows 10 / 11 Sysprep Pre-Flight, Cleanup ^& Generalize (Compat v3.0.0)
echo  Track  : Compatibility Standalone - Win 10 (1507-22H2) ^& Win 11 (21H2-24H2)
echo  Builds : 10240-26100 (x64 / x86 / ARM64 / LTSB / LTSC)
echo ============================================================================
echo.

:: ============================================================================
::  PHASE 2: NON-DESTRUCTIVE 1:1 PARITY PRE-FLIGHT CHECKS (CHECKS 1-6)
:: ============================================================================
call :RunPayload PreSysprep
set "CHECK_EXIT=!errorlevel!"
if "!CHECK_EXIT!" neq "0" (
    popd >nul 2>&1
    pause
    exit /b !CHECK_EXIT!
)

:: --- CHECK 7: Network Isolation Confirmation (Human Gate) ---
echo.
echo [CHECK 7/8] Network Isolation Confirmation
echo ----------------------------------------------------------------------------
echo  WARNING: Automated checks confirmed no active NIC or default gateway.
echo           Before deleting the temporary WindowsStore AutoDownload override,
echo           confirm Ethernet is unplugged and Wi-Fi is off so the Microsoft
echo           Store cannot download an AppX update mid-Sysprep.
echo ----------------------------------------------------------------------------
choice /C YN /N /M "Is the network physically disconnected (Ethernet unplugged / Wi-Fi off)? [Y/N]: "
if errorlevel 2 (
    echo [ABORTED] Disconnect the network and re-run this script.
    popd >nul 2>&1
    pause
    exit /b 7
)

:: ============================================================================
::  PHASE 3: CLEANUP TEMPORARY OVERRIDES, CACHES ^& OLD PANTHER LOGS
:: ============================================================================
echo.
echo [CHECK 8/8] Cleaning up temporary Audit Mode policies, caches, and old logs...

reg delete "HKLM\SOFTWARE\Policies\Microsoft\WindowsStore" /v AutoDownload /f >nul 2>&1
if !errorlevel! equ 0 (
    echo       - Removed HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload
) else (
    echo       - WindowsStore\AutoDownload value already absent
)

reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent" /v DisableWindowsConsumerFeatures /f >nul 2>&1
if !errorlevel! equ 0 (
    echo       - Removed HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures
) else (
    echo       - CloudContent\DisableWindowsConsumerFeatures value already absent
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; Stop-Service -Name 'wuauserv','bits','InstallService','UsoSvc','WaaSMedicSvc' -Force -ErrorAction SilentlyContinue"

if exist "%WINDIR%\SoftwareDistribution\Download" (
    del /f /s /q "%WINDIR%\SoftwareDistribution\Download\*.*" >nul 2>&1
    for /d %%p in ("%WINDIR%\SoftwareDistribution\Download\*") do rmdir "%%p" /s /q >nul 2>&1
)

:: Guard %TEMP% purge using resolved long paths so an 8.3 short %TEMP% never deletes the running script
set "TEMP_LONG=%TEMP%"
for %%I in ("%TEMP%") do set "TEMP_LONG=%%~fI"
echo "!SCRIPT_DIR!" | findstr /i /c:"!TEMP_LONG!" >nul 2>&1
if !errorlevel! neq 0 (
    echo "!SCRIPT_DIR!" | findstr /i /c:"%TEMP%" >nul 2>&1
)
if !errorlevel! neq 0 (
    del /f /s /q "%TEMP%\*.*" >nul 2>&1
    for /d %%p in ("%TEMP%\*") do rmdir "%%p" /s /q >nul 2>&1
) else (
    echo       - Skipped user TEMP purge because script is running inside TEMP
)

del /f /s /q "%WINDIR%\Temp\*.*" >nul 2>&1
for /d %%p in ("%WINDIR%\Temp\*") do rmdir "%%p" /s /q >nul 2>&1

if exist "%SYSPREP_DIR%\Panther" (
    del /f /s /q "%SYSPREP_DIR%\Panther\*.*" >nul 2>&1
    for /d %%p in ("%SYSPREP_DIR%\Panther\*") do rmdir "%%p" /s /q >nul 2>&1
)
echo [PASS] Cleanup complete.

:: ============================================================================
::  PHASE 4: ANCHOR WORKING DIRECTORY, RUN SYSPREP ^& DECODE ANY ERRORS
:: ============================================================================
echo.
echo [SYSPREP] Switching to "%SYSPREP_DIR%" and launching Sysprep...
if not exist "%SYSPREP_DIR%\sysprep.exe" (
    echo [ERROR] sysprep.exe not found at "%SYSPREP_DIR%\sysprep.exe".
    popd >nul 2>&1
    pause
    exit /b 8
)

cd /d "%SYSPREP_DIR%"
start "" /wait "%SYSPREP_DIR%\sysprep.exe" /generalize /oobe /shutdown
set "SP_EXIT=!errorlevel!"

set "HAS_ERR_LOG=0"
if exist "%SYSPREP_DIR%\Panther\setuperr.log" (
    for %%F in ("%SYSPREP_DIR%\Panther\setuperr.log") do if %%~zF gtr 0 set "HAS_ERR_LOG=1"
)

if "!SP_EXIT!" neq "0" set "HAS_ERR_LOG=1"

if "!HAS_ERR_LOG!" equ "1" (
    echo.
    echo ============================================================================
    echo  [CRITICAL ERROR] Sysprep failed or logged errors (exit code !SP_EXIT!).
    echo  IMPORTANT: Do NOT re-run Sysprep on a failed image. Restore your VM
    echo             snapshot or redeploy the base ISO after resolving the cause:
    echo ============================================================================
    call :RunPayload DecodeErrors
    echo.
    popd >nul 2>&1
    pause
    if "!SP_EXIT!" equ "0" exit /b 9
    exit /b !SP_EXIT!
)

popd >nul 2>&1
exit /b 0

:RunPayload
set "PS_ACTION=%~1"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { $c=[IO.File]::ReadAllText($env:SCRIPT_PATH); $b='::===PS_'+'PAYLOAD_BEGIN==='; $e='::===PS_'+'PAYLOAD_END==='; $i=$c.IndexOf($b); $j=$c.IndexOf($e); if ($i -lt 0 -or $j -le $i) { throw 'Embedded payload markers not found.' }; $code=$c.Substring($i+$b.Length,$j-$i-$b.Length); & ([scriptblock]::Create($code)) -Action $env:PS_ACTION } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
exit /b !errorlevel!

::===PS_PAYLOAD_BEGIN===
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('PreSysprep', 'DecodeErrors')]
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

if ($Action -eq 'DecodeErrors') {
    $nativeSysprepDir = Join-Path $env:WINDIR 'System32\Sysprep'
    $candidateLogs = @(
        (Join-Path $nativeSysprepDir 'Panther\setuperr.log'),
        (Join-Path $env:WINDIR 'Panther\setuperr.log'),
        (Join-Path $env:WINDIR 'Panther\UnattendGC\setuperr.log')
    )
    $errLog = $null
    foreach ($candidate in $candidateLogs) {
        if (Test-Path $candidate) { $errLog = $candidate; break }
    }
    if ($null -eq $errLog) {
        Write-Host ('  setuperr.log was not found in ' + ($candidateLogs -join ', ') + '.') -ForegroundColor Yellow
        exit 0
    }
    $lines = @(Get-Content -Path $errLog -Tail 20 -ErrorAction SilentlyContinue)
    $raw = $lines -join "`n"
    Write-Host ('--- Recent setuperr.log Entries (' + $errLog + ') ---') -ForegroundColor Yellow
    foreach ($line in $lines) { Write-Host ('  ' + $line) -ForegroundColor Gray }
    Write-Host ''
    Write-Host '--- Automated HRESULT Error Diagnosis ---' -ForegroundColor Cyan
    $matchedAny = $false
    if ($raw -match '0x80073cf2|0x3cf2|not provisioned for all users') {
        $matchedAny = $true
        Write-Host '  [0x80073cf2 - AppX Package Provisioning Mismatch (KB2769827)]' -ForegroundColor Red
        Write-Host '  FIX (Win 10 1809+ / Win 11): Remove-AppxPackage -AllUsers -Package "<PackageFullName>"' -ForegroundColor Cyan
        Write-Host '  FIX (Win 10 1507-1803)     : Remove-AppxPackage -Package "<PackageFullName>"' -ForegroundColor Cyan
    }
    if ($raw -match '0x80310039|BdeSysprep') {
        $matchedAny = $true
        Write-Host '  [0x80310039 - BitLocker / Automatic Device Encryption Active]' -ForegroundColor Red
        Write-Host ('  FIX: Run manage-bde -off ' + $env:SystemDrive + ' and verify 0.0% Fully Decrypted via manage-bde -status.') -ForegroundColor Yellow
    }
    if ($raw -match '0x80070005') {
        $matchedAny = $true
        Write-Host '  [0x80070005 - Access Denied]' -ForegroundColor Red
        Write-Host '  FIX: Remove third-party AV/EDR agents and run interactively as local Administrator.' -ForegroundColor Yellow
    }
    if ($raw -match '0x80070020') {
        $matchedAny = $true
        Write-Host '  [0x80070020 - File In Use / Sharing Violation]' -ForegroundColor Red
        Write-Host '  FIX: Reboot into Audit Mode offline and run Run-Sysprep-24H2-And-Older.cmd immediately at login.' -ForegroundColor Yellow
    }
    if ($raw -match 'Rearm|0xc004d307') {
        $matchedAny = $true
        Write-Host '  [0xC004D307 - Activation Rearm / Generalize Limit (1,001 max on Win 10/11)]' -ForegroundColor Red
        Write-Host '  FIX: Rebuild the reference image from a clean Windows 10/11 ISO.' -ForegroundColor Yellow
    }
    if ($raw -match '0x80070002|Validate_Upgrade') {
        $matchedAny = $true
        Write-Host '  [0x80070002 - Missing Component or Unsupported Upgraded OS (< Win 10 1607)]' -ForegroundColor Red
        Write-Host '  FIX: Inspect setupact.log before the error timestamp and rebuild from clean ISO.' -ForegroundColor Yellow
    }
    if (-not $matchedAny) {
        Write-Host ('  Review setuperr.log above and ' + (Join-Path $nativeSysprepDir 'Panther\setupact.log') + '.') -ForegroundColor Yellow
    }
    exit 0
}

# PreSysprep Mode (Compatibility Track: Builds 10240-26100)
$cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$os = $null
try { $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop } catch { $os = $null }
$caption = [string](Get-SafeProperty -InputObject $os -PropertyName 'Caption' -DefaultValue '')
if ([string]::IsNullOrWhiteSpace($caption)) { $caption = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ProductName' -DefaultValue 'Microsoft Windows') }
$editionId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'EditionID' -DefaultValue 'Unknown')
$displayVer = [string](Get-SafeProperty -InputObject $cv -PropertyName 'DisplayVersion' -DefaultValue '')
$releaseId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ReleaseId' -DefaultValue '')
$cimBuild = [string](Get-SafeProperty -InputObject $os -PropertyName 'BuildNumber' -DefaultValue ([string][System.Environment]::OSVersion.Version.Build))
$buildStr = [string](Get-SafeProperty -InputObject $cv -PropertyName 'CurrentBuildNumber' -DefaultValue $cimBuild)
$buildInt = 0
if (-not [int]::TryParse($buildStr, [ref]$buildInt)) { $buildInt = [System.Environment]::OSVersion.Version.Build }
$featureVersion = if (-not [string]::IsNullOrWhiteSpace($displayVer)) {
    $displayVer
} elseif (-not [string]::IsNullOrWhiteSpace($releaseId)) {
    $releaseId
} else {
    'Build-' + $buildInt
}
$arch = [string](Get-SafeProperty -InputObject $os -PropertyName 'OSArchitecture' -DefaultValue $env:PROCESSOR_ARCHITECTURE)
$sysDrive = $env:SystemDrive

# CHECK 1: OS Build (10240-26100), Upgrade Eligibility, Edition, Interactive Admin, AD/Entra ID & Audit Mode
Write-Host '[CHECK 1/8] Verifying OS build (10240-26100), interactive Admin, Workgroup/Entra ID, Audit Mode & Profiles...'
Write-Host ('      - Detected OS      : ' + $caption + ' (' + $featureVersion + ', Build ' + $buildInt + ', ' + $arch + ')')
Write-Host ('      - EditionID        : ' + $editionId)

if ($buildInt -lt 10240) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Unsupported Windows build (' + $buildInt + '). Requires Windows 10 1507 (10240) or newer.')
    exit 3
}
if ($buildInt -ge 26200) {
    Write-GateStatus -Level 'WARN' -Message ('Windows 11 25H2+ detected (Build ' + $buildInt + ', ' + $featureVersion + ').')
    Write-Host '       RECOMMENDED : Use the Main Standalone script in scripts\Run-Sysprep.cmd.' -ForegroundColor Cyan
    $contNew = Read-Host '       Continue using the 24H2-and-older compatibility script anyway? [Y/N]'
    if ($contNew -notmatch '^[Yy]$') {
        Write-GateStatus -Level 'BLOCKED' -Message 'Operator opted to switch to Main 25H2+ Standalone script.'
        exit 3
    }
}
if (Test-Path 'HKLM:\SYSTEM\Setup\Upgrade') {
    if ($buildInt -lt 14393) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Upgraded OS detected on Build ' + $buildInt + '. Sysprep /generalize is unsupported on upgraded images < Windows 10 1607 (14393).')
        exit 3
    } else {
        Write-GateStatus -Level 'WARN' -Message 'In-place OS upgrade marker detected (HKLM\SYSTEM\Setup\Upgrade). Supported >= 1607, clean ISO recommended.'
    }
}
if ($editionId -match 'Home|Core') {
    Write-GateStatus -Level 'WARN' -Message ('Windows Home/Core edition detected (' + $editionId + '). Autopilot & Store GPO unsupported.')
    $reply = Read-Host '       Continue non-Autopilot Home Sysprep workflow? [Y/N]'
    if ($reply -notmatch '^[Yy]$') {
        Write-GateStatus -Level 'BLOCKED' -Message 'Operator aborted on Windows Home/Core edition.'
        exit 3
    }
}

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
if ($imgState -eq 'IMAGE_STATE_COMPLETE' -or ($auditBoot -ne 1 -and $imgState -notmatch 'AUDIT')) {
    Write-GateStatus -Level 'BLOCKED' -Message ('System is NOT in Audit Mode (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')
    exit 4
}

$spStat = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -ErrorAction SilentlyContinue
$cleanupState = Get-SafeProperty -InputObject $spStat -PropertyName 'CleanupState' -DefaultValue $null
$genState = Get-SafeProperty -InputObject $spStat -PropertyName 'GeneralizationState' -DefaultValue $null
if ($null -ne $cleanupState -and $cleanupState -ne 2) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Prior incomplete Sysprep detected (CleanupState=' + $cleanupState + ', expected 2). Restore clean VM snapshot.')
    exit 4
}
if ($null -ne $genState -and $genState -ne 7) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Incomplete Sysprep GeneralizationState detected (GeneralizationState=' + $genState + ', expected 7). Restore clean VM snapshot.')
    exit 4
}

$usersPath = Join-Path $sysDrive 'Users'
$standardFolders = @('Administrator', 'Default', 'Default User', 'Public', 'All Users')
$stray = @(Get-ChildItem -Path $usersPath -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $standardFolders })
if ($stray.Count -gt 0) {
    Write-GateStatus -Level 'WARN' -Message ('Extra user profile folders in ' + $usersPath + ': ' + ((@($stray | ForEach-Object { $_.Name })) -join ', '))
}
Write-GateStatus -Level 'PASS' -Message ('Interactive Admin, Workgroup, Audit Mode, and Sysprep health verified (AuditBoot=' + $auditBoot + ', ImageState=' + $imgState + ').')

# CHECK 2: Offline Network Isolation (3-Tier Fallback)
Write-Host '[CHECK 2/8] Verifying network is physically disconnected (NO INTERNET / NO ROUTED IP)...'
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
        $activeBlockers.Add('Physical NIC Up: ' + $nic.Name)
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
        $activeBlockers.Add('Routed Gateway (' + $route.DestinationPrefix + ' -> ' + $route.NextHop + ') via ' + $alias)
    }
} catch { $checkedRoutes = $false }
$checkedCim = $false
if (-not $checkedRoutes) {
    try {
        $cimConfigs = @(Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = True' -ErrorAction Stop | Where-Object { $null -ne $_.DefaultIPGateway -and @($_.DefaultIPGateway).Count -gt 0 })
        $checkedCim = $true
        foreach ($cfg in $cimConfigs) { $activeBlockers.Add('Default IP Gateway (' + (@($cfg.DefaultIPGateway) -join ', ') + ') via ' + $cfg.Description) }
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
                $activeBlockers.Add('Active Gateway (' + ($gws -join ', ') + ') via ' + $ni.Name)
            }
        }
    } catch { }
}
if ($activeBlockers.Count -gt 0) {
    Write-GateStatus -Level 'BLOCKED' -Message 'Active network connection or routed gateway detected! Disconnect before Sysprep.'
    foreach ($item in @($activeBlockers | Select-Object -Unique)) { Write-Host ('          - ' + $item) -ForegroundColor Yellow }
    exit 7
}
Write-GateStatus -Level 'PASS' -Message 'Network is disconnected (no active physical NIC or routed default gateway).'

# CHECK 3: BitLocker 3-Tier Gate (empty-array safe)
Write-Host '[CHECK 3/8] Verifying all fixed volumes are FullyDecrypted (BdeSysprep 0x80310039 gate)...'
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

# CHECK 4: Servicing, Disk Space & Pending Reboots
Write-Host '[CHECK 4/8] Checking servicing locks, free disk space, and pending reboots...'
$driveName = $sysDrive.TrimEnd(':')
try { $freeBytes = (Get-PSDrive -Name $driveName -ErrorAction Stop).Free } catch { $freeBytes = (New-Object System.IO.DriveInfo($sysDrive)).AvailableFreeSpace }
$freeGB = [math]::Round($freeBytes / 1GB, 2)
if ($freeGB -lt 5) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Low free space on ' + $sysDrive + ' (' + $freeGB + ' GB free; minimum 5 GB required).')
    exit 5
}
if (@(Get-Process -Name 'TiWorker', 'TrustedInstaller' -ErrorAction SilentlyContinue).Count -gt 0) {
    Write-GateStatus -Level 'BLOCKED' -Message 'Windows Modules Installer (TiWorker / TrustedInstaller) is actively running. Wait for servicing to finish.'
    exit 5
}
foreach ($rk in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')) {
    if (Test-Path $rk) {
        Write-GateStatus -Level 'BLOCKED' -Message ('Pending OS reboot detected (' + $rk + '). Reboot offline in Audit Mode first.')
        exit 5
    }
}
$smProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction SilentlyContinue
$pfro = Get-SafeProperty -InputObject $smProp -PropertyName 'PendingFileRenameOperations' -DefaultValue $null
if ($null -ne $pfro -and @($pfro | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count -gt 0) {
    Write-GateStatus -Level 'WARN' -Message 'PendingFileRenameOperations entries exist. Recommended: reboot once offline before Sysprep.'
}
Write-GateStatus -Level 'PASS' -Message ('Free disk space: ' + $freeGB + ' GB on ' + $sysDrive + '; servicing idle and no pending OS reboots.')

# CHECK 5: Third-Party Endpoint Security Agents
Write-Host '[CHECK 5/8] Checking for pre-installed third-party AV/EDR security agents...'
$foundAv = New-Object System.Collections.Generic.List[string]
$builtInDefender = @('Windows Defender', 'Microsoft Defender Antivirus')
try {
    foreach ($prod in @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)) {
        $name = [string](Get-SafeProperty -InputObject $prod -PropertyName 'displayName' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($name) -and ($name -notin $builtInDefender)) { $foundAv.Add($name) }
    }
} catch { }
if ($foundAv.Count -gt 0) {
    Write-GateStatus -Level 'BLOCKED' -Message ('Third-party endpoint security agent(s) detected: ' + ((@($foundAv | Select-Object -Unique)) -join ', '))
    Write-Host '          REMEDIATION : Uninstall third-party AV/EDR/RMM agents before Sysprep; deploy via MDM/Autopilot.' -ForegroundColor Yellow
    exit 5
}
Write-GateStatus -Level 'PASS' -Message 'No third-party AV/EDR security agents detected in golden image.'

# CHECK 6: Store / Sideloaded AppX Provisioning Parity (0x80073cf2 / KB2769827, Build-Aware)
Write-Host '[CHECK 6/8] Auditing Store and sideloaded AppX parity across all users (0x80073cf2)...'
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
        $remCmd = if ($buildInt -ge 17763) {
            'Remove-AppxPackage -AllUsers -Package "<PackageFullName>"'
        } else {
            'Remove-AppxPackage -Package "<PackageFullName>" (Windows 10 < 1809 does not support -AllUsers)'
        }
        Write-GateStatus -Level 'BLOCKED' -Message 'AppX provisioning mismatch detected (will cause Sysprep 0x80073cf2 / KB2769827):'
        foreach ($b in @($bad | Select-Object -Unique)) { Write-Host ('          - ' + $b) -ForegroundColor Yellow }
        Write-Host ('          REMEDIATION : ' + $remCmd) -ForegroundColor Cyan
        exit 6
    }
    Write-GateStatus -Level 'PASS' -Message 'All user-installed removable AppX packages match the provisioned baseline.'
}

exit 0
::===PS_PAYLOAD_END===
