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
