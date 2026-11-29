Set-StrictMode -Version 2.0

function Test-OfflineNetworkGate {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('AuditStart', 'PreSysprep')]
        [string]$Mode
    )

    $localSwitchPattern = 'vEthernet|Hyper-V Virtual Ethernet|WSL|Loopback|VirtualBox Host-Only|VMware Network Adapter VMnet'
    $activeBlockers = New-Object System.Collections.Generic.List[string]
    $allAdapters = @()

    try {
        $allAdapters = @(Get-NetAdapter -ErrorAction Stop)
    } catch {
        $allAdapters = @()
    }

    $adapterByIndex = @{}
    foreach ($adapter in $allAdapters) {
        $idx = Get-SafeProperty -InputObject $adapter -PropertyName 'ifIndex' -DefaultValue $null
        if ($null -eq $idx) {
            $idx = Get-SafeProperty -InputObject $adapter -PropertyName 'InterfaceIndex' -DefaultValue $null
        }
        if ($null -ne $idx) {
            $adapterByIndex[[int]$idx] = $adapter
        }
    }

    # 1. Check physical adapters that are currently Up
    try {
        $physUp = @(Get-NetAdapter -Physical -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })
        foreach ($nic in $physUp) {
            $desc = [string](Get-SafeProperty -InputObject $nic -PropertyName 'InterfaceDescription' -DefaultValue '')
            $activeBlockers.Add('Physical NIC Up: ' + $nic.Name + ' (' + $desc + ')')
        }
    } catch {
        # Some minimal or VM environments do not return physical adapters via -Physical
    }

    # 2. Correlate active default routes (0.0.0.0/0 and ::/0) with adapter metadata
    $checkedRoutes = $false
    try {
        $routes = @(
            Get-NetRoute -ErrorAction Stop |
                Where-Object {
                    ($_.DestinationPrefix -eq '0.0.0.0/0' -or $_.DestinationPrefix -eq '::/0') -and
                    $_.NextHop -ne '0.0.0.0' -and $_.NextHop -ne '::'
                }
        )
        $checkedRoutes = $true

        foreach ($route in $routes) {
            $ifIdx = [int](Get-SafeProperty -InputObject $route -PropertyName 'InterfaceIndex' -DefaultValue -1)
            $alias = [string](Get-SafeProperty -InputObject $route -PropertyName 'InterfaceAlias' -DefaultValue '')
            $desc = ''
            $isUp = $true

            if ($adapterByIndex.ContainsKey($ifIdx)) {
                $ad = $adapterByIndex[$ifIdx]
                $alias = [string]$ad.Name
                $desc = [string](Get-SafeProperty -InputObject $ad -PropertyName 'InterfaceDescription' -DefaultValue '')
                $isUp = ($ad.Status -eq 'Up')
            }

            if (-not $isUp) {
                continue
            }

            # Skip local-only host virtual switches unless they carry an external gateway
            if (($alias -match $localSwitchPattern -or $desc -match $localSwitchPattern) -and $route.NextHop -match '^(127\.|169\.254\.|fe80:)') {
                continue
            }

            $activeBlockers.Add('Routed Gateway (' + $route.DestinationPrefix + ' -> ' + $route.NextHop + ') via ' + $alias + $(if ($desc) { ' (' + $desc + ')' } else { '' }))
        }
    } catch {
        $checkedRoutes = $false
    }

    # 3. Tier 2 CIM fallback if NetTCPIP cmdlets are unavailable
    $checkedCim = $false
    if (-not $checkedRoutes) {
        try {
            $cimConfigs = @(
                Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = True' -ErrorAction Stop |
                    Where-Object { $null -ne $_.DefaultIPGateway -and @($_.DefaultIPGateway).Count -gt 0 }
            )
            $checkedCim = $true
            foreach ($cfg in $cimConfigs) {
                $gw = (@($cfg.DefaultIPGateway) -join ', ')
                $activeBlockers.Add('Default IP Gateway (' + $gw + ') via ' + $cfg.Description)
            }
        } catch {
            $checkedCim = $false
        }
    }

    # 4. Tier 3 .NET NetworkInterface fallback if both NetTCPIP and CIM are unavailable
    if (-not $checkedRoutes -and -not $checkedCim) {
        try {
            $netIfs = @([System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces())
            foreach ($ni in $netIfs) {
                if ($ni.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) {
                    continue
                }
                if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback -or
                    $ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Tunnel) {
                    continue
                }
                $ipProps = $ni.GetIPProperties()
                $gws = @($ipProps.GatewayAddresses | ForEach-Object { $_.Address.ToString() } | Where-Object { $_ -ne '0.0.0.0' -and $_ -ne '::' })
                if ($gws.Count -gt 0) {
                    if (($ni.Name -match $localSwitchPattern -or $ni.Description -match $localSwitchPattern) -and
                        (@($gws | Where-Object { $_ -notmatch '^(127\.|169\.254\.|fe80:)' }).Count -eq 0)) {
                        continue
                    }
                    $activeBlockers.Add('Active Gateway (' + ($gws -join ', ') + ') via ' + $ni.Name + ' (' + $ni.Description + ')')
                }
            }
        } catch {
            Write-GateStatus -Level 'WARN' -Message 'Unable to query network adapters via NetTCPIP, CIM, or .NET; verify physical disconnect manually.'
        }
    }

    if ($activeBlockers.Count -gt 0) {
        Write-GateStatus -Level 'BLOCKED' -Message 'Active network connection or routed gateway detected! Disconnect BEFORE proceeding.'
        foreach ($item in ($activeBlockers | Select-Object -Unique)) {
            Write-Host ('          - ' + $item) -ForegroundColor Yellow
        }
        Write-Host '          WHY THIS MATTERS : Online connectivity lets Microsoft Store update per-user AppX' -ForegroundColor Gray
        Write-Host '                             packages, causing Sysprep generalization error 0x80073cf2.' -ForegroundColor Gray
        Write-Host '          ACTION REQUIRED  : 1. Unplug Ethernet / USB-C dock cable (or disconnect VM NIC).' -ForegroundColor Cyan
        Write-Host '                             2. Turn OFF Wi-Fi (or enable Airplane Mode).' -ForegroundColor Cyan
        Write-Host '                             3. Re-run this script to verify offline isolation.' -ForegroundColor Cyan
        return 2
    }

    Write-GateStatus -Level 'PASS' -Message 'Network is disconnected (no active physical NIC or routed default gateway).'
    return 0
}
