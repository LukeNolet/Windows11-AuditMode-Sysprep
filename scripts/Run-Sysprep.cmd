@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.1.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "SYSPREP_DIR=%SYS_DIR%\Sysprep"

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "Import-Module BitLocker -ErrorAction SilentlyContinue; " ^
  "$enc = @(Get-BitLockerVolume -ErrorAction SilentlyContinue | Where-Object { $_.VolumeStatus -ne 'FullyDecrypted' }); " ^
  "if ($enc.Count -gt 0) { Write-Host '[BLOCKED] BitLocker must be FullyDecrypted.' -ForegroundColor Red; exit 3 }"
if %errorlevel% neq 0 exit /b 3

reg delete "HKLM\SOFTWARE\Policies\Microsoft\WindowsStore" /v AutoDownload /f >nul 2>&1
cd /d "%SYSPREP_DIR%"
"%SYSPREP_DIR%\sysprep.exe" /generalize /oobe /shutdown
