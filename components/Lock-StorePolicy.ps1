# ============================================================================
# Component : Lock-StorePolicy
# Version   : 3.7.0
# Requires  : Windows PowerShell 5.1 or PowerShell 7.x, Set-StrictMode 2.0 safe
# Depends on: components/shared/Toolkit-SafeHelpers.ps1, Toolkit-Log.ps1
# Purpose   : Temporary Store AutoDownload=2 lock & zero-tattoo cleanup for Intune.
#             3.4.0: what was there before the lock (an AutoDownload value that the
#             image sets on purpose, or no value) is remembered under
#             HKLM\SOFTWARE\AuditModeSysprepToolkit, PreviousStoreAutoDownload
#             (-1 = no value), and put back on removal instead of always deleting.
#             The marker key is removed again, so nothing is left behind.
# ============================================================================
Set-StrictMode -Version 2.0

$script:StorePolicyKey  = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'
$script:StoreMarkerKey  = 'HKLM:\SOFTWARE\AuditModeSysprepToolkit'
$script:StoreMarkerName = 'PreviousStoreAutoDownload'

function Get-AmStoreLockMarker {
    # Returns $null when no marker exists, -1 when AutoDownload had no value before the
    # lock, otherwise the AutoDownload value that was set before this toolkit locked it.
    $raw = Get-ToolkitRegValue -Path $script:StoreMarkerKey -Name $script:StoreMarkerName -DefaultValue $null
    if ($null -eq $raw) { return $null }
    $n = 0
    if ([int]::TryParse([string]$raw, [ref]$n)) { return $n }
    return $null
}

function Remove-AmStoreLockMarker {
    try {
        if (Test-Path -LiteralPath $script:StoreMarkerKey) {
            Remove-Item -LiteralPath $script:StoreMarkerKey -Recurse -Force -ErrorAction Stop
        }
    } catch { if (Get-Command Write-ToolkitDebugOnly -ErrorAction Ignore) { Write-ToolkitDebugOnly ('[DEBUG] Remove-AmStoreLockMarker: ' + $_.Exception.Message) } }
}

function Set-AmStoreAutoDownloadLock {
    try {
        # Record, once, what was there before this toolkit locked the Store: the earlier
        # AutoDownload value, or -1 for "no value". A second run of the Start script finds
        # the marker and leaves it alone, so it never records its own lock as "earlier".
        if ($null -eq (Get-AmStoreLockMarker)) {
            $existing = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            $prev = -1
            if ($null -ne $existing) {
                $n = 0
                if ([int]::TryParse([string]$existing, [ref]$n)) { $prev = $n }
            }
            if (-not (Test-Path -LiteralPath $script:StoreMarkerKey)) {
                New-Item -Path $script:StoreMarkerKey -Force -ErrorAction Stop | Out-Null
            }
            New-ItemProperty -Path $script:StoreMarkerKey -Name $script:StoreMarkerName -Value $prev -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            if ($prev -ge 0) {
                Write-ToolkitLog ('[INFO] Store AutoDownload was already ' + $prev + ' before this run; Run-Sysprep.cmd puts that value back instead of deleting it.') 'DarkCyan'
            }
        }
        if (-not (Test-Path -LiteralPath $script:StorePolicyKey)) {
            New-Item -Path $script:StorePolicyKey -Force -ErrorAction Stop | Out-Null
        }
        New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
        $verify = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -ne $verify -and [int]$verify -eq 2)
    } catch {
        return $false
    }
}

function Write-AmStoreLockReminder {
    # Warn when the temporary lock is still set and this run will not remove it
    # (blocked, cancelled or /NonInteractive). Otherwise the deployed PC would keep
    # Microsoft Store automatic app updates disabled.
    $current = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
    if ($null -eq $current) { return }
    Write-ToolkitLog ('[REMINDER] Store AutoDownload=' + $current + ' is still set under HKLM\SOFTWARE\Policies\Microsoft\WindowsStore.') 'Yellow'
    Write-ToolkitLog '           Run-Sysprep.cmd removes it automatically when it launches sysprep.exe. If you seal any other way,' 'Yellow'
    Write-ToolkitLog '           delete that value first or the deployed PC keeps Store automatic app updates turned off.' 'Yellow'
    $prev = Get-AmStoreLockMarker
    if ($null -ne $prev -and $prev -ge 0) {
        Write-ToolkitLog ('           (It was ' + $prev + ' before the Start script: set it back to ' + $prev + ' instead of deleting it, then delete HKLM\SOFTWARE\AuditModeSysprepToolkit.)') 'Yellow'
    } elseif ($null -ne $prev) {
        Write-ToolkitLog '           Also delete the helper key HKLM\SOFTWARE\AuditModeSysprepToolkit.' 'Yellow'
    }
}

function Remove-AmStoreAutoDownloadLock {
    # Removes the temporary lock. When the Start script recorded an earlier value, that
    # value is written back instead. Returns $true when the result is verified.
    try {
        $prev = Get-AmStoreLockMarker
        if ($null -ne $prev -and $prev -ge 0) {
            if (-not (Test-Path -LiteralPath $script:StorePolicyKey)) {
                New-Item -Path $script:StorePolicyKey -Force -ErrorAction Stop | Out-Null
            }
            New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value $prev -PropertyType DWord -Force -ErrorAction Stop | Out-Null
            $check = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            $ok = ($null -ne $check -and [int]$check -eq $prev)
            if ($ok) {
                Remove-AmStoreLockMarker
                Write-ToolkitLog ('[INFO] Store AutoDownload restored to its earlier value ' + $prev + ' (it was set before the Start script).') 'DarkCyan'
            }
            return $ok
        }

        if (Test-Path -LiteralPath $script:StorePolicyKey) {
            $existing = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
            if ($null -ne $existing) {
                Remove-ItemProperty -LiteralPath $script:StorePolicyKey -Name 'AutoDownload' -Force -ErrorAction Stop
            }

            # Remove the empty WindowsStore parent key if no other values or subkeys remain (zero Intune tattoo)
            $keyItem = Get-Item -LiteralPath $script:StorePolicyKey -ErrorAction SilentlyContinue
            if ($null -ne $keyItem) {
                $valNames = @($keyItem.GetValueNames())
                $subNames = @($keyItem.GetSubKeyNames())
                if ($valNames.Count -eq 0 -and $subNames.Count -eq 0) {
                    Remove-Item -LiteralPath $script:StorePolicyKey -Force -ErrorAction SilentlyContinue
                }
            }
        }
        Remove-AmStoreLockMarker

        $after = Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -eq $after)
    } catch {
        return $false
    }
}
