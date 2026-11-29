Set-StrictMode -Version 2.0

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('AuditStart', 'PreSysprep')]
    [string]$Mode
)

$moduleRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

. (Join-Path $moduleRoot 'Common-Helpers.ps1')
. (Join-Path $moduleRoot 'Check-OfflineNetwork.ps1')
. (Join-Path $moduleRoot 'Check-OsAndEdition.ps1')
. (Join-Path $moduleRoot 'Check-AuditIdentity.ps1')
. (Join-Path $moduleRoot 'Check-BitLocker.ps1')
. (Join-Path $moduleRoot 'Check-ServicingAndDisk.ps1')
. (Join-Path $moduleRoot 'Check-AppxParity.ps1')
. (Join-Path $moduleRoot 'Check-FirmwareAndSecurity.ps1')

$osInfo = Get-OsVersionInfo

if ($Mode -eq 'AuditStart') {
    Write-Host '[STEP 2/8] Verifying network is disconnected (NO INTERNET / NO ROUTED IP)...'
    $rc = Test-OfflineNetworkGate -Mode 'AuditStart'
    if ($rc -ne 0) { exit $rc }

    Write-Host '[STEP 3/8] Verifying Windows 10/11 edition, build, and upgrade eligibility...'
    $rc = Test-OsAndEditionGate -Mode 'AuditStart' -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }

    Write-Host '[STEP 4/8] Checking interactive Admin, Workgroup/Entra ID, Audit Mode, BitLocker, Profiles & AppX...'
    $rc = Test-AuditAndIdentityGate -Mode 'AuditStart' -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }
    $rc = Test-BitLockerGate -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }
    $rc = Test-AppxParityGate -Mode 'AuditStart' -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }

    Write-Host '[STEP 5/8] Checking servicing locks, pending reboots, and free disk space...'
    $rc = Test-ServicingAndDiskGate -Mode 'AuditStart' -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }

    Write-Host '[STEP 6/8] Verifying UEFI Secure Boot (2011/2023 keys) and TPM SpecVersion...'
    $rc = Test-FirmwareAndTpmCheck -OsInfo $osInfo
    if ($rc -ne 0) { exit $rc }

    Write-Host '[STEP 7/8] Checking for third-party endpoint security agents...'
    $rc = Test-SecurityAgentGate -Mode 'AuditStart'
    if ($rc -ne 0) { exit $rc }

    exit 0
}

# PreSysprep mode: strict 1:1 parity gates before cleanup and sysprep.exe
Write-Host '[CHECK 1/8] Verifying OS edition, interactive Admin, Workgroup/Entra ID, Audit Mode & Profiles...'
$rc = Test-OsAndEditionGate -Mode 'PreSysprep' -OsInfo $osInfo
if ($rc -ne 0) { exit $rc }
$rc = Test-AuditAndIdentityGate -Mode 'PreSysprep' -OsInfo $osInfo
if ($rc -ne 0) { exit $rc }

Write-Host '[CHECK 2/8] Verifying network is physically disconnected (NO INTERNET / NO ROUTED IP)...'
$rc = Test-OfflineNetworkGate -Mode 'PreSysprep'
if ($rc -ne 0) { exit 7 }

Write-Host '[CHECK 3/8] Verifying all fixed volumes are FullyDecrypted (BdeSysprep 0x80310039 gate)...'
$rc = Test-BitLockerGate -OsInfo $osInfo
if ($rc -ne 0) { exit $rc }

Write-Host '[CHECK 4/8] Checking servicing locks, free disk space, and pending reboots...'
$rc = Test-ServicingAndDiskGate -Mode 'PreSysprep' -OsInfo $osInfo
if ($rc -ne 0) { exit $rc }

Write-Host '[CHECK 5/8] Checking for pre-installed third-party AV/EDR security agents...'
$rc = Test-SecurityAgentGate -Mode 'PreSysprep'
if ($rc -ne 0) { exit $rc }

Write-Host '[CHECK 6/8] Auditing Store and sideloaded AppX parity across all users (0x80073cf2)...'
$rc = Test-AppxParityGate -Mode 'PreSysprep' -OsInfo $osInfo
if ($rc -ne 0) { exit $rc }

exit 0
