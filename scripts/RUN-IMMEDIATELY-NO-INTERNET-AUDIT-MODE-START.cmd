@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.1.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "PS_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; " ^
  "$p = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'; " ^
  "if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }; " ^
  "New-ItemProperty -Path $p -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force | Out-Null; " ^
  "$physUp = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }); " ^
  "if ($physUp.Count -gt 0) { Write-Host '[BLOCKED] Disconnect network before proceeding.' -ForegroundColor Red; exit 2 }"
pause
