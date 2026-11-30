export interface AuditFinding {
  id: string;
  severity: 'Critical' | 'Compatibility' | 'Hardening';
  title: string;
  scope: string;
  summary: string;
  fix: string;
  learnReference: string;
  learnUrl: string;
}

export const OFFICIAL_AUDIT_FINDINGS: AuditFinding[] = [
  {
    id: 'F-01',
    severity: 'Critical',
    title: 'Stage 0 UAC Elevation Delayed Expansion Bug',
    scope: 'Both .cmd scripts (L29 / L30)',
    summary:
      'Checks %errorlevel% instead of !errorlevel! inside a parenthesized block after Start-Process -Verb RunAs, causing successful elevation to print an error and exit 1. Also relies on net session, which fails if LanmanServer is stopped.',
    fix: 'Switch to !errorlevel! inside parenthesized blocks, use fltmc >nul 2>&1 for elevation detection, protect %~f0 from delayed-expansion ! stripping, and anchor working directory inside the elevated instance.',
    learnReference: 'Windows Command-Line: setlocal & Start-Process',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/start-process',
  },
  {
    id: 'F-02',
    severity: 'Critical',
    title: 'StrictMode 2.0 Crash on Pre-20H2 Windows 10 (DisplayVersion)',
    scope: 'Start script L112, Both scripts L158/L81 & AppX checks',
    summary:
      'DisplayVersion was introduced in Windows 10 20H2; Windows 10 1507-2004 (including LTSC 2015/2016/2019) only populate ReleaseId. Direct property access throws PropertyNotFoundException under Set-StrictMode -Version 2.0.',
    fix: 'Add StrictMode-safe PSObject.Properties lookups with fallback chain DisplayVersion -> ReleaseId -> CurrentBuildNumber, and guard CleanupState, GeneralizationState, and AppX properties.',
    learnReference: 'Windows 10 Release Information & Registry Keys',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/release-health/release-information',
  },
  {
    id: 'F-03',
    severity: 'Critical',
    title: 'Missing Automated Network Check in Run-Sysprep.cmd & Route Correlation',
    scope: 'Run-Sysprep.cmd Check 7 & Start script Step 2',
    summary:
      'Run-Sysprep.cmd only prompts manually without running Get-NetAdapter / Get-NetRoute parity checks. Start script combines physical NIC and gateway checks with -or without correlating InterfaceIndex.',
    fix: 'Enforce identical automated adapter/route correlation in both scripts (retaining the human Y/N gate before deleting AutoDownload=2), filtering local-only virtual switches while catching online VM NICs.',
    learnReference: 'NetAdapter & NetTCPIP PowerShell Reference',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/netadapter/get-netadapter',
  },
  {
    id: 'F-04',
    severity: 'Critical',
    title: 'BitLocker Fallback False-Pass, Localization & USB Drive Scope',
    scope: 'Both .cmd scripts (BitLocker gate)',
    summary:
      'manage-bde -status fallback silently prints PASS if manage-bde fails, matches English-only strings, scans removable USB drives (BitLocker To Go), and omits Encryption Paused / Decryption Paused.',
    fix: 'Add a 3-tier locale-independent check scoped to fixed drives: Get-BitLockerVolume -> Win32_EncryptableVolume CIM (GetConversionStatus & GetProtectionStatus) -> manage-bde -status per fixed drive with exit code validation.',
    learnReference: 'Win32_EncryptableVolume & Get-BitLockerVolume',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume',
  },
  {
    id: 'F-05',
    severity: 'Compatibility',
    title: 'Missing Microsoft Entra ID (Azure AD) Join Verification',
    scope: 'Both .cmd scripts (Identity gate)',
    summary:
      'Win32_ComputerSystem.PartOfDomain only checks on-premises Active Directory and misses Microsoft Entra ID-joined devices, which Microsoft prohibits generalizing.',
    fix: 'Inspect dsregcmd /status in both scripts; block when AzureAdJoined is YES and warn on WorkplaceJoined.',
    learnReference: 'Sysprep & Microsoft Entra Join Guidance',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation',
  },
  {
    id: 'F-06',
    severity: 'Compatibility',
    title: 'Windows 10 (1507-22H2 / LTSC) & Windows 11 Edition + Upgrade Rules',
    scope: 'Both .cmd scripts & Documentation',
    summary:
      'Run-Sysprep.cmd omits OS edition validation, banners target Windows 11 only, and upgraded OS builds < 14393 (Windows 10 1507/1511) are unsupported for Sysprep /generalize.',
    fix: 'Extend both scripts and README to all Windows 10 and 11 versions (x64/x86/ARM64), check HKLM\\SYSTEM\\Setup\\Upgrade (block < 14393, warn >= 14393), and document Policy CSP AllowAppStoreAutoUpdate applicability.',
    learnReference: 'Sysprep Overview & Policy CSP ApplicationManagement',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview',
  },
  {
    id: 'F-07',
    severity: 'Compatibility',
    title: 'AppX Removal Syntax Compatibility (< Windows 10 1809)',
    scope: 'Both .cmd scripts (KB2769827 remediation)',
    summary:
      'Remove-AppxPackage -AllUsers was introduced in Windows 10 1809 (Build 17763) and throws parameter errors on earlier Windows 10 builds. Sideloaded per-user packages can also trigger 0x80073cf2.',
    fix: 'Check removable Store/Developer/Enterprise packages safely on LTSC and print build-accurate remediation (-AllUsers on Build >= 17763; per-user syntax on Build < 17763).',
    learnReference: 'KB2769827 & Remove-AppxPackage Reference',
    learnUrl: 'https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps',
  },
  {
    id: 'F-08',
    severity: 'Compatibility',
    title: 'Accurate TPM SpecVersion (1.2 vs 2.0) & Secure Boot 2023 Servicing',
    scope: 'Start script Step 6',
    summary:
      'Get-Tpm does not report specification version, labeling TPM 1.2 hardware on Windows 10 as TPM 2.0. Servicing status key UEFICA2023Status is not queried.',
    fix: 'Query Win32_Tpm (root\\CIMV2\\Security\\MicrosoftTpm) SpecVersion alongside Get-Tpm and read HKLM\\SYSTEM\\CurrentControlSet\\Control\\SecureBoot\\Servicing\\UEFICA2023Status when present.',
    learnReference: 'Win32_Tpm & Windows UEFI CA 2023 Deployment',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/win32/secprov/win32-tpm',
  },
  {
    id: 'F-09',
    severity: 'Hardening',
    title: 'SystemDrive Hygiene, Defender Naming & Error Decoder Accuracy',
    scope: 'Both .cmd scripts (Cleanup & Decoder)',
    summary:
      'Hardcodes C:\\Users and C: in checks/remediation, checks only Windows Defender displayName, and omits 1,001 rearm context and 0x80070002 diagnostics.',
    fix: 'Use %SystemDrive% dynamically, exclude both Windows Defender and Microsoft Defender Antivirus, guard %TEMP% deletion against self-deletion, and update error decoder.',
    learnReference: 'Sysprep Command-Line Options & Log Files',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options',
  },
  {
    id: 'F-10',
    severity: 'Critical',
    title: 'PowerShell 5.0/5.1 Fatal ParserError from param(...) After Set-StrictMode',
    scope: 'Invoke-AuditSysprepChecks.ps1 & Decode-SysprepErrors.ps1',
    summary:
      'Placing Set-StrictMode -Version 2.0 before a top-level script param(...) block violates PowerShell grammar and fails before execution begins.',
    fix: 'Move top-level param(...) blocks to line 1 before Set-StrictMode -Version 2.0 per Microsoft Learn about_Scripts.',
    learnReference: 'PowerShell about_Scripts (param Statement)',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_scripts',
  },
  {
    id: 'F-11',
    severity: 'Critical',
    title: '64-Bit PowerShell Cannot Access %WINDIR%\\Sysnative & Missing UnattendGC Log Fallback',
    scope: 'Decode-SysprepErrors.ps1 & Run-Sysprep.cmd (Phase 4)',
    summary:
      'When launched from a 32-bit host, %SYSPREP_DIR% points to %WINDIR%\\Sysnative\\Sysprep, which 64-bit powershell.exe cannot resolve per Microsoft File System Redirector rules.',
    fix: 'Pass %WINDIR%\\System32\\Sysprep to 64-bit powershell.exe, normalize \\Sysnative\\ -> \\System32\\ inside Decode-SysprepErrors.ps1, and also inspect %WINDIR%\\Panther\\UnattendGC\\setuperr.log.',
    learnReference: 'Windows File System Redirector (Sysnative)',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/win32/winprog64/file-system-redirector',
  },
  {
    id: 'F-12',
    severity: 'Critical',
    title: 'Null-Value Coercion False-Pass & StrictMode Scalar .Count Exceptions',
    scope: 'Common-Helpers.ps1, Check-FirmwareAndSecurity.ps1, Check-BitLocker.ps1',
    summary:
      'Get-SafeProperty returned $null when a property existed with a null value (coercing [int]$null to 0 / FullyDecrypted in Check-BitLocker.ps1), and single-element SpecVersion or SetupMode bytes threw under StrictMode 2.0.',
    fix: 'Return -DefaultValue when $prop.Value is $null, wrap SpecVersion splits and SetupMode bytes in @(...), and filter Win32_EncryptableVolume by official VolumeType (0/1).',
    learnReference: 'Win32_EncryptableVolume & Set-StrictMode',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/win32/secprov/win32-encryptablevolume',
  },
  {
    id: 'F-13',
    severity: 'Compatibility',
    title: 'Windows 11 25H2 (Build 26200) & 26H2 (Build 26300) Readiness & Servicing Parity',
    scope: 'Both .cmd scripts, modular checks, README.md & Simulator',
    summary:
      'Windows 11 25H2 (26200) and 26H2 (26300) share the 24H2 servicing branch where LOCAL SYSTEM breaks XAML/AppX registration and residual BitLocker metadata can trigger 0x80310039.',
    fix: 'Add Windows 11 25H2 (26200) and 26H2 (26300) support across entrypoints, documentation, remediation guidance, and simulator presets.',
    learnReference: 'Windows 11 Release Information (21H2-26H2)',
    learnUrl: 'https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information',
  },
  {
    id: 'F-14',
    severity: 'Hardening',
    title: 'IPv4-Only Get-NetRoute Handling & 8.3 Short-Path %TEMP% Guard',
    scope: 'Check-OfflineNetwork.ps1 & Run-Sysprep.cmd (Phase 3)',
    summary:
      'Passing both 0.0.0.0/0 and ::/0 to Get-NetRoute -DestinationPrefix -ErrorAction Stop throws on IPv4-only hosts, and an 8.3 short %TEMP% path can bypass string comparison against a long SCRIPT_DIR.',
    fix: 'Filter 0.0.0.0/0 and ::/0 via Where-Object in Check-OfflineNetwork.ps1 and resolve %TEMP% to its long path (%%~fI) before purging %TEMP% in Run-Sysprep.cmd.',
    learnReference: 'Get-NetRoute PowerShell Reference',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netroute',
  },
  {
    id: 'F-15',
    severity: 'Critical',
    title: 'Synchronous Sysprep Launch & Zero-Exit Fatal Error Dialog Detection',
    scope: 'Both Standalone Run-Sysprep.cmd Tracks (Phase 4)',
    summary:
      'sysprep.exe is a GUI subsystem binary that can show a fatal error dialog and exit 0 without shutting down after the operator clicks OK, bypassing an errorlevel-only check.',
    fix: 'Launch with start "" /wait and trigger the embedded HRESULT decoder whenever exit code != 0 OR a newly created non-empty Panther\\setuperr.log exists (returning exit 9 if SP_EXIT was 0).',
    learnReference: 'Sysprep Command-Line Options & Log Files',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options',
  },
  {
    id: 'F-16',
    severity: 'Critical',
    title: 'BitLocker Empty-Array False-Pass Across Tier 1 & Tier 2 Checks',
    scope: 'Both Standalone Tracks & Check-BitLocker.ps1',
    summary:
      'If Get-BitLockerVolume or Win32_EncryptableVolume returns an empty collection on restricted or Home editions, setting tierDone=true would falsely print PASS instead of falling through.',
    fix: 'Require at least one fixed volume ($vols.Count -gt 0 / $encVols.Count -gt 0) before accepting Tier 1 or Tier 2; otherwise fall through to the next compatibility tier.',
    learnReference: 'Get-BitLockerVolume & Win32_EncryptableVolume',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/bitlocker/get-bitlockervolume',
  },
  {
    id: 'F-17',
    severity: 'Compatibility',
    title: 'AppX Installed(pending removal) State & Pre-Sysprep GeneralizationState Gate',
    scope: 'Both Standalone Tracks, Check-AppxParity.ps1 & Check-AuditIdentity.ps1',
    summary:
      'Packages in Installed(pending removal) state still trigger 0x80073cf2 during AppxSysprep validation, and GeneralizationState != 7 indicates an incomplete prior generalization.',
    fix: 'Match ^Installed / [Installed in PackageUserInformation and block GeneralizationState != 7 in PreSysprep mode (warning in AuditStart).',
    learnReference: 'KB2769827 & Windows Setup States',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-states',
  },
  {
    id: 'F-18',
    severity: 'Hardening',
    title: 'Standalone Payload Isolation & Blank PendingFileRenameOperations Filtering',
    scope: 'All 4 Standalone .cmd Scripts & Check-ServicingAndDisk.ps1',
    summary:
      'Long cmd.exe -Command blocks risk the 8,191-character command-line limit and delayed-expansion mangling; REG_MULTI_SZ PendingFileRenameOperations can contain blank strings that cause false warnings.',
    fix: 'Embed plain-text PowerShell payloads after exit /b loaded in memory via .IndexOf()/.Substring() + [scriptblock]::Create(...) and filter whitespace-only PFRO entries.',
    learnReference: 'Cmd.exe Command-Line Limitation & about_Script_Blocks',
    learnUrl: 'https://learn.microsoft.com/en-us/troubleshoot/windows-client/shell-experience/command-line-string-limitation',
  },
  {
    id: 'F-19',
    severity: 'Critical',
    title: 'Audit-Mode & Intune MDM Hard Gate Before Any Registry Write',
    scope: 'RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd & Check-OsAndAuditState.ps1',
    summary:
      'Writing WindowsStore\\AutoDownload=2 before confirming Audit Mode risked modifying a live desktop PC if launched accidentally, and checking dsregcmd alone missed active Intune MDM enrollments under HKLM:\\SOFTWARE\\Microsoft\\Enrollments.',
    fix: 'Gate on Audit Mode, CleanupState==2, non-SYSTEM, zero AD, zero Entra ID, and zero Intune MDM enrollment in Step 1 before touching the registry, aborting cleanly with exit code 2.',
    learnReference: 'Windows Audit Mode & dsregcmd Reference',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/audit-mode-overview',
  },
  {
    id: 'F-20',
    severity: 'Compatibility',
    title: 'Dual Sysprep Mode Selection: Autopilot /oobe vs Golden-Image /generalize',
    scope: 'Run-Sysprep.cmd & Check-AppxParity.ps1',
    summary:
      'Running /generalize on a single PC after installing OEM drivers and Windows Updates strips PnP instances unnecessarily and triggers Store AppX 0x80073cf2 errors prior to Autopilot Pre-Provisioning.',
    fix: 'Provide interactive Mode [1] Reseal to OOBE Only (/oobe /shutdown — recommended for 5x Windows-key Autopilot Pre-Provisioning) alongside Mode [2] Generalize + OOBE (/generalize /oobe /shutdown — hard-blocked on AppX mismatches, 3P AV, or invalid GeneralizationState).',
    learnReference: 'Windows Autopilot for Pre-Provisioned Deployment',
    learnUrl: 'https://learn.microsoft.com/en-us/autopilot/pre-provision',
  },
  {
    id: 'F-21',
    severity: 'Hardening',
    title: 'Zero Intune Policy Tattooing, Open Sysprep GUI Closure & AC Power Check',
    scope: 'Run-Sysprep.cmd, Lock-StorePolicy.ps1 & Check-AutopilotReadiness.ps1',
    summary:
      'Leaving an empty WindowsStore policy key can tattoo Intune policy state, an open Audit Mode Sysprep GUI window conflicts with CLI sysprep.exe, and running Sysprep on battery risks mid-reseal power loss.',
    fix: 'Delete both AutoDownload and the empty WindowsStore parent key with verification, gracefully close any open sysprep.exe GUI process before CLI execution, audit WSUS/telemetry policy tattoos and WinRE/Offline Autopilot JSON, and warn on battery power.',
    learnReference: 'Sysprep Command-Line Options & Autopilot Requirements',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-command-line-options',
  },
  {
    id: 'F-22',
    severity: 'Hardening',
    title: 'Signed cmd.exe In-Memory UAC Elevation, PowerShell 7 Appx Proxy Cleanup & Console Guards',
    scope: 'Both .cmd Launchers, Common-Helpers.ps1 & Repair-ConsoleProgress.ps1',
    summary:
      'Elevating downloaded .cmd scripts directly triggers Mark-of-the-Web warnings, temp elev_*.ps1 files can be blocked by AppLocker/WDAC, and PowerShell 7 WinPSCompatSession can leave %TEMP%\\remoteIpMoProxy_* folders behind.',
    fix: 'Elevate in-memory via Microsoft-signed C:\\Windows\\System32\\cmd.exe /c call (default Yes in 60s), auto-hand off to elevated Windows Terminal (/NoWT opt-out), enable QuickEdit/Sleep guards and default logging (/NoLog), and clean PowerShell 7 Appx compatibility sessions and temp proxy folders automatically.',
    learnReference: 'PowerShell Windows Compatibility & Start-Process',
    learnUrl: 'https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_windows_powershell_compatibility',
  },
];

export const SAMPLE_SETUPERR_LOGS: Array<{ label: string; content: string }> = [
  {
    label: '0x80073cf2 (Store AppX)',
    content: [
      '2026-11-29 10:14:02, Error                 SYSPRP Package Microsoft.BingNews_4.55.62231.0_x64__8wekyb3d8bbwe was installed for a user, but not provisioned for all users. This package will not function properly in the sysprep image.',
      '2026-11-29 10:14:02, Error                 SYSPRP Failed to remove apps for the current user: 0x80073cf2.',
      '2026-11-29 10:14:02, Error                 SYSPRP Exit code of RemoveAllApps thread was 0x3cf2.',
      '2026-11-29 10:14:02, Error                 SYSPRP ActionPlatform::LaunchModule: Failure occurred while executing \'SysprepGeneralizeValidate\' from C:\\Windows\\System32\\AppxSysprep.dll; dwRet = 0x3cf2',
    ].join('\n'),
  },
  {
    label: '0x80310039 (BitLocker)',
    content: [
      '2026-11-29 10:21:18, Error                 SYSPRP BdeSysprep: BitLocker Drive Encryption is enabled on the OS volume.',
      '2026-11-29 10:21:18, Error                 SYSPRP ActionPlatform::LaunchModule: Failure occurred while executing \'ValidateBitLockerState\' from C:\\Windows\\System32\\BdeSysprep.dll; dwRet = 0x80310039',
      '2026-11-29 10:21:18, Error                 SYSPRP SysprepSession::Validate: Error in validating actions from C:\\Windows\\System32\\Sysprep\\ActionFiles\\Generalize.xml; dwRet = 0x80310039',
    ].join('\n'),
  },
  {
    label: '0x80070005 + 0x80070020',
    content: [
      '2026-11-29 10:33:41, Error                 SYSPRP Failed to open registry key for write access: 0x80070005 (Access is denied).',
      '2026-11-29 10:33:42, Error                 SYSPRP Could not clean staging cache file because it is used by another process: 0x80070020',
    ].join('\n'),
  },
  {
    label: '0xC004D307 (Rearm Limit)',
    content: [
      '2026-11-29 10:45:09, Error      [0x0f0082] SYSPRP LaunchDll:Failure occurred while executing \'C:\\Windows\\System32\\slc.dll,SLReArmWindows\', returned error code 0xc004d307',
      '2026-11-29 10:45:09, Error                 SYSPRP SysprepSession::Execute: Error in executing actions; dwRet = 0xc004d307',
    ].join('\n'),
  },
];
