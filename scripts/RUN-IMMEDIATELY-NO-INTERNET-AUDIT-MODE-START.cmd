@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: ============================================================================
:: Windows 10/11 Audit Mode Start Check (offline, before Sysprep)
:: File    : RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd
:: Version : 3.1.0
:: Runtime : PowerShell 7.x auto-detect, Windows PowerShell 5.1 fallback (/ForcePS5)
:: Help    : RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd /?
:: ============================================================================
:: ---- TOOL CONFIG (read by the shared launcher block below) ---------------
set "TOOL_NAME=Windows 10/11 Audit Mode Start Check"
set "TOOL_VERSION=3.1.0"
set "TOOL_TITLE=Windows 10/11 Audit Mode Start Check"
set "TOOL_ADMIN_REASON=Administrator privileges are required to inspect Audit Mode state, verify BitLocker"
set "TOOL_ADMIN_REASON2=decryption, check Appx parity, and lock Store AutoDownload."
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
if not "%TOOLKIT_FORCE_PS5%"=="1" if exist "%PF64%\PowerShell\7\pwsh.exe" set "TOOLKIT_PS_ENGINE=PowerShell7"
if "%TOOLKIT_PS_ENGINE%"=="PowerShell7" set "PS_EXE=%PF64%\PowerShell\7\pwsh.exe"
set "TK_FWD="
if "%TOOLKIT_FORCE_PS5%"=="1" set "TK_FWD=%TK_FWD% /ForcePS5"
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

:: 1. ADMINISTRATOR CHECK (fltmc, then High / System integrity SID)
set "IS_ADMIN=0"
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK
"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-16-12288" /C:"S-1-16-16384" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto TK_ADMIN_OK

echo [WARNING] This script was NOT launched as Administrator.
if defined TOOL_ADMIN_REASON echo           %TOOL_ADMIN_REASON%
if defined TOOL_ADMIN_REASON2 echo           %TOOL_ADMIN_REASON2%
echo.
if "%TOOLKIT_NONINTERACTIVE%"=="1" (
    echo [ABORTED] Non-interactive session lacks Administrator privileges.
    exit /b 1
)
if /I "%TOOL_UAC_DEFAULT%"=="N" (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D N /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to No in 60s): "
) else (
    "%SYS_DIR%\choice.exe" /C YN /T 60 /D Y /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to Yes in 60s): "
)
if not "%ERRORLEVEL%"=="1" (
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
  "$cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe';" ^
  "try { Start-Process -FilePath $cmdExe -ArgumentList ('/d /c ' + $q + $inner + $q) -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if not "%ERRORLEVEL%"=="0" (
    echo [ERROR] UAC elevation was cancelled, unavailable, or failed.
    pause
    exit /b 1
)
exit /b 0

:TK_ADMIN_OK
:: 2. WINDOWS TERMINAL HANDOFF (keeps elevation; /NoWT or /NonInteractive skip it)
if defined WT_SESSION goto TK_WT_DONE
if "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto TK_WT_DONE
if "%TOOLKIT_NONINTERACTIVE%"=="1" goto TK_WT_DONE
set "TK_WT_EXE="
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined TK_WT_EXE if exist "%PF64%\Windows Terminal\wt.exe" set "TK_WT_EXE=%PF64%\Windows Terminal\wt.exe"
if not defined TK_WT_EXE if exist "%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe" set "TK_WT_EXE=%LOCALAPPDATA%\Programs\Windows Terminal\wt.exe"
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
:: 3. TOOL ADAPTER (maps TOOLKIT_* to the payload's own names), then the payload
call :TOOL_ADAPTER
if not exist "%PS_EXE%" set "PS_EXE=%PS5_EXE%"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "$global:TOOLKIT_EXIT_CODE = $null; try { if (-not [string]::IsNullOrWhiteSpace($env:TOOL_TITLE)) { $Host.UI.RawUI.WindowTitle = $env:TOOL_TITLE } } catch {}; $p = $env:SCRIPT_PATH;" ^
  "$lines = [System.IO.File]::ReadAllLines($p, [System.Text.Encoding]::ASCII); $m = '#' + '===PS1_START==='; $idx = [Array]::IndexOf($lines, $m);" ^
  "if ($idx -lt 0) { [Console]::Error.WriteLine('[ERROR] Embedded payload marker not found.'); exit 1 }; $code = ($lines[($idx + 1)..($lines.Length - 1)] -join [Environment]::NewLine);" ^
  "try { & ([ScriptBlock]::Create($code)) } catch { Write-Host ('[ERROR] ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }; if ($null -ne $global:TOOLKIT_EXIT_CODE) { exit [int]$global:TOOLKIT_EXIT_CODE };" ^
  "exit [int]$env:TOOL_DEFAULT_EXIT"
set "PS_EXIT=%ERRORLEVEL%"

:: 4. SAFETY NET: PowerShell ended while the no-scroll screen was still active
:: (crash or forced exit). Leave the alternate buffer, then replay the output
:: into the normal buffer so it can be scrolled and copied.
if not exist "%TOOLKIT_REPLAY_FILE%" goto TK_REPLAY_DONE
"%PS5_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "try { [Console]::Write([string][char]27 + '[?1049l') } catch {}"
echo.
echo [INFO] The run ended before the screen was restored. Its output is repeated
echo        below so you can scroll back and copy it.
echo ----------------------------------------------------------------------------
type "%TOOLKIT_REPLAY_FILE%"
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
:: Map the shared TOOLKIT_* variables to the names this payload reads.
set "FORCE_PS5=%TOOLKIT_FORCE_PS5%"
goto :eof

#===PS1_START===

if ($PSVersionTable.PSVersion.Major -lt 5) { Write-Host '[ERROR] PowerShell 5.1 or later is required.' -ForegroundColor Red; $global:TOOLKIT_EXIT_CODE = 1; return }
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$VerbosePreference = 'SilentlyContinue'
$global:ProgressPreference = 'SilentlyContinue'

$ScriptPath = if (-not [string]::IsNullOrWhiteSpace($env:SCRIPT_PATH)) { $env:SCRIPT_PATH } elseif ($MyInvocation.MyCommand.Path) { $MyInvocation.MyCommand.Path } else { '' }
$ScriptDir  = if (-not [string]::IsNullOrWhiteSpace($env:SCRIPT_DIR)) { $env:SCRIPT_DIR } elseif ($ScriptPath) { [System.IO.Path]::GetDirectoryName($ScriptPath) } else { (Get-Location).Path }
if ($ScriptDir.Length -gt 3) { $ScriptDir = $ScriptDir.TrimEnd('\') }
$CompDir    = Join-Path $ScriptDir 'components'

foreach ($cFile in @(
    'Common-Helpers.ps1',
    'Write-ToolkitLog.ps1',
    'Repair-ConsoleProgress.ps1',
    'Check-OsAndAuditState.ps1',
    'Check-AutopilotReadiness.ps1',
    'Check-OfflineNetwork.ps1',
    'Check-BitLocker.ps1',
    'Check-AppxParity.ps1',
    'Lock-StorePolicy.ps1'
)) {
    $cPath = Join-Path $CompDir $cFile
    if (-not (Test-Path -LiteralPath $cPath)) {
        Write-Host ('[ERROR] Missing required component: ' + $cPath) -ForegroundColor Red
        $global:TOOLKIT_EXIT_CODE = 1
        return
    }
    . $cPath
}

$exitCode = 1
try {
    Enter-RepairSessionGuards
    $env:LOG_FILE = Initialize-ToolkitLog -PreferredDir $ScriptDir -Prefix 'AuditModeStartCheck'

    Write-ToolkitLog '============================================================================' 'Cyan'
    Write-ToolkitLog '  Windows 10 & 11 Audit Mode Start Check & Store Policy Lock (v3.1.0)' 'Cyan'
    Write-ToolkitLog '  (Autopilot & Intune Safe Pre-Configuration Guard)' 'DarkCyan'
    Write-ToolkitLog '============================================================================' 'Cyan'

    $hardBlockers = 0
    $warnings     = 0

    # Step 1/6: HARD SAFETY GATE BEFORE MAKING ANY REGISTRY CHANGES
    Update-RepairProgressBar -Stage 'Step 1/6' -Operation 'Verifying Audit Mode, OS eligibility & Entra/MDM isolation' -Percent 15 -ActivityPrefix 'Audit Mode Check'
    $osState = Get-OsAndAuditState
    $enr     = Get-EntraAndMdmEnrollmentState
    Write-ToolkitLog ('[INFO] OS          : ' + $osState.Caption + ' (' + $osState.OsFamily + ' ' + $osState.DisplayVersion + ', Build ' + $osState.BuildNumber + ', Edition=' + $osState.EditionID + ', ' + $osState.Architecture + ')') 'White'
    Write-ToolkitLog ('[INFO] ImageState  : ' + $osState.ImageState + ' | AuditBoot=' + $osState.AuditBoot + ' | CleanupState=' + $osState.CleanupState + ' | GeneralizationState=' + $osState.GeneralizationState) 'White'
    Write-ToolkitLog ('[INFO] PowerShell  : ' + $PSVersionTable.PSVersion.ToString() + ' (' + $PSVersionTable.PSEdition + ')') 'DarkCyan'
    if (-not [string]::IsNullOrWhiteSpace($env:LOG_FILE)) {
        Write-ToolkitLog ('[INFO] Log File    : ' + $env:LOG_FILE) 'DarkCyan'
    }

    if ($osState.BuildNumber -lt 10240) {
        $hardBlockers++
        Write-ToolkitLog ('[BLOCKER] Unsupported Windows build (' + $osState.BuildNumber + '). Windows 10 (1507 / Build 10240) or Windows 11 (21H2-26H2+) is required.') 'Red'
    }
    if ($osState.IsLocalSystem) {
        $hardBlockers++
        Write-ToolkitLog '[BLOCKER] Running under NT AUTHORITY\SYSTEM. Log into the interactive Audit Mode Administrator desktop.' 'Red'
    }
    if (-not (Test-IsInAuditMode -OsState $osState)) {
        $hardBlockers++
        Write-ToolkitLog ('[BLOCKER] This PC is NOT in Windows Audit Mode (ImageState=' + $osState.ImageState + ', AuditBoot=' + $osState.AuditBoot + ').') 'Red'
        Write-ToolkitLog '          Aborting before making ANY registry changes so live PCs are never modified.' 'Red'
        Write-ToolkitLog '          To enter Audit Mode, press Ctrl+Shift+F3 at the OOBE screen while offline.' 'Yellow'
    } else {
        Write-ToolkitLog '[PASS] Windows Audit Mode confirmed.' 'Green'
    }
    if ($osState.CleanupState -ge 0 -and $osState.CleanupState -ne 2) {
        $hardBlockers++
        Write-ToolkitLog ('[BLOCKER] Incomplete prior Sysprep detected (CleanupState=' + $osState.CleanupState + ', expected 2). Rebuild from a clean ISO.') 'Red'
    }
    if ($osState.IsUpgradedOs -and $osState.BuildNumber -lt 14393) {
        $hardBlockers++
        Write-ToolkitLog ('[BLOCKER] In-place upgraded OS detected on Build ' + $osState.BuildNumber + '. Sysprep is unsupported on upgraded images before Windows 10 1607 (14393).') 'Red'
    } elseif ($osState.IsUpgradedOs) {
        $warnings++
        Write-ToolkitLog '[WARN] In-place upgraded OS detected (HKLM\SYSTEM\Setup\Upgrade). Clean ISO is recommended by Microsoft Learn.' 'Yellow'
    }
    if ($osState.PartOfDomain -or $enr.DomainJoined) {
        $hardBlockers++
        Write-ToolkitLog '[BLOCKER] Machine is Active Directory domain-joined. Must be in a local Workgroup.' 'Red'
    }
    if ($enr.AzureAdJoined -or $enr.MdmEnrolled) {
        $hardBlockers++
        Write-ToolkitLog ('[BLOCKER] Machine is Microsoft Entra ID joined (' + $enr.AzureAdJoined + ') or MDM/Intune enrolled (' + ($enr.MdmProviders -join ', ') + ').') 'Red'
        Write-ToolkitLog '          Per Microsoft Learn, Sysprep does NOT remove Intune/Entra IDs. Wipe/reinstall first.' 'Red'
    }
    if (-not $osState.PartOfDomain -and -not $enr.DomainJoined -and -not $enr.AzureAdJoined -and -not $enr.MdmEnrolled) {
        Write-ToolkitLog '[PASS] Workgroup confirmed (zero AD, Entra ID, or Intune MDM enrollment).' 'Green'
    }

    if ($hardBlockers -gt 0) {
        Set-RepairTaskbarProgress -State 2 -Percent 100
        Write-ToolkitLog '' 'White'
        Write-ToolkitLog ('[ABORTED] ' + $hardBlockers + ' safety blocker(s) detected. Zero changes were made to this PC.') 'Red'
        $exitCode = 2
    } else {
        # Step 2/6: Autopilot Edition, TPM 2.0/1.2 & UEFI 2023 Readiness
        Update-RepairProgressBar -Stage 'Step 2/6' -Operation 'Checking Autopilot Edition, TPM & UEFI Secure Boot readiness' -Percent 30 -ActivityPrefix 'Audit Mode Check'
        $ap = Get-AutopilotPreProvisionReadiness -EditionID $osState.EditionID
        if ($ap.EditionSupported) {
            Write-ToolkitLog ('[PASS] Edition (' + $osState.EditionID + ') supports Windows Autopilot & Store AutoDownload policy.') 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] Edition (' + $osState.EditionID + ') does NOT support Windows Autopilot Pre-provisioning or Store GPO (Pro/Enterprise/Education required).') 'Yellow'
        }
        if ($ap.TpmPresent -and $ap.TpmReady -and $ap.Tpm20) {
            Write-ToolkitLog ('[PASS] TPM 2.0 present and ready (SpecVersion=' + $ap.TpmSpecVersion + ').') 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] TPM check: Present=' + $ap.TpmPresent + ', Ready=' + $ap.TpmReady + ', Spec=' + $ap.TpmSpecVersion + ' (TPM 2.0 required for Autopilot Pre-provisioning).') 'Yellow'
        }
        if ($ap.FirmwareType -eq 'UEFI' -and $ap.SecureBootEnabled -and $ap.Has2023Cert) {
            Write-ToolkitLog ('[PASS] UEFI Secure Boot enabled with Windows UEFI CA 2023 (Status=' + $ap.Uefi2023Status + ').') 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] Firmware/Secure Boot: Type=' + $ap.FirmwareType + ', SecureBoot=' + $ap.SecureBootEnabled + ', CA2023=' + $ap.Has2023Cert + ', Status=' + $ap.Uefi2023Status) 'Yellow'
        }

        # Step 3/6: 3-Tier Offline Network Isolation Check
        Update-RepairProgressBar -Stage 'Step 3/6' -Operation 'Verifying offline network isolation' -Percent 45 -ActivityPrefix 'Audit Mode Check'
        $netState = Test-OfflineNetworkState
        if ($netState.IsOffline) {
            Write-ToolkitLog ('[PASS] Network is offline (' + $netState.TierUsed + '; ideal before locking Store AutoDownload).') 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] Network is ONLINE (ActiveAdapters=' + ($netState.ActiveAdapters -join ', ') + '). Locking Store AutoDownload now before Store updates trigger.') 'Yellow'
        }

        # Step 4/6: 3-Tier Locale-Independent BitLocker / Device Encryption Check
        Update-RepairProgressBar -Stage 'Step 4/6' -Operation 'Checking BitLocker / Device Encryption on fixed volumes' -Percent 65 -ActivityPrefix 'Audit Mode Check'
        $blState = Get-FixedVolumeBitLockerState
        if ($blState.AllDecrypted) {
            Write-ToolkitLog ('[PASS] All fixed volumes are decrypted (' + $blState.TierUsed + ').') 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] BitLocker / Device Encryption active: ' + ($blState.EncryptedVolumes -join '; ') + '. Run manage-bde -off ' + (Get-SystemDriveRoot) + ' before Sysprep.') 'Yellow'
        }

        # Step 5/6: Temporary Microsoft Store AutoDownload=2 Policy Lock
        Update-RepairProgressBar -Stage 'Step 5/6' -Operation 'Locking Microsoft Store AutoDownload policy (temporary)' -Percent 80 -ActivityPrefix 'Audit Mode Check'
        if (Set-StoreAutoDownloadLock) {
            Write-ToolkitLog '[PASS] Temporary Store AutoDownload=2 lock applied (automatically deleted by Run-Sysprep.cmd before OOBE).' 'Green'
        } else {
            $warnings++
            Write-ToolkitLog '[WARN] Failed to verify Store AutoDownload registry lock.' 'Yellow'
        }

        # Step 6/6: Build-Aware Store Appx Provisioning Parity Check
        Update-RepairProgressBar -Stage 'Step 6/6' -Operation 'Checking Store Appx provisioning parity' -Percent 95 -ActivityPrefix 'Audit Mode Check'
        $appxState = Get-AppxProvisioningState -BuildNumber $osState.BuildNumber
        $mismatches = @($appxState.Mismatches)
        if (-not $appxState.QuerySucceeded) {
            $warnings++
            Write-ToolkitLog ('[WARN] Unable to verify Store Appx provisioning parity (' + $appxState.ErrorMessage + ').') 'Yellow'
        } elseif ($mismatches.Count -eq 0) {
            Write-ToolkitLog '[PASS] Zero Store Appx provisioning mismatches detected.' 'Green'
        } else {
            $warnings++
            Write-ToolkitLog ('[WARN] Found ' + $mismatches.Count + ' Store Appx mismatch(es) (only blocks Mode [2] /generalize; safe with Mode [1] /oobe /shutdown).') 'Yellow'
            foreach ($m in ($mismatches | Select-Object -First 10)) {
                Write-ToolkitLog ('       - ' + $m) 'Yellow'
            }
        }

        Set-RepairTaskbarProgress -State 1 -Percent 100
        Write-ToolkitLog '' 'White'
        Write-ToolkitLog ('[SUMMARY] Audit Mode Start complete (Hard Blockers=0, Warnings=' + $warnings + ').') 'Cyan'
        Write-ToolkitLog '[NEXT STEPS FOR AUTOPILOT PRE-PROVISIONING]:' 'Cyan'
        Write-ToolkitLog '  1. You may now safely connect to the internet and install Windows Updates + OEM Drivers.' 'White'
        Write-ToolkitLog '  2. Do NOT manually open Microsoft Store or install per-user Store apps.' 'White'
        Write-ToolkitLog '  3. Reboot as many times as needed until all updates/drivers finish (PC stays in Audit Mode).' 'White'
        Write-ToolkitLog '  4. Run Run-Sysprep.cmd and choose [1] Reseal to OOBE ONLY (/oobe /shutdown) for Autopilot Pre-provisioning.' 'White'
        $exitCode = 0
    }
} catch {
    Set-RepairTaskbarProgress -State 2 -Percent 100
    $errMsg = '[ERROR] Unhandled Audit Mode check error: ' + $_.Exception.Message
    if (Get-Command -Name 'Write-ToolkitLog' -ErrorAction SilentlyContinue) {
        Write-ToolkitLog $errMsg 'Red'
    } else {
        Write-Host $errMsg -ForegroundColor Red
    }
    $exitCode = 1
} finally {
    $global:TOOLKIT_EXIT_CODE = $exitCode
    Clear-Ps7AppxProxyTemp
    Stop-ToolkitLog -ExitCode $exitCode
    if ($env:TOOLKIT_NONINTERACTIVE -ne '1') {
        Write-Host ''
        Write-Host '============================================================================' -ForegroundColor DarkGray
        Write-Host 'Press ENTER to close this window...' -ForegroundColor White -NoNewline
        try {
            Start-Sleep -Milliseconds 250
            while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }
            while ($true) {
                $k = [Console]::ReadKey($true)
                if ($k.Key -eq [ConsoleKey]::Enter -or $k.Key -eq [ConsoleKey]::Escape) { break }
            }
            Write-Host ''
        } catch {
            Read-Host '' | Out-Null
        }
        if (-not [string]::IsNullOrEmpty($env:TOOLKIT_PAUSED_FLAG)) { try { [System.IO.File]::WriteAllText($env:TOOLKIT_PAUSED_FLAG, '1') } catch {} }
    }
    Exit-RepairSessionGuards -ActivityPrefix 'Audit Mode Check'
}
return
