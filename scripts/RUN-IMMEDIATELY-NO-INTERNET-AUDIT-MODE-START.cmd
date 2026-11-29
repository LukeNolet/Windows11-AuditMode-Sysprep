@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version: 2.0.0
:: Target : Windows 10 (1507-22H2 / LTSC) & Windows 11 (21H2-25H2 / LTSC)

:: Capture script paths before enabling delayed expansion so paths containing "!" stay intact
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "MODULES_DIR=%~dp0modules"

setlocal EnableDelayedExpansion

:: ============================================================================
::  0. RESOLVE 64-BIT / NATIVE SYSTEM PATHS & PROMPTED UAC ELEVATION (Y/N)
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

title RUN IMMEDIATELY - NO INTERNET - AUDIT MODE START CHECK (v2.0.0)
echo ============================================================================
echo  [RUN IMMEDIATELY] [NO INTERNET ALLOWED] AUDIT MODE STARTUP CHECK (v2.0.0)
echo  Target  : Windows 10 (1507-22H2 / LTSC) ^& Windows 11 (21H2-25H2 / LTSC)
echo  Purpose : Lock Store Auto-Updates, Verify Offline State, Check OS Edition,
echo            Entra ID/AD, Audit State, BitLocker, AppX Parity, UEFI/TPM ^& AV
echo ============================================================================
echo.

if not exist "!MODULES_DIR!\Invoke-AuditSysprepChecks.ps1" (
    echo [ERROR] Missing required modular script directory: "!MODULES_DIR!"
    echo         Copy the entire "scripts" folder including "scripts\modules\" to USB.
    popd >nul 2>&1
    pause
    exit /b 1
)

:: ============================================================================
::  1. IMMEDIATE ACTION: LOCK MICROSOFT STORE AUTO-DOWNLOAD & CLOUD CONTENT
:: ============================================================================
echo [STEP 1/8] Blocking Microsoft Store automatic updates (AutoDownload = 2)...
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "try { " ^
  "  $storeKey = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'; " ^
  "  if (-not (Test-Path $storeKey)) { New-Item -Path $storeKey -Force | Out-Null }; " ^
  "  New-ItemProperty -Path $storeKey -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force | Out-Null; " ^
  "  $verify = (Get-ItemProperty -Path $storeKey -Name 'AutoDownload' -ErrorAction Stop).AutoDownload; " ^
  "  if ($verify -ne 2) { throw 'WindowsStore AutoDownload value did not persist after write.' }; " ^
  "  $ccKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'; " ^
  "  if (-not (Test-Path $ccKey)) { New-Item -Path $ccKey -Force | Out-Null }; " ^
  "  New-ItemProperty -Path $ccKey -Name 'DisableWindowsConsumerFeatures' -Value 1 -PropertyType DWord -Force | Out-Null; " ^
  "  Write-Host '[PASS] Locked WindowsStore\AutoDownload = 2 and temporary CloudContent consumer lock = 1.' -ForegroundColor Green; exit 0 " ^
  "} catch { " ^
  "  Write-Host ('[ERROR] Failed to lock WindowsStore AutoDownload policy: ' + $_.Exception.Message) -ForegroundColor Red; " ^
  "  Write-Host '        ACTION: Ensure you are running as local Administrator and policy ACLs are writable.' -ForegroundColor Yellow; " ^
  "  exit 1 " ^
  "}"
if !errorlevel! neq 0 (
    popd >nul 2>&1
    pause
    exit /b 1
)

:: ============================================================================
::  2-7. RUN SHARED 1:1 PARITY MODULAR CHECKS (AUDIT START MODE)
:: ============================================================================
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "!MODULES_DIR!\Invoke-AuditSysprepChecks.ps1" -Mode AuditStart
set "CHECK_EXIT=!errorlevel!"
if "!CHECK_EXIT!" neq "0" (
    popd >nul 2>&1
    pause
    exit /b !CHECK_EXIT!
)

:: ============================================================================
::  8. CLEAR WORKFLOW NEXT STEPS FOR TECHNICIAN
:: ============================================================================
echo.
echo ============================================================================
echo  [STEP 8/8] AUDIT MODE STARTUP CHECK COMPLETE - RECOMMENDED WORKFLOW:
echo ============================================================================
echo  1. Store AutoDownload (2) and temporary CloudContent consumer lock (1) are set.
echo  2. You may now connect Ethernet/Wi-Fi ONLY to run Windows Update and install
echo     OEM drivers (do NOT sign into Microsoft Store or install RMM/AV agents).
echo  3. Reboot as needed in Audit Mode to finish all updates and driver installs.
echo  4. Once finished, DISCONNECT Ethernet/Wi-Fi completely.
echo  5. Run Run-Sysprep.cmd from USB (removes temporary locks and generalizes).
echo ============================================================================
echo.
popd >nul 2>&1
pause
exit /b 0
