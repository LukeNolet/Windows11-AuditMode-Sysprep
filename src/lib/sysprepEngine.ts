export type ScriptMode = 'audit-start' | 'sysprep-oobe' | 'sysprep-generalize';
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
  mdmEnrolled: boolean;
  auditBoot: number;
  imageState:
    | 'IMAGE_STATE_UNDEPLOYABLE'
    | 'IMAGE_STATE_GENERALIZE_RESEAL_TO_AUDIT'
    | 'IMAGE_STATE_COMPLETE';
  cleanupState: number;
  generalizationState: number;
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
  hasPolicyTattoos: boolean;
  onBatteryPower: boolean;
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
  mdmEnrolled: false,
  auditBoot: 1,
  imageState: 'IMAGE_STATE_GENERALIZE_RESEAL_TO_AUDIT',
  cleanupState: 2,
  generalizationState: 7,
  physicalNicUp: false,
  hasRoutedGateway: false,
  bitLockerStatus: 'FullyDecrypted',
  freeSpaceGb: 48.6,
  servicingActive: false,
  rebootPending: false,
  pendingFileRenameOps: false,
  strayProfiles: [],
  thirdPartyAv: [],
  hasPolicyTattoos: false,
  onBatteryPower: false,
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

function createGate(
  id: string,
  step: number,
  name: string,
  status: GateStatus,
  exitCode: number,
  summary: string,
  remediation?: string
): GateResult {
  if (remediation === undefined) {
    return { id, step, name, status, exitCode, summary };
  }
  return { id, step, name, status, exitCode, summary, remediation };
}

function evaluateContextGate(state: MachineState): GateResult {
  const name = 'Elevation & Interactive Context';

  if (!state.isAdmin) {
    return createGate(
      'context',
      1,
      name,
      'BLOCK',
      1,
      'Non-elevated shell detected. Signed cmd.exe UAC elevation prompt (defaults Yes in 60s) is required.',
      'Approve the [Y/N] UAC prompt or launch as Administrator (aborts under /NonInteractive).'
    );
  }

  if (state.isLocalSystem) {
    return createGate(
      'context',
      1,
      name,
      'BLOCK',
      2,
      'Running under NT AUTHORITY\\SYSTEM breaks modern shell and AppX registration. Aborts before any registry edits.',
      'Log into the interactive Audit Mode Administrator desktop and re-run.'
    );
  }

  return createGate(
    'context',
    1,
    name,
    'PASS',
    0,
    'Elevated interactive Administrator session confirmed (PS 7 auto-detect / PS 5.1 fallback).'
  );
}

function evaluateAuditStateGate(state: MachineState, isGeneralize: boolean): GateResult {
  const name = 'Audit Mode, Workgroup & Intune MDM Gate';
  const isAuditMode =
    state.imageState !== 'IMAGE_STATE_COMPLETE' &&
    (state.auditBoot === 1 || state.imageState.includes('AUDIT'));

  if (!isAuditMode) {
    return createGate(
      'audit-state',
      2,
      name,
      'BLOCK',
      2,
      `PC is NOT in Windows Audit Mode (ImageState=${state.imageState}, AuditBoot=${state.auditBoot}). Aborts with zero registry writes so live PCs are protected.`,
      'Press Ctrl+Shift+F3 at the OOBE screen while offline to enter Audit Mode.'
    );
  }

  const joins: string[] = [];
  if (state.partOfDomain) joins.push('Active Directory');
  if (state.azureAdJoined) joins.push('Microsoft Entra ID');
  if (state.mdmEnrolled) joins.push('Intune / MDM Enrollment');

  if (joins.length > 0) {
    return createGate(
      'audit-state',
      2,
      name,
      'BLOCK',
      2,
      `Device is enrolled or joined (${joins.join(', ')}). Per Microsoft Learn, Sysprep does NOT strip MDM/Entra IDs and breaks Autopilot.`,
      'Wipe or reinstall clean Windows media; never run Sysprep on an enrolled device.'
    );
  }

  if (state.cleanupState !== 2) {
    return createGate(
      'audit-state',
      2,
      name,
      'BLOCK',
      2,
      `Incomplete prior Sysprep detected (CleanupState=${state.cleanupState}, expected 2).`,
      'Restore a clean VM snapshot or re-image from clean Windows installation media.'
    );
  }

  if (isGeneralize && state.generalizationState !== 7) {
    return createGate(
      'audit-state',
      2,
      name,
      'BLOCK',
      2,
      `Mode [2] (/generalize) blocked: GeneralizationState=${state.generalizationState} (expected 7).`,
      'Use Mode [1] (/oobe /shutdown) for single-PC Autopilot prep or rebuild from clean ISO.'
    );
  }

  return createGate(
    'audit-state',
    2,
    name,
    'PASS',
    0,
    `Audit Mode & clean Workgroup confirmed (zero AD/Entra/Intune MDM, CleanupState=2, GeneralizationState=${state.generalizationState}).`
  );
}

function evaluateEditionGate(state: MachineState): GateResult {
  const name = 'OS Build, Edition & Autopilot Eligibility';

  if (state.buildNumber < 10240) {
    return createGate(
      'edition',
      3,
      name,
      'BLOCK',
      2,
      `Unsupported Windows build (${state.buildNumber}). Windows 10 (1507 / 10240) or Windows 11 (21H2-26H2+) required.`,
      'Deploy a supported Windows 10 or Windows 11 release.'
    );
  }

  if (state.upgradedOs && state.buildNumber < 14393) {
    return createGate(
      'edition',
      3,
      name,
      'BLOCK',
      2,
      `In-place upgraded OS detected on Build ${state.buildNumber}. Sysprep is unsupported on upgraded images before Windows 10 1607 (14393).`,
      'Rebuild the reference image from a clean Windows ISO.'
    );
  }

  if (state.editionId === 'Core') {
    return createGate(
      'edition',
      3,
      name,
      'WARN',
      0,
      `${state.osFamily} Home/Core (${state.osVersion}, Build ${state.buildNumber}) does NOT support Autopilot Pre-Provisioning or Store AutoDownload GPO.`,
      'Upgrade to Pro, Enterprise, or Education for Autopilot and Intune workflows.'
    );
  }

  if (state.upgradedOs) {
    return createGate(
      'edition',
      3,
      name,
      'WARN',
      0,
      `${state.osFamily} ${state.editionId} (${state.osVersion}, Build ${state.buildNumber}) was in-place upgraded. Clean ISO is recommended.`,
      'Prefer building from clean installation media when preparing enterprise images.'
    );
  }

  return createGate(
    'edition',
    3,
    name,
    'PASS',
    0,
    `${state.osFamily} ${state.editionId} (${state.osVersion}, Build ${state.buildNumber}) supports Autopilot Pre-Provisioning & Intune.`
  );
}

function evaluateServicingGate(state: MachineState, isSysprep: boolean): GateResult {
  const name = 'Pending Reboots, Servicing Locks & Disk Space';
  const severity: GateStatus = isSysprep ? 'BLOCK' : 'WARN';
  const exitCode = isSysprep ? 2 : 0;

  if (state.freeSpaceGb < 5) {
    return createGate(
      'servicing',
      4,
      name,
      severity,
      exitCode,
      `Low system drive free space (${state.freeSpaceGb.toFixed(1)} GB; minimum 5.0 GB required).`,
      'Free at least 5.0 GB on %SystemDrive% before running Sysprep.'
    );
  }

  if (state.rebootPending || state.servicingActive) {
    const issue = state.rebootPending
      ? 'Pending CBS / Windows Update / pending.xml reboot detected'
      : 'Active TiWorker / TrustedInstaller / DISM servicing lock running';
    return createGate(
      'servicing',
      4,
      name,
      severity,
      exitCode,
      `${issue} (${state.freeSpaceGb.toFixed(1)} GB free).`,
      'Reboot once in Audit Mode so updates/drivers finish cleanly, then re-run Run-Sysprep.cmd.'
    );
  }

  if (state.pendingFileRenameOps) {
    return createGate(
      'servicing',
      4,
      name,
      'WARN',
      0,
      `Non-empty PendingFileRenameOperations entries exist (${state.freeSpaceGb.toFixed(1)} GB free).`,
      'Consider rebooting once in Audit Mode so staged driver/MSI files commit cleanly.'
    );
  }

  return createGate(
    'servicing',
    4,
    name,
    'PASS',
    0,
    `Zero pending CBS/WU/pending.xml reboots, zero active servicing locks, ${state.freeSpaceGb.toFixed(1)} GB free.`
  );
}

function evaluateBitLockerGate(state: MachineState, isSysprep: boolean): GateResult {
  const name = 'BitLocker / Device Encryption (0x80310039)';

  if (state.bitLockerStatus !== 'FullyDecrypted') {
    return createGate(
      'bitlocker',
      5,
      name,
      isSysprep ? 'BLOCK' : 'WARN',
      isSysprep ? 2 : 0,
      `Fixed volume encryption state is ${state.bitLockerStatus}. BdeSysprep.dll will fail with 0x80310039.`,
      'Run manage-bde -off %SystemDrive% and wait until Conversion Status reaches Fully Decrypted (0.0%).'
    );
  }

  return createGate(
    'bitlocker',
    5,
    name,
    'PASS',
    0,
    'All fixed volumes verified FullyDecrypted (0.0%, Protection Off) across 3-tier locale-independent checks.'
  );
}

function evaluateAppxGate(appxMismatches: AppxMismatch[], isGeneralize: boolean): GateResult {
  const name = 'Store AppX Provisioning Parity (0x80073cf2)';

  if (appxMismatches.length === 0) {
    return createGate(
      'appx',
      6,
      name,
      'PASS',
      0,
      'Zero Store AppX mismatches — both Mode [1] (/oobe) and Mode [2] (/generalize) are clean.'
    );
  }

  if (isGeneralize) {
    return createGate(
      'appx',
      6,
      name,
      'BLOCK',
      2,
      `${appxMismatches.length} Store AppX mismatch(es) hard-block Mode [2] (/generalize) to prevent 0x80073cf2.`,
      appxMismatches[0].remediationCommand
    );
  }

  return createGate(
    'appx',
    6,
    name,
    'WARN',
    0,
    `${appxMismatches.length} Store AppX mismatch(es) detected — SAFE for Mode [1] (/oobe /shutdown); blocks Mode [2] (/generalize).`,
    'Use Mode [1] (/oobe /shutdown) for single-PC Autopilot prep, or remove mismatched packages before /generalize.'
  );
}

function evaluateAutopilotGate(
  state: MachineState,
  isSysprep: boolean,
  isGeneralize: boolean
): GateResult {
  const name = 'Autopilot Cleanliness, TPM/UEFI, AV & AC Power';

  if (isGeneralize && state.thirdPartyAv.length > 0) {
    return createGate(
      'autopilot',
      7,
      name,
      'BLOCK',
      2,
      `Mode [2] (/generalize) blocked: third-party AV/EDR detected (${state.thirdPartyAv.join(', ')}). Risks cloned agent UUIDs.`,
      'Uninstall third-party AV/EDR before capturing a golden image; deploy post-OOBE via Intune.'
    );
  }

  const advisories: string[] = [];
  if (state.thirdPartyAv.length > 0) advisories.push(`3P AV/EDR (${state.thirdPartyAv.join(', ')})`);
  if (state.hasPolicyTattoos) advisories.push('WSUS/WU/Telemetry policy tattoo');
  if (state.strayProfiles.length > 0) advisories.push(`extra local profile(s): ${state.strayProfiles.join(', ')}`);
  if (state.onBatteryPower && isSysprep) advisories.push('running on battery power (connect AC)');
  if (!state.secureBootEnabled) advisories.push('Secure Boot disabled');
  if (!state.has2023Cert) advisories.push('Windows UEFI CA 2023 missing in db');
  if (state.tpmSpecVersion !== '2.0' || !state.tpmReady) {
    advisories.push(`TPM ${state.tpmSpecVersion} (Ready=${state.tpmReady})`);
  }

  if (advisories.length > 0) {
    return createGate(
      'autopilot',
      7,
      name,
      'WARN',
      0,
      `Autopilot / hardware advisories: ${advisories.join('; ')}.`,
      'Connect AC power, clear WSUS/telemetry tattoos and extra local users, and verify TPM 2.0 + UEFI CA 2023.'
    );
  }

  return createGate(
    'autopilot',
    7,
    name,
    'PASS',
    0,
    'TPM 2.0 Ready, UEFI CA 2023 present, AC power OK, zero policy tattoos, zero extra users, zero 3P AV/EDR.'
  );
}

function evaluateNetworkGate(state: MachineState, mode: ScriptMode): GateResult {
  const name = 'Network Isolation & Store Policy Hygiene';
  const reasons: string[] = [];
  if (state.physicalNicUp) reasons.push('active physical NIC');
  if (state.hasRoutedGateway) reasons.push('routed default gateway');

  if (reasons.length === 0) {
    const summary =
      mode === 'audit-start'
        ? 'Network offline. Temporary Store AutoDownload=2 lock applied cleanly.'
        : 'Network offline. Run-Sysprep.cmd will delete both AutoDownload and the empty WindowsStore parent key (zero Intune tattoo).';
    return createGate('network', 8, name, 'PASS', 0, summary);
  }

  const detail = reasons.join(' + ');
  if (mode === 'sysprep-oobe') {
    return createGate(
      'network',
      8,
      name,
      'PASS',
      0,
      `Network is ONLINE (${detail}). Optional to disconnect for Mode [1] (/oobe); temporary Store policy key will be deleted cleanly.`
    );
  }

  const summary =
    mode === 'audit-start'
      ? `Network is ONLINE (${detail}). Locking Store AutoDownload=2 immediately to stop Store updates.`
      : `Network is ONLINE (${detail}). Strongly recommended to disconnect before Mode [2] (/generalize) to prevent Store sync after removing AutoDownload=2.`;

  return createGate(
    'network',
    8,
    name,
    'WARN',
    0,
    summary,
    'Disconnect Ethernet/Wi-Fi before running Audit Start or Mode [2] (/generalize).'
  );
}

export function evaluatePreflightGates(
  state: MachineState,
  mode: ScriptMode,
  appxMismatches: AppxMismatch[]
): GateResult[] {
  const isSysprep = mode !== 'audit-start';
  const isGeneralize = mode === 'sysprep-generalize';

  return [
    evaluateContextGate(state),
    evaluateAuditStateGate(state, isGeneralize),
    evaluateEditionGate(state),
    evaluateServicingGate(state, isSysprep),
    evaluateBitLockerGate(state, isSysprep),
    evaluateAppxGate(appxMismatches, isGeneralize),
    evaluateAutopilotGate(state, isSysprep, isGeneralize),
    evaluateNetworkGate(state, mode),
  ];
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
    remediation: 'For single-PC Autopilot Pre-Provisioning use Mode [1] (/oobe /shutdown). For Mode [2] (/generalize), run Remove-AppxPackage -AllUsers -Package "<PackageFullName>" (or Remove-AppxPackage on Windows 10 < 1809).',
    learnUrl: 'https://learn.microsoft.com/en-us/troubleshoot/windows-client/deployment/sysprep-fails-remove-or-update-store-apps',
  },
  {
    code: '0x80310039',
    regex: /0x80310039|BdeSysprep|BitLocker/i,
    title: 'BitLocker / Automatic Device Encryption Active',
    cause: 'BdeSysprep.dll blocked Sysprep because a fixed volume is encrypted, waiting for activation, or only suspended.',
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
