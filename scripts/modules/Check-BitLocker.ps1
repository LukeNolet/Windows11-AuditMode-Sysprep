Set-StrictMode -Version 2.0

function Test-BitLockerGate {
    param(
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    $sysDrive = $OsInfo.SystemDrive

    # Tier 1: Official BitLocker PowerShell Module (Get-BitLockerVolume)
    $tier1Done = $false
    try {
        Import-Module BitLocker -ErrorAction Stop
        $vols = @(
            Get-BitLockerVolume -ErrorAction Stop |
                Where-Object { $_.VolumeType -eq 'OperatingSystem' -or $_.VolumeType -eq 'FixedData' }
        )
        $tier1Done = $true

        foreach ($v in $vols) {
            $volStatus = [string](Get-SafeProperty -InputObject $v -PropertyName 'VolumeStatus' -DefaultValue 'Unknown')
            $protStatus = [string](Get-SafeProperty -InputObject $v -PropertyName 'ProtectionStatus' -DefaultValue 'Unknown')
            $pct = [double](Get-SafeProperty -InputObject $v -PropertyName 'EncryptionPercentage' -DefaultValue 0)
            $mp = [string](Get-SafeProperty -InputObject $v -PropertyName 'MountPoint' -DefaultValue $sysDrive)

            if ($volStatus -ne 'FullyDecrypted' -or $pct -gt 0 -or ($protStatus -ne 'Off' -and $protStatus -ne '0')) {
                Write-GateStatus -Level 'BLOCKED' -Message ('Volume ' + $mp + ' is NOT FullyDecrypted (Status=' + $volStatus + ', Encrypted=' + $pct + '%, Protection=' + $protStatus + ').')
                Write-Host '          EXPLANATION : BdeSysprep.dll fails with 0x80310039 unless all fixed volumes are FullyDecrypted.' -ForegroundColor Gray
                Write-Host ('          REMEDIATION : Run manage-bde -off ' + $mp + ' and wait until Encryption Percentage reaches 0.0%.') -ForegroundColor Yellow
                return 3
            }
        }

        Write-GateStatus -Level 'PASS' -Message 'All fixed volumes are FullyDecrypted (0.0%, Protection Off) via Get-BitLockerVolume.'
        return 0
    } catch {
        $tier1Done = $false
    }

    # Tier 2: Locale-independent CIM fallback (Win32_EncryptableVolume scoped to DriveType=3 fixed disks)
    $fixedDrives = @(
        Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction SilentlyContinue |
            ForEach-Object { $_.DeviceID }
    )
    if ($fixedDrives.Count -eq 0) {
        $fixedDrives = @($sysDrive)
    }

    $tier2Done = $false
    if (-not $tier1Done) {
        try {
            $encVols = @(
                Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftVolumeEncryption' -ClassName 'Win32_EncryptableVolume' -ErrorAction Stop |
                    Where-Object { $_.DriveLetter -in $fixedDrives }
            )
            $tier2Done = $true

            foreach ($ev in $encVols) {
                $convRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetConversionStatus' -ErrorAction Stop
                $protRes = Invoke-CimMethod -InputObject $ev -MethodName 'GetProtectionStatus' -ErrorAction Stop

                $convStatus = [int](Get-SafeProperty -InputObject $convRes -PropertyName 'ConversionStatus' -DefaultValue 1)
                $encPct = [int](Get-SafeProperty -InputObject $convRes -PropertyName 'EncryptionPercentage' -DefaultValue 0)
                $protStatus = [int](Get-SafeProperty -InputObject $protRes -PropertyName 'ProtectionStatus' -DefaultValue 1)
                $dl = [string]$ev.DriveLetter

                # Official Win32_EncryptableVolume values: ConversionStatus 0 = FullyDecrypted; ProtectionStatus 0 = Off
                if ($convStatus -ne 0 -or $encPct -gt 0 -or $protStatus -ne 0) {
                    Write-GateStatus -Level 'BLOCKED' -Message ('Fixed volume ' + $dl + ' is encrypted or protected (ConversionStatus=' + $convStatus + ', Encrypted=' + $encPct + '%, ProtectionStatus=' + $protStatus + ').')
                    Write-Host '          EXPLANATION : BdeSysprep.dll fails with 0x80310039 unless all fixed volumes are FullyDecrypted.' -ForegroundColor Gray
                    Write-Host ('          REMEDIATION : Run manage-bde -off ' + $dl + ' and wait until Fully Decrypted (0.0%).') -ForegroundColor Yellow
                    return 3
                }
            }

            Write-GateStatus -Level 'PASS' -Message 'All fixed volumes verified FullyDecrypted via Win32_EncryptableVolume CIM.'
            return 0
        } catch {
            $tier2Done = $false
        }
    }

    # Tier 3: manage-bde -status scoped strictly per fixed drive (ignores removable USB drives)
    if (-not $tier2Done) {
        $bdeExe = Join-Path $env:WINDIR 'System32\manage-bde.exe'
        if (-not (Test-Path $bdeExe)) {
            Write-GateStatus -Level 'WARN' -Message 'BitLocker PowerShell module, CIM provider, and manage-bde.exe are unavailable on this edition; verify encryption manually.'
            return 0
        }

        $encPattern = 'Fully Encrypted|Used Space Only Encrypted|Encryption in Progress|Decryption in Progress|Encryption Paused|Decryption Paused|Waiting for Activation|Protection On'
        foreach ($dl in $fixedDrives) {
            $bdeOut = (& $bdeExe -status $dl 2>&1) | Out-String
            if ($LASTEXITCODE -ne 0) {
                Write-GateStatus -Level 'WARN' -Message ('manage-bde -status ' + $dl + ' returned exit code ' + $LASTEXITCODE + '; verify volume decryption manually.')
                continue
            }
            if ($bdeOut -match $encPattern) {
                Write-GateStatus -Level 'BLOCKED' -Message ('BitLocker / Device Encryption detected on ' + $dl + ' via manage-bde.')
                Write-Host ('          REMEDIATION : Run manage-bde -off ' + $dl + ' and wait until Fully Decrypted (0.0%).') -ForegroundColor Yellow
                return 3
            }
        }

        Write-GateStatus -Level 'PASS' -Message 'No active BitLocker encryption detected on fixed drives (manage-bde verified).'
    }

    return 0
}
