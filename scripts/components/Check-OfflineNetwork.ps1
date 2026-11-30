# Check-OfflineNetwork.ps1 - 3-tier correlated offline network verification (v3.1.0)
Set-StrictMode -Version 2.0

function Test-OfflineNetworkState {
    $activeAdapters = @()
    $routedAdapters = @()
    $tierUsed       = 'None'

    # Tier 1: Get-NetAdapter -Physical + Get-NetRoute correlated by InterfaceIndex (IPv4-only safe)
    if ((Get-Command -Name 'Get-NetAdapter' -ErrorAction SilentlyContinue) -and
        (Get-Command -Name 'Get-NetRoute' -ErrorAction SilentlyContinue)) {
        try {
            $t1Active = @()
            $t1Routed = @()
            $physUp = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object {
                [string](Get-SafeProperty -InputObject $_ -PropertyName 'Status' -DefaultValue '') -eq 'Up'
            })
            foreach ($nic in $physUp) {
                $nName = [string](Get-SafeProperty -InputObject $nic -PropertyName 'Name' -DefaultValue 'PhysicalNIC')
                if ($t1Active -notcontains $nName) { $t1Active += $nName }
            }

            $allRoutes = @(Get-NetRoute -ErrorAction Stop | Where-Object {
                $dp = [string](Get-SafeProperty -InputObject $_ -PropertyName 'DestinationPrefix' -DefaultValue '')
                $nh = [string](Get-SafeProperty -InputObject $_ -PropertyName 'NextHop' -DefaultValue '')
                (($dp -eq '0.0.0.0/0') -or ($dp -eq '::/0')) -and ($nh -ne '0.0.0.0') -and ($nh -ne '::')
            })

            if ($allRoutes.Count -gt 0) {
                $allNics = @(Get-NetAdapter -ErrorAction SilentlyContinue)
                $nicByIdx = @{}
                foreach ($a in $allNics) {
                    $idx = Get-SafeProperty -InputObject $a -PropertyName 'ifIndex' -DefaultValue $null
                    if ($null -ne $idx) { $nicByIdx[[int]$idx] = $a }
                }
                foreach ($rt in $allRoutes) {
                    $ifIdx = Get-SafeProperty -InputObject $rt -PropertyName 'ifIndex' -DefaultValue $null
                    if ($null -eq $ifIdx) { continue }
                    if ($nicByIdx.ContainsKey([int]$ifIdx)) {
                        $matched = $nicByIdx[[int]$ifIdx]
                        $mName = [string](Get-SafeProperty -InputObject $matched -PropertyName 'Name' -DefaultValue '')
                        $mDesc = [string](Get-SafeProperty -InputObject $matched -PropertyName 'InterfaceDescription' -DefaultValue '')
                        $mStat = [string](Get-SafeProperty -InputObject $matched -PropertyName 'Status' -DefaultValue '')
                        if ($mStat -ne 'Up') { continue }
                        # Ignore local-only Hyper-V / WSL / Loopback virtual switches
                        if ($mName -match 'vEthernet.*(WSL|Default Switch)|Loopback' -or $mDesc -match 'Loopback') { continue }
                        if ($t1Routed -notcontains $mName) { $t1Routed += $mName }
                        if ($t1Active -notcontains $mName) { $t1Active += $mName }
                    }
                }
            }
            $activeAdapters = @($t1Active)
            $routedAdapters = @($t1Routed)
            $tierUsed = 'Tier1-NetAdapter-NetRoute'
        } catch {}
    }

    # Tier 2: CIM Win32_NetworkAdapterConfiguration fallback
    if ($tierUsed -eq 'None') {
        try {
            $cfgs = @(Get-CimInstance -ClassName 'Win32_NetworkAdapterConfiguration' -Filter 'IPEnabled = True' -ErrorAction Stop)
            foreach ($c in $cfgs) {
                $gws = @(Get-SafeProperty -InputObject $c -PropertyName 'DefaultIPGateway' -DefaultValue @())
                if ($gws.Count -gt 0) {
                    $desc = [string](Get-SafeProperty -InputObject $c -PropertyName 'Description' -DefaultValue 'ActiveNIC')
                    if ($desc -notmatch 'Loopback') {
                        if ($activeAdapters -notcontains $desc) { $activeAdapters += $desc }
                        if ($routedAdapters -notcontains $desc) { $routedAdapters += $desc }
                    }
                }
            }
            $tierUsed = 'Tier2-CIM-NetworkAdapterConfig'
        } catch {}
    }

    # Tier 3: .NET NetworkInterface fallback
    if ($tierUsed -eq 'None') {
        try {
            $netIfs = @([System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces())
            foreach ($ni in $netIfs) {
                if ($ni.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
                if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback) { continue }
                if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Tunnel) { continue }
                $ipProps = $ni.GetIPProperties()
                if ($null -ne $ipProps -and $ipProps.GatewayAddresses.Count -gt 0) {
                    $validGws = @($ipProps.GatewayAddresses | Where-Object {
                        $null -ne $_.Address -and $_.Address.ToString() -ne '0.0.0.0' -and $_.Address.ToString() -ne '::'
                    })
                    if ($validGws.Count -gt 0) {
                        $activeAdapters += $ni.Name
                        $routedAdapters += $ni.Name
                    }
                }
            }
            $tierUsed = 'Tier3-DotNet-NetworkInterface'
        } catch {}
    }

    return [PSCustomObject]@{
        IsOffline      = ($activeAdapters.Count -eq 0)
        ActiveAdapters = @($activeAdapters)
        RoutedAdapters = @($routedAdapters)
        TierUsed       = $tierUsed
    }
}
