Set-StrictMode -Version 2.0

function Test-AppxParityGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode,
        [Parameter(Mandatory = $true)]
        $OsInfo
    )

    Import-Module Appx -ErrorAction SilentlyContinue
    Import-Module Dism -ErrorAction SilentlyContinue

    $prov = @{}
    try {
        $provList = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)
        foreach ($p in $provList) {
            $dispName = [string](Get-SafeProperty -InputObject $p -PropertyName 'DisplayName' -DefaultValue '')
            $verStr = [string](Get-SafeProperty -InputObject $p -PropertyName 'Version' -DefaultValue '')
            $v = $null
            if (-not [string]::IsNullOrWhiteSpace($dispName) -and [Version]::TryParse($verStr, [ref]$v)) {
                if (-not $prov.ContainsKey($dispName) -or $v -gt $prov[$dispName]) {
                    $prov[$dispName] = $v
                }
            }
        }
    } catch {
        Write-GateStatus -Level 'WARN' -Message ('Could not query Get-AppxProvisionedPackage -Online: ' + $_.Exception.Message)
        return 0
    }

    $allPkgs = @()
    try {
        $allPkgs = @(Get-AppxPackage -AllUsers -ErrorAction Stop)
    } catch {
        Write-GateStatus -Level 'WARN' -Message ('Could not query Get-AppxPackage -AllUsers: ' + $_.Exception.Message)
        return 0
    }

    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($pkg in $allPkgs) {
        $isFramework = [bool](Get-SafeProperty -InputObject $pkg -PropertyName 'IsFramework' -DefaultValue $false)
        $nonRemovable = [bool](Get-SafeProperty -InputObject $pkg -PropertyName 'NonRemovable' -DefaultValue $false)
        $sigKind = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'SignatureKind' -DefaultValue '')

        if ($isFramework -or $nonRemovable) {
            continue
        }
        if ($sigKind -notin @('Store', 'Developer', 'Enterprise')) {
            continue
        }

        $isInstalled = $false
        $userInfos = @(Get-SafeProperty -InputObject $pkg -PropertyName 'PackageUserInformation' -DefaultValue @())
        foreach ($u in $userInfos) {
            if ($null -eq $u) {
                continue
            }
            $instState = [string](Get-SafeProperty -InputObject $u -PropertyName 'InstallState' -DefaultValue '')
            if ($instState -match '^Installed' -or $u.ToString() -match '\[Installed') {
                $isInstalled = $true
                break
            }
        }
        if (-not $isInstalled) {
            continue
        }

        $pkgName = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'Name' -DefaultValue '')
        $fullName = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'PackageFullName' -DefaultValue $pkgName)
        $verStr = [string](Get-SafeProperty -InputObject $pkg -PropertyName 'Version' -DefaultValue '')
        $pkgVer = $null
        [void][Version]::TryParse($verStr, [ref]$pkgVer)

        if (-not $prov.ContainsKey($pkgName)) {
            $bad.Add($fullName + ' [' + $sigKind + ': Installed for user only - not provisioned]')
        } elseif ($null -ne $pkgVer -and $pkgVer -gt $prov[$pkgName]) {
            $bad.Add($fullName + ' [' + $sigKind + ': User version ' + $pkgVer + ' > Provisioned ' + $prov[$pkgName] + ']')
        }
    }

    if ($bad.Count -gt 0) {
        $remCmd = if ($OsInfo.BuildNumber -ge 17763) {
            'Remove-AppxPackage -AllUsers -Package "<PackageFullName>"'
        } else {
            'Remove-AppxPackage -Package "<PackageFullName>" (Windows 10 < 1809 does not support -AllUsers)'
        }

        if ($Mode -eq 'PreSysprep') {
            Write-GateStatus -Level 'BLOCKED' -Message 'AppX provisioning mismatch detected (will cause Sysprep 0x80073cf2 / KB2769827):'
        } else {
            Write-GateStatus -Level 'WARN' -Message 'Pre-existing AppX mismatch detected (will block Run-Sysprep.cmd with 0x80073cf2):'
        }

        foreach ($b in @($bad | Select-Object -Unique)) {
            Write-Host ('          - ' + $b) -ForegroundColor Yellow
        }
        Write-Host ''
        Write-Host '          REMEDIATION (KB2769827): Run in elevated PowerShell:' -ForegroundColor Cyan
        Write-Host ('          1. ' + $remCmd) -ForegroundColor White
        Write-Host '          2. If unwanted for future users: Remove-AppxProvisionedPackage -Online -PackageName "<PackageName>"' -ForegroundColor Gray

        if ($Mode -eq 'PreSysprep') {
            return 6
        }
        return 0
    }

    Write-GateStatus -Level 'PASS' -Message 'All user-installed removable AppX packages match the provisioned baseline.'
    return 0
}
