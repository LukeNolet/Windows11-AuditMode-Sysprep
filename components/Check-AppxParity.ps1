# ============================================================================
# Component : Check-AppxParity
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Build-aware Store AppX provisioning parity check (0x80073cf2 / KB2769827)
# ============================================================================
Set-StrictMode -Version 2.0

function Test-AmAppxUserEntryInstalled {
    # True for Installed and Installed(pending removal), which both still trigger
    # 0x80073cf2. Staged, Paused and other states return $false. A live entry has an
    # InstallState enum, whose name is the same in every display language. The text
    # form ("SID [user]: Installed") is only a last resort, for the PowerShell 7
    # compatibility session when Windows PowerShell 5.1 could not be started.
    param($Entry)
    if ($null -eq $Entry) { return $false }
    $iState = [string](Get-ToolkitSafeProperty -InputObject $Entry -PropertyName 'InstallState' -DefaultValue '')
    if ($iState -match '^Installed') { return $true }
    if (-not [string]::IsNullOrEmpty($iState)) { return $false }
    $eStr = [string]$Entry
    return ($eStr -match '(\]:\s*|\[|^\s*)Installed\b')
}

function ConvertTo-AmAppxInventoryItem {
    # One package from Get-AppxPackage -AllUsers, reduced to the fields the parity check
    # needs. Installed is decided here, while the package is still a live object.
    param($Package)
    $pui = @(Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'PackageUserInformation' -DefaultValue @())
    $installed = $false
    foreach ($entry in $pui) {
        if (Test-AmAppxUserEntryInstalled -Entry $entry) { $installed = $true; break }
    }
    return [PSCustomObject]@{
        Name              = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'Name' -DefaultValue '')
        PackageFullName   = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'PackageFullName' -DefaultValue '')
        Version           = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'Version' -DefaultValue '0.0.0.0')
        IsFramework       = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'IsFramework' -DefaultValue $false)
        IsResourcePackage = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'IsResourcePackage' -DefaultValue $false)
        NonRemovable      = [bool](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'NonRemovable' -DefaultValue $false)
        SignatureKind     = [string](Get-ToolkitSafeProperty -InputObject $Package -PropertyName 'SignatureKind' -DefaultValue '')
        Installed         = $installed
    }
}

function Invoke-AmAppxInventoryInWindowsPowerShell {
    # PowerShell 7 only. Loading Appx through the Windows PowerShell compatibility session
    # turns each PackageUserInformation entry into display text ("SID [user]: Installed"),
    # which follows the display language. Here a separate Windows PowerShell 5.1 reads
    # the live objects instead: InstallState is an enum there, and an enum name is the
    # same in every display language. Returns $null when that is not possible; the
    # caller then falls back to the compatibility session.
    $ps5 = [string]$env:PS5_EXE
    if ([string]::IsNullOrWhiteSpace($ps5) -or -not (Test-Path -LiteralPath $ps5)) {
        $ps5 = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
    }
    if (-not (Test-Path -LiteralPath $ps5)) { return $null }
    $child = @(
        '$ErrorActionPreference = ''Stop'''
        'Import-Module Appx -DisableNameChecking -WarningAction SilentlyContinue'
        '$out = @(foreach ($p in @(Get-AppxPackage -AllUsers)) {'
        '    $inst = $false'
        '    foreach ($u in @($p.PackageUserInformation)) { if ($null -ne $u -and ([string]$u.InstallState) -like ''Installed*'') { $inst = $true } }'
        '    [pscustomobject]@{ Name = [string]$p.Name; PackageFullName = [string]$p.PackageFullName; Version = [string]$p.Version;'
        '        IsFramework = [bool]$p.IsFramework; IsResourcePackage = [bool]$p.IsResourcePackage; NonRemovable = [bool]$p.NonRemovable;'
        '        SignatureKind = [string]$p.SignatureKind; Installed = $inst }'
        '})'
        '[Console]::Out.Write(''TKJSON:'' + (ConvertTo-Json -InputObject $out -Compress -Depth 3))'
    ) -join "`n"
    $enc = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($child))
    $res = Invoke-ToolkitNativeCommand -FilePath $ps5 -Arguments @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $enc)
    if ($res.ExitCode -ne 0) {
        Write-ToolkitDebugOnly ('[DEBUG] Appx inventory in Windows PowerShell failed (rc=' + $res.ExitCode + '): ' + (@($res.Output) -join ' '))
        return $null
    }
    $json = $null
    foreach ($line in @($res.Output)) {
        $i = ([string]$line).IndexOf('TKJSON:')
        if ($i -ge 0) { $json = ([string]$line).Substring($i + 7) }
    }
    if ($null -eq $json) { return $null }
    if ([string]::IsNullOrWhiteSpace($json)) { return ,@() }
    try {
        $items = @(ConvertFrom-Json -InputObject $json -ErrorAction Stop)
    } catch {
        return $null
    }
    # Windows PowerShell 5.1 returns a JSON array as one object; PowerShell 7 unrolls it.
    return ,@($items | ForEach-Object { $_ } | Where-Object { $null -ne $_ })
}

function Get-AmAppxProvisioningState {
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
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Get-AmAppxProvisioningState: ' + $_.Exception.Message) } }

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
                } elseif ((Compare-AmVersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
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
                # PowerShell 7: read the packages in a separate Windows PowerShell 5.1, so the
                # install state is never parsed from translated display text. Windows
                # PowerShell 5.1 (or PowerShell 7 when that child fails) reads them here.
                $userPkgs = $null
                if ($PSVersionTable.PSVersion.Major -ge 7) { $userPkgs = Invoke-AmAppxInventoryInWindowsPowerShell }
                if ($null -eq $userPkgs) {
                    $userPkgs = @(@(Get-AppxPackage -AllUsers -ErrorAction Stop) | ForEach-Object { ConvertTo-AmAppxInventoryItem -Package $_ })
                }
                $userQueryOk = $true
                foreach ($up in @($userPkgs)) {
                    if ($up.IsFramework -or $up.IsResourcePackage -or $up.NonRemovable) { continue }
                    if ([string]$up.SignatureKind -notin @('Store', 'Developer', 'Enterprise')) { continue }
                    # Installed includes Installed(pending removal), which still triggers 0x80073cf2
                    if (-not $up.Installed) { continue }

                    $name = [string]$up.Name
                    $full = [string]$up.PackageFullName
                    $ver  = [string]$up.Version
                    if ([string]::IsNullOrWhiteSpace($ver)) { $ver = '0.0.0.0' }
                    if ([string]::IsNullOrWhiteSpace($name) -or [string]::IsNullOrWhiteSpace($full)) { continue }

                    $remCmd = if ($supportsAllUsers) {
                        'Remove-AppxPackage -AllUsers -Package "' + $full + '"'
                    } else {
                        'Remove-AppxPackage -Package "' + $full + '"'
                    }

                    $key = $name.ToLowerInvariant()
                    if (-not $provMap.ContainsKey($key)) {
                        $mismatches += ($full + ' [Not Provisioned] -> ' + $remCmd)
                    } elseif ((Compare-AmVersionStrings -VersionA $ver -VersionB $provMap[$key]) -gt 0) {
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

function Get-AmAppxProvisioningMismatches {
    param(
        [Parameter(Mandatory = $false)]
        [int]$BuildNumber = 0
    )
    $st = Get-AmAppxProvisioningState -BuildNumber $BuildNumber
    return @($st.Mismatches)
}
