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
