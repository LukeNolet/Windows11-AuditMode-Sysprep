@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.2.0

:: ============================================================================
::  0. RESOLVE 64-BIT SYSTEM PATHS & PROMPTED UAC ELEVATION (Y/N)
:: ============================================================================
set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "SYSPREP_DIR=%SYS_DIR%\Sysprep"

net session >nul 2>&1
if %errorlevel% neq 0 (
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

echo ============================================================================
echo  Windows 11 Sysprep Pre-Flight Validation, Cleanup ^& Generalize (PS 5.1)
echo ============================================================================
echo.

:: ============================================================================
::  PHASE 2: NON-DESTRUCTIVE PRE-FLIGHT SANITY CHECKS
:: ============================================================================

:: --- CHECK 1: Interactive Admin Context (Block NT AUTHORITY\SYSTEM) ---
echo [CHECK 1/8] Verifying interactive Administrator context...
whoami | findstr /i "nt authority\system" >nul 2>&1
if %errorlevel% equ 0 (
    echo [BLOCKED] Running as NT AUTHORITY\SYSTEM.
    echo           EXPLANATION: Microsoft documentation prohibits running Sysprep under
    echo                        LocalSystem because modern shell/AppX registration breaks.
    echo           REMEDIATION: Log into the Audit Mode Administrator desktop and run again.
    pause
    exit /b 1
)
echo [PASS] Interactive Administrator confirmed.

:: --- CHECK 2: Audit Mode, Workgroup, Sysprep State & Stray Profiles ---
echo [CHECK 2/8] Verifying Audit Mode, Workgroup status, and Sysprep health...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$cs = Get-CimInstance -ClassName Win32_ComputerSystem; " ^
  "if ($cs.PartOfDomain) { " ^
  "  Write-Host '[BLOCKED] Machine is joined to an Active Directory domain.' -ForegroundColor Red; " ^
  "  Write-Host '          REMEDIATION: Disjoin from domain (Workgroup only) and reboot before Sysprep.' -ForegroundColor Yellow; " ^
  "  exit 2 " ^
  "}; " ^
  "$auditProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status' -Name 'AuditBoot' -ErrorAction SilentlyContinue; " ^
  "$audit = if ($null -ne $auditProp) { $auditProp.AuditBoot } else { $null }; " ^
  "$imgProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -Name 'ImageState' -ErrorAction SilentlyContinue; " ^
  "$imgState = if ($null -ne $imgProp) { $imgProp.ImageState } else { '' }; " ^
  "if ($audit -ne 1 -and $imgState -notmatch 'AUDIT') { " ^
  "  Write-Host ('[BLOCKED] System is NOT in Audit Mode (AuditBoot=' + $audit + ', ImageState=' + $imgState + ').') -ForegroundColor Red; " ^
  "  Write-Host '          EXPLANATION: Generalizing outside Audit Mode captures active user profile state.' -ForegroundColor Gray; " ^
  "  Write-Host '          REMEDIATION: Reboot to OOBE and press Ctrl+Shift+F3 to enter Audit Mode.' -ForegroundColor Yellow; " ^
  "  exit 2 " ^
  "}; " ^
  "$spStat = Get-ItemProperty -Path 'HKLM:\SYSTEM\Setup\Status\SysprepStatus' -ErrorAction SilentlyContinue; " ^
  "if ($null -ne $spStat -and $spStat.CleanupState -ne 2) { " ^
  "  Write-Host ('[BLOCKED] Prior incomplete Sysprep detected (CleanupState=' + $spStat.CleanupState + ').') -ForegroundColor Red; " ^
  "  Write-Host '          REMEDIATION: Do NOT re-run Sysprep on a broken state. Roll back your VM snapshot or redeploy clean ISO.' -ForegroundColor Yellow; " ^
  "  exit 2 " ^
  "}; " ^
  "$stray = @(Get-ChildItem -Path 'C:\Users' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin @('Administrator','Default','Default User','Public','All Users') }); " ^
  "if ($stray.Count -gt 0) { " ^
  "  $names = ($stray | ForEach-Object { $_.Name }) -join ', '; " ^
  "  Write-Host ('[WARN] Extra user profile folders detected in C:\Users: ' + $names) -ForegroundColor Yellow; " ^
  "  Write-Host '       ACTION: Delete unused local accounts via sysdm.cpl -> User Profiles before capture.' -ForegroundColor Gray " ^
  "}; " ^
  "Write-Host ('[PASS] Workgroup machine in Audit Mode (ImageState: ' + $imgState + ').') -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 2
)

:: --- CHECK 3: BitLocker / Windows 11 Device Encryption (All Fixed Volumes) ---
echo [CHECK 3/8] Verifying all fixed volumes are FullyDecrypted (BdeSysprep gate)...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "try { " ^
  "  Import-Module BitLocker -ErrorAction Stop; " ^
  "  $vols = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object { $_.VolumeType -eq 'OperatingSystem' -or $_.VolumeType -eq 'FixedData' }); " ^
  "  foreach ($v in $vols) { " ^
  "    if ($v.VolumeStatus -ne 'FullyDecrypted' -or $v.ProtectionStatus -eq 'On' -or $v.ProtectionStatus -eq 1) { " ^
  "      Write-Host ('[BLOCKED] Volume ' + $v.MountPoint + ' is NOT FullyDecrypted (Status: ' + $v.VolumeStatus + ', Protection: ' + $v.ProtectionStatus + ').') -ForegroundColor Red; " ^
  "      Write-Host '          EXPLANATION: BdeSysprep.dll fails with 0x80310039 if any volume is encrypted or suspended.' -ForegroundColor Gray; " ^
  "      Write-Host ('          REMEDIATION: Run manage-bde -off ' + $v.MountPoint + ' and wait until Encryption Percentage reaches 0.0%.') -ForegroundColor Yellow; " ^
  "      exit 3 " ^
  "    } " ^
  "  }; " ^
  "  Write-Host '[PASS] All fixed volumes are FullyDecrypted.' -ForegroundColor Green; exit 0 " ^
  "} catch { " ^
  "  $bde = manage-bde -status 2>&1 | Out-String; " ^
  "  if ($bde -match 'Fully Encrypted|Used Space Only Encrypted|Encryption in Progress|Decryption in Progress|Waiting for Activation|Protection On') { " ^
  "    Write-Host '[BLOCKED] BitLocker encryption detected via manage-bde.' -ForegroundColor Red; " ^
  "    Write-Host '          REMEDIATION: Run manage-bde -off C: and wait for full decryption before Sysprep.' -ForegroundColor Yellow; " ^
  "    exit 3 " ^
  "  }; " ^
  "  Write-Host '[PASS] No active BitLocker volumes detected (manage-bde verified).' -ForegroundColor Green; exit 0 " ^
  "}"
if %errorlevel% neq 0 (
    pause
    exit /b 3
)

:: --- CHECK 4: Windows Servicing Locks, Disk Space & Pending Reboots ---
echo [CHECK 4/8] Checking servicing locks, free disk space, and pending reboots...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$sysDrive = Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':')); " ^
  "$freeGB = [math]::Round($sysDrive.Free / 1GB, 2); " ^
  "if ($freeGB -lt 5) { " ^
  "  Write-Host ('[BLOCKED] Low disk space on ' + $env:SystemDrive + ' (' + $freeGB + ' GB free; minimum 5 GB recommended).') -ForegroundColor Red; exit 4 " ^
  "}; " ^
  "if (Get-Process -Name 'TiWorker','TrustedInstaller' -ErrorAction SilentlyContinue) { " ^
  "  Write-Host '[BLOCKED] Windows Modules Installer (TiWorker/TrustedInstaller) is actively running.' -ForegroundColor Red; " ^
  "  Write-Host '          REMEDIATION: Wait 5-10 minutes for background servicing to finish, then retry.' -ForegroundColor Yellow; " ^
  "  exit 4 " ^
  "}; " ^
  "$rebootKeys = @( " ^
  "  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', " ^
  "  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired' " ^
  "); " ^
  "foreach ($k in $rebootKeys) { " ^
  "  if (Test-Path $k) { " ^
  "    Write-Host ('[BLOCKED] Pending OS reboot detected (' + $k + ').') -ForegroundColor Red; " ^
  "    Write-Host '          REMEDIATION: Reboot in Audit Mode to finalize updates/drivers, then re-run.' -ForegroundColor Yellow; " ^
  "    exit 4 " ^
  "  } " ^
  "}; " ^
  "$pfroProp = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue; " ^
  "if ($null -ne $pfroProp -and $pfroProp.PendingFileRenameOperations) { " ^
  "  Write-Host '[WARN] PendingFileRenameOperations entries exist (common after driver/MSI installs).' -ForegroundColor Yellow; " ^
  "  Write-Host '       RECOMMENDED: Reboot once in Audit Mode before running Sysprep so driver files commit cleanly.' -ForegroundColor Gray " ^
  "}; " ^
  "Write-Host ('[PASS] Servicing idle, no CBS/WU reboot pending, ' + $freeGB + ' GB free.') -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 4
)

:: --- CHECK 5: Third-Party Endpoint Security / Management UUID Check ---
echo [CHECK 5/8] Checking for pre-installed third-party AV/EDR security agents...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$agents = New-Object System.Collections.Generic.List[string]; " ^
  "try { " ^
  "  Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop | ForEach-Object { " ^
  "    if ($_.displayName -and $_.displayName -ne 'Windows Defender') { $agents.Add($_.displayName) } " ^
  "  } " ^
  "} catch { }; " ^
  "if ($agents.Count -gt 0) { " ^
  "  Write-Host ('[BLOCKED] Third-party security agent(s) detected in golden image: ' + ($agents -join ', ')) -ForegroundColor Red; " ^
  "  Write-Host '          EXPLANATION: Capturing an image with endpoint agents installed clones the same' -ForegroundColor Gray; " ^
  "  Write-Host '                       unique agent UUID across all devices, causing portal overwrites.' -ForegroundColor Gray; " ^
  "  Write-Host '          REMEDIATION: Uninstall third-party RMM/AV agents before capturing; deploy via MDM/Autopilot.' -ForegroundColor Yellow; " ^
  "  exit 5 " ^
  "}; " ^
  "Write-Host '[PASS] No third-party AV/EDR agent UUIDs detected in image.' -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 5
)

:: --- CHECK 6: Store / Appx Provisioning Parity Across All Users (0x80073cf2) ---
echo [CHECK 6/8] Auditing Store Appx packages for per-user mismatches (0x80073cf2)...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "Import-Module Appx -ErrorAction SilentlyContinue; " ^
  "Import-Module Dism -ErrorAction SilentlyContinue; " ^
  "$prov = @{}; " ^
  "Get-AppxProvisionedPackage -Online | ForEach-Object { " ^
  "  $v = $null; if ([Version]::TryParse($_.Version, [ref]$v)) { $prov[$_.DisplayName] = $v } " ^
  "}; " ^
  "$bad = New-Object System.Collections.Generic.List[string]; " ^
  "$allPkgs = @(Get-AppxPackage -AllUsers | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable -and $_.SignatureKind -eq 'Store' }); " ^
  "foreach ($pkg in $allPkgs) { " ^
  "  $isInstalled = $false; " ^
  "  foreach ($u in $pkg.PackageUserInformation) { " ^
  "    if ($u.InstallState -eq 'Installed' -or $u.ToString() -match '\[Installed\]') { $isInstalled = $true; break } " ^
  "  }; " ^
  "  if (-not $isInstalled) { continue }; " ^
  "  $pkgVer = $null; [void][Version]::TryParse($pkg.Version, [ref]$pkgVer); " ^
  "  if (-not $prov.ContainsKey($pkg.Name)) { " ^
  "    $bad.Add($pkg.PackageFullName + ' [Installed for user only - not provisioned]') " ^
  "  } elseif ($null -ne $pkgVer -and $pkgVer -gt $prov[$pkg.Name]) { " ^
  "    $bad.Add($pkg.PackageFullName + ' [User version ' + $pkgVer + ' > Provisioned ' + $prov[$pkg.Name] + ']') " ^
  "  } " ^
  "}; " ^
  "if ($bad.Count -gt 0) { " ^
  "  Write-Host '[BLOCKED] Store Appx mismatch detected (will cause Sysprep 0x80073cf2):' -ForegroundColor Red; " ^
  "  foreach ($b in ($bad | Select-Object -Unique)) { Write-Host ('          - ' + $b) -ForegroundColor Yellow }; " ^
  "  Write-Host ''; " ^
  "  Write-Host '          REMEDIATION (KB2769827): Run in elevated PowerShell:' -ForegroundColor Cyan; " ^
  "  Write-Host '          Remove-AppxPackage -AllUsers -Package \"<PackageFullName>\"' -ForegroundColor White; " ^
  "  exit 6 " ^
  "}; " ^
  "Write-Host '[PASS] All user-installed Store Appx packages match the provisioned baseline.' -ForegroundColor Green; exit 0"
if %errorlevel% neq 0 (
    pause
    exit /b 6
)

:: --- CHECK 7: Network Isolation Confirmation (Human Gate) ---
echo.
echo [CHECK 7/8] Network Isolation Confirmation
echo ----------------------------------------------------------------------------
echo  WARNING: Before deleting the temporary WindowsStore AutoDownload registry
echo           block, ensure Ethernet is unplugged and Wi-Fi is disconnected so
echo           the Microsoft Store cannot download an Appx update mid-Sysprep.
echo ----------------------------------------------------------------------------
choice /C YN /N /M "Is the network disconnected (Ethernet unplugged / Wi-Fi off)? [Y/N]: "
if errorlevel 2 (
    echo [ABORTED] Disconnect the network and re-run this script.
    pause
    exit /b 7
)

:: ============================================================================
::  PHASE 3: CLEANUP TEMPORARY OVERRIDES, CACHES ^& OLD PANTHER LOGS
:: ============================================================================
echo.
echo [CHECK 8/8] Cleaning up temporary Audit Mode policy, caches, and old logs...

reg delete "HKLM\SOFTWARE\Policies\Microsoft\WindowsStore" /v AutoDownload /f >nul 2>&1
if %errorlevel% equ 0 (
    echo       - Removed HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload
) else (
    echo       - WindowsStore\AutoDownload value already absent
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; Stop-Service -Name 'wuauserv','bits','InstallService','UsoSvc' -Force -ErrorAction SilentlyContinue"

if exist "%WINDIR%\SoftwareDistribution\Download" (
    del /f /s /q "%WINDIR%\SoftwareDistribution\Download\*.*" >nul 2>&1
    for /d %%p in ("%WINDIR%\SoftwareDistribution\Download\*") do rmdir "%%p" /s /q >nul 2>&1
)

del /f /s /q "%TEMP%\*.*" >nul 2>&1
for /d %%p in ("%TEMP%\*") do rmdir "%%p" /s /q >nul 2>&1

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
    pause
    exit /b 8
)

cd /d "%SYSPREP_DIR%"
"%SYSPREP_DIR%\sysprep.exe" /generalize /oobe /shutdown

set "SP_EXIT=%errorlevel%"
if "%SP_EXIT%" neq "0" (
    echo.
    echo ============================================================================
    echo  [CRITICAL ERROR] Sysprep failed with exit code %SP_EXIT%.
    echo  IMPORTANT: Do NOT re-run Sysprep on a failed image. Restore your VM
    echo             snapshot or redeploy the base ISO after resolving the cause:
    echo ============================================================================
    "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
      "Set-StrictMode -Version 2.0; " ^
      "$errLog = Join-Path $env:SYSPREP_DIR 'Panther\setuperr.log'; " ^
      "if (Test-Path $errLog) { " ^
      "  $lines = @(Get-Content -Path $errLog -Tail 20); " ^
      "  $raw = $lines -join \"`n\"; " ^
      "  Write-Host '--- Recent setuperr.log Entries ---' -ForegroundColor Yellow; " ^
      "  $lines | ForEach-Object { Write-Host ('  ' + $_) -ForegroundColor Gray }; " ^
      "  Write-Host ''; " ^
      "  Write-Host '--- Automated Error Diagnosis ---' -ForegroundColor Cyan; " ^
      "  if ($raw -match '0x80073cf2|0x3cf2') { " ^
      "    Write-Host '  [0x80073cf2 - Appx Package Mismatch]' -ForegroundColor Red; " ^
      "    Write-Host '  A Store app was updated or installed for the current user without being provisioned.' -ForegroundColor White; " ^
      "    Write-Host '  FIX: Identify the package name in setuperr.log above and run:' -ForegroundColor Yellow; " ^
      "    Write-Host '       Remove-AppxPackage -AllUsers -Package \"<PackageFullName>\"' -ForegroundColor Cyan " ^
      "  } elseif ($raw -match '0x80310039') { " ^
      "    Write-Host '  [0x80310039 - BitLocker / Device Encryption Active]' -ForegroundColor Red; " ^
      "    Write-Host '  BdeSysprep.dll detected BitLocker or Windows 11 automatic Device Encryption.' -ForegroundColor White; " ^
      "    Write-Host '  FIX: Run manage-bde -off C: and wait for 0.0% encryption before Sysprep.' -ForegroundColor Yellow " ^
      "  } elseif ($raw -match '0x80070005') { " ^
      "    Write-Host '  [0x80070005 - Access Denied]' -ForegroundColor Red; " ^
      "    Write-Host '  Endpoint tamper protection or file/registry ACLs blocked Sysprep.' -ForegroundColor White; " ^
      "    Write-Host '  FIX: Ensure no third-party AV is installed and run from interactive Admin.' -ForegroundColor Yellow " ^
      "  } elseif ($raw -match '0x80070020') { " ^
      "    Write-Host '  [0x80070020 - File In Use / Sharing Violation]' -ForegroundColor Red; " ^
      "    Write-Host '  Another process (Windows Update, Explorer, or Defender) locked a file.' -ForegroundColor White; " ^
      "    Write-Host '  FIX: Reboot Audit Mode offline and run Run-Sysprep.cmd immediately at login.' -ForegroundColor Yellow " ^
      "  } elseif ($raw -match 'Rearm|0xc004d307') { " ^
      "    Write-Host '  [0xC004D307 - Activation Rearm / Generalize Limit]' -ForegroundColor Red; " ^
      "    Write-Host '  The image exceeded its allowed generalization/rearm count.' -ForegroundColor White; " ^
      "    Write-Host '  FIX: Rebuild the reference image from a clean Windows 11 ISO.' -ForegroundColor Yellow " ^
      "  } else { " ^
      "    Write-Host '  Review the setuperr.log lines above and C:\Windows\System32\Sysprep\Panther\setupact.log.' -ForegroundColor Yellow " ^
      "  } " ^
      "} else { " ^
      "  Write-Host '  setuperr.log was not generated. Check C:\Windows\Panther\setuperr.log.' -ForegroundColor Yellow " ^
      "}"
    echo.
    pause
    exit /b %SP_EXIT%
)
