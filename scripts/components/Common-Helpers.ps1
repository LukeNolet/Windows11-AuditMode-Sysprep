# Common-Helpers.ps1 - Shared StrictMode 2.0 utilities for Windows 10 & 11 Audit Mode / Sysprep (v3.1.0)
Set-StrictMode -Version 2.0

function Get-SafeProperty {
    param(
        [Parameter(Mandatory = $false)]
        $InputObject,
        [Parameter(Mandatory = $true)]
        [string]$PropertyName,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    if ($null -eq $InputObject) { return $DefaultValue }
    try {
        $prop = $InputObject.PSObject.Properties[$PropertyName]
        if ($null -eq $prop -or $null -eq $prop.Value) { return $DefaultValue }
        return $prop.Value
    } catch {
        return $DefaultValue
    }
}

function Get-RegVal {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $false)]
        $DefaultValue = $null
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $DefaultValue }
    try {
        $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
        return (Get-SafeProperty -InputObject $item -PropertyName $Name -DefaultValue $DefaultValue)
    } catch {
        return $DefaultValue
    }
}

function Get-ParentDir {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    try {
        $norm = if ($Path.Length -gt 3) { $Path.TrimEnd('\') } else { $Path }
        $parent = [System.IO.Path]::GetDirectoryName($norm)
        if ($null -eq $parent) { return '' }
        return $parent
    } catch {
        return ''
    }
}

function Get-SystemDriveRoot {
    $sd = $env:SystemDrive
    if ([string]::IsNullOrWhiteSpace($sd)) { $sd = 'C:' }
    return $sd.TrimEnd('\')
}

function Test-IsLocalSystemContext {
    try {
        $id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
        if ($null -ne $id -and $null -ne $id.User) {
            return ($id.User.Value -eq 'S-1-5-18')
        }
    } catch {}
    return ($env:USERNAME -eq 'SYSTEM')
}

function Compare-VersionStrings {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VersionA,
        [Parameter(Mandatory = $true)]
        [string]$VersionB
    )
    $aParts = @($VersionA -split '\.' | ForEach-Object { $n = 0; [void][int]::TryParse($_, [ref]$n); $n })
    $bParts = @($VersionB -split '\.' | ForEach-Object { $n = 0; [void][int]::TryParse($_, [ref]$n); $n })
    $maxLen = [Math]::Max([Math]::Max($aParts.Count, $bParts.Count), 4)
    for ($i = 0; $i -lt $maxLen; $i++) {
        $va = if ($i -lt $aParts.Count) { $aParts[$i] } else { 0 }
        $vb = if ($i -lt $bParts.Count) { $bParts[$i] } else { 0 }
        if ($va -gt $vb) { return 1 }
        if ($va -lt $vb) { return -1 }
    }
    return 0
}

function Clear-Ps7AppxProxyTemp {
    # PowerShell 7 WinPSCompatSession creates %TEMP%\remoteIpMoProxy_* folders when loading Appx
    if ($PSVersionTable.PSVersion.Major -lt 7) { return }
    try {
        $sessions = @(Get-PSSession -Name 'WinPSCompatSession' -ErrorAction SilentlyContinue)
        if ($sessions.Count -gt 0) {
            $sessions | Remove-PSSession -ErrorAction SilentlyContinue
        }
    } catch {}
    try {
        if (-not [string]::IsNullOrWhiteSpace($env:TEMP) -and (Test-Path -LiteralPath $env:TEMP)) {
            $proxies = @(Get-ChildItem -LiteralPath $env:TEMP -Filter 'remoteIpMoProxy_*' -ErrorAction SilentlyContinue)
            foreach ($px in $proxies) {
                try { Remove-Item -LiteralPath $px.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch {}
            }
        }
    } catch {}
}
