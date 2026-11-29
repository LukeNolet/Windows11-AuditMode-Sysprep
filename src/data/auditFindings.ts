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
