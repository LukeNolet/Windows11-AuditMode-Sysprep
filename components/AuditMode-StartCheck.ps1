# ============================================================================
# Component : AuditMode-StartCheck
# Version   : 3.6.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: every other component embedded in
#             RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd
# Purpose   : Entry point of the Audit Mode start check. Hard safety gate first
#             (Audit Mode, OS, workgroup, no Entra ID or MDM); only when it
#             passes does it set the temporary Store AutoDownload=2 policy
#             (removed again by Run-Sysprep.cmd). Sets $global:TOOLKIT_EXIT_CODE:
#             0 ready (warnings allowed), 1 error, 2 blocked.
# ============================================================================
Set-StrictMode -Version 2.0

function Invoke-AmStartCheck {
    $ScriptDir = [string]$env:SCRIPT_DIR
    if ([string]::IsNullOrWhiteSpace($ScriptDir)) { $ScriptDir = (Get-Location).Path }
    if ($ScriptDir.Length -gt 3) { $ScriptDir = $ScriptDir.TrimEnd('\') }
    $exitCode = 1
    try {
        [void](Enter-ToolkitSessionGuards -AllowScroll ($env:TOOLKIT_ALLOW_SCROLL -eq '1') -NonInteractive ($env:TOOLKIT_NONINTERACTIVE -eq '1'))
        $env:LOG_FILE = Initialize-ToolkitLog -PreferredDir $ScriptDir -Prefix 'AuditModeStartCheck' -FallbackFolderName 'Windows-AuditSysprep-Logs'
        Start-ToolkitActivity -Name 'Audit Mode start check' -TotalSteps 6
        $null = Test-ToolkitFreeMemory -MinimumMB 1024 -RecommendedMB 2048 -Purpose 'the Audit Mode start check'

        Write-ToolkitLog '============================================================================' 'Cyan'
        Write-ToolkitLog ('  Windows 10 and 11 Audit Mode Start Check and Store policy lock (v' + $env:TOOL_VERSION + ')') 'Cyan'
        Write-ToolkitLog '  (Autopilot and Intune safe pre-configuration guard)' 'DarkCyan'
        Write-ToolkitLog '============================================================================' 'Cyan'

        # Dependency check before anything else (shared Toolkit-DependencyCheck): stops with
        # exit code 1 and an Action line when this PC cannot run the tool.
        $dep = Test-ToolkitDependencies -ToolName 'The Audit Mode start check' -MinimumBuild 10240 -RequireAdmin $true -AllowServerCore $false `
            -Commands @('Get-CimInstance') `
            -OptionalCommands @('Get-AppxPackage', 'Get-AppxProvisionedPackage', 'Get-BitLockerVolume', 'Get-NetAdapter', 'Get-Tpm') `
            -Programs @('reg.exe')
        Write-ToolkitDependencyReport -Result $dep
        if (-not $dep.Ok) {
            Write-ToolkitLog '[ERROR] The Audit Mode start check cannot run on this PC. Follow the Action lines above. Nothing was changed.' 'Red'
            $exitCode = 1
            return
        }

        $hardBlockers = 0
        $warnings     = 0

        # Step 1/6: HARD SAFETY GATE BEFORE MAKING ANY REGISTRY CHANGES
        Set-ToolkitActivityStep -Step 1 -Label 'Verifying Audit Mode, OS eligibility & Entra/MDM isolation'
        $osState = Get-AmOsAndAuditState
        $enr     = Get-AmEntraAndMdmEnrollmentState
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
        if (-not (Test-AmIsInAuditMode -OsState $osState)) {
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
            Set-ToolkitTaskbarProgress -State 2 -Percent 100
            Write-ToolkitLog '' 'White'
            Write-ToolkitLog ('[ABORTED] ' + $hardBlockers + ' safety blocker(s) detected. Zero changes were made to this PC.') 'Red'
            $exitCode = 2
        } else {
            # Step 2/6: Autopilot Edition, TPM 2.0/1.2 & UEFI 2023 Readiness
            Set-ToolkitActivityStep -Step 2 -Label 'Checking Autopilot Edition, TPM & UEFI Secure Boot readiness'
            $ap = Get-AmAutopilotPreProvisionReadiness -EditionID $osState.EditionID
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
            Set-ToolkitActivityStep -Step 3 -Label 'Verifying offline network isolation'
            $netState = Test-AmOfflineNetworkState
            if ($netState.IsOffline) {
                Write-ToolkitLog ('[PASS] Network is offline (' + $netState.TierUsed + '; ideal before locking Store AutoDownload).') 'Green'
            } else {
                $warnings++
                Write-ToolkitLog ('[WARN] Network is ONLINE (ActiveAdapters=' + ($netState.ActiveAdapters -join ', ') + '). Locking Store AutoDownload now before Store updates trigger.') 'Yellow'
            }

            # Step 4/6: 3-Tier Locale-Independent BitLocker / Device Encryption Check
            Set-ToolkitActivityStep -Step 4 -Label 'Checking BitLocker / Device Encryption on fixed volumes'
            $blState = Get-AmFixedVolumeBitLockerState
            if ($blState.AllDecrypted) {
                Write-ToolkitLog ('[PASS] All fixed volumes are decrypted (' + $blState.TierUsed + ').') 'Green'
            } else {
                $warnings++
                Write-ToolkitLog ('[WARN] BitLocker / Device Encryption active: ' + ($blState.EncryptedVolumes -join '; ') + '. Run manage-bde -off ' + (Get-AmSystemDriveRoot) + ' before Sysprep.') 'Yellow'
            }

            # Step 5/6: Temporary Microsoft Store AutoDownload=2 Policy Lock
            Set-ToolkitActivityStep -Step 5 -Label 'Locking Microsoft Store AutoDownload policy (temporary)'
            if (Set-AmStoreAutoDownloadLock) {
                Write-ToolkitLog '[PASS] Temporary Store AutoDownload=2 lock applied (automatically deleted by Run-Sysprep.cmd before OOBE).' 'Green'
            } else {
                $warnings++
                Write-ToolkitLog '[WARN] Failed to verify Store AutoDownload registry lock.' 'Yellow'
            }

            # Step 6/6: Build-Aware Store Appx Provisioning Parity Check
            Set-ToolkitActivityStep -Step 6 -Label 'Checking Store Appx provisioning parity'
            $appxState = Get-AmAppxProvisioningState -BuildNumber $osState.BuildNumber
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

            Set-ToolkitTaskbarProgress -State 1 -Percent 100
            Write-ToolkitLog '' 'White'
            Write-ToolkitLog ('[SUMMARY] Audit Mode Start complete (Hard Blockers=0, Warnings=' + $warnings + ').') 'Cyan'
            Write-ToolkitLog '[NEXT STEPS FOR AUTOPILOT PRE-PROVISIONING]:' 'Cyan'
            Write-ToolkitLog '  1. You may now safely connect to the internet and install Windows Updates + OEM Drivers.' 'White'
            Write-ToolkitLog '  2. Do NOT manually open Microsoft Store or install per-user Store apps.' 'White'
            Write-ToolkitLog '  3. Reboot as many times as needed until all updates/drivers finish (PC stays in Audit Mode).' 'White'
            Write-ToolkitLog '  4. Run Run-Sysprep.cmd and choose [1] Reseal to OOBE ONLY (/oobe /shutdown) for Autopilot Pre-provisioning.' 'White'
            Write-ToolkitLog '[REMINDER] The temporary Store AutoDownload=2 lock is removed ONLY by Run-Sysprep.cmd when it launches sysprep.exe.' 'Yellow'
            Write-ToolkitLog '           If you seal with the Sysprep GUI instead, first delete HKLM\SOFTWARE\Policies\Microsoft\WindowsStore\AutoDownload,' 'Yellow'
            Write-ToolkitLog '           otherwise the deployed PC keeps Microsoft Store automatic app updates turned off. Also delete the' 'Yellow'
            Write-ToolkitLog '           helper key HKLM\SOFTWARE\AuditModeSysprepToolkit (it remembers what AutoDownload was before).' 'Yellow'
            $exitCode = 0
        }
    } catch {
        Set-ToolkitTaskbarProgress -State 2 -Percent 100
        $errMsg = '[ERROR] Unhandled Audit Mode check error: ' + $_.Exception.Message
        if (Get-Command -Name 'Write-ToolkitLog' -ErrorAction SilentlyContinue) {
            Write-ToolkitLog $errMsg 'Red'
        } else {
            Write-Host $errMsg -ForegroundColor Red
        }
        $exitCode = 1
    } finally {
        $global:TOOLKIT_EXIT_CODE = $exitCode
        $activityResult = if ($exitCode -eq 0) { 'Completed' } else { 'Failed' }
        Clear-AmPs7AppxProxyTemp
        Stop-ToolkitLog -ExitCode $exitCode
        # Leave the No-Scroll buffer and replay the session output BEFORE the close prompt,
        # so the operator can scroll back and copy text while the window waits.
        Stop-ToolkitActivity -Result $activityResult
        Exit-ToolkitSessionGuards
        if ($env:TOOLKIT_NONINTERACTIVE -ne '1') {
            Wait-ToolkitExitKey -PausedFlagPath $env:TOOLKIT_PAUSED_FLAG
        }
    }
}
