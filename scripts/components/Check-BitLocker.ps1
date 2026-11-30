# Check-BitLocker.ps1 - 3-tier locale-independent fixed-volume BitLocker check (0x80310039) (v3.1.0)
Set-StrictMode -Version 2.0

function Get-FixedVolumeBitLockerState {
    $encryptedVolumes = @()
    $tierUsed         = 'None'
    $allDecrypted     = $false

    # Tier 1: BitLocker PowerShell module (scoped to OperatingSystem & FixedData, empty-array guarded)
    if (Get-Command -Name 'Get-BitLockerVolume' -ErrorAction SilentlyContinue) {
        try {
            $vols = @(Get-BitLockerVolume -ErrorAction Stop | Where-Object {
                $vt = [string](Get-SafeProperty -InputObject $_ -PropertyName 'VolumeType' -DefaultValue '')
                ($vt -eq 'OperatingSystem') -or ($vt -eq 'FixedData')
            })
            if ($vols.Count -gt 0) {
                $tierUsed = 'Tier1-Get-BitLockerVolume'
                foreach ($v in $vols) {
                    $mp   = [string](Get-SafeProperty -InputObject $v -PropertyName 'MountPoint' -DefaultValue '?')
                    $vs   = [string](Get-SafeProperty -InputObject $v -PropertyName 'VolumeStatus' -DefaultValue 'Unknown')
                    $ps   = [string](Get-SafeProperty -InputObject $v -PropertyName 'ProtectionStatus' -DefaultValue 'Unknown')
                    $pct  = [double](Get-SafeProperty -InputObject $v -PropertyName 'EncryptionPercentage' -DefaultValue 100)
                    if (($vs -ne 'FullyDecrypted') -or ($ps -ne 'Off') -or ($pct -gt 0)) {
                        $encryptedVolumes += ($mp + ' (' + $vs + ', Protection=' + $ps + ', ' + $pct + '%)')
                    }
                }
                $allDecrypted = ($encryptedVolumes.Count -eq 0)
            }
        } catch {}
    }

    # Tier 2: Locale-independent CIM Win32_EncryptableVolume (VolumeType 0=OS, 1=FixedData; empty-array guarded)
    if ($tierUsed -eq 'None') {
        try {
            $fixedLetters = @()
            try {
                $disks = @(Get-CimInstance -ClassName 'Win32_LogicalDisk' -Filter 'DriveType = 3' -ErrorAction Stop)
                foreach ($d in $disks) {
                    $dl = [string](Get-SafeProperty -InputObject $d -PropertyName 'DeviceID' -DefaultValue '')
                    if (-not [string]::IsNullOrWhiteSpace($dl)) { $fixedLetters += $dl.ToUpperInvariant() }
                }
            } catch {}

            $encVols = @(Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -ErrorAction Stop | Where-Object {
                $vt = Get-SafeProperty -InputObject $_ -PropertyName 'VolumeType' -DefaultValue $null
                $dl = [string](Get-SafeProperty -InputObject $_ -PropertyName 'DriveLetter' -DefaultValue '')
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
                    $dl = [string](Get-SafeProperty -InputObject $ev -PropertyName 'DriveLetter' -DefaultValue '')
                    if ([string]::IsNullOrWhiteSpace($dl)) {
                        $dl = [string](Get-SafeProperty -InputObject $ev -PropertyName 'DeviceID' -DefaultValue 'FixedVolume')
                    }
                    $convRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetConversionStatus' -ErrorAction Stop
                    $protRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetProtectionStatus' -ErrorAction Stop
                    $convVal = [int](Get-SafeProperty -InputObject $convRes -PropertyName 'ConversionStatus' -DefaultValue 1)
                    $pctVal  = [double](Get-SafeProperty -InputObject $convRes -PropertyName 'EncryptionPercentage' -DefaultValue 100)
                    $protVal = [int](Get-SafeProperty -InputObject $protRes -PropertyName 'ProtectionStatus' -DefaultValue 1)
                    if (($convVal -ne 0) -or ($protVal -ne 0) -or ($pctVal -gt 0)) {
                        $encryptedVolumes += ($dl + ' (ConversionStatus=' + $convVal + ', ProtectionStatus=' + $protVal + ', ' + $pctVal + '%)')
                    }
                }
                $allDecrypted = ($encryptedVolumes.Count -eq 0)
            }
        } catch {}
    }

    # Tier 3: manage-bde.exe scoped per fixed disk (DriveType = 3) with exit-code verification
    if ($tierUsed -eq 'None') {
        $manageBde = Join-Path ([Environment]::SystemDirectory) 'manage-bde.exe'
        if (Test-Path -LiteralPath $manageBde) {
            $fixedDrives = @()
            try {
                $disks = @(Get-CimInstance -ClassName 'Win32_LogicalDisk' -Filter 'DriveType = 3' -ErrorAction Stop)
                foreach ($d in $disks) {
                    $dl = [string](Get-SafeProperty -InputObject $d -PropertyName 'DeviceID' -DefaultValue '')
                    if (-not [string]::IsNullOrWhiteSpace($dl)) { $fixedDrives += $dl }
                }
            } catch {}
            if ($fixedDrives.Count -eq 0) { $fixedDrives = @(Get-SystemDriveRoot) }

            $tierUsed = 'Tier3-manage-bde'
            $cmdFailed = $false
            $oldEap = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                foreach ($drv in $fixedDrives) {
                    $out = @(& $manageBde -status $drv 2>&1)
                    $rc = $LASTEXITCODE
                    if ($rc -ne 0) {
                        $cmdFailed = $true
                        $encryptedVolumes += ($drv + ' (manage-bde exit ' + $rc + ')')
                        continue
                    }
                    $joined = ($out -join "`n")
                    $isZeroPct = ($joined -match '0\.0%|0,0%')
                    $isProtOff = ($joined -match 'Protection Off|Protection Status:\s*Protection Off')
                    $isFullyDec = ($joined -match 'Fully Decrypted')
                    if (-not ($isFullyDec -and $isZeroPct -and $isProtOff)) {
                        $encryptedVolumes += ($drv + ' (Encrypted or Waiting for Activation)')
                    }
                }
            } finally {
                $ErrorActionPreference = $oldEap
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

function Test-AllFixedVolumesDecrypted {
    $res = Get-FixedVolumeBitLockerState
    return [bool]$res.AllDecrypted
}
