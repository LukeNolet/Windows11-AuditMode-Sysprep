@echo off
setlocal EnableExtensions EnableDelayedExpansion
:: Version: 1.0.0

set "SYS_DIR=%WINDIR%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%WINDIR%\Sysnative"
set "SYSPREP_DIR=%SYS_DIR%\Sysprep"

reg delete "HKLM\SOFTWARE\Policies\Microsoft\WindowsStore" /v AutoDownload /f >nul 2>&1
cd /d "%SYSPREP_DIR%"
"%SYSPREP_DIR%\sysprep.exe" /generalize /oobe /shutdown
