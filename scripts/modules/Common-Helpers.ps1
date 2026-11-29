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

    if ($null -eq $InputObject) {
        return $DefaultValue
    }

    $prop = $InputObject.PSObject.Properties[$PropertyName]
    if ($null -ne $prop -and $null -ne $prop.Value) {
        return $prop.Value
    }

    return $DefaultValue
}

function Get-OsVersionInfo {
    $cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue

    $os = $null
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    } catch {
        $os = $null
    }

    $caption = [string](Get-SafeProperty -InputObject $os -PropertyName 'Caption' -DefaultValue '')
    if ([string]::IsNullOrWhiteSpace($caption)) {
        $caption = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ProductName' -DefaultValue 'Microsoft Windows')
    }

    $editionId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'EditionID' -DefaultValue 'Unknown')
    $displayVer = [string](Get-SafeProperty -InputObject $cv -PropertyName 'DisplayVersion' -DefaultValue '')
    $releaseId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ReleaseId' -DefaultValue '')

    $cimBuild = [string](Get-SafeProperty -InputObject $os -PropertyName 'BuildNumber' -DefaultValue ([string][System.Environment]::OSVersion.Version.Build))
    $buildStr = [string](Get-SafeProperty -InputObject $cv -PropertyName 'CurrentBuildNumber' -DefaultValue $cimBuild)

    $buildInt = 0
    if (-not [int]::TryParse($buildStr, [ref]$buildInt)) {
        $buildInt = [System.Environment]::OSVersion.Version.Build
    }

    $featureVersion = if (-not [string]::IsNullOrWhiteSpace($displayVer)) {
        $displayVer
    } elseif (-not [string]::IsNullOrWhiteSpace($releaseId)) {
        $releaseId
    } else {
        'Build-' + $buildInt
    }

    $arch = [string](Get-SafeProperty -InputObject $os -PropertyName 'OSArchitecture' -DefaultValue $env:PROCESSOR_ARCHITECTURE)

    return [PSCustomObject]@{
        Caption        = $caption
        EditionID      = $editionId
        FeatureVersion = $featureVersion
        BuildNumber    = $buildInt
        Architecture   = $arch
        SystemDrive    = $env:SystemDrive
    }
}

function Write-GateStatus {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('PASS', 'WARN', 'BLOCKED', 'INFO', 'ERROR')]
        [string]$Level,
        [Parameter(Mandatory = $true)]
        [string]$Message
    )

    $color = switch ($Level) {
        'PASS'    { 'Green' }
        'WARN'    { 'Yellow' }
        'BLOCKED' { 'Red' }
        'ERROR'   { 'Red' }
        'INFO'    { 'Gray' }
    }

    Write-Host ('[' + $Level + '] ' + $Message) -ForegroundColor $color
}
