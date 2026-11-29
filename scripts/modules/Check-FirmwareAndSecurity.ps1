Set-StrictMode -Version 2.0

function Test-FirmwareAndTpmCheck {
    param(
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    Import-Module SecureBoot -ErrorAction SilentlyContinue

    $sbEnabled = $false
    $uefiSupported = $true
    try {
        $sbEnabled = [bool](Confirm-SecureBootUEFI -ErrorAction Stop)
    } catch {
        $sbReg = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue
        $sbRegVal = Get-SafeProperty -InputObject $sbReg -PropertyName 'UEFISecureBootEnabled' -DefaultValue $null
        if ($null -ne $sbRegVal) {
            $sbEnabled = ([int]$sbRegVal -eq 1)
        } else {
            $uefiSupported = $false
            Write-GateStatus -Level 'WARN' -Message 'Secure Boot unsupported or Legacy/CSM BIOS boot detected.'
            if ($OsInfo.BuildNumber -ge 22000) {
                Write-Host '       ACTION: Switch firmware from Legacy/CSM to UEFI Native and enable Secure Boot for Windows 11.' -ForegroundColor Gray
            } else {
                Write-Host '       NOTE  : Windows 10 supports Legacy BIOS, but UEFI Native + Secure Boot is recommended for Autopilot.' -ForegroundColor Gray
            }
        }
    }

    if ($uefiSupported) {
        if (-not $sbEnabled) {
            Write-GateStatus -Level 'WARN' -Message 'Secure Boot is DISABLED in UEFI firmware.'
            Write-Host '       ACTION: Enable Secure Boot in UEFI/BIOS settings before deployment.' -ForegroundColor Gray
        } else {
            Write-GateStatus -Level 'PASS' -Message 'UEFI Secure Boot is ENABLED.'
        }

        try {
            $smVar = Get-SecureBootUEFI -Name SetupMode -ErrorAction Stop
            $smBytes = if ($null -ne $smVar) { @(Get-SafeProperty -InputObject $smVar -PropertyName 'Bytes' -DefaultValue @()) } else { @() }
            if ($smBytes.Count -gt 0 -and $smBytes[0] -ne 0) {
                Write-GateStatus -Level 'WARN' -Message 'UEFI SetupMode = 1 (Keys not in User/Deployed mode).'
                Write-Host '       ACTION: Restore factory Secure Boot keys in BIOS before enrolling 2023 keys.' -ForegroundColor Gray
            }
        } catch { }

        try {
            $dbBytes = (Get-SecureBootUEFI -Name db -ErrorAction Stop).Bytes
            $dbText = [System.Text.Encoding]::ASCII.GetString($dbBytes) + ' ' + [System.Text.Encoding]::Unicode.GetString($dbBytes)
            $has2011 = $dbText -match 'Microsoft Windows Production PCA 2011'
            $has2023 = $dbText -match 'Windows UEFI CA 2023'
            Write-Host ('      - 2011 Cert : ' + $(if ($has2011) { 'PRESENT' } else { 'MISSING' })) -ForegroundColor $(if ($has2011) { 'Green' } else { 'Yellow' })
            Write-Host ('      - 2023 Key  : ' + $(if ($has2023) { 'PRESENT' } else { 'MISSING (Enroll 2023 key on target hardware)' })) -ForegroundColor $(if ($has2023) { 'Green' } else { 'Yellow' })
        } catch {
            Write-GateStatus -Level 'WARN' -Message 'Could not read UEFI db signature database.'
        }

        $sbServicing = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing' -ErrorAction SilentlyContinue
        $ca2023Status = Get-SafeProperty -InputObject $sbServicing -PropertyName 'UEFICA2023Status' -DefaultValue $null
        if (-not [string]::IsNullOrWhiteSpace([string]$ca2023Status)) {
            Write-Host ('      - CA2023 Reg: UEFICA2023Status=' + $ca2023Status) -ForegroundColor Gray
        }
    }

    # Query official Win32_Tpm.SpecVersion alongside Get-Tpm so TPM 1.2 is never mislabeled as TPM 2.0
    $specVersion = 'None'
    try {
        $cimTpm = Get-CimInstance -Namespace 'root\CIMV2\Security\MicrosoftTpm' -ClassName 'Win32_Tpm' -ErrorAction Stop
        if ($null -ne $cimTpm) {
            $rawSpec = [string](Get-SafeProperty -InputObject $cimTpm -PropertyName 'SpecVersion' -DefaultValue '')
            if (-not [string]::IsNullOrWhiteSpace($rawSpec)) {
                $parts = @($rawSpec -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
                if ($parts.Count -gt 0) {
                    $specVersion = $parts[0]
                }
            }
        }
    } catch { }

    try {
        $tpm = Get-Tpm -ErrorAction Stop
        $tpmColor = if ($tpm.TpmPresent -and $tpm.TpmReady -and $specVersion -like '2.0*') { 'Green' } else { 'Yellow' }
        Write-Host ('      - TPM Info  : SpecVersion=' + $specVersion + ' | Present=' + $tpm.TpmPresent + ' | Ready=' + $tpm.TpmReady) -ForegroundColor $tpmColor
        if (-not ($tpm.TpmPresent -and $tpm.TpmReady -and $specVersion -like '2.0*')) {
            Write-Host '       ACTION: Enable/initialize TPM 2.0 in BIOS for Windows 11 and Autopilot attestation.' -ForegroundColor Gray
        }
    } catch {
        Write-Host ('      - TPM Info  : SpecVersion=' + $specVersion + ' (Get-Tpm unavailable)') -ForegroundColor Yellow
    }

    return 0
}

function Test-SecurityAgentGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode
    )

    $found = New-Object System.Collections.Generic.List[string]
    $builtInDefenderNames = @('Windows Defender', 'Microsoft Defender Antivirus')

    try {
        $products = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName 'AntivirusProduct' -ErrorAction Stop)
        foreach ($prod in $products) {
            $name = [string](Get-SafeProperty -InputObject $prod -PropertyName 'displayName' -DefaultValue '')
            if (-not [string]::IsNullOrWhiteSpace($name) -and ($name -notin $builtInDefenderNames)) {
                $found.Add($name)
            }
        }
    } catch { }

    $tpProp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Features' -ErrorAction SilentlyContinue
    $tp = Get-SafeProperty -InputObject $tpProp -PropertyName 'TamperProtection' -DefaultValue $null

    if ($found.Count -gt 0) {
        $agentList = (@($found | Select-Object -Unique)) -join ', '
        if ($Mode -eq 'PreSysprep') {
            Write-GateStatus -Level 'BLOCKED' -Message ('Third-party endpoint security agent(s) detected: ' + $agentList)
            Write-Host '          EXPLANATION : Capturing an image with endpoint agents installed clones the same' -ForegroundColor Gray
            Write-Host '                        unique agent UUID across all devices, causing portal overwrites.' -ForegroundColor Gray
            Write-Host '          REMEDIATION : Uninstall third-party AV/EDR/RMM agents before Sysprep; deploy via MDM/Autopilot.' -ForegroundColor Yellow
            return 5
        } else {
            Write-GateStatus -Level 'WARN' -Message ('Third-party endpoint security agent(s) detected: ' + $agentList)
            Write-Host '          RISK 1 : Tamper protection can block registry edits, driver installs, or Sysprep.' -ForegroundColor Yellow
            Write-Host '          RISK 2 : Capturing an image with endpoint agents clones duplicate agent UUIDs.' -ForegroundColor Yellow
            Write-Host '          ACTION : Uninstall endpoint agents before running Run-Sysprep.cmd; deploy via MDM/Autopilot.' -ForegroundColor Cyan
        }
    } else {
        Write-GateStatus -Level 'PASS' -Message 'No third-party AV/EDR security agents detected in golden image.'
    }

    if ($tp -eq 5 -or $tp -eq 1) {
        Write-GateStatus -Level 'INFO' -Message 'Built-in Defender Tamper Protection is active (normal; does not block Sysprep).'
    }

    return 0
}
