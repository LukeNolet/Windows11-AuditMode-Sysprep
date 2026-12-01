# Lock-StorePolicy.ps1 - Temporary Store AutoDownload=2 lock & zero-tattoo cleanup for Intune (v3.1.1)
Set-StrictMode -Version 2.0

$script:StorePolicyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore'

function Set-StoreAutoDownloadLock {
    try {
        if (-not (Test-Path -LiteralPath $script:StorePolicyKey)) {
            New-Item -Path $script:StorePolicyKey -Force -ErrorAction Stop | Out-Null
        }
        New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value 2 -PropertyType DWord -Force -ErrorAction Stop | Out-Null
        $verify = Get-RegVal -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -ne $verify -and [int]$verify -eq 2)
    } catch {
        return $false
    }
}

function Write-StoreLockReminder {
    # Warn when the temporary lock is still set and this run will not remove it
    # (blocked, cancelled or /NonInteractive). Otherwise the deployed PC would keep
    # Microsoft Store automatic app updates disabled.
    $current = Get-RegVal -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
    if ($null -eq $current) { return }
    Write-ToolkitLog ('[REMINDER] Store AutoDownload=' + $current + ' is still set under HKLM\SOFTWARE\Policies\Microsoft\WindowsStore.') 'Yellow'
    Write-ToolkitLog '           Run-Sysprep.cmd removes it automatically when it launches sysprep.exe. If you seal any other way,' 'Yellow'
    Write-ToolkitLog '           delete that value first or the deployed PC keeps Store automatic app updates turned off.' 'Yellow'
}

function Remove-StoreAutoDownloadLock {
    try {
        if (Test-Path -LiteralPath $script:StorePolicyKey) {
            $existing = Get-RegVal -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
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

        $after = Get-RegVal -Path $script:StorePolicyKey -Name 'AutoDownload' -DefaultValue $null
        return ($null -eq $after)
    } catch {
        return $false
    }
}
