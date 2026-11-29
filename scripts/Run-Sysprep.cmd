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

title Windows 10 / 11 Sysprep Pre-Flight, Cleanup and Generalize (v2.0.0)
echo ============================================================================
echo  Windows 10 / 11 Sysprep Pre-Flight Validation, Cleanup ^& Generalize (v2.0.0)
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
::  PHASE 2: NON-DESTRUCTIVE 1:1 PARITY PRE-FLIGHT CHECKS (CHECKS 1-6)
:: ============================================================================
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "!MODULES_DIR!\Invoke-AuditSysprepChecks.ps1" -Mode PreSysprep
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

:: Guard %TEMP% purge so we never delete our own running script folder if launched from %TEMP%
echo "!SCRIPT_DIR!" | findstr /i /c:"%TEMP%" >nul 2>&1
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
"%SYSPREP_DIR%\sysprep.exe" /generalize /oobe /shutdown

set "SP_EXIT=!errorlevel!"
if "!SP_EXIT!" neq "0" (
    echo.
    echo ============================================================================
    echo  [CRITICAL ERROR] Sysprep failed with exit code !SP_EXIT!.
    echo  IMPORTANT: Do NOT re-run Sysprep on a failed image. Restore your VM
    echo             snapshot or redeploy the base ISO after resolving the cause:
    echo ============================================================================
    if exist "!MODULES_DIR!\Decode-SysprepErrors.ps1" (
        "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "!MODULES_DIR!\Decode-SysprepErrors.ps1" -SysprepDir "%SYSPREP_DIR%"
    ) else (
        echo  Check "%SYSPREP_DIR%\Panther\setuperr.log" and "%WINDIR%\Panther\setuperr.log".
    )
    echo.
    popd >nul 2>&1
    pause
    exit /b !SP_EXIT!
)

popd >nul 2>&1
exit /b 0
