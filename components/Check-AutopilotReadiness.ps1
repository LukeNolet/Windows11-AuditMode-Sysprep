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
