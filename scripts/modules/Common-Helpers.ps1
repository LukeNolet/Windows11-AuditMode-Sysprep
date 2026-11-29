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
    if ($null -ne $prop) {
        return $prop.Value
    }

    return $DefaultValue
}

function Get-OsVersionInfo {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    $cv = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue

    $editionId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'EditionID' -DefaultValue 'Unknown')
    $displayVer = [string](Get-SafeProperty -InputObject $cv -PropertyName 'DisplayVersion' -DefaultValue '')
    $releaseId = [string](Get-SafeProperty -InputObject $cv -PropertyName 'ReleaseId' -DefaultValue '')
    $buildStr = [string](Get-SafeProperty -InputObject $cv -PropertyName 'CurrentBuildNumber' -DefaultValue $os.BuildNumber)

    $buildInt = 0
    [void][int]::TryParse($buildStr, [ref]$buildInt)

    $featureVersion = if (-not [string]::IsNullOrWhiteSpace($displayVer)) {
        $displayVer
    } elseif (-not [string]::IsNullOrWhiteSpace($releaseId)) {
        $releaseId
    } else {
        'Build-' + $buildStr
    }

    $arch = [string](Get-SafeProperty -InputObject $os -PropertyName 'OSArchitecture' -DefaultValue $env:PROCESSOR_ARCHITECTURE)

    return [PSCustomObject]@{
        Caption        = [string]$os.Caption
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
