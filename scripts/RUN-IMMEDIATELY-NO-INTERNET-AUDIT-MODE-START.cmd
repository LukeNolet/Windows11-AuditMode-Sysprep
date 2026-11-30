@echo off
setlocal EnableExtensions DisableDelayedExpansion
:: Version: 3.1.0
set "SCRIPT_PATH=%~f0"
set "SCRIPT_DIR=%~dp0"
set "SYS_DIR=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SYS_DIR=%SystemRoot%\Sysnative"
set "PS5_EXE=%SYS_DIR%\WindowsPowerShell\v1.0\powershell.exe"
set "PS_EXE=%PS5_EXE%"
set "FORCE_PS5=0"
set "TOOLKIT_NONINTERACTIVE=0"
set "TOOLKIT_SKIP_WT_PROMPT=0"
set "TOOLKIT_NO_LOG=0"
set "TOOLKIT_ALLOW_SCROLL=0"
set "TOOLKIT_PAUSED_FLAG=%TEMP%\tk_paused_%RANDOM%_%RANDOM%.tmp"
if exist "%TOOLKIT_PAUSED_FLAG%" del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1

:PARSE_ARGS
if "%~1"=="" goto ARGS_DONE
if /I "%~1"=="/ForcePS5" (set "FORCE_PS5=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="-ForcePS5" (set "FORCE_PS5=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="/NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="-NonInteractive" (set "TOOLKIT_NONINTERACTIVE=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="/NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="-NoWT" (set "TOOLKIT_SKIP_WT_PROMPT=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="/NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="-NoLog" (set "TOOLKIT_NO_LOG=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="/AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto PARSE_ARGS)
if /I "%~1"=="-AllowScroll" (set "TOOLKIT_ALLOW_SCROLL=1" & shift & goto PARSE_ARGS)
shift
goto PARSE_ARGS
:ARGS_DONE

set "PF64=%ProgramFiles%"
if defined ProgramW6432 set "PF64=%ProgramW6432%"
if "%FORCE_PS5%"=="0" (
    if exist "%PF64%\PowerShell\7\pwsh.exe" set "PS_EXE=%PF64%\PowerShell\7\pwsh.exe"
)
if not exist "%PS_EXE%" set "PS_EXE=%PS5_EXE%"

set "PATH=%SYS_DIR%;%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0"
cd /d "%SystemRoot%\System32" >nul 2>&1

:: 1. ADMINISTRATOR CHECK & SIGNED CMD.EXE UAC ELEVATION (DEFAULT YES IN 60s)
:: ----------------------------------------------------------------------------
set "IS_ADMIN=0"
"%SYS_DIR%\fltmc.exe" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto ADMIN_OK

"%SYS_DIR%\whoami.exe" /groups 2>nul | "%SYS_DIR%\findstr.exe" /C:"S-1-16-12288" /C:"S-1-16-16384" >nul 2>&1
if "%ERRORLEVEL%"=="0" set "IS_ADMIN=1"
if "%IS_ADMIN%"=="1" goto ADMIN_OK

echo [WARNING] This script was NOT launched as Administrator.
echo           Administrator privileges are required to inspect Audit Mode state,
echo           verify BitLocker decryption, check Appx parity, and lock Store AutoDownload.
echo.
if /I "%TOOLKIT_NONINTERACTIVE%"=="1" (
    echo [ABORTED] Non-interactive session lacks Administrator privileges.
    exit /b 1
)
"%SYS_DIR%\choice.exe" /C YN /T 60 /D Y /N /M "Elevate to Administrator via User Account Control (UAC) now? [Y/N] (Defaults to Yes in 60s): "
if not "%ERRORLEVEL%"=="1" (
    echo.
    echo [ABORTED] Elevation declined or timed out. Right-click the script and
    echo           select "Run as administrator" ^(or launch from an elevated prompt^).
    pause
    exit /b 1
)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp.IndexOf([char]34) -ge 0) { exit 1 }; $a = @(); if ($env:FORCE_PS5 -eq '1') { $a += '/ForcePS5' }; if ($env:TOOLKIT_NO_LOG -eq '1') { $a += '/NoLog' }; if ($env:TOOLKIT_SKIP_WT_PROMPT -eq '1') { $a += '/NoWT' }; if ($env:TOOLKIT_ALLOW_SCROLL -eq '1') { $a += '/AllowScroll' }; $cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $q = [char]34; $inner = $q + $sp + $q; if ($a.Count -gt 0) { $inner += ' ' + ($a -join ' ') }; $argStr = '/c ' + $q + $inner + $q; Start-Process -FilePath $cmdExe -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory) -Verb RunAs"
if not "%ERRORLEVEL%"=="0" (
    echo [ERROR] UAC elevation was cancelled, unavailable, or failed.
    pause
    exit /b 1
)
exit /b 0

:ADMIN_OK

:: 2. AUTO WINDOWS TERMINAL HANDOFF ($env:WT_SESSION, MAINTAINS ELEVATION)
:: ----------------------------------------------------------------------------
if defined WT_SESSION goto WT_CHECK_DONE
if /I "%TOOLKIT_SKIP_WT_PROMPT%"=="1" goto WT_CHECK_DONE
if /I "%TOOLKIT_NONINTERACTIVE%"=="1" goto WT_CHECK_DONE

set "WT_EXE="
if exist "%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe" set "WT_EXE=%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe"
if not defined WT_EXE if exist "%PF64%\Windows Terminal\wt.exe" set "WT_EXE=%PF64%\Windows Terminal\wt.exe"
if not defined WT_EXE goto WT_CHECK_DONE

set "WT_TITLE=Windows 10/11 Audit Mode Start Check"
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command "Set-StrictMode -Version 2.0; $sp = $env:SCRIPT_PATH; $wt = $env:WT_EXE; $tt = $env:WT_TITLE; if ([string]::IsNullOrWhiteSpace($sp) -or -not (Test-Path -LiteralPath $sp) -or $sp -match '[;\x5E&|<>\x25!\x22]') { exit 2 }; $a = @('/NoWT'); if ($env:FORCE_PS5 -eq '1') { $a += '/ForcePS5' }; if ($env:TOOLKIT_NO_LOG -eq '1') { $a += '/NoLog' }; if ($env:TOOLKIT_ALLOW_SCROLL -eq '1') { $a += '/AllowScroll' }; $cmdExe = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'; $q = [char]34; $argStr = '-w new new-tab --title ' + $q + $tt + $q + ' -- ' + $q + $cmdExe + $q + ' /d /c call ' + $q + $sp + $q + ' ' + ($a -join ' '); Start-Process -FilePath $wt -ArgumentList $argStr -WorkingDirectory ([Environment]::SystemDirectory)" >nul 2>&1
if "%ERRORLEVEL%"=="0" exit /b 0
echo [INFO] Unable to launch Windows Terminal; continuing in current console host.

:WT_CHECK_DONE

title Windows 10/11 Audit Mode Start Check
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -Command ^
  "$global:TOOLKIT_EXIT_CODE=1;$p=$env:SCRIPT_PATH;$lines=[System.IO.File]::ReadAllLines($p,[System.Text.Encoding]::ASCII);$m='#'+'===PS1_START===';$idx=[Array]::IndexOf($lines,$m);if($idx -lt 0){Write-Error 'Embedded payload marker not found.';exit 99};$code=($lines[($idx+1)..($lines.Length-1)] -join [Environment]::NewLine);& ([ScriptBlock]::Create($code));exit $global:TOOLKIT_EXIT_CODE"
set "PS_EXIT=%ERRORLEVEL%"
if not "%PS_EXIT%"=="0" (
    echo.
    echo [WARN] Script exited with code %PS_EXIT%.
)
if exist "%TOOLKIT_PAUSED_FLAG%" (
    del /f /q "%TOOLKIT_PAUSED_FLAG%" >nul 2>&1
) else (
    if /I not "%TOOLKIT_NONINTERACTIVE%"=="1" (
        echo.
        echo Press any key to close this window...
        pause >nul
    )
)
exit /b %PS_EXIT%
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
