# ============================================================================
# File      : tests/AuditMode.Tests.ps1
# Requires  : Pester 5.3+, Windows PowerShell 5.1 or PowerShell 7.x
# Purpose   : Unit tests for components\*.ps1 of the Audit Mode and Sysprep tools.
#             Every call that would read or change the PC is mocked. The Store
#             policy tests use a throw-away key under HKCU, never the real policy.
# Run       : tests\Invoke-PesterTests.ps1
# ============================================================================

BeforeDiscovery {
    $script:OnWindows = ([Environment]::OSVersion.Platform -eq 'Win32NT')
}

BeforeAll {
    $root = Split-Path -Parent $PSScriptRoot
    $comp = Join-Path $root 'components'
    . (Join-Path $comp 'shared/Toolkit-SafeHelpers.ps1')
    # Same component set and order that Run-Sysprep.cmd embeds, so every function the
    # Sysprep flow calls exists (Pester can only mock a command that exists).
    foreach ($f in @('Common-Helpers.ps1', 'Check-OsAndAuditState.ps1', 'Check-AutopilotReadiness.ps1',
                     'Check-OfflineNetwork.ps1', 'Check-BitLocker.ps1', 'Check-AppxParity.ps1',
                     'Lock-StorePolicy.ps1', 'Decode-SysprepErrors.ps1', 'AuditMode-SysprepReseal.ps1')) {
        . (Join-Path $comp $f)
    }
    $script:OnWindows = ([Environment]::OSVersion.Platform -eq 'Win32NT')
    if ([string]::IsNullOrEmpty($env:SystemRoot)) { $env:SystemRoot = 'C:\Windows' }

    # Console and log stubs (the real ones live in components\shared and draw on screen)
    function Write-ToolkitLog { param($Message, $Color) }
    function Write-ToolkitDebugOnly { param($Message) }
    function Write-AmStoreLockReminder { }
    function Enter-ToolkitSessionGuards { param($AllowScroll, $NonInteractive) }
    function Exit-ToolkitSessionGuards { param([switch]$NoReplay) }
    function Initialize-ToolkitLog { param($PreferredDir, $Prefix, $FallbackFolderName) return '' }
    function Stop-ToolkitLog { param($ExitCode) }
    function Start-ToolkitActivity { param($Name, $TotalSteps) }
    function Stop-ToolkitActivity { param($Result) }
    function Set-ToolkitActivityStep { param($Step, $Label) }
    function Set-ToolkitActivityWaiting { param($Waiting) }
    function Set-ToolkitTaskbarProgress { param($State, $Percent) }
    function Test-ToolkitFreeMemory { param($MinimumMB, $RecommendedMB, $Purpose) }
    function Wait-ToolkitExitKey { param($PausedFlagPath) }
    # The dependency check reads the real PC; these tests cover the Sysprep flow, so it passes.
    function Test-ToolkitDependencies { param([Parameter(ValueFromRemainingArguments)]$Rest) return [pscustomobject]@{ Ok = $true; Blocked = 0; Warnings = 0; Items = @() } }
    function Write-ToolkitDependencyReport { param($Result, [switch]$ShowAll) }
    function Read-ToolkitTypedConfirmation { param($Word, $Prompt, $Details) return $false }
    function Get-CimInstance { param($ClassName, $Namespace, $Filter, $ErrorAction) return @() }
    function Get-AppxProvisionedPackage { param([switch]$Online, $ErrorAction) }
    function Get-AppxPackage { param([switch]$AllUsers, $ErrorAction) }
}

Describe 'Test-AmIsInAuditMode' {
    It 'returns <Expected> for ImageState <State> and AuditBoot <Boot>' -TestCases @(
        @{ State = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_AUDIT'; Boot = 1; Expected = $true }
        @{ State = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_AUDIT'; Boot = 0; Expected = $true }
        @{ State = 'IMAGE_STATE_UNDEPLOYABLE'; Boot = 1; Expected = $true }
        @{ State = 'IMAGE_STATE_UNDEPLOYABLE'; Boot = 0; Expected = $false }
        @{ State = 'IMAGE_STATE_COMPLETE'; Boot = 1; Expected = $false }
        @{ State = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE'; Boot = 0; Expected = $false }
        @{ State = 'UNKNOWN'; Boot = 0; Expected = $false }
    ) {
        Test-AmIsInAuditMode -OsState ([pscustomobject]@{ ImageState = $State; AuditBoot = $Boot }) | Should -Be $Expected
    }
}

Describe 'Test-AmSysprepSealedImageState' {
    It 'treats <State> as sealed = <Expected>' -TestCases @(
        @{ State = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE'; Expected = $true }
        @{ State = 'IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE'; Expected = $true }
        @{ State = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_AUDIT'; Expected = $false }
        @{ State = 'IMAGE_STATE_COMPLETE'; Expected = $false }
        @{ State = ''; Expected = $false }
    ) {
        Test-AmSysprepSealedImageState -ImageState $State | Should -Be $Expected
    }
}

Describe 'Compare-AmVersionStrings' {
    It 'compares <A> with <B> as <Expected>' -TestCases @(
        @{ A = '1.2.3.4'; B = '1.2.3.4'; Expected = 0 }
        @{ A = '1.10.0.0'; B = '1.9.0.0'; Expected = 1 }
        @{ A = '1.2'; B = '1.2.0.1'; Expected = -1 }
        @{ A = 'x.1'; B = '0.1'; Expected = 0 }
    ) {
        Compare-AmVersionStrings -VersionA $A -VersionB $B | Should -Be $Expected
    }
}

Describe 'Test-AmAppxUserEntryInstalled' {
    It 'reads object entries (Windows PowerShell)' {
        Test-AmAppxUserEntryInstalled -Entry ([pscustomobject]@{ InstallState = 'Installed' }) | Should -BeTrue
        Test-AmAppxUserEntryInstalled -Entry ([pscustomobject]@{ InstallState = 'Installed(pending removal)' }) | Should -BeTrue
        Test-AmAppxUserEntryInstalled -Entry ([pscustomobject]@{ InstallState = 'Staged' }) | Should -BeFalse
    }
    It 'reads text entries (PowerShell 7 compatibility session)' {
        Test-AmAppxUserEntryInstalled -Entry 'S-1-5-21-1-2-3-500 [Administrator]: Installed' | Should -BeTrue
        Test-AmAppxUserEntryInstalled -Entry 'S-1-5-21-1-2-3-500 [Administrator]: Installed(pending removal)' | Should -BeTrue
        Test-AmAppxUserEntryInstalled -Entry 'S-1-5-21-1-2-3-500 [Administrator]: Staged' | Should -BeFalse
        Test-AmAppxUserEntryInstalled -Entry $null | Should -BeFalse
    }
}

Describe 'Invoke-AmAppxInventoryInWindowsPowerShell' {
    BeforeEach {
        Mock Test-Path { $true }
        Mock Write-ToolkitDebugOnly { }
    }
    It 'reads the package list that Windows PowerShell 5.1 writes as JSON' {
        Mock Invoke-ToolkitNativeCommand {
            [pscustomobject]@{ ExitCode = 0; Output = @('TKJSON:[{"Name":"A","PackageFullName":"A_1","Version":"1.0","IsFramework":false,"IsResourcePackage":false,"NonRemovable":false,"SignatureKind":"Store","Installed":true},{"Name":"B","PackageFullName":"B_1","Version":"2.0","IsFramework":false,"IsResourcePackage":false,"NonRemovable":false,"SignatureKind":"Store","Installed":false}]') }
        }
        $r = Invoke-AmAppxInventoryInWindowsPowerShell
        $r.Count | Should -Be 2
        $r[0].Name | Should -Be 'A'
        $r[0].Installed | Should -BeTrue
        $r[1].Installed | Should -BeFalse
    }
    It 'reads a single package (JSON object, not array)' {
        Mock Invoke-ToolkitNativeCommand {
            [pscustomobject]@{ ExitCode = 0; Output = @('TKJSON:{"Name":"A","PackageFullName":"A_1","Version":"1.0","IsFramework":false,"IsResourcePackage":false,"NonRemovable":false,"SignatureKind":"Store","Installed":true}') }
        }
        $r = Invoke-AmAppxInventoryInWindowsPowerShell
        @($r).Count | Should -Be 1
        $r[0].Name | Should -Be 'A'
    }
    It 'returns an empty list, not $null, when there are no packages' {
        Mock Invoke-ToolkitNativeCommand { [pscustomobject]@{ ExitCode = 0; Output = @('TKJSON:[]') } }
        $r = Invoke-AmAppxInventoryInWindowsPowerShell
        $null -eq $r | Should -BeFalse
        @($r).Count | Should -Be 0
    }
    It 'returns $null (fall back) when Windows PowerShell fails or writes no result' {
        Mock Invoke-ToolkitNativeCommand { [pscustomobject]@{ ExitCode = 1; Output = @('Import-Module : failed') } }
        $null -eq (Invoke-AmAppxInventoryInWindowsPowerShell) | Should -BeTrue
        Mock Invoke-ToolkitNativeCommand { [pscustomobject]@{ ExitCode = 0; Output = @('nothing') } }
        $null -eq (Invoke-AmAppxInventoryInWindowsPowerShell) | Should -BeTrue
    }
}

Describe 'Get-AmAppxProvisioningState' {
    BeforeEach {
        Mock Import-Module { }
        Mock Invoke-AmAppxInventoryInWindowsPowerShell { $null }
        Mock Get-AppxProvisionedPackage {
            @([pscustomobject]@{ DisplayName = 'Microsoft.WindowsCalculator'; Version = '11.0.0.0' })
        }
    }
    It 'reports a per-user app that is not provisioned, even when PackageUserInformation is text' {
        Mock Get-AppxPackage {
            @([pscustomobject]@{
                Name = 'Contoso.App'; PackageFullName = 'Contoso.App_1.0.0.0_x64__abc'; Version = '1.0.0.0'
                IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'
                PackageUserInformation = @('S-1-5-21-1-2-3-500 [Administrator]: Installed')
            })
        }
        $st = Get-AmAppxProvisioningState -BuildNumber 22631
        $st.QuerySucceeded | Should -BeTrue
        @($st.Mismatches).Count | Should -Be 1
        $st.Mismatches[0] | Should -Match 'Not Provisioned'
        $st.Mismatches[0] | Should -Match 'Remove-AppxPackage -AllUsers'
    }
    It 'reports a user copy newer than the provisioned copy' {
        Mock Get-AppxPackage {
            @([pscustomobject]@{
                Name = 'Microsoft.WindowsCalculator'; PackageFullName = 'Microsoft.WindowsCalculator_11.1.0.0_x64__8w'; Version = '11.1.0.0'
                IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'
                PackageUserInformation = @([pscustomobject]@{ InstallState = 'Installed' })
            })
        }
        @((Get-AmAppxProvisioningState -BuildNumber 19045).Mismatches)[0] | Should -Match 'User 11.1.0.0 > Provisioned 11.0.0.0'
    }
    It 'ignores frameworks, system apps and staged-only packages' {
        Mock Get-AppxPackage {
            @(
                [pscustomobject]@{ Name = 'A'; PackageFullName = 'A_1'; Version = '1.0'; IsFramework = $true; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'; PackageUserInformation = @('x [y]: Installed') }
                [pscustomobject]@{ Name = 'B'; PackageFullName = 'B_1'; Version = '1.0'; IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'System'; PackageUserInformation = @('x [y]: Installed') }
                [pscustomobject]@{ Name = 'C'; PackageFullName = 'C_1'; Version = '1.0'; IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'; PackageUserInformation = @('x [y]: Staged') }
            )
        }
        @((Get-AmAppxProvisioningState -BuildNumber 22631).Mismatches).Count | Should -Be 0
    }
    It 'uses Remove-AppxPackage without -AllUsers before build 17763' {
        Mock Get-AppxPackage {
            @([pscustomobject]@{ Name = 'D'; PackageFullName = 'D_1'; Version = '1.0'; IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'; PackageUserInformation = @('x [y]: Installed') })
        }
        @((Get-AmAppxProvisioningState -BuildNumber 16299).Mismatches)[0] | Should -Not -Match '-AllUsers'
    }
    It 'uses the Windows PowerShell 5.1 package list on PowerShell 7' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        Mock Invoke-AmAppxInventoryInWindowsPowerShell {
            ,@([pscustomobject]@{ Name = 'Contoso.App'; PackageFullName = 'Contoso.App_1_x64__abc'; Version = '1.0'; IsFramework = $false; IsResourcePackage = $false; NonRemovable = $false; SignatureKind = 'Store'; Installed = $true })
        }
        Mock Get-AppxPackage { throw 'must not be called' }
        $st = Get-AmAppxProvisioningState -BuildNumber 22631
        $st.QuerySucceeded | Should -BeTrue
        @($st.Mismatches).Count | Should -Be 1
        Should -Invoke Get-AppxPackage -Times 0 -Exactly
    }
    It 'reports a failed query instead of "no mismatches"' {
        Mock Get-AppxProvisionedPackage { throw 'access denied' }
        $st = Get-AmAppxProvisioningState -BuildNumber 22631
        $st.QuerySucceeded | Should -BeFalse
        $st.ErrorMessage | Should -Match 'access denied'
    }
}

Describe 'Test-AmIsProtectedCleanupPath' {
    It 'protects the log file and the folders that contain it' -Skip:(-not $script:OnWindows) {
        Test-AmIsProtectedCleanupPath -Path 'C:\Windows\Temp\Logs' -ProtectedPaths @('C:\Windows\Temp\Logs\run.log') | Should -BeTrue
        Test-AmIsProtectedCleanupPath -Path 'C:\Windows\Temp\Logs\run.log' -ProtectedPaths @('c:\windows\temp\logs\RUN.LOG') | Should -BeTrue
        Test-AmIsProtectedCleanupPath -Path 'C:\Windows\Temp\Other' -ProtectedPaths @('C:\Windows\Temp\Logs\run.log') | Should -BeFalse
        Test-AmIsProtectedCleanupPath -Path 'C:\Windows\Temp\Log' -ProtectedPaths @('C:\Windows\Temp\Logs\run.log') | Should -BeFalse
    }
}

Describe 'Get-AmSysprepAnswerFileState' -Skip:(-not $script:OnWindows) {
    BeforeEach {
        Mock Get-ToolkitRegValue { return $DefaultValue }
        $win = Join-Path $TestDrive 'Windows'
        $drv = Join-Path $TestDrive 'Drive'
        New-Item -ItemType Directory -Path (Join-Path $win 'Panther') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $win 'System32\Sysprep') -Force | Out-Null
        New-Item -ItemType Directory -Path $drv -Force | Out-Null
    }
    It 'finds nothing on a clean image' {
        $st = Get-AmSysprepAnswerFileState -WinDir $win -SystemDrive $drv
        @($st.Files).Count | Should -Be 0
    }
    It 'finds the cached Panther answer file and its Reseal to Audit setting' {
        $xml = '<unattend xmlns="urn:schemas-microsoft-com:unattend"><settings pass="oobeSystem"><component name="Microsoft-Windows-Deployment"><Reseal><ForceShutdownNow>false</ForceShutdownNow><Mode>Audit</Mode></Reseal></component></settings></unattend>'
        Set-Content -LiteralPath (Join-Path $win 'Panther\Unattend.xml') -Value $xml
        Set-Content -LiteralPath (Join-Path $win 'System32\Sysprep\Unattend.xml') -Value '<unattend><Reseal><Mode>OOBE</Mode></Reseal></unattend>'
        $st = Get-AmSysprepAnswerFileState -WinDir $win -SystemDrive $drv
        @($st.Files).Count | Should -Be 2
        @($st.ResealToAudit).Count | Should -Be 1
        $st.ResealToAudit[0] | Should -Match 'Panther'
    }
    It 'includes the file named by HKLM\SYSTEM\Setup UnattendFile' {
        $script:CustomAnswer = Join-Path $TestDrive 'custom.xml'
        Set-Content -LiteralPath $script:CustomAnswer -Value '<unattend/>'
        Mock Get-ToolkitRegValue { return $script:CustomAnswer } -ParameterFilter { $Name -eq 'UnattendFile' }
        @((Get-AmSysprepAnswerFileState -WinDir $win -SystemDrive $drv).Files) | Should -Contain $script:CustomAnswer
    }
}

Describe 'Store AutoDownload lock and restore' -Skip:(-not $script:OnWindows) {
    BeforeAll {
        $script:StorePolicyKey = 'HKCU:\Software\ToolkitPesterTest\Policies\WindowsStore'
        $script:StoreMarkerKey = 'HKCU:\Software\ToolkitPesterTest\Marker'
    }
    BeforeEach {
        Remove-Item -LiteralPath 'HKCU:\Software\ToolkitPesterTest' -Recurse -Force -ErrorAction SilentlyContinue
    }
    AfterAll {
        Remove-Item -LiteralPath 'HKCU:\Software\ToolkitPesterTest' -Recurse -Force -ErrorAction SilentlyContinue
    }
    It 'locks, survives a second Start run, and removes everything when there was no value' {
        Set-AmStoreAutoDownloadLock | Should -BeTrue
        Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' | Should -Be 2
        Get-AmStoreLockMarker | Should -Be -1
        Set-AmStoreAutoDownloadLock | Should -BeTrue
        Get-AmStoreLockMarker | Should -Be -1
        Remove-AmStoreAutoDownloadLock | Should -BeTrue
        Test-Path -LiteralPath $script:StorePolicyKey | Should -BeFalse
        Test-Path -LiteralPath $script:StoreMarkerKey | Should -BeFalse
    }
    It 'puts back a value <Prev> that the image already had' -TestCases @(@{ Prev = 4 }, @{ Prev = 2 }) {
        New-Item -Path $script:StorePolicyKey -Force | Out-Null
        New-ItemProperty -Path $script:StorePolicyKey -Name 'AutoDownload' -Value $Prev -PropertyType DWord -Force | Out-Null
        Set-AmStoreAutoDownloadLock | Should -BeTrue
        Set-AmStoreAutoDownloadLock | Should -BeTrue
        Get-AmStoreLockMarker | Should -Be $Prev
        Remove-AmStoreAutoDownloadLock | Should -BeTrue
        Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' | Should -Be $Prev
        Test-Path -LiteralPath $script:StoreMarkerKey | Should -BeFalse
    }
    It 'keeps other policy values in the WindowsStore key' {
        New-Item -Path $script:StorePolicyKey -Force | Out-Null
        New-ItemProperty -Path $script:StorePolicyKey -Name 'RemoveWindowsStore' -Value 0 -PropertyType DWord -Force | Out-Null
        Set-AmStoreAutoDownloadLock | Should -BeTrue
        Remove-AmStoreAutoDownloadLock | Should -BeTrue
        Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'RemoveWindowsStore' | Should -Be 0
        Get-ToolkitRegValue -Path $script:StorePolicyKey -Name 'AutoDownload' | Should -BeNullOrEmpty
    }
}

Describe 'Invoke-AmSysprepReseal (Mode 1, everything mocked)' {
    BeforeEach {
        $env:TOOLKIT_NONINTERACTIVE = '0'
        $env:TOOLKIT_ALLOW_SCROLL = '1'
        $env:SCRIPT_DIR = $TestDrive
        $global:TOOLKIT_EXIT_CODE = $null
        $script:ImageAfter = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_OOBE'
        Mock Get-AmOsAndAuditState {
            [pscustomobject]@{ Caption = 'Windows 11 Pro'; OsFamily = 'Windows 11'; DisplayVersion = '24H2'; BuildNumber = 26100
                EditionID = 'Professional'; Architecture = '64-bit'; PartOfDomain = $false; ImageState = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_AUDIT'
                AuditBoot = 1; GeneralizationState = 7; CleanupState = 2; IsUpgradedOs = $false; IsLocalSystem = $false }
        }
        Mock Get-AmEntraAndMdmEnrollmentState { [pscustomobject]@{ AzureAdJoined = $false; DomainJoined = $false; WorkplaceJoined = $false; MdmEnrolled = $false; MdmProviders = @() } }
        Mock Get-AmPendingRebootAndServicingState { [pscustomobject]@{ RebootPending = $false; PendingReasons = @(); ActiveLocks = @(); HasPendingFileRename = $false; SystemDrive = 'C:'; FreeSpaceGb = 50 } }
        Mock Get-AmFixedVolumeBitLockerState { [pscustomobject]@{ AllDecrypted = $true; EncryptedVolumes = @(); TierUsed = 'Test' } }
        Mock Get-AmAutopilotPreProvisionReadiness { [pscustomobject]@{ EditionSupported = $true; TpmPresent = $true; TpmReady = $true; Tpm20 = $true; TpmSpecVersion = '2.0'
            FirmwareType = 'UEFI'; SecureBootEnabled = $true; Has2023Cert = $true; Uefi2023Status = 'Updated'; ExtraLocalUsers = @(); StrayProfiles = @()
            PolicyWarnings = @(); WinReEnabled = $true; HasAutopilotJson = $false; ThirdPartyAv = @() } }
        Mock Get-AmAppxProvisioningState { [pscustomobject]@{ QuerySucceeded = $true; Mismatches = @(); ErrorMessage = '' } }
        Mock Test-AmOfflineNetworkState { [pscustomobject]@{ IsOffline = $true; ActiveAdapters = @(); RoutedAdapters = @(); TierUsed = 'Test' } }
        Mock Get-AmSysprepAnswerFileState { [pscustomobject]@{ Files = @(); ResealToAudit = @() } }
        Mock Read-Host { '1' }
        Mock Read-ToolkitTypedConfirmation { $true }
        Mock Remove-AmStoreAutoDownloadLock { $true }
        Mock Set-AmStoreAutoDownloadLock { $true }
        Mock Get-Process { @() }
        Mock Clear-AmPs7AppxProxyTemp { }
        Mock Invoke-AmPreGeneralizeCleanup { }
        Mock Test-Path { $true } -ParameterFilter { $LiteralPath -like '*sysprep.exe' }
        Mock Start-Process { [pscustomobject]@{ ExitCode = 0 } }
        Mock Test-AmNewSysprepErrorLog { $false }
        Mock Get-AmSysprepErrorDiagnosis { 'diag' }
        Mock Get-ToolkitRegValue { $script:ImageAfter } -ParameterFilter { $Name -eq 'ImageState' }
    }

    It 'seals cleanly: exit 0, lock removed once, not put back' {
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 0
        Should -Invoke Remove-AmStoreAutoDownloadLock -Times 1 -Exactly
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 0 -Exactly
        Should -Invoke Start-Process -Times 1 -Exactly -ParameterFilter { $ArgumentList -eq '/oobe /shutdown' }
    }
    It 'puts the Store lock back when sysprep.exe returns non-zero (exit 10)' {
        Mock Start-Process { [pscustomobject]@{ ExitCode = 1 } }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 10
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 1 -Exactly
    }
    It 'returns 9 and puts the lock back when ImageState still shows Audit Mode' {
        $script:ImageAfter = 'IMAGE_STATE_SPECIALIZE_RESEAL_TO_AUDIT'
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 9
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 1 -Exactly
    }
    It 'does not put the lock back when ImageState cannot be read after a clean exit' {
        $script:ImageAfter = ''
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 0
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 0 -Exactly
    }
    It 'returns 9 without putting the lock back when setuperr.log has errors but the PC is sealed' {
        Mock Test-AmNewSysprepErrorLog { $true }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 9
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 0 -Exactly
    }
    It 'changes nothing when sysprep.exe is missing (exit 8)' {
        Mock Test-Path { $false } -ParameterFilter { $LiteralPath -like '*sysprep.exe' }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 8
        Should -Invoke Remove-AmStoreAutoDownloadLock -Times 0 -Exactly
        Should -Invoke Start-Process -Times 0 -Exactly
    }
    It 'puts the lock back when an error stops the run after the lock was removed' {
        Mock Start-Process { throw 'stopped' }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 1
        Should -Invoke Set-AmStoreAutoDownloadLock -Times 1 -Exactly
    }
    It 'cancels with exit 0 and no change when SYSPREP is not typed' {
        Mock Read-ToolkitTypedConfirmation { $false }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 0
        Should -Invoke Remove-AmStoreAutoDownloadLock -Times 0 -Exactly
    }
    It 'blocks with exit 2 before any change when the PC is not in Audit Mode' {
        Mock Get-AmOsAndAuditState {
            [pscustomobject]@{ Caption = 'Windows 11 Pro'; OsFamily = 'Windows 11'; DisplayVersion = '24H2'; BuildNumber = 26100
                EditionID = 'Professional'; Architecture = '64-bit'; PartOfDomain = $false; ImageState = 'IMAGE_STATE_COMPLETE'
                AuditBoot = 0; GeneralizationState = 7; CleanupState = 2; IsUpgradedOs = $false; IsLocalSystem = $false }
        }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 2
        Should -Invoke Read-Host -Times 0 -Exactly
        Should -Invoke Remove-AmStoreAutoDownloadLock -Times 0 -Exactly
    }
    It 'never starts Sysprep with /NonInteractive' {
        $env:TOOLKIT_NONINTERACTIVE = '1'
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 0
        Should -Invoke Start-Process -Times 0 -Exactly
        $env:TOOLKIT_NONINTERACTIVE = '0'
    }
    It 'blocks Mode 2 with exit 2 when Store app mismatches exist' {
        Mock Read-Host { '2' }
        Mock Get-AmAppxProvisioningState { [pscustomobject]@{ QuerySucceeded = $true; Mismatches = @('X_1 [Not Provisioned]'); ErrorMessage = '' } }
        Invoke-AmSysprepReseal
        $global:TOOLKIT_EXIT_CODE | Should -Be 2
        Should -Invoke Start-Process -Times 0 -Exactly
    }
}
