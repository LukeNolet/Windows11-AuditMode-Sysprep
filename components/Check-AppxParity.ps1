# ============================================================================
# Component : Check-AppxParity
# Version   : 3.4.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Build-aware Store AppX provisioning parity check (0x80073cf2 / KB2769827)
# ============================================================================
Set-StrictMode -Version 2.0

function Test-AppxUserEntryInstalled {
    # True for Installed and Installed(pending removal), which both still trigger
    # 0x80073cf2. Staged, Paused and other states return $false.
    param($Entry)
    if ($null -eq $Entry) { return $false }
    $iState = [string](Get-ToolkitSafeProperty -InputObject $Entry -PropertyName 'InstallState' -DefaultValue '')
    if ($iState -match '^Installed') { return $true }
    if (-not [string]::IsNullOrEmpty($iState)) { return $false }
    $eStr = [string]$Entry
    return ($eStr -match '(\]:\s*|\[|^\s*)Installed\b')
}

function Get-AppxProvisioningState {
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
    } catch {}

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
                } elseif ((Compare-VersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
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
                $userPkgs = @(Get-AppxPackage -AllUsers -ErrorAction Stop)
                $userQueryOk = $true
                foreach ($up in $userPkgs) {
                    $isFw   = [bool](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'IsFramework' -DefaultValue $false)
                    $isRes  = [bool](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'IsResourcePackage' -DefaultValue $false)
                    $nonRem = [bool](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'NonRemovable' -DefaultValue $false)
                    if ($isFw -or $isRes -or $nonRem) { continue }

                    $sig = [string](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'SignatureKind' -DefaultValue '')
                    if ($sig -notin @('Store', 'Developer', 'Enterprise')) { continue }

                    # Verify installed (including Installed(pending removal) which still triggers 0x80073cf2)
                    $pui = @(Get-ToolkitSafeProperty -InputObject $up -PropertyName 'PackageUserInformation' -DefaultValue @())
                    $isInstalled = $false
                    foreach ($entry in $pui) {
                        # Windows PowerShell gives PackageUserInformation objects with an
                        # InstallState. PowerShell 7 loads Appx through the Windows
                        # PowerShell compatibility session, and there each entry can arrive
                        # as text such as "S-1-5-21-...-500 [Administrator]: Installed".
                        if (Test-AppxUserEntryInstalled -Entry $entry) {
                            $isInstalled = $true
                            break
                        }
                    }
                    if (-not $isInstalled) { continue }

                    $name = [string](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'Name' -DefaultValue '')
                    $full = [string](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'PackageFullName' -DefaultValue '')
                    $ver  = [string](Get-ToolkitSafeProperty -InputObject $up -PropertyName 'Version' -DefaultValue '0.0.0.0')
                    if ([string]::IsNullOrWhiteSpace($name) -or [string]::IsNullOrWhiteSpace($full)) { continue }

                    $remCmd = if ($supportsAllUsers) {
                        'Remove-AppxPackage -AllUsers -Package "' + $full + '"'
                    } else {
                        'Remove-AppxPackage -Package "' + $full + '"'
                    }

                    $key = $name.ToLowerInvariant()
                    if (-not $provMap.ContainsKey($key)) {
                        $mismatches += ($full + ' [Not Provisioned] -> ' + $remCmd)
                    } elseif ((Compare-VersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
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

function Get-AppxProvisioningMismatches {
    param(
        [Parameter(Mandatory = $false)]
        [int]$BuildNumber = 0
    )
    $st = Get-AppxProvisioningState -BuildNumber $BuildNumber
    return @($st.Mismatches)
}
