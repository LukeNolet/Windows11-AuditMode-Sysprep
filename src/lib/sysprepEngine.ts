export type ScriptMode = 'audit-start' | 'pre-sysprep';
export type GateStatus = 'PASS' | 'WARN' | 'BLOCK';

export interface AppxUserPackage {
  id: string;
  name: string;
  packageFullName: string;
  version: string;
  signatureKind: 'Store' | 'System' | 'Developer' | 'Enterprise';
  isFramework: boolean;
  nonRemovable: boolean;
  installState: 'Installed' | 'Staged';
}

export interface AppxProvisionedPackage {
  displayName: string;
  version: string;
}

export interface MachineState {
  isAdmin: boolean;
  isLocalSystem: boolean;
  osFamily: 'Windows 11' | 'Windows 10';
  osVersion: string;
  buildNumber: number;
  editionId: 'Professional' | 'Enterprise' | 'Education' | 'EnterpriseS' | 'Core';
  partOfDomain: boolean;
  azureAdJoined: boolean;
  auditBoot: number;
  imageState:
    | 'IMAGE_STATE_UNDEPLOYABLE'
    | 'IMAGE_STATE_GENERALIZE_RESEAL_TO_AUDIT'
    | 'IMAGE_STATE_COMPLETE';
  cleanupState: number;
  physicalNicUp: boolean;
  hasRoutedGateway: boolean;
  bitLockerStatus:
    | 'FullyDecrypted'
    | 'FullyEncrypted'
    | 'UsedSpaceOnlyEncrypted'
    | 'WaitingForActivation'
    | 'DecryptionInProgress';
  freeSpaceGb: number;
  servicingActive: boolean;
  rebootPending: boolean;
  pendingFileRenameOps: boolean;
  strayProfiles: string[];
  thirdPartyAv: string[];
  secureBootEnabled: boolean;
  has2023Cert: boolean;
  tpmSpecVersion: '2.0' | '1.2' | 'None';
  tpmReady: boolean;
  upgradedOs: boolean;
}

export interface GateResult {
  id: string;
  step: number;
  name: string;
  status: GateStatus;
  exitCode: number;
  summary: string;
  remediation?: string;
}

export interface AppxMismatch {
  packageFullName: string;
  name: string;
  reason: 'not-provisioned' | 'version-higher';
  userVersion: string;
  provisionedVersion: string | null;
  remediationCommand: string;
}

export interface DecodedSysprepError {
  code: string;
  title: string;
  cause: string;
  remediation: string;
  learnUrl: string;
  matchedLines: string[];
}

export interface ScriptInspection {
  lineCount: number;
  crlfCount: number;
  lfOnlyCount: number;
  nonAsciiChars: number;
  hasUtf8Bom: boolean;
  hasStrictMode: boolean;
  deprecatedHits: string[];
  isPureAsciiCrlf: boolean;
}

export const DEFAULT_MACHINE_STATE: MachineState = {
  isAdmin: true,
  isLocalSystem: false,
  osFamily: 'Windows 11',
  osVersion: '26H2',
  buildNumber: 26300,
  editionId: 'Enterprise',
  partOfDomain: false,
  azureAdJoined: false,
  auditBoot: 1,
  imageState: 'IMAGE_STATE_UNDEPLOYABLE',
  cleanupState: 2,
  physicalNicUp: false,
  hasRoutedGateway: false,
  bitLockerStatus: 'FullyDecrypted',
  freeSpaceGb: 48.6,
  servicingActive: false,
  rebootPending: false,
  pendingFileRenameOps: false,
  strayProfiles: [],
  thirdPartyAv: [],
  secureBootEnabled: true,
  has2023Cert: true,
  tpmSpecVersion: '2.0',
  tpmReady: true,
  upgradedOs: false,
};

export const DEFAULT_PROVISIONED_PACKAGES: AppxProvisionedPackage[] = [
  { displayName: 'Microsoft.WindowsCalculator', version: '11.2405.2.0' },
  { displayName: 'Microsoft.WindowsNotepad', version: '11.2407.8.0' },
  { displayName: 'Microsoft.Paint', version: '11.2406.42.0' },
  { displayName: 'Microsoft.WindowsTerminal', version: '1.20.11781.0' },
  { displayName: 'Microsoft.ScreenSketch', version: '11.2405.32.0' },
];

export const DEFAULT_USER_PACKAGES: AppxUserPackage[] = [
  {
    id: 'pkg-calc',
    name: 'Microsoft.WindowsCalculator',
    packageFullName: 'Microsoft.WindowsCalculator_11.2405.2.0_x64__8wekyb3d8bbwe',
    version: '11.2405.2.0',
    signatureKind: 'Store',
    isFramework: false,
    nonRemovable: false,
    installState: 'Installed',
  },
  {
    id: 'pkg-notepad',
    name: 'Microsoft.WindowsNotepad',
    packageFullName: 'Microsoft.WindowsNotepad_11.2407.8.0_x64__8wekyb3d8bbwe',
    version: '11.2407.8.0',
    signatureKind: 'Store',
    isFramework: false,
    nonRemovable: false,
    installState: 'Installed',
  },
  {
    id: 'pkg-terminal',
    name: 'Microsoft.WindowsTerminal',
    packageFullName: 'Microsoft.WindowsTerminal_1.20.11781.0_x64__8wekyb3d8bbwe',
    version: '1.20.11781.0',
    signatureKind: 'Store',
    isFramework: false,
    nonRemovable: false,
    installState: 'Installed',
  },
  {
    id: 'pkg-vclibs',
    name: 'Microsoft.VCLibs.140.00',
    packageFullName: 'Microsoft.VCLibs.140.00_14.0.33519.0_x64__8wekyb3d8bbwe',
    version: '14.0.33519.0',
    signatureKind: 'Store',
    isFramework: true,
    nonRemovable: false,
    installState: 'Installed',
  },
];

export function compareWindowsVersions(a: string, b: string): number {
  const pa = a.split('.').map((n) => Number.parseInt(n, 10) || 0);
  const pb = b.split('.').map((n) => Number.parseInt(n, 10) || 0);
  const len = Math.max(pa.length, pb.length, 4);
  for (let i = 0; i < len; i += 1) {
    const va = pa[i] ?? 0;
    const vb = pb[i] ?? 0;
    if (va > vb) return 1;
    if (va < vb) return -1;
  }
  return 0;
}

export function evaluateAppxParity(
  userPackages: AppxUserPackage[],
  provisionedPackages: AppxProvisionedPackage[],
  buildNumber: number
): AppxMismatch[] {
  const provisionedMap = new Map<string, string>();
  for (const pkg of provisionedPackages) {
    provisionedMap.set(pkg.displayName.toLowerCase(), pkg.version);
  }

  const supportsAllUsersFlag = buildNumber >= 17763;
  const mismatches: AppxMismatch[] = [];

  for (const pkg of userPackages) {
    if (pkg.isFramework || pkg.nonRemovable || pkg.installState !== 'Installed') {
      continue;
    }
    if (pkg.signatureKind !== 'Store' && pkg.signatureKind !== 'Developer' && pkg.signatureKind !== 'Enterprise') {
      continue;
    }

    const provVersion = provisionedMap.get(pkg.name.toLowerCase()) ?? null;
    const remediationCommand = supportsAllUsersFlag
      ? `Remove-AppxPackage -AllUsers -Package "${pkg.packageFullName}"`
      : `Remove-AppxPackage -Package "${pkg.packageFullName}"`;

    if (provVersion === null) {
      mismatches.push({
        packageFullName: pkg.packageFullName,
        name: pkg.name,
        reason: 'not-provisioned',
        userVersion: pkg.version,
        provisionedVersion: null,
        remediationCommand,
      });
    } else if (compareWindowsVersions(pkg.version, provVersion) > 0) {
      mismatches.push({
        packageFullName: pkg.packageFullName,
        name: pkg.name,
        reason: 'version-higher',
        userVersion: pkg.version,
        provisionedVersion: provVersion,
        remediationCommand,
      });
    }
  }

  return mismatches;
}

export function evaluatePreflightGates(
  state: MachineState,
  mode: ScriptMode,
  appxMismatches: AppxMismatch[]
): GateResult[] {
  const results: GateResult[] = [];

  // Gate 1: Elevation & Interactive Context
  if (!state.isAdmin) {
    results.push({
      id: 'context',
      step: 1,
      name: 'Elevation & Interactive Context',
      status: 'BLOCK',
      exitCode: 1,
      summary: 'Non-elevated shell detected. Prompted UAC elevation required before continuing.',
      remediation: 'Approve the [Y/N] UAC elevation prompt or launch via Run as administrator.',
    });
  } else if (state.isLocalSystem) {
    results.push({
      id: 'context',
      step: 1,
      name: 'Elevation & Interactive Context',
      status: 'BLOCK',
      exitCode: 1,
      summary: 'Running under NT AUTHORITY\\SYSTEM breaks modern shell and AppX registration during Sysprep.',
      remediation: 'Log into the interactive Audit Mode Administrator desktop and re-run.',
    });
  } else {
    results.push({
      id: 'context',
      step: 1,
      name: 'Elevation & Interactive Context',
      status: 'PASS',
      exitCode: 0,
      summary: 'Elevated interactive Administrator session confirmed.',
    });
  }

  // Gate 2: Offline Network Isolation
  if (state.physicalNicUp || state.hasRoutedGateway) {
    const reasons: string[] = [];
    if (state.physicalNicUp) reasons.push('active physical NIC link');
    if (state.hasRoutedGateway) reasons.push('routed default gateway (0.0.0.0/0 or ::/0)');
    results.push({
      id: 'network',
      step: 2,
      name: 'Offline Network Isolation',
      status: 'BLOCK',
      exitCode: mode === 'audit-start' ? 2 : 7,
      summary: `Network connection detected (${reasons.join(' and ')}). Store sync risks 0x80073cf2.`,
      remediation: 'Unplug Ethernet/USB-C dock, disable Wi-Fi (or enable Airplane Mode), and re-run.',
    });
  } else {
    results.push({
      id: 'network',
      step: 2,
      name: 'Offline Network Isolation',
      status: 'PASS',
      exitCode: 0,
      summary: 'No active physical adapters or routed default gateways detected.',
    });
  }

  // Gate 3: OS Edition & Upgrade Eligibility
  if (state.editionId === 'Core') {
    results.push({
      id: 'edition',
      step: 3,
      name: 'OS Edition & Build Eligibility',
      status: 'WARN',
      exitCode: 0,
      summary: `${state.osFamily} Home/Core (${state.osVersion}, Build ${state.buildNumber}) requires operator [Y/N] confirmation (exits 3 if declined): Windows Autopilot and Store AutoDownload GPO are unsupported.`,
      remediation: 'Confirm [Y] only for non-Autopilot offline Home imaging, or upgrade to Pro/Enterprise/Education.',
    });
  } else if (state.upgradedOs && state.buildNumber < 14393) {
    results.push({
      id: 'edition',
      step: 3,
      name: 'OS Edition & Build Eligibility',
      status: 'BLOCK',
      exitCode: 3,
      summary: `Upgraded OS detected on Build ${state.buildNumber}. Sysprep on upgraded images is unsupported prior to Windows 10 1607 (14393).`,
      remediation: 'Rebuild the reference image from a clean Windows ISO.',
    });
  } else if (state.upgradedOs) {
    results.push({
      id: 'edition',
      step: 3,
      name: 'OS Edition & Build Eligibility',
      status: 'WARN',
      exitCode: 0,
      summary: `${state.osFamily} ${state.editionId} (${state.osVersion}, Build ${state.buildNumber}) was in-place upgraded. Clean ISO is recommended.`,
      remediation: 'Verify Setup\\Upgrade artifacts and prefer building from clean installation media.',
    });
  } else {
    results.push({
      id: 'edition',
      step: 3,
      name: 'OS Edition & Build Eligibility',
      status: 'PASS',
      exitCode: 0,
      summary: `${state.osFamily} ${state.editionId} (${state.osVersion}, Build ${state.buildNumber}) verified.`,
    });
  }

  // Gate 4: Audit State, Identity & Profiles
  if (state.partOfDomain || state.azureAdJoined) {
    const joinType = state.partOfDomain && state.azureAdJoined
      ? 'Hybrid (Active Directory + Microsoft Entra ID)'
      : state.partOfDomain
        ? 'Active Directory domain'
        : 'Microsoft Entra ID';
    results.push({
      id: 'audit-state',
      step: 4,
      name: 'Audit Mode, Workgroup & Profiles',
      status: 'BLOCK',
      exitCode: 4,
      summary: `Device is joined to ${joinType}. Generalizing a joined device clones machine identity/certificates.`,
      remediation: 'Keep the reference machine in a local Workgroup; join AD/Entra ID after OOBE via Autopilot.',
    });
  } else if (state.cleanupState !== 2) {
    results.push({
      id: 'audit-state',
      step: 4,
      name: 'Audit Mode, Workgroup & Profiles',
      status: 'BLOCK',
      exitCode: 4,
      summary: `Prior incomplete Sysprep detected (CleanupState=${state.cleanupState}, expected 2).`,
      remediation: 'Restore a clean VM snapshot or re-image from ISO; never re-run Sysprep on a broken state.',
    });
  } else if (
    state.imageState === 'IMAGE_STATE_COMPLETE' ||
    (mode === 'pre-sysprep' && state.auditBoot !== 1 && !state.imageState.includes('AUDIT'))
  ) {
    results.push({
      id: 'audit-state',
      step: 4,
      name: 'Audit Mode, Workgroup & Profiles',
      status: 'BLOCK',
      exitCode: 4,
      summary: `System is not in Audit Mode (AuditBoot=${state.auditBoot}, ImageState=${state.imageState}).`,
      remediation: 'Enter Audit Mode from OOBE (Ctrl+Shift+F3) or redeploy a clean base image.',
    });
  } else if (state.strayProfiles.length > 0) {
    results.push({
      id: 'audit-state',
      step: 4,
      name: 'Audit Mode, Workgroup & Profiles',
      status: 'WARN',
      exitCode: 0,
      summary: `Workgroup Audit Mode active, but extra profile folder(s) exist: ${state.strayProfiles.join(', ')}.`,
      remediation: 'Delete unused local accounts via sysdm.cpl -> User Profiles before capturing.',
    });
  } else {
    results.push({
      id: 'audit-state',
      step: 4,
      name: 'Audit Mode, Workgroup & Profiles',
      status: 'PASS',
      exitCode: 0,
      summary: `Workgroup Audit Mode verified (AuditBoot=${state.auditBoot}, CleanupState=2, ${state.imageState}).`,
    });
  }

  // Gate 5: BitLocker / Device Encryption (0x80310039)
  if (state.bitLockerStatus !== 'FullyDecrypted') {
    results.push({
      id: 'bitlocker',
      step: 5,
      name: 'BitLocker / Device Encryption (0x80310039)',
      status: 'BLOCK',
      exitCode: 3,
      summary: `Fixed volume encryption state is ${state.bitLockerStatus}. BdeSysprep.dll will fail with 0x80310039.`,
      remediation: 'Run manage-bde -off %SystemDrive% and wait until Conversion Status is Fully Decrypted (0.0%).',
    });
  } else {
    results.push({
      id: 'bitlocker',
      step: 5,
      name: 'BitLocker / Device Encryption (0x80310039)',
      status: 'PASS',
      exitCode: 0,
      summary: 'All fixed volumes report FullyDecrypted (0.0%) with Protection Off.',
    });
  }

  // Gate 6: Servicing Locks, Reboot & Disk Space
  if (state.freeSpaceGb < 5) {
    results.push({
      id: 'servicing',
      step: 6,
      name: 'Servicing, Reboots & Disk Space',
      status: 'BLOCK',
      exitCode: 5,
      summary: `Insufficient free space on system volume (${state.freeSpaceGb.toFixed(1)} GB; minimum 5.0 GB required).`,
      remediation: 'Free at least 5 GB on the OS partition before servicing or generalizing.',
    });
  } else if (state.servicingActive || state.rebootPending) {
    const issue = state.servicingActive
      ? 'TiWorker / TrustedInstaller actively running'
      : 'CBS or Windows Update pending reboot key present';
    results.push({
      id: 'servicing',
      step: 6,
      name: 'Servicing, Reboots & Disk Space',
      status: mode === 'pre-sysprep' ? 'BLOCK' : 'WARN',
      exitCode: mode === 'pre-sysprep' ? 5 : 0,
      summary: `${issue} (${state.freeSpaceGb.toFixed(1)} GB free).`,
      remediation: 'Allow servicing to finish and reboot in Audit Mode offline before running Sysprep.',
    });
  } else if (state.pendingFileRenameOps) {
    results.push({
      id: 'servicing',
      step: 6,
      name: 'Servicing, Reboots & Disk Space',
      status: 'WARN',
      exitCode: 0,
      summary: `PendingFileRenameOperations entries exist (${state.freeSpaceGb.toFixed(1)} GB free).`,
      remediation: 'Reboot once in Audit Mode offline so staged driver/MSI files commit cleanly.',
    });
  } else {
    results.push({
      id: 'servicing',
      step: 6,
      name: 'Servicing, Reboots & Disk Space',
      status: 'PASS',
      exitCode: 0,
      summary: `Servicing idle, no pending reboots, ${state.freeSpaceGb.toFixed(1)} GB free.`,
    });
  }

  // Gate 7: Store AppX Provisioning Parity (0x80073cf2)
  if (appxMismatches.length > 0) {
    results.push({
      id: 'appx',
      step: 7,
      name: 'Store AppX Provisioning Parity (0x80073cf2)',
      status: mode === 'pre-sysprep' ? 'BLOCK' : 'WARN',
      exitCode: mode === 'pre-sysprep' ? 6 : 0,
      summary: `${appxMismatches.length} per-user AppX package mismatch(es) detected (KB2769827).`,
      remediation: appxMismatches[0].remediationCommand,
    });
  } else {
    results.push({
      id: 'appx',
      step: 7,
      name: 'Store AppX Provisioning Parity (0x80073cf2)',
      status: 'PASS',
      exitCode: 0,
      summary: 'All user-installed Store AppX packages align with the provisioned OS baseline.',
    });
  }

  // Gate 8: Endpoint Security Agents & Firmware/TPM Readiness
  if (state.thirdPartyAv.length > 0) {
    results.push({
      id: 'security',
      step: 8,
      name: 'Endpoint Agents & Firmware / TPM',
      status: mode === 'pre-sysprep' ? 'BLOCK' : 'WARN',
      exitCode: mode === 'pre-sysprep' ? 5 : 0,
      summary: `Third-party security agent(s) detected: ${state.thirdPartyAv.join(', ')}. Risk of cloned agent UUIDs.`,
      remediation: 'Uninstall third-party AV/EDR/RMM agents before capture; deploy post-OOBE via MDM.',
    });
  } else if (!state.secureBootEnabled || !state.has2023Cert || state.tpmSpecVersion !== '2.0' || !state.tpmReady) {
    const notes: string[] = [];
    if (!state.secureBootEnabled) notes.push('Secure Boot disabled');
    if (!state.has2023Cert) notes.push('Windows UEFI CA 2023 missing in db');
    if (state.tpmSpecVersion !== '2.0' || !state.tpmReady) {
      notes.push(`TPM ${state.tpmSpecVersion} (Ready=${state.tpmReady})`);
    }
    results.push({
      id: 'security',
      step: 8,
      name: 'Endpoint Agents & Firmware / TPM',
      status: 'WARN',
      exitCode: 0,
      summary: `No third-party AV agents; firmware advisory: ${notes.join('; ')}.`,
      remediation: 'Enable UEFI Native Secure Boot, enroll 2023 keys on target hardware, and initialize TPM 2.0.',
    });
  } else {
    results.push({
      id: 'security',
      step: 8,
      name: 'Endpoint Agents & Firmware / TPM',
      status: 'PASS',
      exitCode: 0,
      summary: 'No third-party AV agents; UEFI Secure Boot (2023 CA) and TPM 2.0 Ready confirmed.',
    });
  }

  return results;
}

interface ErrorPatternDef {
  code: string;
  regex: RegExp;
  title: string;
  cause: string;
  remediation: string;
  learnUrl: string;
}

const SYSPREP_ERROR_PATTERNS: ErrorPatternDef[] = [
  {
    code: '0x80073cf2',
    regex: /0x80073cf2|0x3cf2|not provisioned for all users/i,
    title: 'AppX Package Provisioning Mismatch (KB2769827)',
    cause: 'A Microsoft Store or sideloaded AppX package was installed or updated for a user profile without being provisioned for all users.',
    remediation: 'Identify the PackageFullName in setuperr.log and run Remove-AppxPackage -AllUsers -Package "<PackageFullName>" (or Remove-AppxPackage on Windows 10 < 1809), plus Remove-AppxProvisionedPackage -Online if unwanted.',
    learnUrl: 'https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps',
  },
  {
    code: '0x80310039',
    regex: /0x80310039|BdeSysprep|BitLocker/i,
    title: 'BitLocker / Automatic Device Encryption Active',
    cause: 'BdeSysprep.dll blocked generalization because a fixed volume is encrypted, waiting for activation, or only suspended.',
    remediation: 'Run manage-bde -off %SystemDrive% from an elevated prompt and wait until Conversion Status reaches Fully Decrypted (0.0%) and Protection Off.',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-off',
  },
  {
    code: '0x80070005',
    regex: /0x80070005|access is denied/i,
    title: 'Access Denied (Tamper Protection or ACL Lock)',
    cause: 'A third-party endpoint security agent, tamper protection driver, or non-interactive execution context blocked Sysprep file/registry operations.',
    remediation: 'Uninstall third-party security/management agents from the reference image and run Sysprep interactively as local Administrator.',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation',
  },
  {
    code: '0x80070020',
    regex: /0x80070020|sharing violation|used by another process/i,
    title: 'File In Use / Sharing Violation',
    cause: 'Another background process (Windows Update, TiWorker, Explorer, or antivirus scanner) held an open handle on a file during cleanup.',
    remediation: 'Reboot into Audit Mode while physically offline, verify TiWorker/TrustedInstaller are idle, and run Run-Sysprep.cmd immediately.',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep-process-overview',
  },
  {
    code: '0xC004D307',
    regex: /0xc004d307|rearm/i,
    title: 'Activation Rearm / Generalize Limit Exceeded',
    cause: 'The Windows image exceeded its maximum allowed generalization rearm count (1,001 times on Windows 10 and Windows 11).',
    remediation: 'Rebuild the reference image from clean Windows installation media; Microsoft does not support resetting the rearm counter on exhausted images.',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--generalize--a-windows-installation',
  },
  {
    code: '0x80070002',
    regex: /0x80070002|Validate_Upgrade|Sysprep_Generalize_Validate/i,
    title: 'Missing Component or Unsupported Upgraded OS State',
    cause: 'Sysprep could not validate the installation due to an unsupported upgrade path (Windows 10 < 1607) or missing component metadata.',
    remediation: 'Inspect %WINDIR%\\System32\\Sysprep\\Panther\\setupact.log directly before the error timestamp and rebuild from a clean ISO if upgraded.',
    learnUrl: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/sysprep--system-preparation--overview',
  },
];

export function decodeSysprepLog(logText: string): DecodedSysprepError[] {
  const trimmed = logText.trim();
  if (!trimmed) return [];

  const lines = trimmed.split(/\r?\n/);
  const decoded: DecodedSysprepError[] = [];

  for (const def of SYSPREP_ERROR_PATTERNS) {
    const matchedLines = lines.filter((line) => def.regex.test(line));
    if (matchedLines.length > 0) {
      decoded.push({
        code: def.code,
        title: def.title,
        cause: def.cause,
        remediation: def.remediation,
        learnUrl: def.learnUrl,
        matchedLines: matchedLines.slice(0, 4),
      });
    }
  }

  return decoded;
}

export function inspectScriptContent(raw: string): ScriptInspection {
  const hasUtf8Bom = raw.charCodeAt(0) === 0xfeff;
  const crlfMatches = raw.match(/\r\n/g);
  const crlfCount = crlfMatches ? crlfMatches.length : 0;
  const withoutCrlf = raw.replace(/\r\n/g, '');
  const lfMatches = withoutCrlf.match(/\n/g);
  const lfOnlyCount = lfMatches ? lfMatches.length : 0;
  const lineCount = raw.length === 0 ? 0 : raw.split(/\r?\n/).length;

  let nonAsciiChars = 0;
  for (let i = 0; i < raw.length; i += 1) {
    if (raw.charCodeAt(i) > 127) {
      nonAsciiChars += 1;
    }
  }

  const hasStrictMode = /Set-StrictMode\s+-Version\s+2\.0/i.test(raw);
  const deprecatedPatterns: Array<{ label: string; regex: RegExp }> = [
    { label: 'WMIC', regex: /\bwmic\b/i },
    { label: 'Get-WmiObject', regex: /\bGet-WmiObject\b/i },
    { label: 'PowerShell 2.0', regex: /powershell(?:\.exe)?[^\r\n]*-Version\s+2(?:\.0)?\b/i },
    { label: 'VBScript', regex: /\bcscript\b|\bwscript\b|\.vbs\b/i },
    { label: 'MSHTA', regex: /\bmshta\b/i },
  ];

  const deprecatedHits = deprecatedPatterns
    .filter((p) => p.regex.test(raw))
    .map((p) => p.label);

  return {
    lineCount,
    crlfCount,
    lfOnlyCount,
    nonAsciiChars,
    hasUtf8Bom,
    hasStrictMode,
    deprecatedHits,
    isPureAsciiCrlf: !hasUtf8Bom && nonAsciiChars === 0 && lfOnlyCount === 0 && crlfCount > 0,
  };
}
