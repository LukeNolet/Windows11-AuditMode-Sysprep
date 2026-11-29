@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.2.0

:: ============================================================================
::  0. RESOLVE 64-BIT SYSTEM PATHS & PROMPTED UAC ELEVATION (Y/N)
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [WARNING] This script was NOT launched as Administrator.
    echo           Administrator privileges are required to lock the Microsoft Store
    echo           AutoDownload policy and inspect system/Sysprep readiness.
    echo.
    choice /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N]: "
    if errorlevel 2 (
        echo.
        echo [ABORTED] Elevation declined or timed out. Right-click the script and select
        echo           "Run as administrator" when ready.
        pause
        exit /b 1
    )
    set "SCRIPT_PATH=%~f0"
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
      "Set-StrictMode -Version 2.0; try { $wd = Split-Path -Parent $env:SCRIPT_PATH; Start-Process -FilePath $env:SCRIPT_PATH -WorkingDirectory $wd -Verb RunAs } catch { exit 1 }"
    if %errorlevel% neq 0 (
        echo [ERROR] UAC elevation prompt was cancelled or failed.
        pause
        exit /b 1
    )
    exit /b 0
)

title RUN IMMEDIATELY - NO INTERNET - AUDIT MODE START CHECK
echo ============================================================================
echo  [RUN IMMEDIATELY] [NO INTERNET ALLOWED] AUDIT MODE STARTUP CHECK
echo  Purpose : Block Store Auto-Updates, Verify Offline State, Check OS Edition,
echo            Sysprep State, AppX Parity, Secure Boot Keys, TPM 2.0 ^& Security
echo ============================================================================
echo.

:: ============================================================================
::  1. IMMEDIATE ACTION: BLOCK MICROSOFT STORE AUTO-DOWNLOADS (REG_DWORD = 2)
:: ============================================================================
echo [STEP 1/8] Blocking Microsoft Store automatic updates (AutoDownload = 2)...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "try { " ^
  "  $p = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'; " ^
  "  if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }; " ^
  "  New-ItemProperty -Path $p -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force | Out-Null; " ^
  "  $verify = (Get-ItemProperty -Path $p -Name 'AutoDownload' -ErrorAction Stop).AutoDownload; " ^
  "  if ($verify -ne 2) { throw 'Registry value did not persist after write.' }; " ^
  "  Write-Host '[PASS] Microsoft Store AutoDownload blocked and verified (DWORD = 2).' -ForegroundColor Green; exit 0 " ^
  "} catch { " ^
  "  Write-Host ('[ERROR] Failed to lock WindowsStore AutoDownload policy: ' + $_.Exception.Message) -ForegroundColor Red; " ^
  "  Write-Host '        ACTION: Ensure you are running as local Administrator and policy ACLs are writable.' -ForegroundColor Yellow; " ^
  "  exit 1 " ^
  "}"
if %errorlevel% neq 0 (
    pause
    exit /b 1
)

:: ============================================================================
::  2. NETWORK DISCONNECTION CHECK (PHYSICAL LINK & DEFAULT GATEWAY CHECK)
:: ============================================================================
echo [STEP 2/8] Verifying network is disconnected (NO INTERNET / NO ROUTED IP)...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$physUp = @(); " ^
  "try { " ^
  "  $physUp = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' }); " ^
  "} catch { }; " ^
  "$hasGateway = $false; " ^
  "try { " ^
  "  $routes = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0','::/0' -ErrorAction Stop | Where-Object { $_.NextHop -ne '0.0.0.0' -and $_.NextHop -ne '::' }); " ^
  "  if ($routes.Count -gt 0) { $hasGateway = $true } " ^
  "} catch { " ^
  "  $cimGw = @(Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = True' -ErrorAction SilentlyContinue | Where-Object { $_.DefaultIPGateway }); " ^
  "  if ($cimGw.Count -gt 0) { $hasGateway = $true } " ^
  "}; " ^
  "if ($physUp.Count -gt 0 -or $hasGateway) { " ^
  "  Write-Host '[BLOCKED] Active network connection detected! Disconnect BEFORE proceeding.' -ForegroundColor Red; " ^
  "  foreach ($a in $physUp) { Write-Host ('          - Active Adapter : ' + $a.Name + ' (' + $a.InterfaceDescription + ')') -ForegroundColor Yellow }; " ^
  "  Write-Host '          WHY THIS MATTERS : If Windows goes online before Store updates are blocked or' -ForegroundColor Gray; " ^
  "  Write-Host '                             unwanted cloud apps sync, Sysprep will fail with 0x80073cf2.' -ForegroundColor Gray; " ^
  "  Write-Host '          ACTION REQUIRED  : 1. Unplug Ethernet / USB-C dock network cable.' -ForegroundColor Cyan; " ^
  "  Write-Host '                             2. Turn OFF Wi-Fi (or enable Airplane Mode).' -ForegroundColor Cyan; " ^
  "  Write-Host '                             3. Re-run this script to confirm offline state.' -ForegroundColor Cyan; " ^
  "  exit 2 " ^
  "} else { " ^
  "  Write-Host '[PASS] Network is disconnected (no active physical NIC or default gateway).' -ForegroundColor Green; exit 0 " ^
  "}"
if %errorlevel% neq 0 (
    pause
    exit /b 2
)

:: ============================================================================
::  3. OS EDITION & AUTOPILOT COMPATIBILITY CHECK
:: ============================================================================
echo [STEP 3/8] Verifying Windows 11 edition supports Autopilot and Sysprep...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$os = Get-CimInstance -ClassName Win32_OperatingSystem; " ^
  "$cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue; " ^
  "$ed = if ($null -ne $cv) { $cv.EditionID } else { 'Unknown' }; " ^
  "$ver = if ($null -ne $cv) { $cv.DisplayVersion } else { 'Unknown' }; " ^
  "Write-Host ('      - Detected OS      : ' + $os.Caption + ' (' + $ver + ', Build ' + $os.BuildNumber + ')'); " ^
  "if ($ed -match 'Home|Core') { " ^
  "  Write-Host ('[BLOCKED] Windows Home/Core edition detected (' + $ed + ').') -ForegroundColor Red; " ^
  "  Write-Host '          WHY THIS MATTERS : Windows Autopilot will NOT trigger on Home editions.' -ForegroundColor Gray; " ^
  "  Write-Host '          ACTION REQUIRED  : Upgrade to Pro/Enterprise via changepk.exe or install Pro ISO.' -ForegroundColor Yellow; " ^
  "  exit 3 " ^
  "}; " ^
  "Write-Host ('[PASS] Edition (' + $ed + ') is Autopilot-compatible.') -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 3
)

:: ============================================================================
::  4. SYSPREP STATE, BITLOCKER, STRAY PROFILES & PRE-EXISTING APPX CHECK
:: ============================================================================
echo [STEP 4/8] Checking Sysprep state (Admin, Audit Mode, BitLocker, Profiles, AppX)...
whoami | findstr /i "nt authority\system" >nul 2>&1
if %errorlevel% equ 0 (
    echo [BLOCKED] Running as NT AUTHORITY\SYSTEM.
    echo           ACTION: Log into the interactive Administrator desktop in Audit Mode.
    pause
    exit /b 4
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$cs = Get-CimInstance -ClassName Win32_ComputerSystem; " ^
  "if ($cs.PartOfDomain) { " ^
  "  Write-Host '[BLOCKED] Machine is joined to an AD domain. Disjoin to Workgroup before Sysprep.' -ForegroundColor Red; exit 4 " ^
  "}; " ^
  "$auditProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status' -Name 'AuditBoot' -ErrorAction SilentlyContinue; " ^
  "$audit = if ($null -ne $auditProp) { $auditProp.AuditBoot } else { $null }; " ^
  "$imgProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -Name 'ImageState' -ErrorAction SilentlyContinue; " ^
  "$imgState = if ($null -ne $imgProp) { $imgProp.ImageState } else { '' }; " ^
  "if ($imgState -eq 'IMAGE_STATE_COMPLETE') { " ^
  "  Write-Host '[BLOCKED] ImageState is IMAGE_STATE_COMPLETE (OOBE was already completed).' -ForegroundColor Red; " ^
  "  Write-Host '          ACTION: Re-enter Audit Mode (sysprep /audit) or redeploy a clean base image.' -ForegroundColor Yellow; " ^
  "  exit 4 " ^
  "} elseif ($audit -ne 1 -and $imgState -notmatch 'AUDIT|UNDEPLOYABLE') { " ^
  "  Write-Host ('[WARN] Unexpected setup state (AuditBoot=' + $audit + ', ImageState=' + $imgState + ').') -ForegroundColor Yellow " ^
  "} else { " ^
  "  Write-Host ('[PASS] Audit Mode active (AuditBoot=' + $audit + ', ImageState=' + $imgState + ').') -ForegroundColor Green " ^
  "}; " ^
  "$spStat = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -ErrorAction SilentlyContinue; " ^
  "if ($null -ne $spStat -and $spStat.CleanupState -ne 2) { " ^
  "  Write-Host ('[BLOCKED] Prior incomplete Sysprep detected (CleanupState=' + $spStat.CleanupState + ').') -ForegroundColor Red; " ^
  "  Write-Host '          ACTION: Restore your VM snapshot or re-image from clean ISO; do not reuse broken state.' -ForegroundColor Yellow; " ^
  "  exit 4 " ^
  "}; " ^
  "try { " ^
  "  Import-Module BitLocker -ErrorAction Stop; " ^
  "  $enc = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object { ($_.VolumeType -eq 'OperatingSystem' -or $_.VolumeType -eq 'FixedData') -and ($_.VolumeStatus -ne 'FullyDecrypted' -or $_.ProtectionStatus -eq 'On' -or $_.ProtectionStatus -eq 1) }); " ^
  "  if ($enc.Count -gt 0) { " ^
  "    Write-Host '[BLOCKED] BitLocker / Windows 11 Device Encryption is active or suspended on a fixed drive.' -ForegroundColor Red; " ^
  "    Write-Host '          WHY THIS MATTERS : BdeSysprep.dll fails with 0x80310039 unless all drives are FullyDecrypted.' -ForegroundColor Gray; " ^
  "    Write-Host '          ACTION REQUIRED  : Run manage-bde -off C: and wait for 0.0% encryption before Sysprep.' -ForegroundColor Yellow; " ^
  "    exit 4 " ^
  "  } " ^
  "} catch { " ^
  "  $bde = manage-bde -status 2>&1 | Out-String; " ^
  "  if ($bde -match 'Fully Encrypted|Used Space Only Encrypted|Encryption in Progress|Decryption in Progress|Waiting for Activation|Protection On') { " ^
  "    Write-Host '[BLOCKED] Active or pending BitLocker/Device Encryption detected via manage-bde.' -ForegroundColor Red; " ^
  "    Write-Host '          ACTION REQUIRED  : Run manage-bde -off C: and wait until Fully Decrypted.' -ForegroundColor Yellow; " ^
  "    exit 4 " ^
  "  } " ^
  "}; " ^
  "$stray = @(Get-ChildItem -Path 'C:\Users' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin @('Administrator','Default','Default User','Public','All Users') }); " ^
  "if ($stray.Count -gt 0) { " ^
  "  Write-Host ('[WARN] Extra user profile folders in C:\Users: ' + (($stray | ForEach-Object { $_.Name }) -join ', ')) -ForegroundColor Yellow; " ^
  "  Write-Host '       ACTION: Delete unused local accounts via sysdm.cpl -> User Profiles before Sysprep.' -ForegroundColor Gray " ^
  "}; " ^
  "Import-Module Appx -ErrorAction SilentlyContinue; " ^
  "Import-Module Dism -ErrorAction SilentlyContinue; " ^
  "$prov = @{}; " ^
  "Get-AppxProvisionedPackage -Online | ForEach-Object { $v = $null; if ([Version]::TryParse($_.Version, [ref]$v)) { $prov[$_.DisplayName] = $v } }; " ^
  "$bad = New-Object System.Collections.Generic.List[string]; " ^
  "Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -eq 'Store' } | ForEach-Object { " ^
  "  $inst = $false; foreach ($u in $_.PackageUserInformation) { if ($u.InstallState -eq 'Installed' -or $u.ToString() -match '\[Installed\]') { $inst = $true; break } }; " ^
  "  if ($inst) { " ^
  "    $pv = $null; [void][Version]::TryParse($_.Version, [ref]$pv); " ^
  "    if (-not $prov.ContainsKey($_.Name) -or ($null -ne $pv -and $pv -gt $prov[$_.Name])) { $bad.Add($_.PackageFullName) } " ^
  "  } " ^
  "}; " ^
  "if ($bad.Count -gt 0) { " ^
  "  Write-Host '[WARN] Pre-existing Store AppX mismatch detected (will block Run-Sysprep.cmd with 0x80073cf2):' -ForegroundColor Yellow; " ^
  "  foreach ($b in ($bad | Select-Object -Unique)) { Write-Host ('       - ' + $b) -ForegroundColor Gray }; " ^
  "  Write-Host '       FIX: Remove-AppxPackage -AllUsers -Package \"<PackageFullName>\"' -ForegroundColor Cyan " ^
  "}; " ^
  "Write-Host '[PASS] Workgroup, Sysprep health, and FullyDecrypted volume checks passed.' -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 4
)

:: ============================================================================
::  5. SERVICING LOCKS, PENDING REBOOTS & FREE DISK SPACE CHECK
:: ============================================================================
echo [STEP 5/8] Checking servicing processes, pending reboots, and free disk space...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$drv = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':')); " ^
  "$freeGB = [math]::Round($drv.Free / 1GB, 2); " ^
  "if ($freeGB -lt 5) { " ^
  "  Write-Host ('[BLOCKED] Low free space on ' + $env:SystemDrive + ' (' + $freeGB + ' GB; minimum 5 GB required).') -ForegroundColor Red; exit 5 " ^
  "}; " ^
  "if (Get-Process -Name 'TiWorker','TrustedInstaller' -ErrorAction SilentlyContinue) { " ^
  "  Write-Host '[WARN] TiWorker/TrustedInstaller is actively running. Let servicing finish before Sysprep.' -ForegroundColor Yellow " ^
  "}; " ^
  "if ((Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')) { " ^
  "  Write-Host '[WARN] Pending OS reboot detected. Reboot in Audit Mode (staying offline) before running Sysprep.' -ForegroundColor Yellow " ^
  "}; " ^
  "$pfroProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue; " ^
  "if ($null -ne $pfroProp -and $pfroProp.PendingFileRenameOperations) { " ^
  "  Write-Host '[INFO] PendingFileRenameOperations entries present in registry (reboot before Sysprep if drivers were updated).' -ForegroundColor Gray " ^
  "}; " ^
  "Write-Host ('[PASS] Free space: ' + $freeGB + ' GB on ' + $env:SystemDrive + '.') -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 5
)

:: ============================================================================
::  6. SECURE BOOT CERTIFICATES (2011 / 2023), SETUPMODE & TPM 2.0 CHECK
:: ============================================================================
echo [STEP 6/8] Verifying UEFI Secure Boot, 2011/2023 certificates, and TPM 2.0...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "Import-Module SecureBoot -ErrorAction SilentlyContinue; " ^
  "try { $sb = Confirm-SecureBootUEFI } catch { " ^
  "  Write-Host '[WARN] Secure Boot unsupported or Legacy/CSM boot detected.' -ForegroundColor Yellow; " ^
  "  Write-Host '       ACTION: Switch BIOS from Legacy/CSM to UEFI Native and enable Secure Boot.' -ForegroundColor Gray; exit 0 " ^
  "}; " ^
  "if (-not $sb) { " ^
  "  Write-Host '[WARN] Secure Boot is DISABLED in UEFI firmware.' -ForegroundColor Yellow; " ^
  "  Write-Host '       ACTION: Enable Secure Boot in UEFI/BIOS settings before deployment.' -ForegroundColor Gray " ^
  "} else { " ^
  "  Write-Host '[PASS] Secure Boot is ENABLED.' -ForegroundColor Green " ^
  "}; " ^
  "try { " ^
  "  $sm = (Get-SecureBootUEFI -Name SetupMode).Bytes[0]; " ^
  "  if ($sm -ne 0) { " ^
  "    Write-Host '[WARN] SetupMode = 1 (Keys not in User/Deployed mode).' -ForegroundColor Yellow; " ^
  "    Write-Host '       ACTION: Restore factory Secure Boot keys in BIOS before enrolling 2023 keys.' -ForegroundColor Gray " ^
  "  } " ^
  "} catch { }; " ^
  "try { " ^
  "  $dbBytes = (Get-SecureBootUEFI -Name db).Bytes; " ^
  "  $dbText  = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes); " ^
  "  $has2011 = $dbText -match 'Microsoft Windows Production PCA 2011'; " ^
  "  $has2023 = $dbText -match 'Windows UEFI CA 2023'; " ^
  "  Write-Host ('      - 2011 Cert : ' + $(if ($has2011) {'PRESENT'} else {'MISSING'})) -ForegroundColor $(if ($has2011) {'Green'} else {'Yellow'}); " ^
  "  Write-Host ('      - 2023 Key  : ' + $(if ($has2023) {'PRESENT'} else {'MISSING (Enroll 2023 key on target hardware)'})) -ForegroundColor $(if ($has2023) {'Green'} else {'Yellow'}); " ^
  "} catch { " ^
  "  Write-Host '[WARN] Could not read UEFI db variable.' -ForegroundColor Yellow " ^
  "}; " ^
  "try { " ^
  "  $tpm = Get-Tpm -ErrorAction Stop; " ^
  "  Write-Host ('      - TPM 2.0   : Present=' + $tpm.TpmPresent + ' | Ready=' + $tpm.TpmReady) -ForegroundColor $(if ($tpm.TpmPresent -and $tpm.TpmReady) {'Green'} else {'Yellow'}); " ^
  "  if (-not ($tpm.TpmPresent -and $tpm.TpmReady)) { " ^
  "    Write-Host '       ACTION: Enable/initialize TPM 2.0 in BIOS or via Initialize-Tpm for Autopilot.' -ForegroundColor Gray " ^
  "  } " ^
  "} catch { }"

:: ============================================================================
::  7. ENDPOINT SECURITY / MANAGEMENT AGENT UUID CONTAMINATION CHECK
:: ============================================================================
echo [STEP 7/8] Checking for Endpoint Security / Management agents that could clone IDs...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$found = New-Object System.Collections.Generic.List[string]; " ^
  "try { " ^
  "  Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop | ForEach-Object { " ^
  "    if ($_.displayName -and $_.displayName -ne 'Windows Defender') { $found.Add($_.displayName) } " ^
  "  } " ^
  "} catch { }; " ^
  "$tpProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -Name 'TamperProtection' -ErrorAction SilentlyContinue; " ^
  "$tp = if ($null -ne $tpProp) { $tpProp.TamperProtection } else { $null }; " ^
  "if ($found.Count -gt 0) { " ^
  "  Write-Host ('[WARNING] Third-party Endpoint Security detected: ' + ($found -join ', ')) -ForegroundColor Red; " ^
  "  Write-Host '          RISK 1 : Tamper protection can block registry edits, driver installs, or Sysprep.' -ForegroundColor Yellow; " ^
  "  Write-Host '          RISK 2 : Capturing an image with RMM/EDR agents installed clones the same' -ForegroundColor Yellow; " ^
  "  Write-Host '                   agent UUID across all endpoints, causing duplicate portal records.' -ForegroundColor Yellow; " ^
  "  Write-Host '          ACTION : Uninstall endpoint agents before running Run-Sysprep.cmd; deploy them' -ForegroundColor Cyan; " ^
  "  Write-Host '                   automatically via MDM / Autopilot after imaging.' -ForegroundColor Cyan " ^
  "} else { " ^
  "  Write-Host '[PASS] No third-party AV/EDR security agents detected.' -ForegroundColor Green " ^
  "}; " ^
  "if ($tp -eq 5 -or $tp -eq 1) { " ^
  "  Write-Host '[INFO] Windows Defender Tamper Protection is active (normal; does not block Sysprep).' -ForegroundColor Gray " ^
  "}"

:: ============================================================================
::  8. CLEAR WORKFLOW NEXT STEPS FOR TECHNICIAN
:: ============================================================================
echo.
echo ============================================================================
echo  [STEP 8/8] AUDIT MODE STARTUP CHECK COMPLETE - RECOMMENDED WORKFLOW:
echo ============================================================================
echo  1. Store AutoDownload is now LOCKED (2) to prevent 0x80073cf2 Appx errors.
echo  2. You may now connect Ethernet/Wi-Fi ONLY to run Windows Update and install
echo     OEM drivers (do NOT sign into Microsoft Store or install RMM/AV agents).
echo  3. Reboot as needed to finish all Windows Updates and driver installs.
echo  4. Once finished, DISCONNECT Ethernet/Wi-Fi completely.
echo  5. Run Run-Sysprep.cmd from USB (it removes AutoDownload=2 and generalizes).
echo ============================================================================
echo.
pause
