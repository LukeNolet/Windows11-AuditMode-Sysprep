@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: ============================================================================
:: Windows 10/11 Sysprep Reseal Tool - run last, asks you to type SYSPREP or GENERALIZE
:: File    : Run-Sysprep.cmd (standalone, no other files needed)
:: Version : 3.7.0
:: Runtime : PowerShell 7.x when installed, else Windows PowerShell 5.1 (/ForcePS5)
:: Help    : Run-Sysprep.cmd /?
:: Source  : the PowerShell below is generated from components\ by
::           node tools/sync-components.mjs. Edit components\, not this file.
:: ============================================================================
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Windows 10/11 Sysprep Reseal Tool"
set "TOOL_VERSION=3.7.0"
set "TOOL_TITLE=Windows 10/11 Sysprep Reseal Tool v3.7.0"
set "TOOL_ADMIN_REASON=Administrator rights are needed to check Sysprep readiness, BitLocker and"
set "TOOL_ADMIN_REASON2=Store app parity, and to run sysprep.exe."
set "TOOL_UAC_DEFAULT=Y"
set "TOOL_SWITCHES="
set "TOOL_ALLOW_POSITIONAL=0"
set "TOOL_PS5_ONLY=0"
set "TOOL_DEFAULT_EXIT=1"
:: >>> LAUNCHER v1 - shared toolkit launcher. Do not edit by hand.
:: Source: github.com/LukeNolet/Powershell-sub-components- launcher/launcher-block.cmd
:: Sync  : node tools/sync-launcher.mjs <file.cmd>   Check: node tools/verify-toolkit.mjs
:: ----------------------------------------------------------------------------
:: Inputs (set above this block): TOOL_NAME TOOL_VERSION TOOL_TITLE
::   TOOL_ADMIN_REASON TOOL_ADMIN_REASON2 TOOL_UAC_DEFAULT(Y/N) TOOL_SWITCHES
::   TOOL_ALLOW_POSITIONAL(0/1) TOOL_PS5_ONLY(0/1) TOOL_DEFAULT_EXIT(0/1)
:: Exit codes: 0 OK or warnings only | 1 script error, not admin, cancelled
::             2 blocked or critical finding | 3+ tool-specific (see README)
:: ----------------------------------------------------------------------------
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "SYS_DIR=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 if exist "%SystemRoot%\Sysnative\cmd.exe" set "SYS_DIR=%SystemRoot%\Sysnative"
set "PS5_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "PF64=%ProgramFiles%"
if defined ProgramW6432 set "PF64=%ProgramW6432%"
if not defined TOOL_UAC_DEFAULT set "TOOL_UAC_DEFAULT=Y"
if not defined TOOL_DEFAULT_EXIT set "TOOL_DEFAULT_EXIT=0"
set "TOOLKIT_LAUNCHER_VERSION=1"
set "TOOLKIT_FORCE_PS5=0"
set "TOOLKIT_NONINTERACTIVE=0"
set "TOOLKIT_SKIP_WT_PROMPT=0"
set "TOOLKIT_ALLOW_PREVIEW=0"
set "TOOLKIT_NO_LOG=0"
set "TOOLKIT_ALLOW_SCROLL=0"
set "TOOLKIT_TOOL_ARGS="
set "TOOLKIT_POSITIONAL1="
set "TOOLKIT_POSITIONAL_REST="
for %%S in (%TOOL_SWITCHES%) do set "TOOLKIT_SW_%%S="
set "TOOLKIT_PAUSED_FLAG=%TEMP%\tk_paused_%RANDOM%%RANDOM%_%RANDOM%.tmp"
set "TOOLKIT_REPLAY_FILE=%TEMP%\tk_replay_%RANDOM%%RANDOM%_%RANDOM%.txt"
if exist "%TOOLKIT_PAUSED_FLAG%" del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1
if exist "%TOOLKIT_REPLAY_FILE%" del /f /q "%TOOLKIT_REPLAY_FILE%" >nul 2>&1

:TK_PARSE
if "%~1"=="" goto TK_PARSE_DONE
set "TK_ARG=%~1"
if /I "%~1"=="/?" goto TK_HELP
if /I "%~1"=="-?" goto TK_HELP
if /I "%~1"=="/Help" goto TK_HELP
if /I "%~1"=="-Help" goto TK_HELP
if /I "%~1"=="/ForcePS5" (set "TOOLKIT_FORCE_PS5=1" & shift & goto TK_PARSE)
if /I "%~1"=="-ForcePS5" (set "TOOLKIT_FORCE_PS5=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto TK_PARSE)
if /I "%~1"=="/AllowPreview" (set "TOOLKIT_ALLOW_PREVIEW=1" & shift & goto TK_PARSE)
if /I "%~1"=="-AllowPreview" (set "TOOLKIT_ALLOW_PREVIEW=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto TK_PARSE)
if /I "%~1"=="-NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto TK_PARSE)
if /I "%~1"=="/AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto TK_PARSE)
if /I "%~1"=="-AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto TK_PARSE)
if /I "%~1"=="/NoScroll" (shift & goto TK_PARSE)
if /I "%~1"=="-NoScroll" (shift & goto TK_PARSE)
set "TK_HIT="
for %%S in (%TOOL_SWITCHES%) do if /I "%~1"=="/%%S" set "TK_HIT=%%S"
for %%S in (%TOOL_SWITCHES%) do if /I "%~1"=="-%%S" set "TK_HIT=%%S"
if defined TK_HIT set "TOOLKIT_SW_%TK_HIT%=1"
if defined TK_HIT set "TOOLKIT_TOOL_ARGS=%TOOLKIT_TOOL_ARGS% /%TK_HIT%"
if defined TK_HIT (shift & goto TK_PARSE)
if "%TK_ARG:~0,1%"=="/" goto TK_UNKNOWN
if "%TK_ARG:~0,1%"=="-" goto TK_UNKNOWN
if not "%TOOL_ALLOW_POSITIONAL%"=="1" goto TK_UNKNOWN
set "TOOLKIT_POSITIONAL1=%~f1"
shift
:TK_POS_LOOP
if "%~1"=="" goto TK_PARSE_DONE
set "TOOLKIT_POSITIONAL_REST=%TOOLKIT_POSITIONAL_REST% %1"
shift
goto TK_POS_LOOP
:TK_UNKNOWN
echo [WARN] Unknown argument ignored: %1   ^(run with /? for the list^)
shift
goto TK_PARSE

:TK_HELP
echo %TOOL_NAME% v%TOOL_VERSION%
echo.
echo Usage: "%~nx0" [standard switches] [tool switches]
echo.
echo Standard switches (all toolkit scripts):
echo   /ForcePS5        Use Windows PowerShell 5.1 even if PowerShell 7 is installed
echo   /NonInteractive  No prompts or pauses; abort instead of asking for UAC
echo   /NoWT            Stay in this console; do not reopen in Windows Terminal
echo   /AllowPreview    Use PowerShell 7 PREVIEW (pre-release) without asking when no stable PowerShell 7 exists
echo   /NoLog           Do not write a log file
echo   /AllowScroll     Keep normal scrollback during the run (no-scroll screen off)
echo(  /?               Show this help
echo.
if defined TOOL_SWITCHES echo Tool switches: %TOOL_SWITCHES%  (prefix each with /)
if defined TOOL_SWITCHES echo.
echo Exit codes: 0 OK or warnings only, 1 error / not admin / cancelled,
echo             2 blocked or critical finding, 3+ tool-specific (see README).
exit /b 0

:TK_PARSE_DONE
set "TK_ARG="
set "TK_HIT="
set "PS_EXE=%PS5_EXE%"
set "TOOLKIT_PS_ENGINE=WindowsPowerShell5.1"
if "%TOOL_PS5_ONLY%"=="1" set "TOOLKIT_FORCE_PS5=1"
set "TK_PS7_EXE="
set "TK_PS7_TRUST="
:: PowerShell 7 search order: 1 MSI install, 2 Microsoft Store / MSIX execution alias, 3 the alias found by where.exe
:: (some Windows builds hide the alias from "if exist"), 4 the Store package folder (needs rights to list WindowsApps),
:: 5 PowerShell PREVIEW (MSI or Store alias), only when no stable build exists. Whatever is found is verified as
:: published by Microsoft, and a preview needs consent, before it is used (section 2b below).
if not "%TOOLKIT_FORCE_PS5%"=="1" if exist "%PF64%\PowerShell\7\pwsh.exe" set "TK_PS7_EXE=%PF64%\PowerShell\7\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe" set "TK_PS7_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE for /f "delims=" %%P in ('"%SYS_DIR%\where.exe" "%LOCALAPPDATA%\Microsoft\WindowsApps:pwsh.exe" 2^>nul') do if not defined TK_PS7_EXE set "TK_PS7_EXE=%%P" & set "TK_PS7_TRUST=1"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE for /f "delims=" %%P in ('dir /b /ad /o:n "%PF64%\WindowsApps\Microsoft.PowerShell_*__8wekyb3d8bbwe" 2^>nul') do if exist "%PF64%\WindowsApps\%%P\pwsh.exe" set "TK_PS7_EXE=%PF64%\WindowsApps\%%P\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%PF64%\PowerShell\7-preview\pwsh.exe" set "TK_PS7_EXE=%PF64%\PowerShell\7-preview\pwsh.exe"
if not "%TOOLKIT_FORCE_PS5%"=="1" if not defined TK_PS7_EXE if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh-preview.exe" set "TK_PS7_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh-preview.exe"
if defined TK_PS7_EXE set "TOOLKIT_PS_ENGINE=PowerShell7"
if defined TK_PS7_EXE set "PS_EXE=%TK_PS7_EXE%"
set "TK_FWD="
if "%TOOLKIT_FORCE_PS5%"=="1" set "TK_FWD=%TK_FWD% /ForcePS5"
if "%TOOLKIT_ALLOW_PREVIEW%"=="1" set "TK_FWD=%TK_FWD% /AllowPreview"
if "%TOOLKIT_NO_LOG%"=="1" set "TK_FWD=%TK_FWD% /NoLog"
if "%TOOLKIT_ALLOW_SCROLL%"=="1" set "TK_FWD=%TK_FWD% /AllowScroll"
set "TK_FWD=%TK_FWD%%TOOLKIT_TOOL_ARGS%"

:: Lock PATH and working directory to System32 (no CWD / PATH binary hijacking)
set "PATH=%SYS_DIR%;%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0"
cd /d "%SystemRoot%\System32" >nul 2>&1

if not exist "%PS5_EXE%" (
    echo [ERROR] Windows PowerShell was not found at: %PS5_EXE%
    if not "%TOOLKIT_NONINTERACTIVE%"=="1" pause
    exit /b 1
)

:: 0. FIND WINDOWS TERMINAL ONCE (the elevation below and the handoff after it both use it;
:: /NoWT and /NonInteractive never look for it)
set "TK_WT_EXE="
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_FOUND
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_FOUND
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined TK_WT_EXE if exist "%PF64%\Windows Terminal\wt.exe" set "TK_WT_EXE=%PF64%\Windows Terminal\wt.exe"
if not defined TK_WT_EXE if exist "%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe"
if not defined TK_WT_EXE for /f "delims=" %%P in ('"%SYS_DIR%\where.exe" "%LOCALAPPDATA%\Microsoft\WindowsApps:wt.exe" 2^>nul') do if not defined TK_WT_EXE set "TK_WT_EXE=%%P"
if not defined TK_WT_EXE for /f "delims=" %%P in ('dir /b /ad /o:n "%PF64%\WindowsApps\Microsoft.WindowsTerminal_*__8wekyb3d8bbwe" 2^>nul') do if exist "%PF64%\WindowsApps\%%P\wt.exe" set "TK_WT_EXE=%PF64%\WindowsApps\%%P\wt.exe"
:: Use Windows Terminal only when wt.exe is verified as published by Microsoft (signature, or the Microsoft Store package for the alias)
if defined TK_WT_EXE "%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$p = $env:TK_WT_EXE; $ms = '^CN=Microsoft Corporation(,|$)'; $ok = $false; try { $s = Get-AuthenticodeSignature -LiteralPath $p -ErrorAction Stop; if ($s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match $ms) { $ok = $true } } catch {}; if (-not $ok -and $p -like '*\WindowsApps\*') { try { $k = @(Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction Stop | Where-Object { $_.PublisherId -eq '8wekyb3d8bbwe' -and $_.Publisher -match $ms }); if ($k.Count -gt 0) { $ok = $true } } catch {} }; if ($ok) { exit 0 } else { exit 20 }" >nul 2>&1
if defined TK_WT_EXE if "%ERRORLEVEL%"=="20" set "TK_WT_EXE="
:TK_WT_FOUND

:: 1. ADMINISTRATOR CHECK (fltmc, then High / System integrity SID)
set "IS_ADMIN=0"
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK
"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-16-12288" /C:"S-1-16-16384" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK

if not "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_NOADMIN_ASK
:: Non-interactive: nobody can answer a UAC question. Write a short log (logs folder next to the
:: script, else %TEMP%) and show one line that points to it. Single-line ifs on purpose: a path
:: with a closing parenthesis would break a parenthesised block.
set "TK_ABORT_WHY=Not running as Administrator (non-interactive session, no elevation offered)."
call :TK_NOADMIN_LOG
if defined TK_LOGDIR echo [ABORTED] Not running as Administrator. Log: %TK_LOGDIR%\Launcher_Debug.log
if not defined TK_LOGDIR echo [ABORTED] Not running as Administrator. No log could be written.
exit /b 1
:TK_NOADMIN_ASK
echo [WARNING] This script was NOT launched as Administrator.
if defined TOOL_ADMIN_REASON echo           %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 echo           %TOOL_ADMIN_REASON2%
echo.
if /I "%TOOL_UAC_DEFAULT%"=="N" (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to No in 60s): "
) else (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D Y /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to Yes in 60s): "
)
if not "%ERRORLEVEL%"=="1" (
    set "TK_ABORT_WHY=Elevation declined or timed out at the UAC question."
    call :TK_NOADMIN_LOG
    echo.
    echo [ABORTED] Elevation declined or timed out. Right-click the script and
    echo           select "Run as administrator" ^(or launch from an elevated prompt^).
    pause
    exit /b 1
)
:: Inline elevation of signed System32\cmd.exe: no temp files, args passed via env
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp.IndexOf([char]34) -ge 0) { exit 1 }; $q = [char]34; $inner = $q + $sp + $q + $env:TK_FWD;" ^
  "if ($env:TOOLKIT_SKIP_WT_PROMPT -eq '1') { $inner += ' /NoWT' }; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $inner += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "$cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $wt = [string]$env:TK_WT_EXE;" ^
  "if ($wt.Length -gt 0) { try { $tt = [string]$env:TOOL_TITLE; if ([string]::IsNullOrWhiteSpace($tt)) { $tt = 'Toolkit' }; $rest = [string]$env:TK_FWD + ' ' + [string]$env:TOOLKIT_POSITIONAL1 + [string]$env:TOOLKIT_POSITIONAL_REST;" ^
  "$same = @([Security.Principal.WindowsIdentity]::GetCurrent().Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }).Count -gt 0;" ^
  "if ($same -and $sp -notmatch '[;\x5E&|<>\x25!\x22]' -and $rest -notmatch '[;\x5E&|<>\x25!]' -and $tt -notmatch '[;\x22]') { $a = ' /NoWT' + $env:TK_FWD; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $a += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "$argStr = '-w new new-tab --title ' + $q + $tt + $q + ' -- ' + $q + $cmdExe + $q + ' /d /c call ' + $q + $sp + $q + $a;" ^
  "Start-Process -FilePath $wt -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -ErrorAction Stop; Write-Host '[INFO] Opened an elevated Windows Terminal window. This window can be closed.'; exit 0 } } catch { $w = $_.Exception; if (($w -is [System.ComponentModel.Win32Exception]) -and $w.NativeErrorCode -eq 1223) { exit 1223 } } };" ^
  "try { $p = Start-Process -FilePath $cmdExe -ArgumentList ('/d /c ' + $q + $inner + $q) -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -PassThru -ErrorAction Stop } catch { exit 1223 };" ^
  "if ($null -eq $p) { exit 0 }; try { $null = $p.Handle; Write-Host '[INFO] Running in the elevated window. This window closes when it finishes.'; $p.WaitForExit(); $c = $p.ExitCode } catch { $c = 0 }; if ($null -eq $c -or [int]$c -eq 1223) { $c = 1 }; exit [int]$c"
set "TK_ELEV_EXIT=%ERRORLEVEL%"
if "%TK_ELEV_EXIT%"=="1223" (
    echo [ERROR] UAC elevation was cancelled, unavailable, or failed.
    pause
    exit /b 1
)
:: The elevated window's exit code (0 when it handed off to Windows Terminal; see README)
if "%TK_ELEV_EXIT%"=="-1073741510" set "TK_ELEV_EXIT=1"
exit /b %TK_ELEV_EXIT%
:: Writes logs\Launcher_Debug.log (one file, overwritten each time) before the payload exists.
:: Falls back to %TEMP%. Sets TK_LOGDIR to the folder used, or clears it when nothing was writable.
:: Records no computer, user or path names.
:TK_NOADMIN_LOG
set "TK_LOGDIR=%SCRIPT_DIR%logs"
if not exist "%TK_LOGDIR%\" md "%TK_LOGDIR%" >nul 2>&1
copy /y nul "%TK_LOGDIR%\Launcher_Debug.log" >nul 2>&1
if errorlevel 1 set "TK_LOGDIR=%TEMP%"
copy /y nul "%TK_LOGDIR%\Launcher_Debug.log" >nul 2>&1
if errorlevel 1 set "TK_LOGDIR="
if not defined TK_LOGDIR exit /b 1
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Launcher log : written before the PowerShell payload started
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Time         : %DATE% %TIME%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Tool         : %TOOL_NAME% v%TOOL_VERSION%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Result       : ABORTED, exit code 1
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Reason       : %TK_ABORT_WHY%
if defined TOOL_ADMIN_REASON >>"%TK_LOGDIR%\Launcher_Debug.log" echo Needs admin : %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 >>"%TK_LOGDIR%\Launcher_Debug.log" echo Needs admin : %TOOL_ADMIN_REASON2%
>>"%TK_LOGDIR%\Launcher_Debug.log" echo Next step    : run this script from an elevated window, or accept the UAC question.
exit /b 0

:TK_ADMIN_OK
:: 2. WINDOWS TERMINAL HANDOFF (keeps elevation; /NoWT or /NonInteractive skip it)
if defined WT_SESSION goto TK_WT_DONE
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_DONE
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_DONE
if not defined TK_WT_EXE goto TK_WT_DONE
:: Always System32\cmd.exe inside 64-bit wt.exe, '--' separator, refuse wt/cmd metacharacters
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; $tt = [string]$env:TOOL_TITLE; $rest = [string]$env:TK_FWD + ' ' + [string]$env:TOOLKIT_POSITIONAL1 + [string]$env:TOOLKIT_POSITIONAL_REST;" ^
  "if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp -match '[;\x5E&|<>\x25!\x22]' -or $rest -match '[;\x5E&|<>\x25!]' -or $tt -match '[;\x22]') { exit 2 }; $q = [char]34;" ^
  "$a = ' /NoWT' + $env:TK_FWD; if (-not [string]::IsNullOrEmpty($env:TOOLKIT_POSITIONAL1)) { $a += ' ' + $q + $env:TOOLKIT_POSITIONAL1 + $q + $env:TOOLKIT_POSITIONAL_REST };" ^
  "if ([string]::IsNullOrWhiteSpace($tt)) { $tt = 'Toolkit' }; $cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe';" ^
  "$argStr = '-w new new-tab --title ' + $q + $tt + $q + ' -- ' + $q + $cmdExe + $q + ' /d /c call ' + $q + $sp + $q + $a;" ^
  "try { Start-Process -FilePath $env:TK_WT_EXE -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory) -ErrorAction Stop } catch { exit 3 }" >nul 2>&1
if "%ERRORLEVEL%"=="0" exit /b 0
echo [INFO] Unable to launch Windows Terminal; continuing in the current console.

:TK_WT_DONE
:: 2b. VERIFY THE POWERSHELL 7 FOUND ABOVE (runs only in the instance that will run the payload, so a UAC
:: relaunch or the Windows Terminal handoff does not ask twice). Exit 0 = Microsoft stable, 10 = Microsoft
:: PREVIEW, 20 = could not be verified as published by Microsoft.
if not defined TK_PS7_EXE goto TK_PS7_CHECKED
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "$p = $env:TK_PS7_EXE; $ms = '^CN=Microsoft Corporation(,|$)'; $ok = $false; $pre = ($p -match '\\7-preview\\|pwsh-preview\.exe'); try { $s = Get-AuthenticodeSignature -LiteralPath $p -ErrorAction Stop; if ($s.Status -eq 'Valid' -and $s.SignerCertificate.Subject -match $ms) { $ok = $true } } catch {}; if (-not $ok -and $p -like '*\WindowsApps\*') { try { $k = @(Get-AppxPackage -Name 'Microsoft.PowerShell*' -ErrorAction Stop | Where-Object { $_.PublisherId -eq '8wekyb3d8bbwe' -and $_.Publisher -match $ms }); if ($k.Count -gt 0) { $ok = $true } } catch {} }; if ($ok -and -not $pre) { try { $v = (Get-Item -LiteralPath $p -ErrorAction Stop).VersionInfo.ProductVersion; if ($v -match '-(preview|rc)') { $pre = $true } } catch {} }; if (-not $ok) { exit 20 }; if ($pre) { exit 10 }; exit 0" >nul 2>&1
set "TK_PS7_RC=%ERRORLEVEL%"
if "%TK_PS7_RC%"=="0" goto TK_PS7_CHECKED
if "%TK_PS7_RC%"=="10" goto TK_PS7_PREVIEW
echo [WARN] A PowerShell 7 was found but could not be verified as published by Microsoft, so it is not used.
echo        Falling back to Windows PowerShell 5.1.
goto TK_PS7_FALLBACK
:TK_PS7_PREVIEW
echo [WARN] Only PowerShell 7 PREVIEW was found. Preview builds are pre-release and may be unstable.
if "%TOOLKIT_ALLOW_PREVIEW%"=="1" goto TK_PS7_CHECKED
if "%TOOLKIT_NONINTERACTIVE%"=="1" (
    echo        Falling back to Windows PowerShell 5.1 ^(use /AllowPreview to run on the preview^).
    goto TK_PS7_FALLBACK
)
"%SYS_DIR%\choice.exe" /C YN /T 20 /D N /N /M "Use the preview anyway? [Y/N] (Defaults to No in 20s: Windows PowerShell 5.1 is used): "
if "%ERRORLEVEL%"=="1" goto TK_PS7_CHECKED
echo        Falling back to Windows PowerShell 5.1.
:TK_PS7_FALLBACK
set "TK_PS7_EXE="
set "TK_PS7_TRUST="
set "TOOLKIT_PS_ENGINE=WindowsPowerShell5.1"
set "PS_EXE=%PS5_EXE%"
:TK_PS7_CHECKED

:: 3. TOOL ADAPTER (maps TOOLKIT_* to the payload's own names), then the payload
call :TOOL_ADAPTER
if not exist "%PS_EXE%" if not defined TK_PS7_TRUST set "PS_EXE=%PS5_EXE%"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { Write-Host ('[ERROR] PowerShell is running in ' + $ExecutionContext.SessionState.LanguageMode + ' mode (an AppLocker or Windows Defender Application Control policy). This tool needs FullLanguage mode; ask the administrator of this PC to allow it.') -ForegroundColor Red; exit 1 };" ^
  "try { $tp = [System.IO.Path]::GetTempPath(); $old = [DateTime]::Now.AddDays(-1); foreach ($pat in @('tk_paused_*.tmp', 'tk_replay_*.txt', 'tk_proc_*.out', 'tk_proc_*.err')) { foreach ($f in [System.IO.Directory]::GetFiles($tp, $pat)) { if ([System.IO.File]::GetLastWriteTime($f) -lt $old) { try { [System.IO.File]::Delete($f) } catch {} } } } } catch {};" ^
  "$global:TOOLKIT_EXIT_CODE = $null; try { if (-not [string]::IsNullOrWhiteSpace($env:TOOL_TITLE)) { $Host.UI.RawUI.WindowTitle = $env:TOOL_TITLE } } catch {}; $p = $env:SCRIPT_PATH;" ^
  "$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::ASCII); $m = '#' + '===PS1_START==='; $idx = [Array]::IndexOf($lines, $m);" ^
  "if ($idx -lt 0) { [Console]::Error.WriteLine('[ERROR] Embedded payload marker not found.'); exit 1 }; $code = ($lines[($idx + 1)..($lines.Length - 1)] -join [Environment]::NewLine);" ^
  "try { & ([ScriptBlock]::Create($code)) } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }; if ($null -ne $global:TOOLKIT_EXIT_CODE) { exit [int]$global:TOOLKIT_EXIT_CODE };" ^
  "exit [int]$env:TOOL_DEFAULT_EXIT"
set "PS_EXIT=%ERRORLEVEL%"
:: Ctrl+C / Ctrl+Break end PowerShell with STATUS_CONTROL_C_EXIT (0xC000013A): report it as 1 (cancelled)
if "%PS_EXIT%"=="-1073741510" set "PS_EXIT=1"

:: 4. SAFETY NET: PowerShell ended while the no-scroll screen was still active
:: (crash or forced exit). Leave the alternate buffer, then replay the output
:: into the normal buffer so it can be scrolled and copied.
if not exist "%TOOLKIT_REPLAY_FILE%" goto TK_REPLAY_DONE
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::Write([string][char]27 + '[?1049l') } catch {}"
echo.
echo [INFO] The run ended before the screen was restored. Its output is repeated
echo        below so you can scroll back and copy it.
echo ----------------------------------------------------------------------------
:: The file is UTF-8 (event messages on non-English Windows are not ASCII); "type" would print
:: it in the OEM code page, so PowerShell prints it and "type" is only the fallback.
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { Write-Host ([System.IO.File]::ReadAllText($env:TOOLKIT_REPLAY_FILE, [System.Text.Encoding]::UTF8)) } catch { exit 1 }"
if errorlevel 1 type "%TOOLKIT_REPLAY_FILE%"
echo ----------------------------------------------------------------------------
del /f /q "%TOOLKIT_REPLAY_FILE%" >nul 2>&1
:TK_REPLAY_DONE

if not "%PS_EXIT%"=="0" (
    echo.
    echo [WARN] Script exited with code %PS_EXIT%.
)
if exist "%TOOLKIT_PAUSED_FLAG%" (
    del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1
) else (
    if not "%TOOLKIT_NONINTERACTIVE%"=="1" (
        echo.
        echo Press any key to close this window...
        pause >nul
    )
)
exit /b %PS_EXIT%
:: <<< LAUNCHER v1

:TOOL_ADAPTER
:: The payload reads the shared TOOLKIT_* variables directly.
goto :eof

#===PS1_START===
if ($PSVersionTable.PSVersion.Major -lt 5) { Write-Host '[ERROR] PowerShell 5.1 or later is required.' -ForegroundColor Red; $global:TOOLKIT_EXIT_CODE = 1; return }
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$VerbosePreference = 'SilentlyContinue'
$global:ProgressPreference = 'SilentlyContinue'

# >>> COMPONENT components/shared/Toolkit-DependencyCheck.ps1
# ============================================================================
# Component : Toolkit-DependencyCheck
# Version   : 1.3.0
# Requires  : Windows PowerShell 5.0 or later or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: none (runs first, before anything else can fail)
# Purpose   : Start-of-run dependency check that tells the user what to do.
#               Test-ToolkitDependencies - Windows build range (with the other edition
#                   to use when outside it), Server Core, Windows PowerShell / PowerShell
#                   version and edition, FullLanguage mode, 32-bit process on 64-bit
#                   Windows, Administrator, required and optional commands, built-in
#                   modules and System32 programs. Each item is Ok, Info, Warn or Block
#                   and carries an Action line in plain words.
#               Get-ToolkitElevationState - admin awareness (1.1.0): elevated or not,
#                   SYSTEM, whether this user can elevate (member of Administrators with
#                   a filtered token) and what to do about it.
#               Get-ToolkitPowerShell7Status - is PowerShell 7 installed (MSI, Microsoft
#                   Store / MSIX, or on PATH; 1.2.0 finds all of them, in the same order
#                   as the launcher), is that version still supported, and can it be
#                   installed safely on this PC (and how). Result has Source.
#               Write-ToolkitDependencyReport - prints the result: blockers, warnings
#                   and advice (every Ok line too with -ShowAll).
#             -Admin None | Recommended | Required (1.1.0) says how much the tool needs
#             Administrator: Required blocks, Recommended warns and lists what is skipped
#             (-AdminOnlyChecks), None says nothing. The old -RequireAdmin $true still
#             works and means -Admin Required.
#             Read-only. Nothing is installed or changed.
# Source    : Written for all six tools in Powershell-sub-components- 1.6.0.
#             PowerShell facts from Microsoft Learn: "Install PowerShell 7 on Windows",
#             "PowerShell Support Lifecycle", "Differences between Windows PowerShell 5.1
#             and PowerShell 7.x" (read 2026-12-01).
# ============================================================================
Set-StrictMode -Version 2.0

# Supported PowerShell 7 releases and their end of support (PowerShell Support
# Lifecycle, read 2026-12-01). Update this table when Microsoft publishes a new release.
$script:ToolkitPs7Support = @(
    @{ Minor = '7.6'; EndOfSupport = [datetime]'2028-11-14'; Kind = 'LTS' },
    @{ Minor = '7.5'; EndOfSupport = [datetime]'2026-11-10'; Kind = 'Stable' },
    @{ Minor = '7.4'; EndOfSupport = [datetime]'2026-11-10'; Kind = 'LTS' }
)
$script:ToolkitPs7Recommended = '7.6 (LTS)'

function Get-ToolkitDepOsFacts {
    # Build, UBR, installation type and architecture from the 64-bit registry view and
    # the environment, without any other component.
    $f = [ordered]@{ Build = 0; InstallationType = ''; ProductName = ''; Is64BitOS = [Environment]::Is64BitOperatingSystem; Architecture = '' }
    try {
        $view = [Microsoft.Win32.RegistryView]::Default
        if ([Environment]::Is64BitOperatingSystem) { $view = [Microsoft.Win32.RegistryView]::Registry64 }
        $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
        $k = $base.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion')
        if ($null -ne $k) {
            $b = 0
            if ([int]::TryParse([string]$k.GetValue('CurrentBuildNumber', ''), [ref]$b)) { $f.Build = $b }
            $f.InstallationType = [string]$k.GetValue('InstallationType', '')
            $f.ProductName = [string]$k.GetValue('ProductName', '')
            $k.Close()
        }
        $e = $base.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment')
        if ($null -ne $e) { $f.Architecture = [string]$e.GetValue('PROCESSOR_ARCHITECTURE', ''); $e.Close() }
        $base.Close()
    } catch {}
    if ($f.Build -eq 0) { try { $f.Build = [Environment]::OSVersion.Version.Build } catch {} }
    if ([string]::IsNullOrEmpty($f.Architecture)) { $f.Architecture = [string]$env:PROCESSOR_ARCHITECTURE }
    return [PSCustomObject]$f
}

function Get-ToolkitElevationState {
    $r = [ordered]@{ IsAdmin = $false; IsSystem = $false; CanElevate = $false; Identity = ''; Advice = '' }
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $r.Identity = $id.Name
        $r.IsSystem = ($id.User.Value -eq 'S-1-5-18')
        $r.IsAdmin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $r.IsAdmin) {
            # A filtered (UAC) token still lists the Administrators group, marked deny-only.
            $r.CanElevate = (@($id.Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }).Count -gt 0)
        }
    } catch {}
    if ($r.IsAdmin) { $r.Advice = 'Running as Administrator.' }
    elseif ($r.CanElevate) { $r.Advice = 'Not elevated. Right-click the .cmd file and choose Run as administrator, or answer Y to the elevation prompt.' }
    else { $r.Advice = 'Not elevated, and this account is not an administrator. Sign in as an administrator, or ask one to run the tool.' }
    return [PSCustomObject]$r
}

function Test-ToolkitMicrosoftPublisher {
    # Is this binary published by Microsoft? Read-only. Two proofs, either is enough:
    #  1. A valid Authenticode signature whose signer is "CN=Microsoft Corporation".
    #  2. For a Microsoft Store / MSIX app (files under WindowsApps, where the alias file cannot be
    #     signature-checked): an installed package with the given name whose publisher is
    #     "CN=Microsoft Corporation" and whose publisher id is 8wekyb3d8bbwe (Microsoft's id).
    param([string]$Path, [string]$PackageName = '')
    $res = [ordered]@{ Verified = $false; Method = ''; Publisher = '' }
    if ([string]::IsNullOrEmpty($Path)) { return [PSCustomObject]$res }
    try {
        $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
        if ($null -ne $sig -and [string]$sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate) {
            $subj = [string]$sig.SignerCertificate.Subject
            if ($subj -match '^CN=Microsoft Corporation(,|$)') { $res.Verified = $true; $res.Method = 'Signature'; $res.Publisher = 'Microsoft Corporation' }
        }
    } catch {}
    if (-not $res.Verified -and -not [string]::IsNullOrEmpty($PackageName) -and $Path -like '*\WindowsApps\*') {
        try {
            $pk = @(Get-AppxPackage -Name $PackageName -ErrorAction Stop) | Where-Object { [string]$_.PublisherId -eq '8wekyb3d8bbwe' -and [string]$_.Publisher -match '^CN=Microsoft Corporation(,|$)' } | Select-Object -First 1
            if ($null -ne $pk) { $res.Verified = $true; $res.Method = 'Package'; $res.Publisher = 'Microsoft Corporation' }
        } catch {}
    }
    return [PSCustomObject]$res
}

function Get-ToolkitWindowsTerminalStatus {
    # Windows Terminal (stable) from the Microsoft Store: the wt.exe alias, the package folder, or an
    # install under Program Files / the user's Programs folder. Only used when published by Microsoft.
    # Terminal Preview and Canary are not used.
    $r = [ordered]@{ Installed = $false; Path = ''; Source = ''; Verified = $false; Advice = '' }
    $cands = New-Object System.Collections.Generic.List[object]
    $lad = [string]$env:LOCALAPPDATA
    $pf = [string]$env:ProgramW6432
    if ([string]::IsNullOrEmpty($pf)) { $pf = [string]$env:ProgramFiles }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\wt.exe'), 'Store')) }
    if (-not [string]::IsNullOrEmpty($pf)) {
        $cands.Add(@((Join-Path $pf 'Windows Terminal\wt.exe'), 'ProgramFiles'))
        try {
            foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $pf 'WindowsApps') -Directory -Filter 'Microsoft.WindowsTerminal_*__8wekyb3d8bbwe' -ErrorAction Stop | Sort-Object Name)) {
                $cands.Add(@((Join-Path $d.FullName 'wt.exe'), 'Store'))
            }
        } catch {}
    }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Programs\Windows Terminal\wt.exe'), 'UserProgram')) }
    foreach ($c in $cands) {
        if (-not (Test-Path -LiteralPath $c[0])) { continue }
        $v = Test-ToolkitMicrosoftPublisher -Path $c[0] -PackageName 'Microsoft.WindowsTerminal'
        if ($v.Verified) { $r.Installed = $true; $r.Path = $c[0]; $r.Source = $c[1]; $r.Verified = $true; break }
        if ($r.Advice -eq '') { $r.Advice = 'A wt.exe at ' + $c[0] + ' was ignored because it could not be verified as published by Microsoft.' }
    }
    if (-not $r.Installed -and $r.Advice -eq '') { $r.Advice = 'Windows Terminal (Microsoft Store) was not found; the tool runs in the console window instead.' }
    return [PSCustomObject]$r
}

function Get-ToolkitPowerShell7Status {
    param([datetime]$Now = (Get-Date))
    $os = Get-ToolkitDepOsFacts
    $pf = [string]$env:ProgramW6432
    if ([string]::IsNullOrEmpty($pf)) { $pf = [string]$env:ProgramFiles }
    $lad = [string]$env:LOCALAPPDATA
    $r = [ordered]@{
        Installed = $false; Path = ''; Source = ''; Version = ''; Supported = $null; EndOfSupport = $null
        Preview = $false; Verified = $false; Publisher = ''; Rejected = ''; StableFallback = 'Windows PowerShell 5.1'
        CanInstall = $false; InstallCommand = ''; Advice = ''; Status = 'Info'
    }
    # Candidates, stable first (same order as the launcher): MSI, pwsh on PATH, the Microsoft Store
    # execution alias, the Store package folder, the Store package list; then the preview builds
    # (preview MSI, preview alias, preview package). A Store / MSIX install lives under WindowsApps,
    # never under Program Files, so the MSI path alone misses it. Every candidate must be published
    # by Microsoft (Test-ToolkitMicrosoftPublisher) or it is ignored and listed in Rejected.
    $cands = New-Object System.Collections.Generic.List[object]
    if (-not [string]::IsNullOrEmpty($pf)) { $cands.Add(@((Join-Path $pf 'PowerShell\7\pwsh.exe'), 'MSI', 'Microsoft.PowerShell', '')) }
    try {
        foreach ($cm in @(Get-Command -Name 'pwsh' -CommandType Application -All -ErrorAction SilentlyContinue)) {
            if (-not [string]::IsNullOrEmpty([string]$cm.Source)) {
                $srcName = 'PATH'
                if ([string]$cm.Source -like '*\WindowsApps\*') { $srcName = 'Store' }
                $cands.Add(@([string]$cm.Source, $srcName, 'Microsoft.PowerShell', ''))
            }
        }
    } catch {}
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\pwsh.exe'), 'Store', 'Microsoft.PowerShell', '')) }
    if (-not [string]::IsNullOrEmpty($pf)) {
        # Listing WindowsApps needs rights the user may not have; failure just means "not found here".
        try {
            foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $pf 'WindowsApps') -Directory -Filter 'Microsoft.PowerShell_*__8wekyb3d8bbwe' -ErrorAction Stop | Sort-Object Name)) {
                $cands.Add(@((Join-Path $d.FullName 'pwsh.exe'), 'Store', 'Microsoft.PowerShell', ''))
            }
        } catch {}
    }
    try {
        # Store package list (Get-AppxPackage can be unavailable in some sessions, which is fine).
        $pkg = @(Get-AppxPackage -Name 'Microsoft.PowerShell' -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
        if ($null -ne $pkg -and -not [string]::IsNullOrEmpty([string]$pkg.InstallLocation)) {
            $cands.Add(@((Join-Path ([string]$pkg.InstallLocation) 'pwsh.exe'), 'Store', 'Microsoft.PowerShell', [string]$pkg.Version))
        }
    } catch {}
    if (-not [string]::IsNullOrEmpty($pf)) { $cands.Add(@((Join-Path $pf 'PowerShell\7-preview\pwsh.exe'), 'MSI', 'Microsoft.PowerShellPreview', '')) }
    if (-not [string]::IsNullOrEmpty($lad)) { $cands.Add(@((Join-Path $lad 'Microsoft\WindowsApps\pwsh-preview.exe'), 'Store', 'Microsoft.PowerShellPreview', '')) }
    try {
        $pkp = @(Get-AppxPackage -Name 'Microsoft.PowerShellPreview' -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
        if ($null -ne $pkp -and -not [string]::IsNullOrEmpty([string]$pkp.InstallLocation)) {
            $cands.Add(@((Join-Path ([string]$pkp.InstallLocation) 'pwsh.exe'), 'Store', 'Microsoft.PowerShellPreview', [string]$pkp.Version))
        }
    } catch {}
    $stable = $null; $preview = $null; $rejected = New-Object System.Collections.Generic.List[string]
    foreach ($c in $cands) {
        if ($null -ne $stable) { break }
        $cp = [string]$c[0]
        if (-not (Test-Path -LiteralPath $cp)) { continue }
        $ver = [string]$c[3]
        if ($ver -eq '') { try { $ver = [string](Get-Item -LiteralPath $cp -ErrorAction Stop).VersionInfo.ProductVersion } catch {} }
        $isPre = ($cp -match '\\7-preview\\|pwsh-preview\.exe|PowerShellPreview') -or ($ver -match '-(preview|rc)') -or ([string]$c[2] -like '*Preview')
        $pk = [string]$c[2]
        if ($isPre) { $pk = 'Microsoft.PowerShellPreview' }
        $v = Test-ToolkitMicrosoftPublisher -Path $cp -PackageName $pk
        if (-not $v.Verified) { $rejected.Add($cp); continue }
        $hit = [PSCustomObject]@{ Path = $cp; Source = [string]$c[1]; Version = $ver; Publisher = $v.Publisher; Preview = $isPre }
        if ($isPre) { if ($null -eq $preview) { $preview = $hit } } else { $stable = $hit }
    }
    $pick = $stable
    if ($null -eq $pick) { $pick = $preview }
    $r.Rejected = ($rejected.ToArray() -join '; ')
    if ($null -ne $pick) {
        $r.Installed = $true; $r.Verified = $true
        $r.Path = $pick.Path; $r.Source = $pick.Source; $r.Version = $pick.Version; $r.Publisher = $pick.Publisher; $r.Preview = $pick.Preview
        if ([string]::IsNullOrEmpty($r.Version)) {
            # The Store alias is a reparse point that does not report a file version; ask the package.
            try {
                $pn = 'Microsoft.PowerShell'
                if ($r.Preview) { $pn = 'Microsoft.PowerShellPreview' }
                $pk2 = @(Get-AppxPackage -Name $pn -ErrorAction Stop) | Sort-Object { [version]$_.Version } | Select-Object -Last 1
                if ($null -ne $pk2) { $r.Version = [string]$pk2.Version }
            } catch {}
        }
        $mm = [regex]::Match([string]$r.Version, '^(\d+\.\d+)')
        if (-not $r.Preview) {
            $row = $null
            if ($mm.Success) { $row = @($script:ToolkitPs7Support | Where-Object { $_.Minor -eq $mm.Groups[1].Value }) | Select-Object -First 1 }
            if ($null -ne $row) {
                $r.EndOfSupport = $row.EndOfSupport
                $r.Supported = ($Now -le $row.EndOfSupport)
            } elseif ($mm.Success) {
                $r.Supported = ([version]($mm.Groups[1].Value + '.0') -gt [version]'7.6.0')
            }
        }
    }
    $arch = ([string]$os.Architecture).ToUpperInvariant()
    $isServer = ([string]$os.InstallationType -like 'Server*')
    $isCore = ([string]$os.InstallationType -eq 'Server Core')
    if (-not $os.Is64BitOS -or $arch -eq 'X86') {
        $r.CanInstall = $false
        $r.Advice = 'This is 32-bit Windows. Microsoft publishes PowerShell 7 only for x64 and Arm64, so keep using Windows PowerShell 5.1 (the tool supports it).'
    } else {
        $r.CanInstall = $true
        # Since 7.6.0 winget installs the MSIX (Store) package by default. The launcher and this check
        # both find the MSI and the Store package, so the default winget command is enough; do not
        # add --installer-type wix on a PC that already has the Store copy (that would add a second one).
        if ($isServer -and [int]$os.Build -lt 26100) {
            $r.InstallCommand = 'Download the PowerShell 7.6 MSI (x64 or Arm64) from https://github.com/PowerShell/PowerShell/releases and run it as Administrator (winget is not available on Windows Server 2022 or earlier).'
        } elseif ($isCore) {
            $r.InstallCommand = 'Use the PowerShell 7.6 MSI or ZIP package from https://github.com/PowerShell/PowerShell/releases (winget is only included with Desktop Experience).'
        } else {
            $r.InstallCommand = 'winget install --id Microsoft.PowerShell --source winget'
        }
        if ($r.Installed -and $r.Preview) {
            $r.Status = 'Warn'
            $r.Advice = 'Only PowerShell 7 PREVIEW (' + $r.Version + ', ' + $r.Source + ') is installed. Preview builds are pre-release and not supported for production use. The launcher asks before using it (or use /AllowPreview) and otherwise falls back to Windows PowerShell 5.1. Install the stable release to avoid the question: ' + $r.InstallCommand
        } elseif ($r.Installed -and $r.Supported -eq $false) {
            $r.Status = 'Warn'
            $upd = $r.InstallCommand
            if ($r.Source -eq 'Store') { $upd = 'update it in the Microsoft Store (Downloads and updates), or: winget upgrade --id Microsoft.PowerShell' }
            elseif ($r.InstallCommand -like 'winget*') { $upd = 'winget upgrade --id Microsoft.PowerShell' }
            $r.Advice = 'PowerShell ' + $r.Version + ' is out of support. Update it to ' + $script:ToolkitPs7Recommended + ', or run the tool with /ForcePS5. Update: ' + $upd
        } elseif ($r.Installed) {
            $r.Advice = 'PowerShell ' + $r.Version + ' is installed (' + $r.Source + ') and supported.'
        } else {
            $rj = ''
            if ($r.Rejected -ne '') { $rj = ' A pwsh.exe at ' + $r.Rejected + ' was ignored because it could not be verified as published by Microsoft.' }
            $r.Advice = 'PowerShell 7 is not installed.' + $rj + ' It is optional: this tool runs on Windows PowerShell 5.1. It is safe to add because it installs side by side and does not replace Windows PowerShell 5.1. To install: ' + $r.InstallCommand
        }
    }
    return [PSCustomObject]$r
}

function Test-ToolkitDependencies {
    param(
        [string]$ToolName = 'This tool',
        [int]$MinimumBuild = 10240,
        [int]$MaximumBuild = 0,
        [string]$OutsideBuildAction = '',
        [version]$MinimumPSVersion = '5.1',
        [bool]$AllowServerCore = $true,
        [bool]$RequireAdmin = $false,
        [ValidateSet('None', 'Recommended', 'Required')]
        [string]$Admin = 'None',
        [string[]]$AdminOnlyChecks = @(),
        [bool]$Require64BitProcess = $false,
        [string[]]$Commands = @(),
        [string[]]$OptionalCommands = @(),
        [string[]]$Modules = @(),
        [string[]]$Programs = @(),
        [bool]$IncludePowerShell7Advice = $true
    )
    $items = New-Object System.Collections.Generic.List[object]
    $add = {
        param($Name, $Status, $Detail, $Action)
        $items.Add([PSCustomObject]@{ Name = $Name; Status = $Status; Detail = $Detail; Action = $Action })
    }
    $os = Get-ToolkitDepOsFacts

    # Windows build range: the other edition of the tool covers the rest.
    $b = [int]$os.Build
    $outside = ($b -gt 0 -and ($b -lt $MinimumBuild -or ($MaximumBuild -gt 0 -and $b -gt $MaximumBuild)))
    $range = 'build ' + $MinimumBuild + $(if ($MaximumBuild -gt 0) { ' to ' + $MaximumBuild } else { ' or later' })
    if ($outside) {
        $act = $OutsideBuildAction
        if ([string]::IsNullOrEmpty($act)) { $act = 'Use a Windows version this tool supports (' + $range + ').' }
        & $add 'Windows build' 'Block' ('Build ' + $b + ' is outside ' + $range + '.') $act
    } else {
        & $add 'Windows build' 'Ok' ('Build ' + $b + ' (' + $range + ')') ''
    }

    if ([string]$os.InstallationType -eq 'Server Core') {
        if ($AllowServerCore) { & $add 'Server Core' 'Info' 'Server Core: no desktop programs (Event Viewer, Notepad) to open reports.' 'Copy the report folder to a PC with a desktop to read it.' }
        else { & $add 'Server Core' 'Block' 'This tool needs Windows with a desktop.' 'Run it on Windows Server with Desktop Experience or on Windows 10/11.' }
    }

    # PowerShell version and edition.
    $psv = $PSVersionTable.PSVersion
    $ed = 'Desktop'
    try { $ed = [string]$PSVersionTable.PSEdition } catch {}
    $psName = $(if ($ed -eq 'Core') { 'PowerShell ' } else { 'Windows PowerShell ' }) + $psv.ToString()
    if ($psv -lt $MinimumPSVersion) {
        & $add 'PowerShell version' 'Block' ($psName + ' is older than ' + $MinimumPSVersion + '.') 'Windows PowerShell 5.1 is part of Windows 10 version 1607 (Anniversary Update) and Windows Server 2016 and later. Update Windows to get it.'
    } else {
        & $add 'PowerShell version' 'Ok' $psName ''
    }

    # FullLanguage mode (the launcher checks this too; a direct .ps1 run does not).
    $lm = 'FullLanguage'
    try { $lm = [string]$ExecutionContext.SessionState.LanguageMode } catch {}
    if ($lm -ne 'FullLanguage') {
        & $add 'Language mode' 'Block' ('PowerShell runs in ' + $lm + ' mode (AppLocker or App Control for Business policy).') 'Ask the administrator of this PC to allow the tool, or run it where FullLanguage mode is allowed.'
    }

    # 32-bit PowerShell on 64-bit Windows sees a redirected registry and System32.
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        $st = $(if ($Require64BitProcess) { 'Block' } else { 'Warn' })
        & $add '64-bit PowerShell' $st 'This is 32-bit PowerShell on 64-bit Windows; some modules (BitLocker, Storage, Appx) and System32 programs are not visible.' 'Start the tool from its .cmd file, which opens 64-bit PowerShell, or run %SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe.'
    }

    if ($RequireAdmin) { $Admin = 'Required' }
    $elev = Get-ToolkitElevationState
    if ($Admin -ne 'None' -and -not $elev.IsAdmin) {
        if ($Admin -eq 'Required') {
            & $add 'Administrator' 'Block' 'The session is not elevated.' $elev.Advice
        } else {
            $skipped = ''
            if (@($AdminOnlyChecks).Count -gt 0) { $skipped = ' Skipped without it: ' + (@($AdminOnlyChecks) -join ', ') + '.' }
            & $add 'Administrator' 'Warn' ('Not elevated, so the results are partial.' + $skipped) $elev.Advice
        }
    }

    foreach ($c in @($Commands)) {
        if ([string]::IsNullOrEmpty($c)) { continue }
        if ($null -eq (Get-Command -Name $c -ErrorAction SilentlyContinue)) {
            & $add ('Command ' + $c) 'Block' ($c + ' is not available in ' + $psName + '.') $(if ($ed -eq 'Core') { 'Run the tool with /ForcePS5 to use Windows PowerShell 5.1.' } else { 'This Windows installation is missing a built-in part; run the System Repair Toolkit or DISM /RestoreHealth.' })
        }
    }
    foreach ($c in @($OptionalCommands)) {
        if ([string]::IsNullOrEmpty($c)) { continue }
        if ($null -eq (Get-Command -Name $c -ErrorAction SilentlyContinue)) {
            & $add ('Command ' + $c) 'Warn' ($c + ' is not available; the checks that use it are skipped.') 'Nothing to do unless you need those checks; the Windows feature that provides it may not be installed on this edition.'
        }
    }
    foreach ($m in @($Modules)) {
        if ([string]::IsNullOrEmpty($m)) { continue }
        if ($null -eq (Get-Module -ListAvailable -Name $m -ErrorAction SilentlyContinue)) {
            & $add ('Module ' + $m) 'Warn' ('The built-in ' + $m + ' module is not available.') 'The checks that need it are skipped. It ships with Windows features that may not be installed on this edition.'
        }
    }
    $sysDir = [string][Environment]::SystemDirectory
    foreach ($p in @($Programs)) {
        if ([string]::IsNullOrEmpty($p) -or [string]::IsNullOrEmpty($sysDir)) { continue }
        $full = Join-Path $sysDir $p
        if (-not (Test-Path -LiteralPath $full)) {
            & $add ('Program ' + $p) 'Block' ($p + ' was not found in ' + [Environment]::SystemDirectory + '.') 'This Windows installation is missing a built-in program; run the System Repair Toolkit or DISM /RestoreHealth.'
        }
    }

    $ps7 = $null
    if ($IncludePowerShell7Advice) {
        $ps7 = Get-ToolkitPowerShell7Status
        if ($ps7.Status -eq 'Warn') { & $add 'PowerShell 7' 'Warn' $ps7.Advice '' }
        else { & $add 'PowerShell 7' 'Info' $ps7.Advice '' }
    }

    $blocked = @($items | Where-Object { $_.Status -eq 'Block' }).Count
    $warned = @($items | Where-Object { $_.Status -eq 'Warn' }).Count
    return [PSCustomObject]@{
        ToolName = $ToolName; Ok = ($blocked -eq 0); Blocked = $blocked; Warnings = $warned
        Items = $items.ToArray(); Os = $os; PowerShell7 = $ps7; Elevation = $elev
    }
}

function Write-ToolkitDependencyReport {
    param(
        [Parameter(Mandatory = $true)]$Result,
        [switch]$ShowAll
    )
    $title = '[DEPENDENCIES] ' + $Result.ToolName + ': '
    if ($Result.Blocked -gt 0) { Write-Host ($title + $Result.Blocked + ' blocker(s), ' + $Result.Warnings + ' warning(s)') -ForegroundColor Red }
    elseif ($Result.Warnings -gt 0) { Write-Host ($title + 'ready, ' + $Result.Warnings + ' warning(s)') -ForegroundColor Yellow }
    else { Write-Host ($title + 'ready') -ForegroundColor Green }
    foreach ($i in @($Result.Items)) {
        # Ok lines only with -ShowAll; Info lines (PowerShell 7 advice, Server Core) always.
        if (-not $ShowAll -and $i.Status -eq 'Ok') { continue }
        $color = 'Gray'
        $tag = '[OK]   '
        switch ($i.Status) {
            'Block' { $color = 'Red'; $tag = '[BLOCK]' }
            'Warn'  { $color = 'Yellow'; $tag = '[WARN] ' }
            'Info'  { $color = 'Cyan'; $tag = '[INFO] ' }
        }
        Write-Host ('  ' + $tag + ' ' + $i.Name + ': ' + $i.Detail) -ForegroundColor $color
        if (-not [string]::IsNullOrEmpty([string]$i.Action)) { Write-Host ('          Action: ' + $i.Action) -ForegroundColor $color }
    }
}
# <<< COMPONENT components/shared/Toolkit-DependencyCheck.ps1
# >>> COMPONENT components/shared/Toolkit-SafeHelpers.ps1
# ============================================================================
# Component : Toolkit-SafeHelpers
# Version   : 1.2.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing
# Purpose   : Small StrictMode-safe building blocks used by every tool.
#               Get-ToolkitSafeProperty     - read a property without throwing
#               Get-ToolkitItemCount        - count $null / scalar / array safely
#               Invoke-ToolkitNativeCommand - run an .exe, capture stdout+stderr
#                                             and the exit code without PS 5.1
#                                             NativeCommandError under
#                                             ErrorActionPreference = Stop
#               Test-ToolkitAdministrator   - elevated token check
#               Test-ToolkitInteractiveSession - safe to prompt the user?
#               Get-ToolkitRegValue         - read one registry value or a default
#               Get-ToolkitRegistryItem     - all values of a key, 64-bit view (1.1.0)
#               Test-ToolkitRegistryKey     - key exists, 64-bit view (1.1.0)
#             1.2.0: Invoke-ToolkitNativeCommand writes the command line, exit code,
#             duration and output size to the run log (Write-ToolkitTrace from
#             Toolkit-Log, when that component is present; nothing is shown on screen).
#             1.1.0: a 32-bit PowerShell on 64-bit Windows sees HKLM\SOFTWARE
#             through WOW6432Node, where CurrentVersion lacks values such as
#             UBR and InstallDate and the servicing keys do not exist. The two
#             new functions always read the native (64-bit) view, and
#             Get-ToolkitRegValue now uses them.
# Source    : Windows11-EventViewer-Diagnostic v2.5.0 (Common-Helpers.ps1),
#             and Audit Mode v3.1.0 (Get-RegVal), renamed with the Toolkit-
#             prefix. Behaviour is unchanged.
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitSafeProperty {
    param(
        [Parameter(Mandatory = $false)]
        $InputObject,
        [Parameter(Mandatory = $true)]
        [string]$PropertyName,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    if ($null -eq $InputObject) { return $DefaultValue }
    $prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -eq $prop) { return $DefaultValue }
    if ($null -eq $prop.Value) { return $DefaultValue }
    return $prop.Value
}

function Get-ToolkitItemCount {
    param(
        [Parameter(Mandatory = $false)]
        $Items
    )
    if ($null -eq $Items) { return 0 }
    if ($Items -is [System.Array]) { return $Items.Count }
    if ($Items -is [System.Collections.ICollection]) { return $Items.Count }
    return 1
}

function Invoke-ToolkitNativeCommand {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [Parameter(Mandatory = $false)]
        [string[]]$Arguments = @()
    )
    $prevEap = $ErrorActionPreference
    $lines = New-Object System.Collections.Generic.List[string]
    $code = -1
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $ErrorActionPreference = 'Continue'
        $rawOut = @(& $FilePath @Arguments 2>&1)
        $code = $LASTEXITCODE
        foreach ($item in $rawOut) {
            if ($null -ne $item) {
                $lines.Add([string]$item)
            }
        }
    } catch {
        $lines.Add($_.Exception.Message)
        if ($code -eq 0 -or $code -eq -1) { $code = 1 }
    } finally {
        $ErrorActionPreference = $prevEap
    }
    if (Test-Path -LiteralPath 'Function:\Write-ToolkitTrace') {
        Write-ToolkitTrace 'CMD' ($FilePath + ' ' + ($Arguments -join ' ') + ' => exit ' + $code + ', ' + $lines.Count + ' line(s), ' + [int]$sw.Elapsed.TotalMilliseconds + ' ms')
    }
    return [PSCustomObject]@{
        ExitCode = $code
        Output   = @($lines.ToArray())
    }
}

function Test-ToolkitAdministrator {
    try {
        $id = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($id)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Test-ToolkitInteractiveSession {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsInputRedirected) { return $false }
        return $true
    } catch {
        return $false
    }
}

function ConvertTo-ToolkitNativeRegPath {
    param([string]$Path)
    $m = [regex]::Match($Path, '^(?i)(HKLM|HKEY_LOCAL_MACHINE|HKCU|HKEY_CURRENT_USER):?\\(.*)$')
    if (-not $m.Success) { return $null }
    $hive = [Microsoft.Win32.RegistryHive]::LocalMachine
    if ($m.Groups[1].Value -match '^(?i)HKCU|HKEY_CURRENT_USER$') { $hive = [Microsoft.Win32.RegistryHive]::CurrentUser }
    return @($hive, $m.Groups[2].Value.TrimEnd('\'))
}

function Open-ToolkitNativeRegKey {
    param([string]$Path)
    $parts = ConvertTo-ToolkitNativeRegPath -Path $Path
    if ($null -eq $parts) { return $null }
    $view = [Microsoft.Win32.RegistryView]::Default
    if ([Environment]::Is64BitOperatingSystem) { $view = [Microsoft.Win32.RegistryView]::Registry64 }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($parts[0], $view)
    try {
        return $base.OpenSubKey($parts[1], $false)
    } finally {
        $base.Dispose()
    }
}

function Test-ToolkitRegistryKey {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    try {
        $k = Open-ToolkitNativeRegKey -Path $Path
        if ($null -eq $k) {
            if ($null -eq (ConvertTo-ToolkitNativeRegPath -Path $Path)) { return (Test-Path -LiteralPath $Path) }
            return $false
        }
        $k.Dispose()
        return $true
    } catch {
        return (Test-Path -LiteralPath $Path)
    }
}

function Get-ToolkitRegistryItem {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    try {
        $k = Open-ToolkitNativeRegKey -Path $Path
        if ($null -eq $k) {
            if ($null -eq (ConvertTo-ToolkitNativeRegPath -Path $Path)) {
                return (Get-ItemProperty -LiteralPath $Path -ErrorAction Stop)
            }
            return $null
        }
        try {
            $h = [ordered]@{}
            foreach ($n in $k.GetValueNames()) {
                $key = $n
                if ([string]::IsNullOrEmpty($key)) { $key = '(default)' }
                $h[$key] = $k.GetValue($n, $null, [Microsoft.Win32.RegistryValueOptions]::None)
            }
            return [PSCustomObject]$h
        } finally {
            $k.Dispose()
        }
    } catch {
        try { return (Get-ItemProperty -LiteralPath $Path -ErrorAction Stop) } catch { return $null }
    }
}

function Get-ToolkitRegValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    $item = Get-ToolkitRegistryItem -Path $Path
    if ($null -eq $item) { return $DefaultValue }
    return (Get-ToolkitSafeProperty -InputObject $item -PropertyName $Name -DefaultValue $DefaultValue)
}
# <<< COMPONENT components/shared/Toolkit-SafeHelpers.ps1

# >>> COMPONENT components/shared/Toolkit-ScrollbackReplay.ps1
# ============================================================================
# Component : Toolkit-ScrollbackReplay
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing (self-contained)
# Purpose   : Run the tool inside the VT alternate screen buffer ("no-scroll",
#             so the window never scrolls into empty black space), then at
#             finish / error / Ctrl+C return to the normal buffer and REPLAY
#             everything that was printed, so the operator can scroll back and
#             copy/paste the full session text.
#
# How it works
#   1. Enter-ToolkitAltBuffer switches to the alternate buffer and turns on
#      capture. While capture is on, the Write-Host proxy below records every
#      Write-Host call (text, colors, -NoNewline) in memory and, when the
#      launcher provides $env:TOOLKIT_REPLAY_FILE, appends the plain text to
#      that file as a crash-safe copy.
#   2. Exit-ToolkitAltBuffer switches back to the normal buffer and re-prints
#      the captured output (with its colors) between two banner lines, then
#      deletes TOOLKIT_REPLAY_FILE. Call it from the outermost finally block.
#   3. Wait-ToolkitExitKey shows the close prompt in the normal buffer, after
#      QuickEdit has been restored, so text can be selected and copied.
#   4. Launcher contract (crash safety): if PowerShell dies before step 2,
#      TOOLKIT_REPLAY_FILE still exists. The .cmd launcher then emits
#      ESC[?1049l, types the file and pauses. See launcher/ in this repo.
#
# Recommended finally-block order
#   Stop-Transcript (if used) -> restore console input mode (QuickEdit) ->
#   Exit-ToolkitAltBuffer -> Wait-ToolkitExitKey -> other cleanup.
#
# Notes
#   - Only Write-Host output is captured. Output written with
#     [Console]::Write, native tools printing straight to the console, and
#     prompt text typed by choice.exe / Read-Host are not captured.
#   - The proxy is transparent: it forwards the exact bound parameters to
#     Microsoft.PowerShell.Utility\Write-Host, so Start-Transcript still
#     records the output as before.
#   - Capture is capped (default 20000 records); the oldest records are
#     dropped first and the replay banner says how many were dropped.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitCaptureEnabled  = $false
$script:ToolkitCaptureMax      = 20000
$script:ToolkitCaptureDropped  = 0
$script:ToolkitCaptureBuffer   = New-Object System.Collections.Generic.List[object]
$script:ToolkitAltBufferActive = $false
$script:ToolkitReplayFileOk    = $false
if ($null -eq (Get-Variable -Name ToolkitActivityLineVisible -Scope Script -ErrorAction SilentlyContinue)) {
    $script:ToolkitActivityLineVisible = $false
}

function Write-Host {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false, Position = 0, ValueFromPipeline = $true)]
        [AllowNull()]
        [object]$Object,
        [Parameter(Mandatory = $false)]
        [switch]$NoNewline,
        [Parameter(Mandatory = $false)]
        [object]$Separator,
        [Parameter(Mandatory = $false)]
        [System.ConsoleColor]$ForegroundColor,
        [Parameter(Mandatory = $false)]
        [System.ConsoleColor]$BackgroundColor
    )
    process {
        # A live status line from Toolkit-Activity is erased first so normal
        # output never lands on top of it.
        if ($script:ToolkitActivityLineVisible) {
            try { Clear-ToolkitActivityStatus } catch {}
        }
        if ($script:ToolkitCaptureEnabled) {
            try { Add-ToolkitCaptureRecord -BoundParameters $PSBoundParameters } catch {}
        }
        Microsoft.PowerShell.Utility\Write-Host @PSBoundParameters
    }
}

function Add-ToolkitCaptureRecord {
    param(
        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]$BoundParameters
    )
    # $PSBoundParameters is a Dictionary[string, object]. Its IDictionary.Contains is an
    # explicit interface member that PowerShell 7 cannot call ("Cannot find an overload
    # for Contains"), which left the replay empty. The key list is read instead.
    $keys = @($BoundParameters.Keys | ForEach-Object { [string]$_ })
    $text = ''
    if (($keys -contains 'Object') -and $null -ne $BoundParameters['Object']) {
        $obj = $BoundParameters['Object']
        if (($obj -is [System.Collections.IEnumerable]) -and -not ($obj -is [string])) {
            $sep = ' '
            if (($keys -contains 'Separator') -and $null -ne $BoundParameters['Separator']) {
                $sep = [string]$BoundParameters['Separator']
            }
            $parts = New-Object System.Collections.Generic.List[string]
            foreach ($item in $obj) { $parts.Add([string]$item) }
            $text = ($parts.ToArray() -join $sep)
        } else {
            $text = [string]$obj
        }
    }
    $noNl = $false
    if (($keys -contains 'NoNewline')) { $noNl = [bool]$BoundParameters['NoNewline'] }
    $fg = ''
    if (($keys -contains 'ForegroundColor')) { $fg = [string]$BoundParameters['ForegroundColor'] }
    $bg = ''
    if (($keys -contains 'BackgroundColor')) { $bg = [string]$BoundParameters['BackgroundColor'] }

    if ($script:ToolkitCaptureBuffer.Count -ge $script:ToolkitCaptureMax) {
        $script:ToolkitCaptureBuffer.RemoveAt(0)
        $script:ToolkitCaptureDropped++
    }
    $script:ToolkitCaptureBuffer.Add([PSCustomObject]@{
        Text      = $text
        NoNewline = $noNl
        Fg        = $fg
        Bg        = $bg
    })

    if ($script:ToolkitReplayFileOk) {
        try {
            $line = $text
            if (-not $noNl) { $line = $line + [Environment]::NewLine }
            [System.IO.File]::AppendAllText($env:TOOLKIT_REPLAY_FILE, $line, (New-Object System.Text.UTF8Encoding($false)))
        } catch {
            $script:ToolkitReplayFileOk = $false
        }
    }
}

function Enter-ToolkitAltBuffer {
    if ($script:ToolkitAltBufferActive) { return $true }
    try {
        $esc = [char]27
        [Console]::Write(($esc + '[?1049h' + $esc + '[2J' + $esc + '[H'))
    } catch {
        return $false
    }
    $script:ToolkitAltBufferActive = $true
    $script:ToolkitCaptureBuffer.Clear()
    $script:ToolkitCaptureDropped = 0
    $script:ToolkitReplayFileOk = $false
    if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_REPLAY_FILE)) {
        try {
            [System.IO.File]::WriteAllText($env:TOOLKIT_REPLAY_FILE, '', (New-Object System.Text.UTF8Encoding($false)))
            $script:ToolkitReplayFileOk = $true
        } catch {
            $script:ToolkitReplayFileOk = $false
        }
    }
    $script:ToolkitCaptureEnabled = $true
    return $true
}

function Invoke-ToolkitCaptureReplay {
    $count = $script:ToolkitCaptureBuffer.Count
    if ($count -eq 0) { return }
    $rule = '----------------------------------------------------------------------------'
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host ' SESSION OUTPUT (scrollback restored - scroll up, select and copy as needed)' -ForegroundColor DarkGray
    if ($script:ToolkitCaptureDropped -gt 0) {
        Microsoft.PowerShell.Utility\Write-Host (' Note: the first ' + $script:ToolkitCaptureDropped + ' line(s) were dropped from this replay; see the log file for the full text.') -ForegroundColor DarkGray
    }
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    foreach ($rec in $script:ToolkitCaptureBuffer) {
        $p = @{ Object = $rec.Text }
        if ($rec.NoNewline) { $p['NoNewline'] = $true }
        if (-not [string]::IsNullOrEmpty($rec.Fg)) { $p['ForegroundColor'] = $rec.Fg }
        if (-not [string]::IsNullOrEmpty($rec.Bg)) { $p['BackgroundColor'] = $rec.Bg }
        try {
            Microsoft.PowerShell.Utility\Write-Host @p
        } catch {
            try { [Console]::WriteLine($rec.Text) } catch {}
        }
    }
    Microsoft.PowerShell.Utility\Write-Host ''
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host ' END OF SESSION OUTPUT' -ForegroundColor DarkGray
    Microsoft.PowerShell.Utility\Write-Host $rule -ForegroundColor DarkGray
}

function Exit-ToolkitAltBuffer {
    param(
        [Parameter(Mandatory = $false)]
        [switch]$NoReplay
    )
    if (-not $script:ToolkitAltBufferActive) { return }
    $script:ToolkitCaptureEnabled = $false
    try { [Console]::Write(([char]27 + '[?1049l')) } catch {}
    $script:ToolkitAltBufferActive = $false
    if (-not $NoReplay) {
        try { Invoke-ToolkitCaptureReplay } catch {}
    }
    $script:ToolkitCaptureBuffer.Clear()
    if (-not [string]::IsNullOrWhiteSpace($env:TOOLKIT_REPLAY_FILE)) {
        try {
            if (Test-Path -LiteralPath $env:TOOLKIT_REPLAY_FILE) {
                Remove-Item -LiteralPath $env:TOOLKIT_REPLAY_FILE -Force -ErrorAction SilentlyContinue
            }
        } catch {}
    }
    $script:ToolkitReplayFileOk = $false
}

function Wait-ToolkitExitKey {
    param(
        [Parameter(Mandatory = $false)]
        [string]$PausedFlagPath = '',
        [Parameter(Mandatory = $false)]
        [string]$Message = 'Press ENTER or ESC to close this window...'
    )
    $prevCtrlC = $false
    $ctrlCSet = $false
    try {
        Microsoft.PowerShell.Utility\Write-Host ''
        Microsoft.PowerShell.Utility\Write-Host '============================================================================' -ForegroundColor DarkGray
        Microsoft.PowerShell.Utility\Write-Host 'Tip: select text with the mouse and press Ctrl+C or ENTER to copy it.' -ForegroundColor DarkGray
        Microsoft.PowerShell.Utility\Write-Host $Message -ForegroundColor White -NoNewline
        try {
            $prevCtrlC = [Console]::TreatControlCAsInput
            [Console]::TreatControlCAsInput = $true
            $ctrlCSet = $true
        } catch {}
        Start-Sleep -Milliseconds 250
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
        while ($true) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -eq [ConsoleKey]::Enter -or $k.Key -eq [ConsoleKey]::Escape) { break }
        }
        Microsoft.PowerShell.Utility\Write-Host ''
    } catch {
        try { [void](Read-Host '') } catch {}
    } finally {
        if ($ctrlCSet) {
            try { [Console]::TreatControlCAsInput = $prevCtrlC } catch {}
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($PausedFlagPath)) {
        try { [System.IO.File]::WriteAllText($PausedFlagPath, '1', [System.Text.Encoding]::ASCII) } catch {}
    }
}
# <<< COMPONENT components/shared/Toolkit-ScrollbackReplay.ps1

# >>> COMPONENT components/shared/Toolkit-SessionGuards.ps1
# ============================================================================
# Component : Toolkit-SessionGuards
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: console/Toolkit-ScrollbackReplay.ps1 (Enter-/Exit-ToolkitAltBuffer)
# Purpose   : Session-only console and power guards. Nothing is written to the
#             registry or the power plan; everything is restored on exit.
#               - QuickEdit off while running (a stray click can't pause the run)
#               - Idle sleep blocked while running (SetThreadExecutionState)
#               - VT processing enabled on conhost.exe so escape codes work
#               - No-scroll alternate buffer (default on, -AllowScroll to skip)
#               - Windows Terminal taskbar progress (OSC 9;4)
#             Exit-ToolkitSessionGuards restores QuickEdit FIRST, then leaves
#             the alternate buffer and replays the session output, so the
#             operator can scroll back and select/copy text immediately.
# Source    : Merged from Windows11-EventViewer-Diagnostic v2.5.0
#             (Session-Guards.ps1) and Windows11-AuditMode-Sysprep v3.1.0
#             (Repair-ConsoleProgress.ps1).
#             1.0.1: VT support is checked on the console itself, not assumed from
#             WT_SESSION. A console window started from Windows Terminal (for
#             example with "start" or a second UAC prompt) inherits WT_SESSION
#             but is conhost.exe; without VT on, the no-scroll and taskbar escape
#             codes were printed as text there.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitGuardWin32Loaded      = $false
$script:ToolkitGuardInputHandle      = [IntPtr]::Zero
$script:ToolkitGuardInputMode        = [uint32]0
$script:ToolkitGuardInputModeSaved   = $false
$script:ToolkitGuardOutputHandle     = [IntPtr]::Zero
$script:ToolkitGuardOutputMode       = [uint32]0
$script:ToolkitGuardOutputModeSaved  = $false
$script:ToolkitGuardSleepActive      = $false
$script:ToolkitGuardIsWindowsTerminal = (-not [string]::IsNullOrEmpty($env:WT_SESSION))
$script:ToolkitGuardVtOk             = $true

function Initialize-ToolkitGuardInterop {
    if ($script:ToolkitGuardWin32Loaded) { return }
    if ($null -ne ('ToolkitConsoleGuard' -as [type])) {
        $script:ToolkitGuardWin32Loaded = $true
        return
    }
    $csCode = @'
using System;
using System.Runtime.InteropServices;

public static class ToolkitConsoleGuard {
    public const int STD_INPUT_HANDLE = -10;
    public const int STD_OUTPUT_HANDLE = -11;
    public const uint ENABLE_VIRTUAL_TERMINAL_PROCESSING = 0x0004;
    public const uint ENABLE_QUICK_EDIT_MODE = 0x0040;
    public const uint ENABLE_EXTENDED_FLAGS = 0x0080;
    public const uint ES_CONTINUOUS = 0x80000000;
    public const uint ES_SYSTEM_REQUIRED = 0x00000001;

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint SetThreadExecutionState(uint esFlags);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr GetStdHandle(int nStdHandle);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
}
'@
    try {
        Add-Type -TypeDefinition $csCode -Language CSharp -ErrorAction Stop
        $script:ToolkitGuardWin32Loaded = $true
    } catch {
        $script:ToolkitGuardWin32Loaded = $false
    }
}

function Set-ToolkitTaskbarProgress {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 4)]
        [int]$State,
        [Parameter(Mandatory = $false)]
        [int]$Percent = 0
    )
    if (-not $script:ToolkitGuardIsWindowsTerminal -or -not $script:ToolkitGuardVtOk) { return }
    $p = [Math]::Max(0, [Math]::Min(100, $Percent))
    try {
        [Console]::Write(('{0}]9;4;{1};{2}{3}' -f [char]27, $State, $p, [char]7))
    } catch {}
}

function Enter-ToolkitSessionGuards {
    param(
        [Parameter(Mandatory = $false)]
        [bool]$AllowScroll = $false,
        [Parameter(Mandatory = $false)]
        [bool]$NonInteractive = $false
    )
    Initialize-ToolkitGuardInterop
    $invalidHandle = New-Object System.IntPtr(-1)
    $quickEditOff = $false
    $vtReady = $false
    $vtKnown = $false

    if ($script:ToolkitGuardWin32Loaded) {
        # 1. Idle sleep guard
        try {
            $flags = [uint32]([ToolkitConsoleGuard]::ES_CONTINUOUS -bor [ToolkitConsoleGuard]::ES_SYSTEM_REQUIRED)
            $script:ToolkitGuardSleepActive = ([ToolkitConsoleGuard]::SetThreadExecutionState($flags) -ne 0)
        } catch {
            $script:ToolkitGuardSleepActive = $false
        }

        # 2. QuickEdit off (original input mode saved for exact restore)
        try {
            $hIn = [ToolkitConsoleGuard]::GetStdHandle([ToolkitConsoleGuard]::STD_INPUT_HANDLE)
            $mode = [uint32]0
            if ($hIn -ne [IntPtr]::Zero -and $hIn -ne $invalidHandle -and [ToolkitConsoleGuard]::GetConsoleMode($hIn, [ref]$mode)) {
                $script:ToolkitGuardInputHandle = $hIn
                $script:ToolkitGuardInputMode = $mode
                $clearMask = [uint32]([uint32]::MaxValue -bxor [ToolkitConsoleGuard]::ENABLE_QUICK_EDIT_MODE)
                $newMode = [uint32](([uint32]$mode -band $clearMask) -bor [ToolkitConsoleGuard]::ENABLE_EXTENDED_FLAGS)
                if ([ToolkitConsoleGuard]::SetConsoleMode($hIn, $newMode)) {
                    $script:ToolkitGuardInputModeSaved = $true
                    $quickEditOff = $true
                }
            }
        } catch {}

        # 3. VT processing so the alternate buffer and taskbar escape codes work. Checked
        #    on the console itself, also when WT_SESSION is set (see 1.0.1 above).
        try {
            $hOut = [ToolkitConsoleGuard]::GetStdHandle([ToolkitConsoleGuard]::STD_OUTPUT_HANDLE)
            $outMode = [uint32]0
            $vtBit = [ToolkitConsoleGuard]::ENABLE_VIRTUAL_TERMINAL_PROCESSING
            if ($hOut -ne [IntPtr]::Zero -and $hOut -ne $invalidHandle -and [ToolkitConsoleGuard]::GetConsoleMode($hOut, [ref]$outMode)) {
                $vtKnown = $true
                if (([uint32]$outMode -band $vtBit) -ne 0) {
                    $vtReady = $true
                } elseif ([ToolkitConsoleGuard]::SetConsoleMode($hOut, [uint32]([uint32]$outMode -bor $vtBit))) {
                    $script:ToolkitGuardOutputHandle = $hOut
                    $script:ToolkitGuardOutputMode = $outMode
                    $script:ToolkitGuardOutputModeSaved = $true
                    $vtReady = $true
                }
            }
        } catch {}
    }
    # Output redirected or the console API unavailable: fall back to what WT_SESSION says
    if (-not $vtKnown) { $vtReady = $script:ToolkitGuardIsWindowsTerminal }
    $script:ToolkitGuardVtOk = $vtReady

    # 4. No-scroll alternate buffer (interactive, VT-capable, not redirected, no /AllowScroll)
    $noScroll = $false
    $interactiveOut = $false
    try {
        $interactiveOut = (-not $NonInteractive) -and [Environment]::UserInteractive -and (-not [Console]::IsOutputRedirected)
    } catch {
        $interactiveOut = $false
    }
    if ((-not $AllowScroll) -and $interactiveOut -and $vtReady) {
        $noScroll = Enter-ToolkitAltBuffer
    }

    return [PSCustomObject]@{
        Host         = $(if ($script:ToolkitGuardIsWindowsTerminal) { 'Windows Terminal' } else { 'Console Host' })
        QuickEditOff = $quickEditOff
        SleepGuard   = $script:ToolkitGuardSleepActive
        NoScroll     = $noScroll
        VtReady      = $vtReady
    }
}

function Exit-ToolkitSessionGuards {
    param(
        [Parameter(Mandatory = $false)]
        [switch]$NoReplay
    )
    Set-ToolkitTaskbarProgress -State 0 -Percent 0

    # Restore QuickEdit before the replay so the operator can select text at once
    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardInputModeSaved) {
        try {
            $restoreMode = [uint32]([uint32]$script:ToolkitGuardInputMode -bor [ToolkitConsoleGuard]::ENABLE_EXTENDED_FLAGS)
            [void][ToolkitConsoleGuard]::SetConsoleMode($script:ToolkitGuardInputHandle, $restoreMode)
        } catch {}
        $script:ToolkitGuardInputModeSaved = $false
    }

    # Leave the alternate buffer (needs VT still on) and replay the session output
    if ($NoReplay) {
        Exit-ToolkitAltBuffer -NoReplay
    } else {
        Exit-ToolkitAltBuffer
    }

    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardOutputModeSaved) {
        try { [void][ToolkitConsoleGuard]::SetConsoleMode($script:ToolkitGuardOutputHandle, $script:ToolkitGuardOutputMode) } catch {}
        $script:ToolkitGuardOutputModeSaved = $false
    }

    if ($script:ToolkitGuardWin32Loaded -and $script:ToolkitGuardSleepActive) {
        try { [void][ToolkitConsoleGuard]::SetThreadExecutionState([ToolkitConsoleGuard]::ES_CONTINUOUS) } catch {}
        $script:ToolkitGuardSleepActive = $false
    }
}
# <<< COMPONENT components/shared/Toolkit-SessionGuards.ps1

# >>> COMPONENT components/shared/Toolkit-Activity.ps1
# ============================================================================
# Component : Toolkit-Activity
# Version   : 1.1.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: optional console/Toolkit-SessionGuards.ps1 (Set-ToolkitTaskbarProgress,
#             used for the Windows Terminal tab/taskbar indicator when loaded);
#             optional logging/Toolkit-Log.ps1 (1.1.0: every step is also written to
#             the run log through Write-ToolkitTrace, never on screen)
# Purpose   : Show that a tool is running and how far it has got WITHOUT
#             Write-Progress. Write-Progress draws a block at the top of the
#             window that does not survive the no-scroll alternate buffer,
#             leaves artifacts on conhost, is lost from logs, and does not move
#             while a native program (dism.exe, sfc.exe, chkdsk.exe) is busy.
#
#             Four indicators, all optional and all safe to call when the
#             console is redirected or non-interactive:
#               1. Step lines   "[06:14:02] Step 3 of 7: DISM ScanHealth"
#                               (Write-Host, so they are logged and replayed)
#               2. Live status  one line redrawn in place with a spinner,
#                               the step, the label, percent if known and the
#                               elapsed time. Never logged (it is transient).
#               3. Heartbeat    the window title changes every second
#                               "[/ RUNNING 03:12 3/7 42%] Tool - Label"
#                               from a background runspace, so the operator can
#                               see the script is alive even while the main
#                               thread is blocked in a long cmdlet or exe.
#               4. Taskbar      Windows Terminal tab/taskbar progress (OSC 9;4):
#                               percent when known, indeterminate otherwise,
#                               warning state (yellow) while waiting for input.
#
#   Start-ToolkitActivity            -Name <tool> [-TotalSteps <n>] [-NoHeartbeat]
#   Set-ToolkitActivityStep          -Step <n> -Label <text> [-Percent <0-100>]
#   Write-ToolkitActivityStatus      [-Text <text>] [-Percent <0-100>]
#   Clear-ToolkitActivityStatus
#   Set-ToolkitActivityWaiting       [-Waiting <bool>] [-Reason <text>]
#   Invoke-ToolkitProcessWithActivity -FilePath <exe> [-ArgumentList <string|string[]>]
#                                     [-Label <text>] [-LogPath <file>] [-Quiet]
#   Stop-ToolkitActivity             [-Result Completed|Failed|Cancelled]
#   Format-ToolkitDuration           -Duration <TimeSpan>
#
# Invoke-ToolkitProcessWithActivity runs a console program with its output
# redirected to a temporary file and follows that file: lines the program
# overwrites with carriage returns (progress bars such as
# "[=====   42.0%   ]" or "Verification 42% complete.") update the live status
# line and the percent instead of flooding the screen; every other line is
# printed once with Write-Host. sfc.exe writes UTF-16 when redirected and dism
# writes the OEM code page; both are detected. The program is never killed:
# if the script is stopped with Ctrl+C the program keeps running and a warning
# says so.
#
# 1.0.2: arguments are quoted with the Windows (CommandLineToArgvW) rules, so a
# value ending in a backslash ("C:\Mount Dir\") no longer swallows its closing
# quote; an exit code that cannot be read is reported as -1, never as 0.
#
# Call Stop-ToolkitActivity in the outermost finally block, BEFORE
# Exit-ToolkitSessionGuards, so the title and taskbar are restored first.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitActivityState = [hashtable]::Synchronized(@{
    Name       = ''
    Label      = ''
    Step       = 0
    Total      = 0
    Percent    = -1
    Waiting    = $false
    Running    = $false
    StartedUtc = [DateTime]::UtcNow
    StepUtc    = [DateTime]::UtcNow
})
$script:ToolkitActivityLineVisible = $false
$script:ToolkitActivityLineWidth   = 0
$script:ToolkitActivitySpin        = 0
$script:ToolkitActivityOrigTitle   = $null
$script:ToolkitActivityHeartbeat   = $null
$script:ToolkitActivityTaskbarOk   = $false
$script:ToolkitActivityLastTaskbar = ''

function Format-ToolkitDuration {
    param(
        [Parameter(Mandatory = $true)]
        [TimeSpan]$Duration
    )
    $total = [int64][Math]::Floor($Duration.TotalSeconds)
    if ($total -lt 0) { $total = 0 }
    $h = [int64][Math]::Floor($total / 3600)
    $m = [int64][Math]::Floor(($total % 3600) / 60)
    $s = [int64]($total % 60)
    if ($h -gt 0) { return ('{0}h {1:00}m {2:00}s' -f $h, $m, $s) }
    if ($m -gt 0) { return ('{0}m {1:00}s' -f $m, $s) }
    return ('{0}s' -f $s)
}

function Test-ToolkitActivityLiveConsole {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsOutputRedirected) { return $false }
        return $true
    } catch {
        return $false
    }
}

function Set-ToolkitActivityTaskbar {
    param([int]$State, [int]$Percent = 0)
    if (-not $script:ToolkitActivityTaskbarOk) { return }
    $key = [string]$State + ':' + [string]$Percent
    if ($key -eq $script:ToolkitActivityLastTaskbar) { return }
    $script:ToolkitActivityLastTaskbar = $key
    try { Set-ToolkitTaskbarProgress -State $State -Percent $Percent } catch {}
}

function Update-ToolkitActivityTaskbar {
    $st = $script:ToolkitActivityState
    if (-not $st.Running) { return }
    if ($st.Waiting) {
        $p = [Math]::Max(0, [int]$st.Percent)
        Set-ToolkitActivityTaskbar -State 4 -Percent $p
    } elseif ($st.Percent -ge 0) {
        Set-ToolkitActivityTaskbar -State 1 -Percent ([int]$st.Percent)
    } else {
        Set-ToolkitActivityTaskbar -State 3 -Percent 0
    }
}

function Start-ToolkitActivityHeartbeat {
    if ($null -ne $script:ToolkitActivityHeartbeat) { return }
    $body = {
        param($S)
        $frames = @('|', '/', '-', '\')
        $i = 0
        while ($S.Running) {
            try {
                $el = [DateTime]::UtcNow - $S.StartedUtc
                $sec = [int64][Math]::Floor($el.TotalSeconds)
                if ($sec -ge 3600) {
                    $clock = '{0}:{1:00}:{2:00}' -f [int64][Math]::Floor($sec / 3600), [int64][Math]::Floor(($sec % 3600) / 60), ($sec % 60)
                } else {
                    $clock = '{0:00}:{1:00}' -f [int64][Math]::Floor($sec / 60), ($sec % 60)
                }
                $tag = 'RUNNING'
                if ($S.Waiting) { $tag = 'WAITING FOR INPUT' }
                $extra = ''
                if ($S.Total -gt 0 -and $S.Step -gt 0) { $extra += ' ' + $S.Step + '/' + $S.Total }
                if ($S.Percent -ge 0) { $extra += ' ' + $S.Percent + '%' }
                $t = '[' + $frames[$i % 4] + ' ' + $tag + ' ' + $clock + $extra + '] ' + $S.Name
                if (-not [string]::IsNullOrEmpty($S.Label)) { $t += ' - ' + $S.Label }
                [Console]::Title = $t
            } catch {}
            $i++
            Start-Sleep -Milliseconds 1000
        }
    }
    try {
        $ps = [PowerShell]::Create()
        [void]$ps.AddScript($body.ToString()).AddArgument($script:ToolkitActivityState)
        $handle = $ps.BeginInvoke()
        $script:ToolkitActivityHeartbeat = @{ PS = $ps; Handle = $handle }
    } catch {
        $script:ToolkitActivityHeartbeat = $null
    }
}

function Stop-ToolkitActivityHeartbeat {
    $hb = $script:ToolkitActivityHeartbeat
    if ($null -eq $hb) { return }
    $script:ToolkitActivityHeartbeat = $null
    try {
        [void]$hb.Handle.AsyncWaitHandle.WaitOne(2000)
        if (-not $hb.Handle.IsCompleted) { [void]$hb.PS.Stop() }
    } catch {}
    try { $hb.PS.Dispose() } catch {}
}

function Start-ToolkitActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 1000)]
        [int]$TotalSteps = 0,
        [Parameter(Mandatory = $false)]
        [switch]$NoHeartbeat
    )
    $st = $script:ToolkitActivityState
    $st.Name = $Name
    $st.Label = 'Starting'
    $st.Step = 0
    $st.Total = $TotalSteps
    $st.Percent = -1
    $st.Waiting = $false
    $st.StartedUtc = [DateTime]::UtcNow
    $st.StepUtc = [DateTime]::UtcNow
    $st.Running = $true

    if ($null -eq $script:ToolkitActivityOrigTitle) {
        try { $script:ToolkitActivityOrigTitle = [Console]::Title } catch { $script:ToolkitActivityOrigTitle = $null }
    }
    $script:ToolkitActivityTaskbarOk = ($null -ne (Get-Command -Name Set-ToolkitTaskbarProgress -CommandType Function -ErrorAction SilentlyContinue))
    $script:ToolkitActivityLastTaskbar = ''
    Update-ToolkitActivityTaskbar
    if (-not $NoHeartbeat) { Start-ToolkitActivityHeartbeat }
}

function Clear-ToolkitActivityStatus {
    if (-not $script:ToolkitActivityLineVisible) { return }
    $script:ToolkitActivityLineVisible = $false
    try {
        $w = [Math]::Max(1, $script:ToolkitActivityLineWidth)
        [Console]::Write(([string][char]13 + (' ' * $w) + [string][char]13))
    } catch {}
}

function Set-ToolkitActivityStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1000)]
        [int]$Step,
        [Parameter(Mandatory = $true)]
        [string]$Label,
        [Parameter(Mandatory = $false)]
        [ValidateRange(-1, 100)]
        [int]$Percent = -1
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $st.Step = $Step
    $st.Label = $Label
    $st.Waiting = $false
    $st.StepUtc = [DateTime]::UtcNow
    if ($Percent -ge 0) {
        $st.Percent = $Percent
    } elseif ($st.Total -gt 0 -and $Step -gt 0) {
        $st.Percent = [int][Math]::Floor(100.0 * ($Step - 1) / $st.Total)
    } else {
        $st.Percent = -1
    }
    $head = '[' + (Get-Date).ToString('HH:mm:ss') + '] '
    if ($st.Total -gt 0 -and $Step -gt 0) {
        $head += 'Step ' + $Step + ' of ' + $st.Total + ': '
    }
    Write-Host ''
    Write-Host ($head + $Label) -ForegroundColor Cyan
    if (Test-Path -LiteralPath 'Function:\Write-ToolkitTrace') {
        Write-ToolkitTrace 'STEP' ('step ' + $Step + '/' + $st.Total + ': ' + $Label)
    }
    Update-ToolkitActivityTaskbar
}

function Write-ToolkitActivityStatus {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$Text = '',
        [Parameter(Mandatory = $false)]
        [double]$Percent = -1
    )
    $st = $script:ToolkitActivityState
    if ($Percent -ge 0) {
        $st.Percent = [int][Math]::Min(100, [Math]::Floor($Percent))
        Update-ToolkitActivityTaskbar
    }
    if (-not (Test-ToolkitActivityLiveConsole)) { return }

    $frames = @('|', '/', '-', '\')
    $script:ToolkitActivitySpin++
    $spin = $frames[$script:ToolkitActivitySpin % 4]
    $line = '  [' + $spin + '] '
    if ($st.Total -gt 0 -and $st.Step -gt 0) { $line += $st.Step.ToString() + '/' + $st.Total + ' ' }
    $label = $Text
    if ([string]::IsNullOrEmpty($label)) { $label = [string]$st.Label }
    $line += $label
    if ($Percent -ge 0) {
        $line += '  ' + $Percent.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture) + '%'
    } elseif ($st.Percent -ge 0 -and [string]::IsNullOrEmpty($Text)) {
        $line += '  ' + $st.Percent + '%'
    }
    $line += '  ' + (Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $st.StepUtc))
    if ($st.Waiting) { $line += '  (waiting for input)' }

    $width = 79
    try {
        $ww = [int][Console]::WindowWidth
        if ($ww -gt 20) { $width = $ww - 1 }
    } catch {}
    if ($line.Length -gt $width) { $line = $line.Substring(0, $width) }
    $pad = [Math]::Max($line.Length, $script:ToolkitActivityLineWidth)
    try {
        [Console]::Write(([string][char]13 + $line.PadRight($pad)))
        $script:ToolkitActivityLineVisible = $true
        $script:ToolkitActivityLineWidth = $pad
    } catch {}
}

function Set-ToolkitActivityWaiting {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [bool]$Waiting = $true,
        [Parameter(Mandatory = $false)]
        [string]$Reason = ''
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $st.Waiting = $Waiting
    Update-ToolkitActivityTaskbar
}

function Stop-ToolkitActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('Completed', 'Failed', 'Cancelled', 'Silent')]
        [string]$Result = 'Completed'
    )
    $st = $script:ToolkitActivityState
    Clear-ToolkitActivityStatus
    $wasRunning = [bool]$st.Running
    $st.Running = $false
    Stop-ToolkitActivityHeartbeat
    if ($wasRunning) {
        Set-ToolkitActivityTaskbar -State 0 -Percent 0
        if ($Result -ne 'Silent') {
            $took = Format-ToolkitDuration -Duration ([DateTime]::UtcNow - $st.StartedUtc)
            $color = 'Gray'
            if ($Result -eq 'Failed') { $color = 'Red' } elseif ($Result -eq 'Cancelled') { $color = 'Yellow' }
            Write-Host ('[' + (Get-Date).ToString('HH:mm:ss') + '] ' + $st.Name + ' ' + $Result.ToLowerInvariant() + ' after ' + $took + '.') -ForegroundColor $color
        }
    }
    if ($null -ne $script:ToolkitActivityOrigTitle) {
        try { [Console]::Title = $script:ToolkitActivityOrigTitle } catch {}
        $script:ToolkitActivityOrigTitle = $null
    }
}

function ConvertTo-ToolkitArgumentString {
    param([object]$ArgumentList)
    if ($null -eq $ArgumentList) { return '' }
    if ($ArgumentList -is [string]) { return $ArgumentList }
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($a in @($ArgumentList)) {
        $s = [string]$a
        if ($s.Length -eq 0) { $parts.Add('""'); continue }
        if ($s.IndexOfAny([char[]]@(' ', "`t", '"')) -ge 0) {
            # CommandLineToArgvW / C runtime rules: backslashes are literal unless they
            # come before a quote. Before an embedded quote they are doubled and the
            # quote is escaped; before the closing quote they are doubled.
            $sb = New-Object System.Text.StringBuilder
            [void]$sb.Append([char]34)
            $bs = 0
            foreach ($ch in $s.ToCharArray()) {
                if ($ch -eq [char]92) { $bs++; continue }
                if ($ch -eq [char]34) {
                    [void]$sb.Append([char]92, (2 * $bs) + 1)
                    [void]$sb.Append([char]34)
                    $bs = 0
                    continue
                }
                if ($bs -gt 0) { [void]$sb.Append([char]92, $bs); $bs = 0 }
                [void]$sb.Append($ch)
            }
            if ($bs -gt 0) { [void]$sb.Append([char]92, 2 * $bs) }
            [void]$sb.Append([char]34)
            $s = $sb.ToString()
        }
        $parts.Add($s)
    }
    return ($parts.ToArray() -join ' ')
}

function Get-ToolkitOemEncoding {
    try {
        $cp = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage
        return [System.Text.Encoding]::GetEncoding($cp)
    } catch {
        return [System.Text.Encoding]::Default
    }
}

function Invoke-ToolkitProcessWithActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [Parameter(Mandatory = $false)]
        [object]$ArgumentList = $null,
        [Parameter(Mandatory = $false)]
        [string]$Label = '',
        [Parameter(Mandatory = $false)]
        [string]$LogPath = '',
        [Parameter(Mandatory = $false)]
        [ValidateRange(10, 3600)]
        [int]$HeartbeatLineSeconds = 60,
        [Parameter(Mandatory = $false)]
        [switch]$Quiet
    )
    $st = $script:ToolkitActivityState
    if ([string]::IsNullOrEmpty($Label)) { $Label = [System.IO.Path]::GetFileName($FilePath) }
    $prevLabel = $st.Label
    $prevPercent = $st.Percent
    $st.Label = $Label
    $st.Percent = -1
    Update-ToolkitActivityTaskbar

    $tmpBase = Join-Path ([System.IO.Path]::GetTempPath()) ('tk_proc_' + [Guid]::NewGuid().ToString('N'))
    $outFile = $tmpBase + '.out'
    $errFile = $tmpBase + '.err'
    $argString = ConvertTo-ToolkitArgumentString -ArgumentList $ArgumentList
    $lines = New-Object System.Collections.Generic.List[string]
    $lastPercent = -1.0
    $started = [DateTime]::UtcNow
    $exitCode = -1
    $proc = $null
    $fs = $null
    $live = Test-ToolkitActivityLiveConsole
    $percentRe = New-Object System.Text.RegularExpressions.Regex('(\d{1,3}(?:[.,]\d+)?)\s*%')
    $progressOnlyRe = New-Object System.Text.RegularExpressions.Regex('^\s*(\[[=\-\s]*\d{1,3}(?:[.,]\d+)?\s*%[=\-\s]*\]|\d{1,3}(?:[.,]\d+)?\s*%)\s*$')

    try {
        [System.IO.File]::WriteAllText($outFile, '')
        [System.IO.File]::WriteAllText($errFile, '')
        $spArgs = @{
            FilePath               = $FilePath
            NoNewWindow            = $true
            PassThru               = $true
            RedirectStandardOutput = $outFile
            RedirectStandardError  = $errFile
            ErrorAction            = 'Stop'
        }
        if (-not [string]::IsNullOrEmpty($argString)) { $spArgs['ArgumentList'] = $argString }
        $proc = Start-Process @spArgs
        $null = $proc.Handle

        $fs = [System.IO.File]::Open($outFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]'ReadWrite, Delete')
        $buf = New-Object byte[] 65536
        $decoder = $null
        $pending = ''
        $lastDraw = [DateTime]::MinValue
        $lastBeat = [DateTime]::UtcNow
        $done = $false
        $lastTemplate = ''

        while (-not $done) {
            $exited = $proc.HasExited
            $n = 0
            do {
                $n = $fs.Read($buf, 0, $buf.Length)
                if ($n -gt 0) {
                    if ($null -eq $decoder) {
                        $zeros = 0
                        $odd = 0
                        for ($i = 1; $i -lt $n; $i += 2) { $odd++; if ($buf[$i] -eq 0) { $zeros++ } }
                        if ($odd -gt 0 -and ($zeros / $odd) -gt 0.3) {
                            $decoder = [System.Text.Encoding]::Unicode.GetDecoder()
                        } else {
                            $decoder = (Get-ToolkitOemEncoding).GetDecoder()
                        }
                    }
                    $chars = New-Object char[] ($n + 4)
                    $c = $decoder.GetChars($buf, 0, $n, $chars, 0)
                    $pending += (New-Object string($chars, 0, $c))
                }
            } while ($n -gt 0)

            if ($pending.Length -gt 0 -and $pending[0] -eq [char]0xFEFF) { $pending = $pending.Substring(1) }

            # Complete lines end with LF. Inside a line, segments before a CR were
            # overwritten on screen by the program: they are progress, not output.
            $nl = $pending.LastIndexOf([char]10)
            if ($nl -ge 0) {
                $complete = $pending.Substring(0, $nl)
                $pending = $pending.Substring($nl + 1)
                foreach ($raw in $complete.Split([char]10)) {
                    $segs = @($raw.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
                    if ($segs.Count -eq 0) { continue }
                    for ($j = 0; $j -lt $segs.Count; $j++) {
                        $m = $percentRe.Matches($segs[$j])
                        if ($m.Count -gt 0) {
                            $v = 0.0
                            if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                                if ($j -lt $segs.Count - 1 -or $progressOnlyRe.IsMatch($segs[$j])) { $lastPercent = $v }
                            }
                        }
                    }
                    $content = $segs[$segs.Count - 1]
                    if ($progressOnlyRe.IsMatch($content)) { continue }
                    # A short line with one percent value that repeats the previous
                    # line's wording ("Verification 5% complete." then 6%, 7% ...)
                    # is progress written line by line; show it once, then only
                    # update the percent.
                    $pm = $percentRe.Matches($content)
                    if ($pm.Count -eq 1 -and $content.Trim().Length -le 100) {
                        $template = $percentRe.Replace($content.Trim(), '#')
                        $v = 0.0
                        if ([double]::TryParse($pm[0].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                            if ($template -eq $lastTemplate -or $segs.Count -gt 1) {
                                $lastPercent = $v
                                $lastTemplate = $template
                                continue
                            }
                            $lastTemplate = $template
                        }
                    } else {
                        $lastTemplate = ''
                    }
                    $text = $content.TrimEnd()
                    $lines.Add($text)
                    if (-not $Quiet) {
                        Clear-ToolkitActivityStatus
                        Write-Host ('  ' + $text) -ForegroundColor Gray
                    }
                }
            }
            if ($pending.Length -gt 0) {
                $segs = @($pending.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
                if ($segs.Count -gt 0) {
                    $m = $percentRe.Matches($segs[$segs.Count - 1])
                    if ($m.Count -gt 0) {
                        $v = 0.0
                        if ([double]::TryParse($m[$m.Count - 1].Groups[1].Value.Replace(',', '.'), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$v) -and $v -le 100) {
                            $lastPercent = $v
                        }
                    }
                }
                # Keep only the newest CR segment so the buffer stays small.
                $cr = $pending.LastIndexOf([char]13)
                if ($cr -gt 0 -and $cr -lt $pending.Length - 1) { $pending = $pending.Substring($cr) }
            }

            $now = [DateTime]::UtcNow
            if ($lastPercent -ge 0) { $st.Percent = [int][Math]::Floor($lastPercent) }
            Update-ToolkitActivityTaskbar
            if ($live) {
                if (($now - $lastDraw).TotalMilliseconds -ge 250) {
                    Write-ToolkitActivityStatus -Text $Label -Percent $lastPercent
                    $lastDraw = $now
                }
            } elseif (($now - $lastBeat).TotalSeconds -ge $HeartbeatLineSeconds) {
                $msg = '  ... ' + $Label + ' still running (' + (Format-ToolkitDuration -Duration ($now - $started))
                if ($lastPercent -ge 0) { $msg += ', ' + $lastPercent.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture) + '%' }
                Write-Host ($msg + ')') -ForegroundColor DarkGray
                $lastBeat = $now
            }

            if ($exited) {
                $done = $true
            } else {
                Start-Sleep -Milliseconds 200
            }
        }

        if ($pending.Trim().Length -gt 0) {
            $segs = @($pending.Split([char]13) | Where-Object { $_.Trim().Length -gt 0 })
            if ($segs.Count -gt 0 -and -not $progressOnlyRe.IsMatch($segs[$segs.Count - 1])) {
                $text = $segs[$segs.Count - 1].TrimEnd()
                $lines.Add($text)
                if (-not $Quiet) { Clear-ToolkitActivityStatus; Write-Host ('  ' + $text) -ForegroundColor Gray }
            }
        }

        $proc.WaitForExit()
        # Never turn an unreadable exit code into 0 (success): keep -1 instead
        $ec = $proc.ExitCode
        if ($null -ne $ec) { $exitCode = [int]$ec }
    } finally {
        Clear-ToolkitActivityStatus
        if ($null -ne $fs) { try { $fs.Dispose() } catch {} }
        # Ctrl+C reaches the program too; give it a moment to exit, so its redirected
        # output files are no longer open and can be deleted below.
        if ($null -ne $proc -and -not $proc.HasExited) {
            try { [void]$proc.WaitForExit(3000) } catch {}
        }
        if ($null -ne $proc -and -not $proc.HasExited) {
            Write-Host ('[WARN] ' + $Label + ' is still running in the background (process id ' + $proc.Id + '). Let it finish before running repairs again.') -ForegroundColor Yellow
        }
        $errText = ''
        try {
            if (Test-Path -LiteralPath $errFile) {
                $errText = [System.IO.File]::ReadAllText($errFile, (Get-ToolkitOemEncoding))
            }
        } catch {}
        if (-not [string]::IsNullOrEmpty($LogPath)) {
            try {
                $logLines = New-Object System.Collections.Generic.List[string]
                $logLines.Add('Command : ' + $FilePath + ' ' + $argString)
                $logLines.Add('Started : ' + $started.ToLocalTime().ToString('yyyy-MM-dd HH:mm:ss'))
                foreach ($l in $lines) { $logLines.Add($l) }
                if ($errText.Trim().Length -gt 0) { $logLines.Add('--- stderr ---'); $logLines.Add($errText.TrimEnd()) }
                $logLines.Add('ExitCode: ' + $exitCode)
                [System.IO.File]::AppendAllLines($LogPath, [string[]]$logLines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
            } catch {}
        }
        foreach ($f in @($outFile, $errFile)) {
            try { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue } catch {}
        }
        $st.Label = $prevLabel
        if ($lastPercent -lt 0) { $st.Percent = $prevPercent }
    }

    $errLines = @()
    if ($errText.Trim().Length -gt 0) {
        $errLines = @($errText -split "`r?`n" | Where-Object { $_.Trim().Length -gt 0 })
        if (-not $Quiet) {
            foreach ($e in $errLines) { Write-Host ('  ' + $e) -ForegroundColor Yellow }
        }
    }
    $duration = [DateTime]::UtcNow - $started
    return [PSCustomObject]@{
        ExitCode    = $exitCode
        Output      = [string[]]$lines.ToArray()
        ErrorOutput = [string[]]$errLines
        LastPercent = $lastPercent
        Duration    = $duration
        DurationText = (Format-ToolkitDuration -Duration $duration)
    }
}
# <<< COMPONENT components/shared/Toolkit-Activity.ps1

# >>> COMPONENT components/shared/Toolkit-Confirm.ps1
# ============================================================================
# Component : Toolkit-Confirm
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: optional console/Toolkit-Activity.ps1 (title and taskbar show
#             WAITING FOR INPUT while the prompt is open)
# Purpose   : Typed-word confirmation for actions that could cause problems on
#             the system (repairs, reboots, policy or firmware changes, Sysprep,
#             BitLocker suspension). The operator must type a caller-chosen word
#             such as REPAIR or RESTART and press ENTER. A single stray key,
#             ENTER on its own, or a timeout never confirms.
#               Read-ToolkitTypedConfirmation - returns $true or $false
#
# Rules
#   - Returns a plain [bool]. $true only when the typed text equals -Word
#     (case-insensitive, surrounding spaces ignored).
#   - ESC, an empty ENTER, a timeout, or -MaxAttempts wrong answers return
#     $false. Ctrl+C keeps its normal meaning (stops the script).
#   - Non-interactive runs (-NonInteractive $true, TOOLKIT_NONINTERACTIVE=1,
#     redirected input, no console) return $false, so unattended runs skip
#     risky steps by default. To pre-approve one step in an unattended run, set
#     the environment variable TOOLKIT_CONFIRM to the same word before starting
#     the tool (for example: set TOOLKIT_CONFIRM=REPAIR). Only that word is
#     approved; any other risky step is still skipped.
#   - Keys typed before the prompt appeared are discarded first, so type-ahead
#     cannot answer it.
#   - The prompt and the outcome are written with Write-Host, so they appear in
#     the log, the transcript and the scrollback replay. The typed text itself
#     is echoed on screen only.
# ============================================================================
Set-StrictMode -Version 2.0

function Test-ToolkitConfirmConsole {
    if ($env:TOOLKIT_NONINTERACTIVE -eq '1') { return $false }
    try {
        if (-not [Environment]::UserInteractive) { return $false }
        if ([Console]::IsInputRedirected) { return $false }
        [void][Console]::KeyAvailable
        return $true
    } catch {
        return $false
    }
}

function Read-ToolkitTypedConfirmation {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [ValidatePattern('^[A-Za-z0-9]{3,24}$')]
        [string]$Word,

        [Parameter(Mandatory = $true)]
        [Alias('Action')]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$Details = @(),

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 3600)]
        [int]$TimeoutSeconds = 300,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 10)]
        [int]$MaxAttempts = 3,

        [Parameter(Mandatory = $false)]
        [bool]$NonInteractive = $false
    )

    $wordUpper = $Word.ToUpperInvariant()
    $rule = '----------------------------------------------------------------------------'

    $interactive = (-not $NonInteractive) -and (Test-ToolkitConfirmConsole)
    if (-not $interactive) {
        $pre = [string]$env:TOOLKIT_CONFIRM
        if (-not [string]::IsNullOrWhiteSpace($pre) -and $pre.Trim().ToUpperInvariant() -eq $wordUpper) {
            Write-Host ('[CONFIRMED] ' + $Prompt + ' (pre-approved: TOOLKIT_CONFIRM=' + $wordUpper + ')') -ForegroundColor Yellow
            return $true
        }
        Write-Host ('[SKIPPED] ' + $Prompt) -ForegroundColor Yellow
        Write-Host ('          This step needs the typed word ' + $wordUpper + ' and the run is non-interactive.') -ForegroundColor Yellow
        Write-Host ('          To allow it unattended, set TOOLKIT_CONFIRM=' + $wordUpper + ' before starting the tool.') -ForegroundColor Yellow
        return $false
    }

    Write-Host ''
    Write-Host $rule -ForegroundColor Yellow
    Write-Host ' CONFIRMATION REQUIRED' -ForegroundColor Yellow
    Write-Host (' ' + $Prompt) -ForegroundColor White
    foreach ($d in @($Details)) {
        if (-not [string]::IsNullOrWhiteSpace($d)) { Write-Host ('   - ' + $d) -ForegroundColor Gray }
    }
    Write-Host $rule -ForegroundColor Yellow

    $waitCmd = Get-Command -Name Set-ToolkitActivityWaiting -CommandType Function -ErrorAction SilentlyContinue
    if ($null -ne $waitCmd) { try { Set-ToolkitActivityWaiting -Waiting $true } catch {} }
    try {
        return (Read-ToolkitConfirmAttempts -WordUpper $wordUpper -Prompt $Prompt -TimeoutSeconds $TimeoutSeconds -MaxAttempts $MaxAttempts)
    } finally {
        if ($null -ne $waitCmd) { try { Set-ToolkitActivityWaiting -Waiting $false } catch {} }
    }
}

function Read-ToolkitConfirmAttempts {
    param(
        [string]$WordUpper,
        [string]$Prompt,
        [int]$TimeoutSeconds,
        [int]$MaxAttempts
    )
    $attempt = 0
    while ($attempt -lt $MaxAttempts) {
        $attempt++
        $hint = ' Type ' + $wordUpper + ' and press ENTER to continue. ESC or ENTER alone cancels'
        if ($TimeoutSeconds -gt 0) { $hint += ' (cancels after ' + $TimeoutSeconds + 's)' }
        Write-Host ($hint + '.') -ForegroundColor Yellow
        $answer = Read-ToolkitConfirmLine -TimeoutSeconds $TimeoutSeconds -Label ('Type ' + $wordUpper + ': ')
        if ($null -eq $answer) {
            Write-Host '[CANCELLED] No confirmation given. The step was skipped.' -ForegroundColor Yellow
            return $false
        }
        $clean = $answer.Trim()
        if ($clean.Length -eq 0) {
            Write-Host '[CANCELLED] Nothing was typed. The step was skipped.' -ForegroundColor Yellow
            return $false
        }
        if ($clean.ToUpperInvariant() -eq $wordUpper) {
            Write-Host ('[CONFIRMED] ' + $Prompt) -ForegroundColor Green
            return $true
        }
        $left = $MaxAttempts - $attempt
        if ($left -gt 0) {
            Write-Host ('[WARN] That does not match ' + $wordUpper + '. ' + $left + ' attempt(s) left.') -ForegroundColor Yellow
        }
    }
    Write-Host '[CANCELLED] The word did not match. The step was skipped.' -ForegroundColor Yellow
    return $false
}

# Reads one line with ESC-to-cancel and an optional timeout. Returns the typed
# text, or $null on ESC / timeout. Falls back to Read-Host when the console key
# APIs are not available (for example in the PowerShell ISE).
function Read-ToolkitConfirmLine {
    param(
        [int]$TimeoutSeconds = 0,
        [string]$Label = '> '
    )
    try {
        while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
    } catch {
        try { return [string](Read-Host $Label.TrimEnd(':', ' ')) } catch { return $null }
    }

    [Console]::Write($Label)
    $sb = New-Object System.Text.StringBuilder
    $deadline = $null
    if ($TimeoutSeconds -gt 0) { $deadline = (Get-Date).AddSeconds($TimeoutSeconds) }
    while ($true) {
        if (-not [Console]::KeyAvailable) {
            if ($null -ne $deadline -and (Get-Date) -ge $deadline) {
                [Console]::WriteLine('')
                return $null
            }
            Start-Sleep -Milliseconds 50
            continue
        }
        $k = [Console]::ReadKey($true)
        if ($k.Key -eq [ConsoleKey]::Enter) {
            [Console]::WriteLine('')
            return $sb.ToString()
        }
        if ($k.Key -eq [ConsoleKey]::Escape) {
            [Console]::WriteLine('')
            return $null
        }
        if ($k.Key -eq [ConsoleKey]::Backspace) {
            if ($sb.Length -gt 0) {
                [void]$sb.Remove($sb.Length - 1, 1)
                [Console]::Write(([string][char]8 + ' ' + [string][char]8))
            }
            continue
        }
        $ch = $k.KeyChar
        if ([int]$ch -ge 32 -and [int]$ch -lt 127 -and $sb.Length -lt 64) {
            [void]$sb.Append($ch)
            [Console]::Write([string]$ch)
        }
    }
}
# <<< COMPONENT components/shared/Toolkit-Confirm.ps1

# >>> COMPONENT components/shared/Toolkit-MemoryCheck.ps1
# ============================================================================
# Component : Toolkit-MemoryCheck
# Version   : 1.0.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing (read-only)
# Purpose   : Free-RAM check before a tool starts heavy work. It WARNS and
#             returns an object; it never blocks or exits. The caller decides
#             what to do with the result.
#               Get-ToolkitMemoryStatus - available / total physical memory and
#                                         available commit, in MB
#               Test-ToolkitFreeMemory  - compare with a minimum (and optional
#                                         recommended) value and print one line
#
# Data source: Win32_OperatingSystem (FreePhysicalMemory = physical memory
# "currently unused and available", TotalVisibleMemorySize, and
# FreeVirtualMemory = virtual memory currently unused and available). WMI
# reports all three in kilobytes. Fallbacks: Get-WmiObject (Windows PowerShell 5.1) and
# Microsoft.VisualBasic.Devices.ComputerInfo.
#
# Thresholds are per tool. The values in README.md are toolkit guidance from
# testing, not Microsoft-published requirements (Windows 11 itself requires
# 4 GB of installed RAM).
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitMemoryStatus {
    [CmdletBinding()]
    param()
    $result = [ordered]@{
        FreeMB        = -1
        TotalMB       = -1
        FreePercent   = -1
        CommitFreeMB  = -1
        Source        = ''
        Error         = ''
    }

    $os = $null
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec 20 -ErrorAction Stop
        $result.Source = 'Win32_OperatingSystem (CIM)'
    } catch {
        $result.Error = $_.Exception.Message
        if (Get-Command -Name Get-WmiObject -ErrorAction SilentlyContinue) {
            try {
                $os = Get-WmiObject -Class Win32_OperatingSystem -ErrorAction Stop
                $result.Source = 'Win32_OperatingSystem (WMI)'
                $result.Error = ''
            } catch {
                $result.Error = $_.Exception.Message
            }
        }
    }

    if ($null -ne $os) {
        try {
            $result.FreeMB  = [int64][Math]::Floor([double]$os.FreePhysicalMemory / 1024)
            $result.TotalMB = [int64][Math]::Floor([double]$os.TotalVisibleMemorySize / 1024)
            $p = $os.PSObject.Properties['FreeVirtualMemory']
            if ($null -ne $p -and $null -ne $p.Value) {
                $result.CommitFreeMB = [int64][Math]::Floor([double]$p.Value / 1024)
            }
        } catch {
            $result.Error = $_.Exception.Message
            $result.FreeMB = -1
        }
    }

    if ($result.FreeMB -lt 0 -or $result.TotalMB -le 0) {
        try {
            Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop
            $ci = New-Object Microsoft.VisualBasic.Devices.ComputerInfo
            $result.FreeMB  = [int64][Math]::Floor([double]$ci.AvailablePhysicalMemory / 1MB)
            $result.TotalMB = [int64][Math]::Floor([double]$ci.TotalPhysicalMemory / 1MB)
            $result.Source  = 'Microsoft.VisualBasic.Devices.ComputerInfo'
            $result.Error   = ''
        } catch {
            if ([string]::IsNullOrEmpty($result.Error)) { $result.Error = $_.Exception.Message }
        }
    }

    if ($result.FreeMB -ge 0 -and $result.TotalMB -gt 0) {
        $result.FreePercent = [int][Math]::Round(100.0 * $result.FreeMB / $result.TotalMB)
    }
    return [PSCustomObject]$result
}

function Test-ToolkitFreeMemory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(64, 1048576)]
        [int]$MinimumMB,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 1048576)]
        [int]$RecommendedMB = 0,

        [Parameter(Mandatory = $false)]
        [string]$Purpose = 'this tool',

        [Parameter(Mandatory = $false)]
        [switch]$Quiet
    )
    $st = Get-ToolkitMemoryStatus
    $rec = [Math]::Max($RecommendedMB, $MinimumMB)

    $level = 'OK'
    $met = $true
    $msg = ''
    if ($st.FreeMB -lt 0) {
        $level = 'Unknown'
        $why = ([string]$st.Error -split "`r?`n")[0]
        $msg = 'Free memory could not be read (' + $why + '); continuing without the memory check.'
    } elseif ($st.TotalMB -lt $MinimumMB) {
        $level = 'BelowMinimum'
        $met = $false
        $msg = 'This PC has ' + $st.TotalMB + ' MB of RAM in total, less than the ' + $MinimumMB + ' MB that ' + $Purpose + ' needs. It may run very slowly or fail.'
    } elseif ($st.FreeMB -lt $MinimumMB) {
        $level = 'BelowMinimum'
        $met = $false
        $msg = 'Only ' + $st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free; ' + $Purpose + ' needs at least ' + $MinimumMB + ' MB. Close other programs (browsers, games, virtual machines) or restart, then run it again.'
    } elseif ($st.FreeMB -lt $rec) {
        $level = 'Low'
        $msg = [string]$st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free, below the ' + $rec + ' MB recommended for ' + $Purpose + '. It will run but may be slow.'
    } else {
        $msg = [string]$st.FreeMB + ' MB of ' + $st.TotalMB + ' MB RAM is free (minimum ' + $MinimumMB + ' MB).'
    }

    if (-not $Quiet) {
        switch ($level) {
            'OK'           { Write-Host ('[PASS] Memory: ' + $msg) -ForegroundColor Green }
            'Low'          { Write-Host ('[WARN] Memory: ' + $msg) -ForegroundColor Yellow }
            'BelowMinimum' { Write-Host ('[WARN] Memory: ' + $msg) -ForegroundColor Yellow }
            default        { Write-Host ('[INFO] Memory: ' + $msg) -ForegroundColor Gray }
        }
    }

    return [PSCustomObject]@{
        FreeMB        = $st.FreeMB
        TotalMB       = $st.TotalMB
        CommitFreeMB  = $st.CommitFreeMB
        MinimumMB     = $MinimumMB
        RecommendedMB = $rec
        Met           = $met
        Level         = $level
        Message       = $msg
        Source        = $st.Source
    }
}
# <<< COMPONENT components/shared/Toolkit-MemoryCheck.ps1

# >>> COMPONENT components/shared/Toolkit-Log.ps1
# ============================================================================
# Component : Toolkit-Log
# Version   : 1.1.1
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: nothing
# Purpose   : Very verbose run log kept in a folder next to the script, never shown
#             in the terminal. Opt-out with $env:TOOLKIT_NO_LOG = '1' (/NoLog).
#             Folder: <PreferredDir>\logs (the script's own folder) and nowhere else;
#             when it cannot be written, logging is off and one warning line says so.
#             Per run: <Prefix>_Debug_<computer>_<time>.log (every trace line) and
#             <Prefix>_Transcript_<computer>_<time>.log (what the terminal showed).
#             The newest 20 runs per prefix are kept, older ones are deleted.
#               Initialize-ToolkitLog   - create the log, write the environment
#                                         snapshot, start the transcript, return the path
#               Write-ToolkitLog        - console line (Write-Host, colored) + log line
#               Write-ToolkitDebugOnly  - log line only (kept for older callers)
#               Write-ToolkitTrace      - log line only, with a category and the time
#                                         since the run started: Write-ToolkitTrace 'REG' '...'
#               Write-ToolkitError      - log an error record in full (type, message,
#                                         inner exceptions, script stack); log only
#               Get-ToolkitLogPath      - the current debug log path ('' when logging is off)
#               Stop-ToolkitLog         - footer with exit code and duration + Stop-Transcript
#             Call Stop-ToolkitLog BEFORE Exit-ToolkitAltBuffer so the replayed
#             output is not written to the transcript a second time.
# Source    : Write-ToolkitLog.ps1 from the Audit Mode / Sysprep repo, v3.1.0.
#             1.0.1: Start-Transcript uses -LiteralPath (a folder name with [ or ] is
#             read as a wildcard with -Path).
#             1.1.0: script-folder-only logging, environment snapshot, Write-ToolkitTrace,
#             Write-ToolkitError, rotation. The %PUBLIC% and %TEMP% fallbacks are gone.
# ============================================================================
Set-StrictMode -Version 2.0

$script:ToolkitLogPath        = ''
$script:ToolkitTranscriptPath = ''
$script:ToolkitTranscriptOn   = $false
$script:ToolkitLogStartUtc    = [DateTime]::UtcNow
$script:ToolkitUtf8NoBom      = New-Object System.Text.UTF8Encoding($false)
$script:ToolkitLogKeepRuns    = 20

function Add-ToolkitLogLine {
    param([string]$Level, [string]$Message)
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    try {
        $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff')
        $line = '[' + $ts + '] '
        if (-not [string]::IsNullOrEmpty($Level)) { $line += '[' + $Level + '] ' }
        [System.IO.File]::AppendAllText($script:ToolkitLogPath, ($line + $Message + [Environment]::NewLine), $script:ToolkitUtf8NoBom)
    } catch {}
}

function Remove-ToolkitOldLogs {
    # Runs before the new log exists: keep one fewer so the total after this run is the limit.
    param([string]$Dir, [string]$Prefix)
    try {
        foreach ($kind in @('_Debug_', '_Transcript_')) {
            $files = @(Get-ChildItem -LiteralPath $Dir -Filter ($Prefix + $kind + '*.log') -File -ErrorAction Stop | Sort-Object LastWriteTime -Descending)
            if ($files.Count -gt ($script:ToolkitLogKeepRuns - 1)) {
                foreach ($f in @($files | Select-Object -Skip ($script:ToolkitLogKeepRuns - 1))) {
                    try { [System.IO.File]::Delete($f.FullName) } catch {}
                }
            }
        }
    } catch {}
}

function Write-ToolkitEnvironmentSnapshot {
    # Everything a support engineer asks for first, written once at the start of the log.
    # Every read is guarded: a failing read becomes a line, never an error.
    $snap = {
        param([string]$Name, [scriptblock]$Read)
        $v = ''
        try { $v = [string](& $Read) } catch { $v = '(unavailable: ' + $_.Exception.Message + ')' }
        Add-ToolkitLogLine 'ENV' ($Name.PadRight(16) + ': ' + $v)
    }
    & $snap 'Tool' { $env:TOOL_NAME + ' ' + $env:TOOL_VERSION + ' (' + $env:TOOLKIT_LAUNCHER_VERSION + ')' }
    & $snap 'Script' { $env:SCRIPT_PATH }
    & $snap 'Arguments' { $env:TK_FWD + ' ' + $env:TOOLKIT_TOOL_ARGS }
    & $snap 'Process' { 'PID ' + $PID + ' | ' + [Diagnostics.Process]::GetCurrentProcess().ProcessName + ' | 64BitProcess=' + [Environment]::Is64BitProcess + ' | 64BitOS=' + [Environment]::Is64BitOperatingSystem }
    & $snap 'PowerShell' { $PSVersionTable.PSVersion.ToString() + ' (' + $PSVersionTable.PSEdition + ') CLR ' + [Environment]::Version }
    & $snap 'Language mode' { $ExecutionContext.SessionState.LanguageMode }
    & $snap 'Execution policy' { (Get-ExecutionPolicy -List | ForEach-Object { [string]$_.Scope + '=' + [string]$_.ExecutionPolicy }) -join ', ' }
    & $snap 'Culture' { [Globalization.CultureInfo]::CurrentCulture.Name + ' | UI ' + [Globalization.CultureInfo]::CurrentUICulture.Name + ' | OEM CP ' + [Console]::OutputEncoding.CodePage }
    & $snap 'User' { $env:USERDOMAIN + '\' + $env:USERNAME + ' | SID ' + [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }
    & $snap 'Elevated' { (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
    & $snap 'Console' { 'WT_SESSION=' + $(if ($env:WT_SESSION) { 'yes' } else { 'no' }) + ' | input redirected=' + [Console]::IsInputRedirected + ' | output redirected=' + [Console]::IsOutputRedirected + ' | window ' + $Host.UI.RawUI.WindowSize.Width + 'x' + $Host.UI.RawUI.WindowSize.Height }
    & $snap 'Windows' {
        $k = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
        [string]$k.ProductName + ' ' + [string]$k.DisplayVersion + ' build ' + [string]$k.CurrentBuildNumber + '.' + [string]$k.UBR + ' (' + [string]$k.EditionID + ', ' + [string]$k.InstallationType + ')'
    }
    & $snap 'Memory' {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        'free ' + [math]::Round($os.FreePhysicalMemory / 1024) + ' MB of ' + [math]::Round($os.TotalVisibleMemorySize / 1024) + ' MB | last boot ' + $os.LastBootUpTime
    }
    & $snap 'System drive' {
        $d = New-Object System.IO.DriveInfo($env:SystemDrive)
        $env:SystemDrive + ' free ' + [math]::Round($d.AvailableFreeSpace / 1GB, 1) + ' GB of ' + [math]::Round($d.TotalSize / 1GB, 1) + ' GB (' + $d.DriveFormat + ')'
    }
    & $snap 'Log folder' { [System.IO.Path]::GetDirectoryName($script:ToolkitLogPath) }
    & $snap 'Environment' {
        (Get-ChildItem Env: | Where-Object { $_.Name -like 'TOOLKIT_*' -or $_.Name -like 'TOOL_*' -or $_.Name -in @('SCRIPT_DIR', 'PS5_EXE', 'PROCESSOR_ARCHITECTURE', 'PROCESSOR_ARCHITEW6432') } | Sort-Object Name | ForEach-Object { $_.Name + '=' + $_.Value }) -join ' | '
    }
    & $snap 'Modules' { (Get-Module | ForEach-Object { $_.Name + ' ' + $_.Version }) -join ', ' }
}

function Initialize-ToolkitLog {
    param(
        [Parameter(Mandatory = $false)]
        [string]$PreferredDir = '',
        [Parameter(Mandatory = $false)]
        [string]$Prefix = 'Toolkit',
        [Parameter(Mandatory = $false)]
        [string]$FallbackFolderName = ''
    )
    # $FallbackFolderName is accepted so existing callers keep working; it is no longer used.
    $script:ToolkitLogStartUtc = [DateTime]::UtcNow
    if ($env:TOOLKIT_NO_LOG -eq '1') {
        $script:ToolkitLogPath = ''
        return ''
    }
    if ([string]::IsNullOrWhiteSpace($PreferredDir)) { $PreferredDir = [string]$env:SCRIPT_DIR }
    if ([string]::IsNullOrWhiteSpace($PreferredDir)) { $PreferredDir = (Get-Location).Path }

    $logDir = Join-Path $PreferredDir 'logs'
    try {
        if (-not (Test-Path -LiteralPath $logDir)) {
            [void][System.IO.Directory]::CreateDirectory($logDir)
        }
        $probe = Join-Path $logDir ('.write_test_' + [Guid]::NewGuid().ToString('N'))
        [System.IO.File]::WriteAllText($probe, 'ok', $script:ToolkitUtf8NoBom)
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
    } catch {
        $script:ToolkitLogPath = ''
        Write-Host ('[WARN] Logging is off: the folder ' + $logDir + ' cannot be written (' + $_.Exception.Message + '). Copy the script to a writable folder to keep a log.') -ForegroundColor Yellow
        return ''
    }

    $stamp = (Get-Date).ToString('yyyyMMdd_HHmmss')
    $comp  = if ([string]::IsNullOrWhiteSpace($env:COMPUTERNAME)) { 'LOCALHOST' } else { $env:COMPUTERNAME }
    Remove-ToolkitOldLogs -Dir $logDir -Prefix $Prefix
    $script:ToolkitLogPath        = Join-Path $logDir ($Prefix + '_Debug_' + $comp + '_' + $stamp + '.log')
    $script:ToolkitTranscriptPath = Join-Path $logDir ($Prefix + '_Transcript_' + $comp + '_' + $stamp + '.log')

    $header = @(
        '============================================================================',
        ('Session Start : ' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz')),
        ('Computer      : ' + $comp),
        ('Debug log     : very verbose, written here only, never shown in the terminal'),
        '============================================================================'
    )
    try {
        [System.IO.File]::WriteAllLines($script:ToolkitLogPath, $header, $script:ToolkitUtf8NoBom)
    } catch {
        $script:ToolkitLogPath = ''
        return ''
    }
    Write-ToolkitEnvironmentSnapshot

    try {
        Start-Transcript -LiteralPath $script:ToolkitTranscriptPath -Force -ErrorAction Stop | Out-Null
        $script:ToolkitTranscriptOn = $true
    } catch {
        $script:ToolkitTranscriptOn = $false
        Add-ToolkitLogLine 'WARN' ('Transcript did not start: ' + $_.Exception.Message)
    }

    return $script:ToolkitLogPath
}

function Get-ToolkitLogPath {
    return $script:ToolkitLogPath
}

function Write-ToolkitDebugOnly {
    param(
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Message = ''
    )
    Add-ToolkitLogLine 'DEBUG' $Message
}

function Write-ToolkitTrace {
    # Log only. Category is a short upper-case word (CMD, REG, WMI, STEP, NET ...); the
    # number is milliseconds since the run started, so slow steps stand out.
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Category,
        [Parameter(Mandatory = $false, Position = 1)]
        [AllowEmptyString()]
        [string]$Message = ''
    )
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    $ms = [int64]([DateTime]::UtcNow - $script:ToolkitLogStartUtc).TotalMilliseconds
    Add-ToolkitLogLine 'TRACE' ('+' + $ms + 'ms ' + $Category + ' ' + $Message)
}

function Write-ToolkitError {
    # Log only: the whole error, so the terminal can stay short.
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        $ErrorRecord,
        [Parameter(Mandatory = $false, Position = 1)]
        [string]$Context = ''
    )
    if ([string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) { return }
    try {
        $ex = $null
        if ($ErrorRecord -is [System.Management.Automation.ErrorRecord]) { $ex = $ErrorRecord.Exception } else { $ex = $ErrorRecord }
        Add-ToolkitLogLine 'ERROR' ($Context + ' ' + $ex.GetType().FullName + ': ' + $ex.Message)
        if ($ErrorRecord -is [System.Management.Automation.ErrorRecord]) {
            Add-ToolkitLogLine 'ERROR' ('  at ' + $ErrorRecord.InvocationInfo.PositionMessage.Replace([Environment]::NewLine, ' | '))
            if ($ErrorRecord.ScriptStackTrace) { Add-ToolkitLogLine 'ERROR' ('  stack ' + $ErrorRecord.ScriptStackTrace.Replace([Environment]::NewLine, ' | ')) }
        }
        $inner = $ex.InnerException
        $depth = 0
        while ($null -ne $inner -and $depth -lt 8) {
            Add-ToolkitLogLine 'ERROR' ('  inner ' + $inner.GetType().FullName + ': ' + $inner.Message)
            $inner = $inner.InnerException
            $depth++
        }
    } catch {}
}

function Write-ToolkitLog {
    param(
        [Parameter(Mandatory = $false, Position = 0)]
        [AllowEmptyString()]
        [string]$Message = '',
        [Parameter(Mandatory = $false, Position = 1)]
        [string]$Color = 'White'
    )
    try {
        if ([string]::IsNullOrEmpty($Message)) {
            Write-Host ''
        } else {
            Write-Host $Message -ForegroundColor $Color
        }
    } catch {
        Write-Host $Message
    }
    Add-ToolkitLogLine '' $Message
}

function Stop-ToolkitLog {
    param(
        [Parameter(Mandatory = $false)]
        [int]$ExitCode = 0
    )
    if (-not [string]::IsNullOrWhiteSpace($script:ToolkitLogPath)) {
        $secs = [math]::Round(([DateTime]::UtcNow - $script:ToolkitLogStartUtc).TotalSeconds, 1)
        Add-ToolkitLogLine '' ('Session End | ExitCode=' + $ExitCode + ' | ' + $secs + ' s')
    }
    if ($script:ToolkitTranscriptOn) {
        try { Stop-Transcript | Out-Null } catch {}
        $script:ToolkitTranscriptOn = $false
    }
}
# <<< COMPONENT components/shared/Toolkit-Log.ps1

# >>> COMPONENT components/shared/Toolkit-PendingReboot.ps1
# ============================================================================
# Component : Toolkit-PendingReboot
# Version   : 1.1.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: core/Toolkit-SafeHelpers.ps1 1.1.0 (Test-ToolkitRegistryKey, so a
#             32-bit host sees the 64-bit servicing keys)
# Purpose   : One shared answer to "does Windows need a restart before we do
#             more servicing?".
#               Get-ToolkitPendingReboot [-IncludeFirmware]
#             RebootPending is $true only for signals that really mean the
#             servicing stack or Windows Update is waiting for a restart:
#               - CBS RebootPending / RebootInProgress / PackagesPending keys
#               - Windows Update Auto Update\RebootRequired key
#               - %SystemRoot%\WinSxS\pending.xml
#               - a pending computer rename
#               - (-IncludeFirmware) a firmware device reporting
#                 ConfigManagerErrorCode 14 (CM_PROB_NEED_RESTART)
#             PendingFileRenameOperations is reported separately and does NOT
#             set RebootPending: many installers and antivirus products leave
#             entries there permanently, so on its own it causes false alarms.
#             ActiveServicing lists servicing processes that are running now
#             (TiWorker, TrustedInstaller, dism, DismHost).
# Source    : Merged from Get-PendingRebootAndServicingState (Audit Mode),
#             Test-PendingRebootAndFirmwareGate (Secure Boot) and
#             Test-DiskAndReboot (System Repair Toolkit).
# ============================================================================
Set-StrictMode -Version 2.0

function Get-ToolkitPendingReboot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [switch]$IncludeFirmware
    )
    $reasons = New-Object System.Collections.Generic.List[string]
    $cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing'
    foreach ($k in @('RebootPending', 'RebootInProgress', 'PackagesPending')) {
        if (Test-ToolkitRegistryKey -Path ($cbs + '\' + $k)) { $reasons.Add('Component Based Servicing: ' + $k) }
    }
    if (Test-ToolkitRegistryKey -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
        $reasons.Add('Windows Update: RebootRequired')
    }
    try {
        if (Test-Path -LiteralPath (Join-Path $env:SystemRoot 'WinSxS\pending.xml')) { $reasons.Add('WinSxS\pending.xml present') }
    } catch {}

    try {
        $active = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName' -Name ComputerName -ErrorAction Stop).ComputerName
        $next   = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName' -Name ComputerName -ErrorAction Stop).ComputerName
        if (-not [string]::IsNullOrEmpty($next) -and $active -ne $next) { $reasons.Add('Computer rename pending (' + $active + ' -> ' + $next + ')') }
    } catch {}

    $firmwarePending = $false
    if ($IncludeFirmware) {
        try {
            foreach ($d in @(Get-CimInstance -ClassName Win32_PnPEntity -Filter "PNPClass='Firmware'" -OperationTimeoutSec 30 -ErrorAction Stop)) {
                $p = $d.PSObject.Properties['ConfigManagerErrorCode']
                if ($null -ne $p -and $null -ne $p.Value -and [int]$p.Value -eq 14) { $firmwarePending = $true }
            }
        } catch {}
        if ($firmwarePending) { $reasons.Add('Firmware device needs a restart (ConfigManagerErrorCode 14)') }
    }

    $pfroCount = 0
    try {
        $sm = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction Stop
        foreach ($name in @('PendingFileRenameOperations', 'PendingFileRenameOperations2')) {
            $p = $sm.PSObject.Properties[$name]
            if ($null -ne $p -and $null -ne $p.Value) {
                $pfroCount += @($p.Value | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }).Count
            }
        }
    } catch {}

    $activeServicing = New-Object System.Collections.Generic.List[string]
    foreach ($n in @('TiWorker', 'TrustedInstaller', 'dism', 'DismHost')) {
        if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) { $activeServicing.Add($n) }
    }

    return [PSCustomObject]@{
        RebootPending          = ($reasons.Count -gt 0)
        Reasons                = [string[]]$reasons.ToArray()
        FirmwarePending        = $firmwarePending
        PendingFileRenameCount = $pfroCount
        ActiveServicing        = [string[]]$activeServicing.ToArray()
    }
}
# <<< COMPONENT components/shared/Toolkit-PendingReboot.ps1

# >>> COMPONENT components/Common-Helpers.ps1
# ============================================================================
# Component : Common-Helpers
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Shared StrictMode 2.0 utilities for Windows 10 & 11 Audit Mode / Sysprep
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmParentDir {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    try {
        $norm = if ($Path.Length -gt 3) { $Path.TrimEnd('\') } else { $Path }
        $parent = [System.IO.Path]::GetDirectoryName($norm)
        if ($null -eq $parent) { return '' }
        return $parent
    } catch {
        return ''
    }
}

function Get-AmSystemDriveRoot {
    $sd = $env:SystemDrive
    if ([string]::IsNullOrWhiteSpace($sd)) { $sd = 'C:' }
    return $sd.TrimEnd('\')
}

function Test-AmIsLocalSystemContext {
    try {
        $id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
        if ($null -ne $id -and $null -ne $id.User) {
            return ($id.User.Value -eq 'S-1-5-18')
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmIsLocalSystemContext: ' + $_.Exception.Message) } }
    return ($env:USERNAME -eq 'SYSTEM')
}

function Compare-AmVersionStrings {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VersionA,
        [Parameter(Mandatory = $true)]
        [string]$VersionB
    )
    $aParts = @($VersionA -split '\.' | ForEach-Object { $n = 0; [void][int]::TryParse($_, [ref]$n); $n })
    $bParts = @($VersionB -split '\.' | ForEach-Object { $n = 0; [void][int]::TryParse($_, [ref]$n); $n })
    $maxLen = [Math]::Max([Math]::Max($aParts.Count, $bParts.Count), 4)
    for ($i = 0; $i -lt $maxLen; $i++) {
        $va = if ($i -lt $aParts.Count) { $aParts[$i] } else { 0 }
        $vb = if ($i -lt $bParts.Count) { $bParts[$i] } else { 0 }
        if ($va -gt $vb) { return 1 }
        if ($va -lt $vb) { return -1 }
    }
    return 0
}

function Clear-AmPs7AppxProxyTemp {
    # PowerShell 7 WinPSCompatSession creates %TEMP%\remoteIpMoProxy_* folders when loading Appx
    if ($PSVersionTable.PSVersion.Major -lt 7) { return }
    try {
        $sessions = @(Get-PSSession -Name 'WinPSCompatSession' -ErrorAction SilentlyContinue)
        if ($sessions.Count -gt 0) {
            $sessions | Remove-PSSession -ErrorAction SilentlyContinue
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Clear-AmPs7AppxProxyTemp: ' + $_.Exception.Message) } }
    try {
        if (-not [string]::IsNullOrWhiteSpace($env:TEMP) -and (Test-Path -LiteralPath $env:TEMP)) {
            $proxies = @(Get-ChildItem -LiteralPath $env:TEMP -Filter 'remoteIpMoProxy_*' -ErrorAction SilentlyContinue)
            foreach ($px in $proxies) {
                try { Remove-Item -LiteralPath $px.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Clear-AmPs7AppxProxyTemp: ' + $_.Exception.Message) } }
            }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Clear-AmPs7AppxProxyTemp: ' + $_.Exception.Message) } }
}
# <<< COMPONENT components/Common-Helpers.ps1

# >>> COMPONENT components/Check-OsAndAuditState.ps1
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
# <<< COMPONENT components/Check-OsAndAuditState.ps1

# >>> COMPONENT components/Check-AutopilotReadiness.ps1
# ============================================================================
# Component : Check-AutopilotReadiness
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Edition, TPM 2.0/1.2, UEFI 2023, Policy Tattoos, WinRE, Users & AV
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmAutopilotPreProvisionReadiness {
    param(
        [Parameter(Mandatory = $true)]
        [string]$EditionID
    )

    $supportedEditions = @(
        'Professional', 'ProfessionalN', 'ProfessionalWorkstation', 'ProfessionalWorkstationN',
        'ProfessionalEducation', 'ProfessionalEducationN',
        'Enterprise', 'EnterpriseN', 'EnterpriseS', 'EnterpriseSN',
        'IoTEnterprise', 'IoTEnterpriseK', 'IoTEnterpriseS', 'IoTEnterpriseSK',
        'Education', 'EducationN'
    )
    $editionSupported = ($supportedEditions -contains $EditionID)

    # TPM 2.0 vs 1.2 check via Win32_Tpm.SpecVersion + Get-Tpm
    $tpmPresent     = $false
    $tpmReady       = $false
    $tpm20          = $false
    $tpmSpecVersion = 'None'

    try {
        $tpmCim = Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftTpm' -ClassName 'Win32_Tpm' -ErrorAction Stop | Select-Object -First 1
        if ($null -ne $tpmCim) {
            $tpmPresent = $true
            $specRaw = [string](Get-ToolkitSafeProperty -InputObject $tpmCim -PropertyName 'SpecVersion' -DefaultValue '')
            if (-not [string]::IsNullOrWhiteSpace($specRaw)) {
                $parts = @($specRaw -split ',')
                $tpmSpecVersion = $parts[0].Trim()
                if ($tpmSpecVersion -match '^2\.0') { $tpm20 = $true }
            }
            $isEnabled   = [bool](Get-ToolkitSafeProperty -InputObject $tpmCim -PropertyName 'IsEnabled_InitialValue' -DefaultValue $false)
            $isActivated = [bool](Get-ToolkitSafeProperty -InputObject $tpmCim -PropertyName 'IsActivated_InitialValue' -DefaultValue $false)
            $tpmReady    = ($isEnabled -and $isActivated)
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }

    if (-not $tpmPresent -or -not $tpmReady) {
        if (Get-Command -Name 'Get-Tpm' -ErrorAction SilentlyContinue) {
            try {
                $tpmObj = Get-Tpm -ErrorAction Stop
                if ($null -ne $tpmObj) {
                    $pVal = [bool](Get-ToolkitSafeProperty -InputObject $tpmObj -PropertyName 'TpmPresent' -DefaultValue $false)
                    $rVal = [bool](Get-ToolkitSafeProperty -InputObject $tpmObj -PropertyName 'TpmReady' -DefaultValue $false)
                    if ($pVal) { $tpmPresent = $true }
                    if ($rVal) { $tpmReady = $true }
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }
        }
    }

    # UEFI Secure Boot & Windows UEFI CA 2023 check (graceful Legacy BIOS fallback)
    $firmwareType      = 'Unknown'
    $secureBootEnabled = $false
    $has2023Cert       = $false
    $uefi2023Status    = 'NotReported'

    if (Get-Command -Name 'Confirm-SecureBootUEFI' -ErrorAction SilentlyContinue) {
        try {
            $secureBootEnabled = [bool](Confirm-SecureBootUEFI -ErrorAction Stop)
            $firmwareType = 'UEFI'
        } catch {
            if (($_.Exception -is [System.PlatformNotSupportedException]) -or ($_.Exception.Message -match 'not supported|legacy')) {
                $firmwareType = 'LegacyBIOS'
            }
        }
    }
    if ($firmwareType -eq 'Unknown') {
        $sbReg = Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -Name 'UEFISecureBootEnabled' -DefaultValue $null
        if ($null -ne $sbReg) {
            $firmwareType = 'UEFI'
            $secureBootEnabled = ([int]$sbReg -eq 1)
        } else {
            $firmwareType = 'LegacyBIOS'
        }
    }

    if ($firmwareType -eq 'UEFI') {
        if (Get-Command -Name 'Get-SecureBootUEFI' -ErrorAction SilentlyContinue) {
            try {
                $dbObj = Get-SecureBootUEFI -Name 'db' -ErrorAction Stop
                $dbBytes = @(Get-ToolkitSafeProperty -InputObject $dbObj -PropertyName 'Bytes' -DefaultValue @())
                if ($dbBytes.Count -gt 0) {
                    $dbAscii = [System.Text.Encoding]::ASCII.GetString([byte[]]$dbBytes)
                    if ($dbAscii -match 'Windows UEFI CA 2023') {
                        $has2023Cert = $true
                    }
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }
        }
        $servStatus = [string](Get-ToolkitRegValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing' -Name 'UEFICA2023Status' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($servStatus)) {
            $uefi2023Status = $servStatus
            if ($servStatus -eq 'Updated') { $has2023Cert = $true }
        }
    }

    # Extra local user accounts & stray user profile folders (locale-independent Well-Known RIDs: 500/501/503/504)
    $builtInUsers = @('Administrator', 'DefaultAccount', 'Guest', 'WDAGUtilityAccount')
    $extraLocalUsers = @()
    if (Get-Command -Name 'Get-LocalUser' -ErrorAction SilentlyContinue) {
        try {
            $lu = @(Get-LocalUser -ErrorAction Stop)
            foreach ($u in $lu) {
                $sid = [string](Get-ToolkitSafeProperty -InputObject $u -PropertyName 'SID' -DefaultValue '')
                $n   = [string](Get-ToolkitSafeProperty -InputObject $u -PropertyName 'Name' -DefaultValue '')
                if ($sid -match '-(500|501|503|504)$') { continue }
                if (-not [string]::IsNullOrWhiteSpace($n) -and ($builtInUsers -notcontains $n)) {
                    $extraLocalUsers += $n
                }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }
    } else {
        try {
            $wmiUsers = @(Get-CimInstance -ClassName 'Win32_UserAccount' -Filter 'LocalAccount = True' -ErrorAction Stop)
            foreach ($u in $wmiUsers) {
                $sid = [string](Get-ToolkitSafeProperty -InputObject $u -PropertyName 'SID' -DefaultValue '')
                $n   = [string](Get-ToolkitSafeProperty -InputObject $u -PropertyName 'Name' -DefaultValue '')
                if ($sid -match '-(500|501|503|504)$') { continue }
                if (-not [string]::IsNullOrWhiteSpace($n) -and ($builtInUsers -notcontains $n)) {
                    $extraLocalUsers += $n
                }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }
    }

    $sysDrive = Get-AmSystemDriveRoot
    $usersDir = Join-Path ($sysDrive + '\') 'Users'
    $strayProfiles = @()
    $knownFolders = @('Administrator', 'Default', 'Default User', 'Public', 'All Users', 'defaultuser0')
    if (-not [string]::IsNullOrWhiteSpace($env:USERNAME) -and ($knownFolders -notcontains $env:USERNAME)) {
        $knownFolders += $env:USERNAME
    }
    if (Test-Path -LiteralPath $usersDir) {
        $dirs = @(Get-ChildItem -LiteralPath $usersDir -Directory -Force -ErrorAction SilentlyContinue)
        foreach ($d in $dirs) {
            if ($knownFolders -notcontains $d.Name) {
                $strayProfiles += $d.Name
            }
        }
    }

    # Policy tattoo audit (WSUS, Windows Update, Telemetry)
    $policyWarnings = @()
    $wuPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    $wuAuPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
    $wuServer = [string](Get-ToolkitRegValue -Path $wuPath -Name 'WUServer' -DefaultValue '')
    $useWuServer = Get-ToolkitRegValue -Path $wuAuPath -Name 'UseWUServer' -DefaultValue $null
    if (-not [string]::IsNullOrWhiteSpace($wuServer) -or ($null -ne $useWuServer -and [int]$useWuServer -eq 1)) {
        $policyWarnings += ('WSUS policy configured (WUServer=' + $wuServer + ', UseWUServer=' + $useWuServer + ')')
    }
    $noAutoUpdate = Get-ToolkitRegValue -Path $wuAuPath -Name 'NoAutoUpdate' -DefaultValue $null
    if ($null -ne $noAutoUpdate -and [int]$noAutoUpdate -eq 1) {
        $policyWarnings += 'Windows Update policy tattoo: NoAutoUpdate=1'
    }
    $allowTelem = Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name 'AllowTelemetry' -DefaultValue $null
    if ($null -ne $allowTelem -and [int]$allowTelem -eq 0) {
        $policyWarnings += 'Telemetry policy tattoo: AllowTelemetry=0 (may affect Intune/Autopilot reporting)'
    }

    # WinRE status via official reagentc /info (locale-independent GLOBALROOT path check + English fallback)
    $winReEnabled = $false
    $reagentc = Join-Path ([Environment]::SystemDirectory) 'reagentc.exe'
    if (Test-Path -LiteralPath $reagentc) {
        $oldEap = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $reOut = @(& $reagentc /info 2>$null)
            foreach ($line in $reOut) {
                if (($line -match 'Windows RE status:\s*Enabled') -or ($line -match '\\\\\?\\GLOBALROOT\\device\\harddisk')) {
                    $winReEnabled = $true
                    break
                }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } } finally {
            $ErrorActionPreference = $oldEap
        }
    }

    # Offline Autopilot JSON check
    $apJsonPath = Join-Path $env:SystemRoot 'Provisioning\Autopilot\AutopilotConfigurationFile.json'
    $hasAutopilotJson = Test-Path -LiteralPath $apJsonPath

    # Third-party AV / EDR check (exclude both Windows Defender and Microsoft Defender Antivirus)
    $thirdPartyAv = @()
    try {
        $avList = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)
        foreach ($av in $avList) {
            $avName = [string](Get-ToolkitSafeProperty -InputObject $av -PropertyName 'displayName' -DefaultValue '')
            if ([string]::IsNullOrWhiteSpace($avName)) { continue }
            if ($avName -notmatch '^(Windows Defender|Microsoft Defender Antivirus)$') {
                if ($thirdPartyAv -notcontains $avName) { $thirdPartyAv += $avName }
            }
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAutopilotPreProvisionReadiness: ' + $_.Exception.Message) } }

    return [PSCustomObject]@{
        EditionSupported  = $editionSupported
        TpmPresent        = $tpmPresent
        TpmReady          = $tpmReady
        Tpm20             = $tpm20
        TpmSpecVersion    = $tpmSpecVersion
        FirmwareType      = $firmwareType
        SecureBootEnabled = $secureBootEnabled
        Has2023Cert       = $has2023Cert
        Uefi2023Status    = $uefi2023Status
        ExtraLocalUsers   = @($extraLocalUsers)
        StrayProfiles     = @($strayProfiles)
        PolicyWarnings    = @($policyWarnings)
        WinReEnabled      = $winReEnabled
        HasAutopilotJson  = $hasAutopilotJson
        ThirdPartyAv      = @($thirdPartyAv)
    }
}
# <<< COMPONENT components/Check-AutopilotReadiness.ps1

# >>> COMPONENT components/Check-OfflineNetwork.ps1
# ============================================================================
# Component : Check-OfflineNetwork
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : 3-tier correlated offline network verification
# ============================================================================
Set-StrictMode -Version 2.0

function Test-AmOfflineNetworkState {
    $activeAdapters = @()
    $routedAdapters = @()
    $tierUsed       = 'None'

    # Tier 1: Get-NetAdapter -Physical + Get-NetRoute correlated by InterfaceIndex (IPv4-only safe)
    if ((Get-Command -Name 'Get-NetAdapter' -ErrorAction SilentlyContinue) -and
        (Get-Command -Name 'Get-NetRoute' -ErrorAction SilentlyContinue)) {
        try {
            $t1Active = @()
            $t1Routed = @()
            $physUp = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object {
                [string](Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'Status' -DefaultValue '') -eq 'Up'
            })
            foreach ($nic in $physUp) {
                $nName = [string](Get-ToolkitSafeProperty -InputObject $nic -PropertyName 'Name' -DefaultValue 'PhysicalNIC')
                if ($t1Active -notcontains $nName) { $t1Active += $nName }
            }

            $allRoutes = @(Get-NetRoute -ErrorAction Stop | Where-Object {
                $dp = [string](Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'DestinationPrefix' -DefaultValue '')
                $nh = [string](Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'NextHop' -DefaultValue '')
                (($dp -eq '0.0.0.0/0') -or ($dp -eq '::/0')) -and ($nh -ne '0.0.0.0') -and ($nh -ne '::')
            })

            if ($allRoutes.Count -gt 0) {
                $allNics = @(Get-NetAdapter -ErrorAction SilentlyContinue)
                $nicByIdx = @{}
                foreach ($a in $allNics) {
                    $idx = Get-ToolkitSafeProperty -InputObject $a -PropertyName 'ifIndex' -DefaultValue $null
                    if ($null -ne $idx) { $nicByIdx[[int]$idx] = $a }
                }
                foreach ($rt in $allRoutes) {
                    $ifIdx = Get-ToolkitSafeProperty -InputObject $rt -PropertyName 'ifIndex' -DefaultValue $null
                    if ($null -eq $ifIdx) { continue }
                    if ($nicByIdx.ContainsKey([int]$ifIdx)) {
                        $matched = $nicByIdx[[int]$ifIdx]
                        $mName = [string](Get-ToolkitSafeProperty -InputObject $matched -PropertyName 'Name' -DefaultValue '')
                        $mDesc = [string](Get-ToolkitSafeProperty -InputObject $matched -PropertyName 'InterfaceDescription' -DefaultValue '')
                        $mStat = [string](Get-ToolkitSafeProperty -InputObject $matched -PropertyName 'Status' -DefaultValue '')
                        if ($mStat -ne 'Up') { continue }
                        # Ignore local-only Hyper-V / WSL / Loopback virtual switches
                        if ($mName -match 'vEthernet.*(WSL|Default Switch)|Loopback' -or $mDesc -match 'Loopback') { continue }
                        if ($t1Routed -notcontains $mName) { $t1Routed += $mName }
                        if ($t1Active -notcontains $mName) { $t1Active += $mName }
                    }
                }
            }
            $activeAdapters = @($t1Active)
            $routedAdapters = @($t1Routed)
            $tierUsed = 'Tier1-NetAdapter-NetRoute'
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmOfflineNetworkState: ' + $_.Exception.Message) } }
    }

    # Tier 2: CIM Win32_NetworkAdapterConfiguration fallback
    if ($tierUsed -eq 'None') {
        try {
            $cfgs = @(Get-CimInstance -ClassName 'Win32_NetworkAdapterConfiguration' -Filter 'IPEnabled = True' -ErrorAction Stop)
            foreach ($c in $cfgs) {
                $gws = @(Get-ToolkitSafeProperty -InputObject $c -PropertyName 'DefaultIPGateway' -DefaultValue @())
                if ($gws.Count -gt 0) {
                    $desc = [string](Get-ToolkitSafeProperty -InputObject $c -PropertyName 'Description' -DefaultValue 'ActiveNIC')
                    if ($desc -notmatch 'Loopback') {
                        if ($activeAdapters -notcontains $desc) { $activeAdapters += $desc }
                        if ($routedAdapters -notcontains $desc) { $routedAdapters += $desc }
                    }
                }
            }
            $tierUsed = 'Tier2-CIM-NetworkAdapterConfig'
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmOfflineNetworkState: ' + $_.Exception.Message) } }
    }

    # Tier 3: .NET NetworkInterface fallback
    if ($tierUsed -eq 'None') {
        try {
            $netIfs = @([System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces())
            foreach ($ni in $netIfs) {
                if ($ni.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
                if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback) { continue }
                if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Tunnel) { continue }
                $ipProps = $ni.GetIPProperties()
                if ($null -ne $ipProps -and $ipProps.GatewayAddresses.Count -gt 0) {
                    $validGws = @($ipProps.GatewayAddresses | Where-Object {
                        $null -ne $_.Address -and $_.Address.ToString() -ne '0.0.0.0' -and $_.Address.ToString() -ne '::'
                    })
                    if ($validGws.Count -gt 0) {
                        $activeAdapters += $ni.Name
                        $routedAdapters += $ni.Name
                    }
                }
            }
            $tierUsed = 'Tier3-DotNet-NetworkInterface'
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmOfflineNetworkState: ' + $_.Exception.Message) } }
    }

    return [PSCustomObject]@{
        IsOffline      = ($activeAdapters.Count -eq 0)
        ActiveAdapters = @($activeAdapters)
        RoutedAdapters = @($routedAdapters)
        TierUsed       = $tierUsed
    }
}
# <<< COMPONENT components/Check-OfflineNetwork.ps1

# >>> COMPONENT components/Check-BitLocker.ps1
# ============================================================================
# Component : Check-BitLocker
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : 3-tier locale-independent fixed-volume BitLocker check (0x80310039)
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmFixedVolumeBitLockerState {
    $encryptedVolumes = @()
    $tierUsed         = 'None'
    $allDecrypted     = $false

    # Tier 1: BitLocker PowerShell module (scoped to OperatingSystem & FixedData, empty-array guarded)
    if (Get-Command -Name 'Get-BitLockerVolume' -ErrorAction SilentlyContinue) {
        try {
            $vols = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object {
                $vt = [string](Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'VolumeType' -DefaultValue '')
                ($vt -eq 'OperatingSystem') -or ($vt -eq 'FixedData')
            })
            if ($vols.Count -gt 0) {
                $tierUsed = 'Tier1-Get-BitLockerVolume'
                foreach ($v in $vols) {
                    $mp   = [string](Get-ToolkitSafeProperty -InputObject $v -PropertyName 'MountPoint' -DefaultValue '?')
                    $vs   = [string](Get-ToolkitSafeProperty -InputObject $v -PropertyName 'VolumeStatus' -DefaultValue 'Unknown')
                    $ps   = [string](Get-ToolkitSafeProperty -InputObject $v -PropertyName 'ProtectionStatus' -DefaultValue 'Unknown')
                    $pct  = [double](Get-ToolkitSafeProperty -InputObject $v -PropertyName 'EncryptionPercentage' -DefaultValue 100)
                    if (($vs -ne 'FullyDecrypted') -or ($ps -ne 'Off') -or ($pct -gt 0)) {
                        $encryptedVolumes += ($mp + ' (' + $vs + ', Protection=' + $ps + ', ' + $pct + '%)')
                    }
                }
                $allDecrypted = ($encryptedVolumes.Count -eq 0)
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmFixedVolumeBitLockerState: ' + $_.Exception.Message) } }
    }

    # Tier 2: Locale-independent CIM Win32_EncryptableVolume (VolumeType 0=OS, 1=FixedData; empty-array guarded)
    if ($tierUsed -eq 'None') {
        try {
            $fixedLetters = @()
            try {
                $disks = @(Get-CimInstance -ClassName 'Win32_LogicalDisk' -Filter 'DriveType = 3' -ErrorAction Stop)
                foreach ($d in $disks) {
                    $dl = [string](Get-ToolkitSafeProperty -InputObject $d -PropertyName 'DeviceID' -DefaultValue '')
                    if (-not [string]::IsNullOrWhiteSpace($dl)) { $fixedLetters += $dl.ToUpperInvariant() }
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmFixedVolumeBitLockerState: ' + $_.Exception.Message) } }

            $encVols = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -ErrorAction Stop | Where-Object {
                $vt = Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'VolumeType' -DefaultValue $null
                $dl = [string](Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'DriveLetter' -DefaultValue '')
                if ($null -ne $vt) {
                    ([int]$vt -eq 0) -or ([int]$vt -eq 1)
                } elseif ($fixedLetters.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace($dl)) {
                    ($fixedLetters -contains $dl.ToUpperInvariant())
                } else {
                    $true
                }
            })

            if ($encVols.Count -gt 0) {
                $tierUsed = 'Tier2-CIM-Win32_EncryptableVolume'
                foreach ($ev in $encVols) {
                    $dl = [string](Get-ToolkitSafeProperty -InputObject $ev -PropertyName 'DriveLetter' -DefaultValue '')
                    if ([string]::IsNullOrWhiteSpace($dl)) {
                        $dl = [string](Get-ToolkitSafeProperty -InputObject $ev -PropertyName 'DeviceID' -DefaultValue 'FixedVolume')
                    }
                    $convRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetConversionStatus' -ErrorAction Stop
                    $protRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetProtectionStatus' -ErrorAction Stop
                    if ([int](Get-ToolkitSafeProperty -InputObject $convRes -PropertyName 'ReturnValue' -DefaultValue 1) -ne 0 -or
                        [int](Get-ToolkitSafeProperty -InputObject $protRes -PropertyName 'ReturnValue' -DefaultValue 1) -ne 0) {
                        $encryptedVolumes += ($dl + ' (status call failed, not verified)')
                        continue
                    }
                    $convVal = [int](Get-ToolkitSafeProperty -InputObject $convRes -PropertyName 'ConversionStatus' -DefaultValue 1)
                    $pctVal  = [double](Get-ToolkitSafeProperty -InputObject $convRes -PropertyName 'EncryptionPercentage' -DefaultValue 100)
                    $protVal = [int](Get-ToolkitSafeProperty -InputObject $protRes -PropertyName 'ProtectionStatus' -DefaultValue 1)
                    if (($convVal -ne 0) -or ($protVal -ne 0) -or ($pctVal -gt 0)) {
                        $encryptedVolumes += ($dl + ' (ConversionStatus=' + $convVal + ', ProtectionStatus=' + $protVal + ', ' + $pctVal + '%)')
                    }
                }
                $allDecrypted = ($encryptedVolumes.Count -eq 0)
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmFixedVolumeBitLockerState: ' + $_.Exception.Message) } }
    }

    # Tier 3: manage-bde.exe scoped per fixed disk (DriveType = 3) with exit-code verification
    if ($tierUsed -eq 'None') {
        $manageBde = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (Test-Path -LiteralPath $manageBde) {
            $fixedDrives = @()
            try {
                $disks = @(Get-CimInstance -ClassName 'Win32_LogicalDisk' -Filter 'DriveType = 3' -ErrorAction Stop)
                foreach ($d in $disks) {
                    $dl = [string](Get-ToolkitSafeProperty -InputObject $d -PropertyName 'DeviceID' -DefaultValue '')
                    if (-not [string]::IsNullOrWhiteSpace($dl)) { $fixedDrives += $dl }
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmFixedVolumeBitLockerState: ' + $_.Exception.Message) } }
            if ($fixedDrives.Count -eq 0) { $fixedDrives = @(Get-AmSystemDriveRoot) }

            $tierUsed = 'Tier3-manage-bde'
            $cmdFailed = $false
            foreach ($drv in $fixedDrives) {
                $res = Invoke-ToolkitNativeCommand -FilePath $manageBde -Arguments @('-status', $drv)
                if ($res.ExitCode -ne 0) {
                    $cmdFailed = $true
                    $encryptedVolumes += ($drv + ' (manage-bde exit ' + $res.ExitCode + ')')
                    continue
                }
                # English labels only. "Percentage Encrypted: 0.0%" must be matched on its own
                # line, because a plain "0.0%" pattern also matches "100.0%".
                $joined = (@($res.Output) -join "`n")
                $isZeroPct = ($joined -match '(?m)Percentage Encrypted:\s*0[\.,]0\s*%')
                $isProtOff = ($joined -match '(?m)Protection Status:\s*Protection Off')
                $isFullyDec = ($joined -match '(?m)Conversion Status:\s*Fully Decrypted')
                if (-not ($isFullyDec -and $isZeroPct -and $isProtOff)) {
                    $encryptedVolumes += ($drv + ' (encrypted, encrypting, or status not readable in this display language)')
                }
            }
            $allDecrypted = (-not $cmdFailed) -and ($encryptedVolumes.Count -eq 0)
        } else {
            # Fail safe if BDESVC exists on the SKU; only pass if BitLocker service itself is absent
            $bdeSvc = Get-Service -Name 'BDESVC' -ErrorAction SilentlyContinue
            if ($null -eq $bdeSvc) {
                $tierUsed = 'Tier3-NoBitLockerService'
                $allDecrypted = $true
            } else {
                $tierUsed = 'Tier3-VerificationUnavailable'
                $encryptedVolumes += 'BitLocker status could not be verified (WMI/manage-bde unavailable while BDESVC is present)'
                $allDecrypted = $false
            }
        }
    }

    return [PSCustomObject]@{
        AllDecrypted     = $allDecrypted
        EncryptedVolumes = @($encryptedVolumes)
        TierUsed         = $tierUsed
    }
}

function Test-AmAllFixedVolumesDecrypted {
    $res = Get-AmFixedVolumeBitLockerState
    return [bool]$res.AllDecrypted
}
# <<< COMPONENT components/Check-BitLocker.ps1

# >>> COMPONENT components/Check-AppxParity.ps1
# ============================================================================
# Component : Check-AppxParity
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Build-aware Store AppX provisioning parity check (0x80073cf2 / KB2769827)
# ============================================================================
Set-StrictMode -Version 2.0

function Test-AmAppxUserEntryInstalled {
    # True for Installed and Installed(pending removal), which both still trigger
    # 0x80073cf2. Staged, Paused and other states return $false. A live entry has an
    # InstallState enum, whose name is the same in every display language. The text
    # form ("SID [user]: Installed") is only a last resort, for the PowerShell 7
    # compatibility session when Windows PowerShell 5.1 could not be started.
    param($Entry)
    if ($null -eq $Entry) { return $false }
    $iState = [string](Get-ToolkitSafeProperty -InputObject $Entry -PropertyName 'InstallState' -DefaultValue '')
    if ($iState -match '^Installed') { return $true }
    if (-not [string]::IsNullOrEmpty($iState)) { return $false }
    $eStr = [string]$Entry
    return ($eStr -match '(\]:\s*|\[|^\s*)Installed\b')
}

function ConvertTo-AmAppxInventoryItem {
    # One package from Get-AppxPackage -AllUsers, reduced to the fields the parity check
    # needs. Installed is decided here, while the package is still a live object.
    param($Package)
    $pui = @(Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'PackageUserInformation' -DefaultValue @())
    $installed = $false
    foreach ($entry in $pui) {
        if (Test-AmAppxUserEntryInstalled -Entry $entry) { $installed = $true; break }
    }
    return [PSCustomObject]@{
        Name              = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'Name' -DefaultValue '')
        PackageFullName   = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'PackageFullName' -DefaultValue '')
        Version           = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'Version' -DefaultValue '0.0.0.0')
        IsFramework       = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'IsFramework' -DefaultValue $false)
        IsResourcePackage = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'IsResourcePackage' -DefaultValue $false)
        NonRemovable      = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'NonRemovable' -DefaultValue $false)
        SignatureKind     = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'SignatureKind' -DefaultValue '')
        Installed         = $installed
    }
}

function Invoke-AmAppxInventoryInWindowsPowerShell {
    # PowerShell 7 only. Loading Appx through the Windows PowerShell compatibility session
    # turns each PackageUserInformation entry into display text ("SID [user]: Installed"),
    # which follows the display language. Here a separate Windows PowerShell 5.1 reads
    # the live objects instead: InstallState is an enum there, and an enum name is the
    # same in every display language. Returns $null when that is not possible; the
    # caller then falls back to the compatibility session.
    $ps5 = [string]$env:PS5_EXE
    if ([string]::IsNullOrWhiteSpace($ps5) -or -not (Test-Path -LiteralPath $ps5)) {
        $ps5 = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
    }
    if (-not (Test-Path -LiteralPath $ps5)) { return $null }
    $child = @(
        '$ErrorActionPreference = ''Stop'''
        'Import-Module Appx -DisableNameChecking -WarningAction SilentlyContinue'
        '$out = @(foreach ($p in @(Get-AppxPackage -AllUsers)) {'
        '    $inst = $false'
        '    foreach ($u in @($p.PackageUserInformation)) { if ($null -ne $u -and ([string]$u.InstallState) -like ''Installed*'') { $inst = $true } }'
        '    [pscustomobject]@{ Name = [string]$p.Name; PackageFullName = [string]$p.PackageFullName; Version = [string]$p.Version;'
        '        IsFramework = [bool]$p.IsFramework; IsResourcePackage = [bool]$p.IsResourcePackage; NonRemovable = [bool]$p.NonRemovable;'
        '        SignatureKind = [string]$p.SignatureKind; Installed = $inst }'
        '})'
        '[Console]::Out.Write(''TKJSON:'' + (ConvertTo-Json -InputObject $out -Compress -Depth 3))'
    ) -join "`n"
    $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($child))
    $res = Invoke-ToolkitNativeCommand -FilePath $ps5 -Arguments @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $enc)
    if ($res.ExitCode -ne 0) {
        Write-ToolkitDebugOnly ('[DEBUG] Appx inventory in Windows PowerShell failed (rc=' + $res.ExitCode + '): ' + (@($res.Output) -join ' '))
        return $null
    }
    $json = $null
    foreach ($line in @($res.Output)) {
        $i = ([string]$line).IndexOf('TKJSON:')
        if ($i -ge 0) { $json = ([string]$line).Substring($i + 7) }
    }
    if ($null -eq $json) { return $null }
    if ([string]::IsNullOrWhiteSpace($json)) { return ,@() }
    try {
        $items = @(ConvertFrom-Json -InputObject $json -ErrorAction Stop)
    } catch {
        return $null
    }
    # Windows PowerShell 5.1 returns a JSON array as one object; PowerShell 7 unrolls it.
    return ,@($items | ForEach-Object { $_ } | Where-Object { $null -ne $_ })
}

function Get-AmAppxProvisioningState {
    param(
        [Parameter(Mandatory = $false)]
        [int]$BuildNumber = 0
    )

    if ($BuildNumber -le 0) {
        $bStr = [string](Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'CurrentBuildNumber' -DefaultValue '0')
        [void][int]::TryParse($bStr, [ref]$BuildNumber)
    }

    $supportsAllUsers = ($BuildNumber -ge 17763)
    $mismatches       = @()
    $provQueryOk      = $false
    $userQueryOk      = $false
    $errorNotes       = @()

    # Quietly load Appx module (PS 7 uses Windows PowerShell compatibility cleanly without console spam)
    try {
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            Import-Module Appx -UseWindowsPowerShell -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue | Out-Null
        } else {
            Import-Module Appx -DisableNameChecking -Verbose:$false -WarningAction SilentlyContinue -ErrorAction SilentlyContinue | Out-Null
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAppxProvisioningState: ' + $_.Exception.Message) } }

    # 1. Read provisioned baseline (retain highest version per DisplayName; LTSC may have 0 packages)
    $provMap = @{}
    if (Get-Command -Name 'Get-AppxProvisionedPackage' -ErrorAction SilentlyContinue) {
        try {
            $provPkgs = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)
            $provQueryOk = $true
            foreach ($pp in $provPkgs) {
                $dn  = [string](Get-ToolkitSafeProperty -InputObject $pp -PropertyName 'DisplayName' -DefaultValue '')
                $ver = [string](Get-ToolkitSafeProperty -InputObject $pp -PropertyName 'Version' -DefaultValue '0.0.0.0')
                if ([string]::IsNullOrWhiteSpace($dn)) { continue }
                $key = $dn.ToLowerInvariant()
                if (-not $provMap.ContainsKey($key)) {
                    $provMap[$key] = $ver
                } elseif ((Compare-AmVersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
                    $provMap[$key] = $ver
                }
            }
        } catch {
            $errorNotes += ('Get-AppxProvisionedPackage failed: ' + $_.Exception.Message)
        }
    } else {
        $errorNotes += 'Get-AppxProvisionedPackage cmdlet unavailable'
    }

    # 2. Inspect installed removable non-framework, non-resource Store/Developer/Enterprise packages across all users
    if ($provQueryOk) {
        if (Get-Command -Name 'Get-AppxPackage' -ErrorAction SilentlyContinue) {
            try {
                # PowerShell 7: read the packages in a separate Windows PowerShell 5.1, so the
                # install state is never parsed from translated display text. Windows
                # PowerShell 5.1 (or PowerShell 7 when that child fails) reads them here.
                $userPkgs = $null
                if ($PSVersionTable.PSVersion.Major -ge 7) { $userPkgs = Invoke-AmAppxInventoryInWindowsPowerShell }
                if ($null -eq $userPkgs) {
                    $userPkgs = @(@(Get-AppxPackage -AllUsers -ErrorAction Stop) | ForEach-Object { ConvertTo-AmAppxInventoryItem -Package $_ })
                }
                $userQueryOk = $true
                foreach ($up in @($userPkgs)) {
                    if ($up.IsFramework -or $up.IsResourcePackage -or $up.NonRemovable) { continue }
                    if ([string]$up.SignatureKind -notin @('Store', 'Developer', 'Enterprise')) { continue }
                    # Installed includes Installed(pending removal), which still triggers 0x80073cf2
                    if (-not $up.Installed) { continue }

                    $name = [string]$up.Name
                    $full = [string]$up.PackageFullName
                    $ver  = [string]$up.Version
                    if ([string]::IsNullOrWhiteSpace($ver)) { $ver = '0.0.0.0' }
                    if ([string]::IsNullOrWhiteSpace($name) -or [string]::IsNullOrWhiteSpace($full)) { continue }

                    $remCmd = if ($supportsAllUsers) {
                        'Remove-AppxPackage -AllUsers -Package "' + $full + '"'
                    } else {
                        'Remove-AppxPackage -Package "' + $full + '"'
                    }

                    $key = $name.ToLowerInvariant()
                    if (-not $provMap.ContainsKey($key)) {
                        $mismatches += ($full + ' [Not Provisioned] -> ' + $remCmd)
                    } elseif ((Compare-AmVersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
                        $mismatches += ($full + ' [User ' + $ver + ' > Provisioned ' + $provMap[$key] + '] -> ' + $remCmd)
                    }
                }
            } catch {
                $errorNotes += ('Get-AppxPackage failed: ' + $_.Exception.Message)
            }
        } else {
            $errorNotes += 'Get-AppxPackage cmdlet unavailable'
        }
    }

    return [PSCustomObject]@{
        QuerySucceeded = ($provQueryOk -and $userQueryOk)
        Mismatches     = @($mismatches | Select-Object -Unique)
        ErrorMessage   = ($errorNotes -join '; ')
    }
}

function Get-AmAppxProvisioningMismatches {
    param(
        [Parameter(Mandatory = $false)]
        [int]$BuildNumber = 0
    )
    $st = Get-AmAppxProvisioningState -BuildNumber $BuildNumber
    return @($st.Mismatches)
}
# <<< COMPONENT components/Check-AppxParity.ps1

# >>> COMPONENT components/Lock-StorePolicy.ps1
# ============================================================================
# Component : Lock-StorePolicy
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Temporary Store AutoDownload=2 lock & zero-tattoo cleanup for Intune.
#             3.4.0: what was there before the lock (an AutoDownload value that the
#             image sets on purpose, or no value) is remembered under
#             HKLM\SOFTWARE\AuditModeSysprepToolkit, PreviousStoreAutoDownload
#             (-1 = no value), and put back on removal instead of always deleting.
#             The marker key is removed again, so nothing is left behind.
# ============================================================================
Set-StrictMode -Version 2.0

$script:StorePolicyKey  = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'
$script:StoreMarkerKey  = 'HKLM:\SOFTWARE\AuditModeSysprepToolkit'
$script:StoreMarkerName = 'PreviousStoreAutoDownload'

function Get-AmStoreLockMarker {
    # Returns $null when no marker exists, -1 when AutoDownload had no value before the
    # lock, otherwise the AutoDownload value that was set before this toolkit locked it.
    $raw = Get-ToolkitRegValue -Path $script:StoreMarkerKey -Name $script:StoreMarkerName -DefaultValue $null
    if ($null -eq $raw) { return $null }
    $n = 0
    if ([int]::TryParse([string]$raw, [ref]$n)) { return $n }
    return $null
}

function Remove-AmStoreLockMarker {
    try {
        if (Test-Path -LiteralPath $script:StoreMarkerKey) {
            Remove-Item -LiteralPath $script:StoreMarkerKey -Recurse -Force -ErrorAction Stop
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Remove-AmStoreLockMarker: ' + $_.Exception.Message) } }
}

function Set-AmStoreAutoDownloadLock {
    try {
        # Record, once, what was there before this toolkit locked the Store: the earlier
        # AutoDownload value, or -1 for "no value". A second run of the Start script finds
        # the marker and leaves it alone, so it never records its own lock as "earlier".
        if ($null -eq (Get-AmStoreLockMarker)) {
            $existing = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            $prev = -1
            if ($null -ne $existing) {
                $n = 0
                if ([int]::TryParse([string]$existing, [ref]$n)) { $prev = $n }
            }
            if (-not (Test-Path -LiteralPath $script:StoreMarkerKey)) {
                New-Item -Path $script:StoreMarkerKey -Force -ErrorAction Stop | Out-Null
            }
            New-ItemProperty -Path $script:StoreMarkerKey -Name $script:StoreMarkerName -Value $prev -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            if ($prev -ge 0) {
                Write-ToolkitLog ('[INFO] Store AutoDownload was already ' + $prev + ' before this run; Run-Sysprep.cmd puts that value back instead of deleting it.') 'DarkCyan'
            }
        }
        if (-not (Test-Path -LiteralPath $script:StorePolicyKey)) {
            New-Item -Path $script:StorePolicyKey -Force -ErrorAction Stop | Out-Null
        }
        New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
        $verify = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -ne $verify -and [int]$verify -eq 2)
    } catch {
        return $false
    }
}

function Write-AmStoreLockReminder {
    # Warn when the temporary lock is still set and this run will not remove it
    # (blocked, cancelled or /NonInteractive). Otherwise the deployed PC would keep
    # Microsoft Store automatic app updates disabled.
    $current = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
    if ($null -eq $current) { return }
    Write-ToolkitLog ('[REMINDER] Store AutoDownload=' + $current + ' is still set under HKLM\SOFTWARE\Policies\Microsoft\WindowsStore.') 'Yellow'
    Write-ToolkitLog '           Run-Sysprep.cmd removes it automatically when it launches sysprep.exe. If you seal any other way,' 'Yellow'
    Write-ToolkitLog '           delete that value first or the deployed PC keeps Store automatic app updates turned off.' 'Yellow'
    $prev = Get-AmStoreLockMarker
    if ($null -ne $prev -and $prev -ge 0) {
        Write-ToolkitLog ('           (It was ' + $prev + ' before the Start script: set it back to ' + $prev + ' instead of deleting it, then delete HKLM\SOFTWARE\AuditModeSysprepToolkit.)') 'Yellow'
    } elseif ($null -ne $prev) {
        Write-ToolkitLog '           Also delete the helper key HKLM\SOFTWARE\AuditModeSysprepToolkit.' 'Yellow'
    }
}

function Remove-AmStoreAutoDownloadLock {
    # Removes the temporary lock. When the Start script recorded an earlier value, that
    # value is written back instead. Returns $true when the result is verified.
    try {
        $prev = Get-AmStoreLockMarker
        if ($null -ne $prev -and $prev -ge 0) {
            if (-not (Test-Path -LiteralPath $script:StorePolicyKey)) {
                New-Item -Path $script:StorePolicyKey -Force -ErrorAction Stop | Out-Null
            }
            New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value $prev -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            $check = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            $ok = ($null -ne $check -and [int]$check -eq $prev)
            if ($ok) {
                Remove-AmStoreLockMarker
                Write-ToolkitLog ('[INFO] Store AutoDownload restored to its earlier value ' + $prev + ' (it was set before the Start script).') 'DarkCyan'
            }
            return $ok
        }

        if (Test-Path -LiteralPath $script:StorePolicyKey) {
            $existing = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            if ($null -ne $existing) {
                Remove-ItemProperty -LiteralPath $script:StorePolicyKey -Name 'AutoDownload' -Force -ErrorAction Stop
            }

            # Remove the empty WindowsStore parent key if no other values or subkeys remain (zero Intune tattoo)
            $keyItem = Get-Item -LiteralPath $script:StorePolicyKey -ErrorAction SilentlyContinue
            if ($null -ne $keyItem) {
                $valNames = @($keyItem.GetValueNames())
                $subNames = @($keyItem.GetSubKeyNames())
                if ($valNames.Count -eq 0 -and $subNames.Count -eq 0) {
                    Remove-Item -LiteralPath $script:StorePolicyKey -Force -ErrorAction SilentlyContinue
                }
            }
        }
        Remove-AmStoreLockMarker

        $after = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -eq $after)
    } catch {
        return $false
    }
}
# <<< COMPONENT components/Lock-StorePolicy.ps1

# >>> COMPONENT components/Decode-SysprepErrors.ps1
# ============================================================================
# Component : Decode-SysprepErrors
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Panther setuperr.log HRESULT decoder & Mode [2] pre-generalize cleanup
# ============================================================================
Set-StrictMode -Version 2.0

function Get-AmSysprepPantherLogPaths {
    $winDir = $env:SystemRoot
    if ([string]::IsNullOrWhiteSpace($winDir)) { $winDir = 'C:\Windows' }
    # Normalize Sysnative -> System32 for 64-bit PowerShell processes
    $sysprepPanther = (Join-Path $winDir 'System32\Sysprep\Panther\setuperr.log') -replace '(?i)\\Sysnative\\', '\System32\'
    return @(
        $sysprepPanther,
        (Join-Path $winDir 'Panther\setuperr.log'),
        (Join-Path $winDir 'Panther\UnattendGC\setuperr.log')
    )
}

function Test-AmSysprepSealedImageState {
    # True when ImageState shows that Sysprep finished and the next start goes to OOBE:
    # IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE (/oobe) or IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE
    # (/generalize /oobe). Microsoft Learn, "Windows Setup States".
    param(
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$ImageState = ''
    )
    return ($ImageState -match '^IMAGE_STATE_(SPECIALIZE|GENERALIZE)_RESEAL_TO_OOBE$')
}

function Test-AmNewSysprepErrorLog {
    param(
        [Parameter(Mandatory = $true)]
        [datetime]$SinceTime
    )
    foreach ($logPath in (Get-AmSysprepPantherLogPaths)) {
        if (Test-Path -LiteralPath $logPath) {
            try {
                $fi = Get-Item -LiteralPath $logPath -ErrorAction Stop
                if ($fi.Length -gt 0 -and $fi.LastWriteTime -ge $SinceTime.AddSeconds(-2)) {
                    return $true
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Test-AmNewSysprepErrorLog: ' + $_.Exception.Message) } }
        }
    }
    return $false
}

function Get-AmSysprepErrorDiagnosis {
    $foundPath = ''
    $lines = @()
    $candidates = @()
    foreach ($logPath in (Get-AmSysprepPantherLogPaths)) {
        if (Test-Path -LiteralPath $logPath) {
            try {
                $fi = Get-Item -LiteralPath $logPath -ErrorAction Stop
                if ($fi.Length -gt 0) {
                    $candidates += $fi
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmSysprepErrorDiagnosis: ' + $_.Exception.Message) } }
        }
    }

    if ($candidates.Count -gt 0) {
        $newest = @($candidates | Sort-Object -Property LastWriteTime -Descending)[0]
        try {
            $foundPath = $newest.FullName
            $lines = @(Get-Content -LiteralPath $newest.FullName -Tail 25 -ErrorAction Stop)
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmSysprepErrorDiagnosis: ' + $_.Exception.Message) } }
    }

    if ([string]::IsNullOrWhiteSpace($foundPath) -or $lines.Count -eq 0) {
        return 'No non-empty Panther setuperr.log found. Inspect %SystemRoot%\System32\Sysprep\Panther\setupact.log.'
    }

    $joined = ($lines -join "`n")
    $notes = @('Log: ' + $foundPath)

    if ($joined -match '0x80073cf2|0x3cf2|not provisioned for all users') {
        $notes += '0x80073cf2 (KB2769827): Per-user Store AppX mismatch. Remove reported PackageFullName or use Mode [1] (/oobe /shutdown) for single-PC Autopilot.'
    }
    if ($joined -match '0x80310039|BdeSysprep|BitLocker') {
        $notes += '0x80310039: BitLocker / Device Encryption active. Run manage-bde -off %SystemDrive% and wait for 0.0% Fully Decrypted.'
    }
    if ($joined -match '0x80070005|Access is denied') {
        $notes += '0x80070005: Access denied (Tamper Protection, third-party antivirus or endpoint security, or non-interactive SYSTEM context).'
    }
    if ($joined -match '0x80070020|sharing violation|used by another process') {
        $notes += '0x80070020: File sharing violation (active Windows Update / TiWorker / AV scanner). Reboot offline in Audit Mode and retry.'
    }
    if ($joined -match '0xc004d307|rearm') {
        $notes += '0xC004D307: Activation rearm / generalize limit exceeded (1,001 times on Windows 10/11). Rebuild from clean ISO.'
    }
    if ($joined -match '0x80070002|Validate_Upgrade|Sysprep_Generalize_Validate') {
        $notes += '0x80070002: Missing component or unsupported upgraded OS (< Windows 10 1607). Inspect setupact.log.'
    }
    if ($notes.Count -eq 1) {
        $lastLine = [string]$lines[$lines.Count - 1]
        $notes += ('Last error line: ' + $lastLine)
    }

    return ($notes -join ' | ')
}

function Test-AmIsProtectedCleanupPath {
    # True when $Path is one of the protected files, or a folder that contains one,
    # so pre-generalize cleanup never deletes this run's own log, transcript,
    # replay file or launcher flag (wherever the log fallback placed them).
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$ProtectedPaths = @()
    )
    try {
        $full = [System.IO.Path]::GetFullPath($Path).TrimEnd('\')
    } catch {
        return $false
    }
    foreach ($pp in $ProtectedPaths) {
        if ([string]::IsNullOrWhiteSpace($pp)) { continue }
        try {
            $ppFull = [System.IO.Path]::GetFullPath($pp).TrimEnd('\')
        } catch {
            continue
        }
        if ($ppFull.Equals($full, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
        if ($ppFull.StartsWith(($full + '\'), [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Invoke-AmPreGeneralizeCleanup {
    param(
        [Parameter(Mandatory = $false)]
        [string]$ScriptDir = '',
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]]$ProtectedPaths = @()
    )

    # 1. Clean PS 7 WinPSCompatSession temp proxies
    Clear-AmPs7AppxProxyTemp

    # 2. Stop Windows Update / Store install services before clearing Download cache
    foreach ($svcName in @('wuauserv', 'bits', 'InstallService', 'UsoSvc', 'WaaSMedicSvc')) {
        try {
            $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
            if ($null -ne $svc -and $svc.Status -eq 'Running') {
                Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
    }

    $winDir = $env:SystemRoot
    if ([string]::IsNullOrWhiteSpace($winDir)) { $winDir = 'C:\Windows' }

    # 3. Clear SoftwareDistribution\Download, %SystemRoot%\Temp, and old Sysprep Panther logs
    $cleanDirs = @(
        (Join-Path $winDir 'SoftwareDistribution\Download'),
        (Join-Path $winDir 'Temp'),
        (Join-Path $winDir 'System32\Sysprep\Panther')
    )
    foreach ($dir in $cleanDirs) {
        if (Test-Path -LiteralPath $dir) {
            $items = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)
            foreach ($it in $items) {
                if (Test-AmIsProtectedCleanupPath -Path $it.FullName -ProtectedPaths $ProtectedPaths) { continue }
                try { Remove-Item -LiteralPath $it.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
            }
        }
    }

    # 4. Guarded %TEMP% cleanup (canonical path boundary check so we never self-delete if launched from %TEMP% or delete active logs)
    if (-not [string]::IsNullOrWhiteSpace($env:TEMP) -and (Test-Path -LiteralPath $env:TEMP)) {
        try {
            $tempFull   = [System.IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
            $scriptFull = if (-not [string]::IsNullOrWhiteSpace($ScriptDir)) { [System.IO.Path]::GetFullPath($ScriptDir).TrimEnd('\') } else { '' }
            $isInsideTemp = (-not [string]::IsNullOrWhiteSpace($scriptFull)) -and (
                $scriptFull.Equals($tempFull, [System.StringComparison]::OrdinalIgnoreCase) -or
                $scriptFull.StartsWith(($tempFull + '\'), [System.StringComparison]::OrdinalIgnoreCase)
            )
            if (-not $isInsideTemp) {
                $tItems = @(Get-ChildItem -LiteralPath $tempFull -Force -ErrorAction SilentlyContinue)
                foreach ($ti in $tItems) {
                    if ($ti.Name -match '^tk_(paused|replay)_' -or $ti.Name -ieq 'Windows-AuditSysprep-Logs') { continue }
                    if (Test-AmIsProtectedCleanupPath -Path $ti.FullName -ProtectedPaths $ProtectedPaths) { continue }
                    try { Remove-Item -LiteralPath $ti.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
                }
            }
        } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmPreGeneralizeCleanup: ' + $_.Exception.Message) } }
    }
}
# <<< COMPONENT components/Decode-SysprepErrors.ps1

# >>> COMPONENT components/AuditMode-SysprepReseal.ps1
# ============================================================================
# Component : AuditMode-SysprepReseal
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: every other component embedded in Run-Sysprep.cmd
# Purpose   : Entry point of the Sysprep reseal tool. Six read-only checks, then
#             a mode choice. Mode [1] (/oobe /shutdown) needs the typed word
#             SYSPREP, Mode [2] (/generalize /oobe /shutdown) needs GENERALIZE.
#             Sets $global:TOOLKIT_EXIT_CODE: 0 done or cancelled, 1 error,
#             2 blocked, 8 sysprep.exe missing, 9 setuperr.log errors with exit 0,
#             10 sysprep.exe returned a non-zero exit code.
#             3.4.0: sysprep.exe is found before anything changes; the Store lock
#             is put back when Sysprep did not seal the PC (non-zero exit, Ctrl+C,
#             error, ImageState still Audit Mode); answer files that Setup would
#             reuse are reported.
# ============================================================================
Set-StrictMode -Version 2.0

function Invoke-AmSysprepReseal {
    $ScriptDir = [string]$env:SCRIPT_DIR
    if ([string]::IsNullOrWhiteSpace($ScriptDir)) { $ScriptDir = (Get-Location).Path }
    if ($ScriptDir.Length -gt 3) { $ScriptDir = $ScriptDir.TrimEnd('\') }
    $exitCode      = 1
    $skipExitPause = $false
    $lockRemoved   = $false
    $sealed        = $false
    try {
        [void](Enter-ToolkitSessionGuards -AllowScroll ($env:TOOLKIT_ALLOW_SCROLL -eq '1') -NonInteractive ($env:TOOLKIT_NONINTERACTIVE -eq '1'))
        $env:LOG_FILE = Initialize-ToolkitLog -PreferredDir $ScriptDir -Prefix 'RunSysprep'
        Start-ToolkitActivity -Name 'Sysprep reseal' -TotalSteps 6
        $null = Test-ToolkitFreeMemory -MinimumMB 1024 -RecommendedMB 2048 -Purpose 'Sysprep'

        Write-ToolkitLog '============================================================================' 'Cyan'
        Write-ToolkitLog ('  Windows 10 and 11 Sysprep and Autopilot pre-provisioning reseal (v' + $env:TOOL_VERSION + ')') 'Cyan'
        Write-ToolkitLog '  (checks follow the Microsoft Learn Sysprep, Autopilot and Intune documentation)' 'DarkCyan'
        Write-ToolkitLog '============================================================================' 'Cyan'

        # Dependency check before anything else (shared Toolkit-DependencyCheck): stops with
        # exit code 1 and an Action line when this PC cannot run the tool.
        $dep = Test-ToolkitDependencies -ToolName 'Run-Sysprep' -MinimumBuild 10240 -Admin 'Required' -AllowServerCore $false `
            -Commands @('Get-CimInstance') `
            -OptionalCommands @('Get-AppxPackage', 'Get-AppxProvisionedPackage', 'Get-BitLockerVolume', 'Get-NetAdapter', 'Get-Tpm') `
            -Programs @('Sysprep\sysprep.exe')
        Write-ToolkitDependencyReport -Result $dep
        if (-not $dep.Ok) {
            Write-ToolkitLog '[ERROR] Run-Sysprep cannot run on this PC. Follow the Action lines above. Nothing was changed.' 'Red'
            $exitCode = 1
            return
        }

        $hardBlockers = 0

        # Check 1/6: Audit Mode + OS Eligibility + Workgroup + Zero Entra ID / Intune MDM
        Set-ToolkitActivityStep -Step 1 -Label 'Checking Audit Mode, OS eligibility, Domain, Entra ID & Intune MDM'
        $osState = Get-AmOsAndAuditState
        $enr     = Get-AmEntraAndMdmEnrollmentState
        Write-ToolkitLog ('[INFO] OS         : ' + $osState.Caption + ' (' + $osState.OsFamily + ' ' + $osState.DisplayVersion + ', Build ' + $osState.BuildNumber + ', Edition=' + $osState.EditionID + ', ' + $osState.Architecture + ')') 'White'
        Write-ToolkitLog ('[INFO] ImageState : ' + $osState.ImageState + ' | AuditBoot=' + $osState.AuditBoot + ' | GeneralizationState=' + $osState.GeneralizationState + ' | CleanupState=' + $osState.CleanupState) 'White'
        Write-ToolkitLog ('[INFO] PowerShell : ' + $PSVersionTable.PSVersion.ToString() + ' (' + $PSVersionTable.PSEdition + ')') 'DarkCyan'
        if (-not [string]::IsNullOrWhiteSpace($env:LOG_FILE)) {
            Write-ToolkitLog ('[INFO] Log File   : ' + $env:LOG_FILE) 'DarkCyan'
        }

        if ($osState.BuildNumber -lt 10240) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Unsupported Windows build (' + $osState.BuildNumber + '). Windows 10 (1507 / Build 10240) or Windows 11 (21H2-26H2+) is required.') 'Red'
        }
        if ($osState.IsLocalSystem) {
            $hardBlockers++
            Write-ToolkitLog '[BLOCKER] Running under NT AUTHORITY\SYSTEM. Log into the interactive Audit Mode Administrator desktop.' 'Red'
        }
        if (-not (Test-AmIsInAuditMode -OsState $osState)) {
            $hardBlockers++
            Write-ToolkitLog '[BLOCKER] PC is NOT in Windows Audit Mode. Running Sysprep on a live PC is blocked for safety.' 'Red'
        } else {
            Write-ToolkitLog '[PASS] Windows Audit Mode confirmed.' 'Green'
        }
        if ($osState.CleanupState -ge 0 -and $osState.CleanupState -ne 2) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Incomplete prior Sysprep detected (CleanupState=' + $osState.CleanupState + ', expected 2). Rebuild from a clean ISO.') 'Red'
        }
        if ($osState.IsUpgradedOs -and $osState.BuildNumber -lt 14393) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] In-place upgraded OS detected on Build ' + $osState.BuildNumber + '. Sysprep is unsupported before Windows 10 1607 (14393).') 'Red'
        } elseif ($osState.IsUpgradedOs) {
            Write-ToolkitLog '[WARN] In-place upgraded OS detected (HKLM\SYSTEM\Setup\Upgrade). Clean ISO is recommended by Microsoft Learn.' 'Yellow'
        }
        if ($osState.PartOfDomain -or $enr.DomainJoined) {
            $hardBlockers++
            Write-ToolkitLog '[BLOCKER] Machine is Active Directory domain-joined. Unjoin domain before Sysprep.' 'Red'
        }
        if ($enr.AzureAdJoined -or $enr.MdmEnrolled) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Machine is Entra ID joined (' + $enr.AzureAdJoined + ') or Intune/MDM enrolled (' + ($enr.MdmProviders -join ', ') + ').') 'Red'
            Write-ToolkitLog '          Per Microsoft Learn, Sysprep does NOT strip MDM/Entra IDs and breaks Autopilot.' 'Red'
        }
        if (-not $osState.PartOfDomain -and -not $enr.DomainJoined -and -not $enr.AzureAdJoined -and -not $enr.MdmEnrolled) {
            Write-ToolkitLog '[PASS] Clean Workgroup state (zero AD, Entra ID, or Intune MDM enrollment).' 'Green'
        }

        # Check 2/6: Pending Reboots, Active Servicing Locks & System Drive Disk Space
        Set-ToolkitActivityStep -Step 2 -Label 'Checking pending reboots, active servicing locks & disk space'
        $servState = Get-AmPendingRebootAndServicingState
        if ($servState.FreeSpaceGb -ge 0 -and $servState.FreeSpaceGb -lt 5.0) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Low disk space on ' + $servState.SystemDrive + ' (' + $servState.FreeSpaceGb + ' GB free; minimum 5.0 GB required).') 'Red'
        } else {
            Write-ToolkitLog ('[PASS] System drive ' + $servState.SystemDrive + ' free space: ' + $servState.FreeSpaceGb + ' GB.') 'Green'
        }
        if ($servState.RebootPending) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Pending restart detected: ' + ($servState.PendingReasons -join '; ') + '.') 'Red'
            Write-ToolkitLog '          Reboot once in Audit Mode to finish installing updates/drivers, then re-run Run-Sysprep.cmd.' 'Yellow'
        } elseif (@($servState.ActiveLocks).Count -gt 0) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] Active servicing process running: ' + ($servState.ActiveLocks -join ', ') + '. Wait for completion.') 'Red'
        } else {
            Write-ToolkitLog '[PASS] No pending restart (Component-Based Servicing, Windows Update, pending.xml, computer rename) and no DISM or TiWorker process running.' 'Green'
        }
        if ($servState.HasPendingFileRename) {
            Write-ToolkitLog '[WARN] Non-empty PendingFileRenameOperations detected. Consider rebooting once in Audit Mode so staged files commit.' 'Yellow'
        }

        # Check 3/6: 3-Tier Locale-Independent BitLocker / Device Encryption Gate
        Set-ToolkitActivityStep -Step 3 -Label 'Checking BitLocker decryption status on fixed volumes'
        $blState = Get-AmFixedVolumeBitLockerState
        if (-not $blState.AllDecrypted) {
            $hardBlockers++
            Write-ToolkitLog ('[BLOCKER] BitLocker / Device Encryption is active (' + ($blState.EncryptedVolumes -join '; ') + '; causes Sysprep 0x80310039). Run: manage-bde -off ' + (Get-AmSystemDriveRoot)) 'Red'
        } else {
            Write-ToolkitLog ('[PASS] All fixed volumes decrypted (' + $blState.TierUsed + ').') 'Green'
        }

        # Check 4/6: Autopilot Pre-Provisioning, Intune Cleanliness, UEFI/TPM, Third-Party AV & AC Power
        Set-ToolkitActivityStep -Step 4 -Label 'Auditing Autopilot Pre-Provisioning & Intune cleanliness'
        $ap = Get-AmAutopilotPreProvisionReadiness -EditionID $osState.EditionID
        if ($ap.EditionSupported) {
            Write-ToolkitLog ('[PASS] Edition (' + $osState.EditionID + ') is supported for Autopilot Pre-provisioning & Intune.') 'Green'
        } else {
            Write-ToolkitLog ('[WARN] Edition (' + $osState.EditionID + ') is NOT supported for Autopilot Pre-provisioning (Pro/Enterprise/Education required).') 'Yellow'
        }
        if ($ap.TpmPresent -and $ap.TpmReady -and $ap.Tpm20) {
            Write-ToolkitLog ('[PASS] TPM 2.0 ready for Autopilot attestation (Spec=' + $ap.TpmSpecVersion + ').') 'Green'
        } else {
            Write-ToolkitLog ('[WARN] TPM check: Present=' + $ap.TpmPresent + ', Ready=' + $ap.TpmReady + ', Spec=' + $ap.TpmSpecVersion + ' (TPM 2.0 required for Autopilot Pre-provisioning).') 'Yellow'
        }
        if ($ap.FirmwareType -eq 'UEFI' -and $ap.SecureBootEnabled -and $ap.Has2023Cert) {
            Write-ToolkitLog ('[PASS] UEFI Secure Boot enabled with Windows UEFI CA 2023 (Status=' + $ap.Uefi2023Status + ').') 'Green'
        } else {
            Write-ToolkitLog ('[WARN] Firmware/Secure Boot: Type=' + $ap.FirmwareType + ', SecureBoot=' + $ap.SecureBootEnabled + ', CA2023=' + $ap.Has2023Cert + ', Status=' + $ap.Uefi2023Status) 'Yellow'
        }
        if (@($ap.ExtraLocalUsers).Count -gt 0 -or @($ap.StrayProfiles).Count -gt 0) {
            if (@($ap.ExtraLocalUsers).Count -gt 0) {
                Write-ToolkitLog ('[WARN] Extra local user account(s) detected: ' + ($ap.ExtraLocalUsers -join ', ') + ' (remove before sealing for cleanest OOBE).') 'Yellow'
            }
            if (@($ap.StrayProfiles).Count -gt 0) {
                Write-ToolkitLog ('[WARN] Extra profile folder(s) under Users: ' + ($ap.StrayProfiles -join ', ')) 'Yellow'
            }
        } else {
            Write-ToolkitLog '[PASS] Zero extra local user accounts or stray user profile folders.' 'Green'
        }
        if (@($ap.PolicyWarnings).Count -gt 0) {
            foreach ($pw in $ap.PolicyWarnings) { Write-ToolkitLog ('[WARN] Policy tattoo: ' + $pw) 'Yellow' }
        } else {
            Write-ToolkitLog '[PASS] Zero conflicting WSUS/WindowsUpdate/Telemetry policy tattoos detected.' 'Green'
        }
        if (@($ap.ThirdPartyAv).Count -gt 0) {
            Write-ToolkitLog ('[WARN] Third-party antivirus or endpoint security detected: ' + ($ap.ThirdPartyAv -join ', ') + ' (blocked for Mode [2] /generalize to prevent cloned agent UUIDs).') 'Yellow'
        } else {
            Write-ToolkitLog '[PASS] Zero third-party antivirus or endpoint security agents detected.' 'Green'
        }
        Write-ToolkitLog ('[INFO] WinRE Enabled: ' + $ap.WinReEnabled + ' | Offline Autopilot JSON Present: ' + $ap.HasAutopilotJson) 'DarkCyan'

        # Check 5/6: Build-Aware Store Appx Provisioning Parity (Blocker ONLY for Mode [2] /generalize; safe for Mode [1] /oobe)
        Set-ToolkitActivityStep -Step 5 -Label 'Checking Store Appx provisioning parity'
        $appxState  = Get-AmAppxProvisioningState -BuildNumber $osState.BuildNumber
        $mismatches = @($appxState.Mismatches)
        if (-not $appxState.QuerySucceeded) {
            Write-ToolkitLog ('[WARN] Unable to verify Store Appx provisioning parity (' + $appxState.ErrorMessage + ').') 'Yellow'
            Write-ToolkitLog '       Mode [1] (/oobe /shutdown) is SAFE; Mode [2] (/generalize) is blocked until parity can be verified.' 'Yellow'
        } elseif ($mismatches.Count -gt 0) {
            Write-ToolkitLog ('[WARN] Found ' + $mismatches.Count + ' Store Appx mismatch(es):') 'Yellow'
            foreach ($m in ($mismatches | Select-Object -First 15)) { Write-ToolkitLog ('       - ' + $m) 'Yellow' }
            Write-ToolkitLog '       Mode [1] (/oobe /shutdown) is SAFE; Mode [2] (/generalize) is blocked until resolved.' 'Yellow'
        } else {
            Write-ToolkitLog '[PASS] Appx provisioning parity verified (both /oobe and /generalize are clean).' 'Green'
        }

        # Check 5b: AC Power check before Sysprep
        $bats = @(Get-CimInstance -ClassName 'Win32_Battery' -ErrorAction SilentlyContinue)
        $batStates = @($bats | ForEach-Object { Get-ToolkitSafeProperty -InputObject $_ -PropertyName 'BatteryStatus' -DefaultValue $null } | Where-Object { $null -ne $_ })
        $hasAc    = @($batStates | Where-Object { $_ -in @(2, 6, 7, 8, 9) }).Count -gt 0
        $hasDisch = @($batStates | Where-Object { $_ -in @(1, 4, 5) }).Count -gt 0
        if ($batStates.Count -gt 0 -and $hasDisch -and -not $hasAc) {
            Write-ToolkitLog '[WARN] Device is running on BATTERY power. Connect AC power before running Sysprep!' 'Yellow'
        }

        # Check 6/6: Network Status
        Set-ToolkitActivityStep -Step 6 -Label 'Checking network state'
        $netState = Test-AmOfflineNetworkState
        if (-not $netState.IsOffline) {
            Write-ToolkitLog ('[INFO] Network is currently ONLINE (' + ($netState.ActiveAdapters -join ', ') + '; disconnecting before Sysprep is optional for Mode [1] /oobe, strongly recommended for Mode [2] /generalize).') 'DarkCyan'
        } else {
            Write-ToolkitLog ('[PASS] Network is offline (' + $netState.TierUsed + ').') 'Green'
        }

        # Answer files that Windows Setup would use again after Sysprep (read-only, warning only)
        $answer = Get-AmSysprepAnswerFileState
        if (@($answer.Files).Count -gt 0) {
            Write-ToolkitLog ('[WARN] Answer file(s) Windows Setup can use again after Sysprep: ' + (@($answer.Files) -join ', ')) 'Yellow'
            Write-ToolkitLog '       Microsoft Learn: a cached answer file in %WINDIR%\Panther is used and should be deleted before delivery.' 'Yellow'
            foreach ($af in @($answer.ResealToAudit)) {
                Write-ToolkitLog ('[WARN] ' + $af + ' contains <Reseal><Mode>Audit</Mode>: the PC can start in Audit Mode again instead of OOBE.') 'Yellow'
            }
        } else {
            Write-ToolkitLog '[PASS] No leftover answer file (Unattend.xml) in Panther, Sysprep or the system drive root.' 'Green'
        }

        $sysprepExe = Join-Path $env:SystemRoot 'System32\Sysprep\sysprep.exe'

        if ($hardBlockers -gt 0) {
            Set-ToolkitTaskbarProgress -State 2 -Percent 100
            Write-ToolkitLog '' 'White'
            Write-ToolkitLog ('[ABORTED] ' + $hardBlockers + ' hard blocker(s) detected. Resolve them before running Sysprep.') 'Red'
            Write-AmStoreLockReminder
            $exitCode = 2
        } elseif ($env:TOOLKIT_NONINTERACTIVE -eq '1') {
            Write-ToolkitLog '[INFO] Non-interactive mode: all hard pre-flight checks passed; skipping interactive sysprep.exe launch.' 'Cyan'
            Write-AmStoreLockReminder
            Set-ToolkitTaskbarProgress -State 1 -Percent 100
            $exitCode = 0
        } else {
            Write-Host ''
            Write-Host 'Select the Sysprep reseal mode:' -ForegroundColor Cyan
            Write-Host '  [1] Reseal to OOBE ONLY  (/oobe /shutdown)            [RECOMMENDED for this PC -> Autopilot Pre-Provisioning]' -ForegroundColor Green
            Write-Host '      Keeps installed updates & drivers intact, avoids 0x80073cf2, boots straight to OOBE (press Win x5 to pre-provision).' -ForegroundColor Gray
            Write-Host '  [2] Generalize + OOBE    (/generalize /oobe /shutdown) [ONLY for golden image capture to OTHER hardware]' -ForegroundColor Yellow
            Write-Host '      Strips SID & PnP device instances; requires zero Store Appx mismatches and zero third-party antivirus or endpoint security.' -ForegroundColor Gray
            Write-Host '  [C] Cancel (make no changes)' -ForegroundColor White
            Write-Host ''
            Set-ToolkitActivityWaiting -Waiting $true
            try { $rawSel = Read-Host 'Enter choice [1 / 2 / C]' } finally { Set-ToolkitActivityWaiting -Waiting $false }
            $modeSel = if ($null -eq $rawSel) { 'C' } else { ([string]$rawSel).Trim() }

            $sysprepArgs   = ''
            $modeLabel     = ''
            $isGeneralize  = $false

            if ($modeSel -eq '1') {
                # Mode [1] shuts the PC down into OOBE: require a typed word, not a single key.
                Write-Host ''
                Write-ToolkitLog '[CONFIRM] Mode [1] removes the temporary Store policy lock, runs sysprep.exe /oobe /shutdown' 'Yellow'
                Write-ToolkitLog '          and shuts this PC down. It starts at the OOBE screen next time.' 'Yellow'
                # Read-ToolkitTypedConfirmation sets the "waiting for input" state itself (Toolkit-Confirm 1.0.1)
                $ok1 = Read-ToolkitTypedConfirmation -Word 'SYSPREP' -Prompt 'Type SYSPREP and press ENTER to reseal (anything else cancels)'
                if ($ok1) {
                    $sysprepArgs = '/oobe /shutdown'
                    $modeLabel   = 'Reseal to OOBE ONLY (/oobe /shutdown)'
                } else {
                    Write-ToolkitLog '[INFO] Mode [1] cancelled at confirmation. No changes were made.' 'Yellow'
                    Write-AmStoreLockReminder
                    $exitCode = 0
                }
            } elseif ($modeSel -eq '2') {
                $genBlocks = 0
                if (-not $appxState.QuerySucceeded) {
                    $genBlocks++
                    Write-ToolkitLog ('[BLOCKED] Mode [2] (/generalize) blocked because Store Appx parity could not be verified (' + $appxState.ErrorMessage + ').') 'Red'
                }
                if ($mismatches.Count -gt 0) {
                    $genBlocks++
                    Write-ToolkitLog '[BLOCKED] Mode [2] (/generalize) blocked because Store Appx mismatches will cause 0x80073cf2.' 'Red'
                    Write-ToolkitLog '          Use Mode [1] (/oobe /shutdown) for single-PC Autopilot prep, or remove mismatched Appx packages first.' 'Yellow'
                }
                if (@($ap.ThirdPartyAv).Count -gt 0) {
                    $genBlocks++
                    Write-ToolkitLog ('[BLOCKED] Mode [2] (/generalize) blocked because third-party antivirus or endpoint security (' + ($ap.ThirdPartyAv -join ', ') + ') risks cloned agent UUIDs.') 'Red'
                }
                if ($osState.GeneralizationState -ge 0 -and $osState.GeneralizationState -ne 7) {
                    $genBlocks++
                    Write-ToolkitLog ('[BLOCKED] Mode [2] (/generalize) blocked because GeneralizationState=' + $osState.GeneralizationState + ' (expected 7, the value on a clean image that has not been generalized).') 'Red'
                }
                if ($genBlocks -gt 0) {
                    Set-ToolkitTaskbarProgress -State 2 -Percent 100
                    Write-AmStoreLockReminder
                    $exitCode = 2
                } else {
                    # /generalize cannot be undone: require a typed confirmation, not a single keypress
                    Write-Host ''
                    Write-ToolkitLog '[CONFIRM] Mode [2] removes the machine SID and all device instances, clears the update cache,' 'Yellow'
                    Write-ToolkitLog '          %TEMP%, %WINDIR%\Temp and old Panther logs, then generalizes and shuts down. This cannot be undone.' 'Yellow'
                    $ok2 = Read-ToolkitTypedConfirmation -Word 'GENERALIZE' -Prompt 'Type GENERALIZE and press ENTER to continue (anything else cancels)'
                    if ($ok2) {
                        $sysprepArgs  = '/generalize /oobe /shutdown'
                        $modeLabel    = 'Generalize + OOBE (/generalize /oobe /shutdown)'
                        $isGeneralize = $true
                    } else {
                        Write-ToolkitLog '[INFO] Mode [2] cancelled at confirmation. No changes were made.' 'Yellow'
                        Write-AmStoreLockReminder
                        $exitCode = 0
                    }
                }
            } else {
                Write-ToolkitLog '[INFO] Sysprep launch cancelled by operator.' 'Yellow'
                Write-AmStoreLockReminder
                $exitCode = 0
            }

            if (-not [string]::IsNullOrEmpty($sysprepArgs) -and -not (Test-Path -LiteralPath $sysprepExe)) {
                # Checked before anything changes: no lock removal and no cleanup without sysprep.exe
                Set-ToolkitTaskbarProgress -State 2 -Percent 100
                Write-ToolkitLog ('[ERROR] sysprep.exe not found at: ' + $sysprepExe + '. Nothing was changed.') 'Red'
                Write-AmStoreLockReminder
                $sysprepArgs = ''
                $exitCode = 8
            }

            if (-not [string]::IsNullOrEmpty($sysprepArgs)) {
                # Step A: Cleanly remove temporary Store AutoDownload=2 lock & verify zero policy tattoo for Intune
                $lockRemoved = $true
                if (Remove-AmStoreAutoDownloadLock) {
                    Write-ToolkitLog '[PASS] Removed temporary Store AutoDownload policy lock (verified clean for Intune/Autopilot).' 'Green'
                } else {
                    Write-ToolkitLog '[WARN] Could not verify removal of HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload.' 'Yellow'
                }

                # Step B: Close Audit Mode Sysprep GUI if running (Microsoft Learn requirement before CLI sysprep.exe)
                $guiProcs = @(Get-Process -Name 'sysprep' -ErrorAction SilentlyContinue)
                if ($guiProcs.Count -gt 0) {
                    Write-ToolkitLog '[INFO] Closing open Sysprep GUI window before invoking CLI sysprep.exe...' 'Cyan'
                    foreach ($gp in $guiProcs) {
                        try { $gp.CloseMainWindow() | Out-Null } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmSysprepReseal: ' + $_.Exception.Message) } }
                    }
                    Start-Sleep -Seconds 2
                    $guiProcs2 = @(Get-Process -Name 'sysprep' -ErrorAction SilentlyContinue)
                    if ($guiProcs2.Count -gt 0) {
                        $guiProcs2 | Stop-Process -Force -ErrorAction SilentlyContinue
                        Start-Sleep -Seconds 1
                    }
                }

                # Step C: Clean PS 7 proxy temp (and full update/Panther/temp cache purge for Mode [2] /generalize)
                Clear-AmPs7AppxProxyTemp
                if ($isGeneralize) {
                    Write-ToolkitLog '[INFO] Running pre-generalize cleanup (update cache, temp, old Panther logs)...' 'Cyan'
                    Invoke-AmPreGeneralizeCleanup -ScriptDir $ScriptDir -ProtectedPaths @($env:LOG_FILE, $script:ToolkitTranscriptPath, $env:TOOLKIT_REPLAY_FILE, $env:TOOLKIT_PAUSED_FLAG)
                }

                # Step D: Launch sysprep.exe synchronously and validate BOTH exit code AND Panther setuperr.log
                if (-not (Test-Path -LiteralPath $sysprepExe)) {
                    Set-ToolkitTaskbarProgress -State 2 -Percent 100
                    Write-ToolkitLog ('[ERROR] sysprep.exe not found at: ' + $sysprepExe) 'Red'
                    $exitCode = 8
                } else {
                    $launchTime = Get-Date
                    Write-ToolkitLog ('[RUN] Launching ' + $modeLabel + ': ' + $sysprepExe + ' ' + $sysprepArgs) 'Cyan'
                    $p = Start-Process -FilePath $sysprepExe -ArgumentList $sysprepArgs -PassThru -Wait
                    $newErrLogged = Test-AmNewSysprepErrorLog -SinceTime $launchTime
                    # Sysprep /oobe sets ImageState to IMAGE_STATE_*_RESEAL_TO_OOBE (Microsoft Learn,
                    # "Windows Setup States"). Anything else means the PC was not sealed.
                    $imgAfter = [string](Get-ToolkitRegValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State' -Name 'ImageState' -DefaultValue '')
                    # An unreadable ImageState is not taken as "not sealed": putting the lock back on a
                    # sealed PC would leave Store updates off on the delivered PC.
                    $stateSaysNotSealed = (-not [string]::IsNullOrWhiteSpace($imgAfter)) -and (-not (Test-AmSysprepSealedImageState -ImageState $imgAfter))
                    $sealed = ($p.ExitCode -eq 0) -and (-not $stateSaysNotSealed)
                    Write-ToolkitLog ('[INFO] ImageState after sysprep.exe: ' + $(if ([string]::IsNullOrWhiteSpace($imgAfter)) { 'not readable' } else { $imgAfter })) 'DarkCyan'

                    if ($p.ExitCode -ne 0) {
                        Set-ToolkitTaskbarProgress -State 2 -Percent 100
                        Write-ToolkitLog ('[ERROR] sysprep.exe exited with code ' + $p.ExitCode + ' (this tool returns exit code 10).') 'Red'
                        Write-ToolkitLog ('[DIAG]  ' + (Get-AmSysprepErrorDiagnosis)) 'Yellow'
                        $exitCode = 10
                    } elseif ($newErrLogged) {
                        Set-ToolkitTaskbarProgress -State 2 -Percent 100
                        Write-ToolkitLog '[ERROR] sysprep.exe returned exit code 0 but wrote fatal error(s) to Panther\setuperr.log.' 'Red'
                        Write-ToolkitLog ('[DIAG]  ' + (Get-AmSysprepErrorDiagnosis)) 'Yellow'
                        if ($sealed) {
                            # ImageState says the PC is sealed and sysprep.exe is shutting it down: do not hold the window open.
                            Write-ToolkitLog '[INFO] ImageState shows the PC was sealed for OOBE anyway; it is shutting down. Check the log above at the next start.' 'Yellow'
                            $skipExitPause = $true
                        }
                        $exitCode = 9
                    } elseif ($stateSaysNotSealed) {
                        Set-ToolkitTaskbarProgress -State 2 -Percent 100
                        Write-ToolkitLog ('[ERROR] sysprep.exe returned exit code 0, but ImageState is still ' + $imgAfter + ', so the PC was not sealed.') 'Red'
                        Write-ToolkitLog ('[DIAG]  ' + (Get-AmSysprepErrorDiagnosis)) 'Yellow'
                        $exitCode = 9
                    } else {
                        Set-ToolkitTaskbarProgress -State 1 -Percent 100
                        Write-ToolkitLog '[PASS] Sysprep completed cleanly. PC is shutting down into OOBE (press Win x5 at OOBE to Autopilot pre-provision).' 'Green'
                        $exitCode      = 0
                        $skipExitPause = $true
                    }
                }
            }
        }
    } catch {
        Set-ToolkitTaskbarProgress -State 2 -Percent 100
        $errMsg = '[ERROR] Unhandled Sysprep launcher error: ' + $_.Exception.Message
        if (Get-Command -Name 'Write-ToolkitLog' -ErrorAction SilentlyContinue) {
            Write-ToolkitLog $errMsg 'Red'
        } else {
            Write-Host $errMsg -ForegroundColor Red
        }
        $exitCode = 1
    } finally {
        # The Store lock was removed for Sysprep, but the PC was not sealed (non-zero exit,
        # errors, Ctrl+C or an error before sysprep.exe ran): put the lock back, so the PC
        # does not start updating Store apps while it is still in Audit Mode.
        if ($lockRemoved -and -not $sealed) {
            try {
                if (Set-AmStoreAutoDownloadLock) {
                    Write-ToolkitLog '[INFO] Sysprep did not seal this PC, so the temporary Store AutoDownload=2 lock was put back.' 'Yellow'
                } else {
                    Write-ToolkitLog '[WARN] Sysprep did not seal this PC and the Store AutoDownload=2 lock could not be put back. Run the Start script again.' 'Yellow'
                }
            } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmSysprepReseal: ' + $_.Exception.Message) } }
        }
        $global:TOOLKIT_EXIT_CODE = $exitCode
        $activityResult = if ($exitCode -eq 0) { 'Completed' } else { 'Failed' }
        Clear-AmPs7AppxProxyTemp
        Stop-ToolkitLog -ExitCode $exitCode
        if ($skipExitPause) {
            # Sysprep is shutting the PC down: restore the console without a replay and release it
            # immediately so Windows shuts down cleanly without "This app is preventing shutdown".
            Stop-ToolkitActivity -Result Silent
            Exit-ToolkitSessionGuards -NoReplay
            if (-not [string]::IsNullOrEmpty($env:TOOLKIT_PAUSED_FLAG)) { try { [System.IO.File]::WriteAllText($env:TOOLKIT_PAUSED_FLAG, '1') } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Invoke-AmSysprepReseal: ' + $_.Exception.Message) } } }
        } else {
            # Leave the No-Scroll buffer and replay the session output BEFORE the close prompt,
            # so the operator can scroll back and copy text while the window waits.
            Stop-ToolkitActivity -Result $activityResult
            Exit-ToolkitSessionGuards
            if ($env:TOOLKIT_NONINTERACTIVE -ne '1') {
                Wait-ToolkitExitKey -PausedFlagPath $env:TOOLKIT_PAUSED_FLAG
            }
        }
    }
}
# <<< COMPONENT components/AuditMode-SysprepReseal.ps1

Invoke-AmSysprepReseal
