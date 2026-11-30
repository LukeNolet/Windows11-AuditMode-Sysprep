import React from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  RotateCcw,
  XCircle,
} from 'lucide-react';
import {
  GateResult,
  MachineState,
  ScriptMode,
} from '../lib/sysprepEngine';

interface PreFlightViewProps {
  mode: ScriptMode;
  onModeChange: (mode: ScriptMode) => void;
  state: MachineState;
  onStateChange: (next: MachineState) => void;
  gates: GateResult[];
  onReset: () => void;
  onApplyPreset: (
    preset: 'clean' | 'intune-mdm' | 'bitlocker' | 'reboot-battery' | 'win10-legacy'
  ) => void;
}

export const PreFlightView: React.FC<PreFlightViewProps> = ({
  mode,
  onModeChange,
  state,
  onStateChange,
  gates,
  onReset,
  onApplyPreset,
}) => {
  const passCount = gates.filter((g) => g.status === 'PASS').length;
  const warnCount = gates.filter((g) => g.status === 'WARN').length;
  const blockCount = gates.filter((g) => g.status === 'BLOCK').length;
  const firstBlocker = gates.find((g) => g.status === 'BLOCK');

  const update = <K extends keyof MachineState>(key: K, value: MachineState[K]) => {
    onStateChange({ ...state, [key]: value });
  };

  const handleOsPreset = (value: string) => {
    switch (value) {
      case 'win11-26h2':
        onStateChange({ ...state, osFamily: 'Windows 11', osVersion: '26H2', buildNumber: 26300 });
        break;
      case 'win11-25h2':
        onStateChange({ ...state, osFamily: 'Windows 11', osVersion: '25H2', buildNumber: 26200 });
        break;
      case 'win11-24h2':
        onStateChange({ ...state, osFamily: 'Windows 11', osVersion: '24H2', buildNumber: 26100 });
        break;
      case 'win11-23h2':
        onStateChange({ ...state, osFamily: 'Windows 11', osVersion: '23H2', buildNumber: 22631 });
        break;
      case 'win10-22h2':
        onStateChange({ ...state, osFamily: 'Windows 10', osVersion: '22H2', buildNumber: 19045 });
        break;
      case 'win10-1809':
        onStateChange({ ...state, osFamily: 'Windows 10', osVersion: '1809', buildNumber: 17763 });
        break;
      case 'win10-1511':
        onStateChange({ ...state, osFamily: 'Windows 10', osVersion: '1511', buildNumber: 10586 });
        break;
      default:
        break;
    }
  };

  const currentOsKey =
    state.buildNumber === 26300
      ? 'win11-26h2'
      : state.buildNumber === 26200
        ? 'win11-25h2'
        : state.buildNumber === 26100
          ? 'win11-24h2'
          : state.buildNumber === 22631
            ? 'win11-23h2'
            : state.buildNumber === 19045
              ? 'win10-22h2'
              : state.buildNumber === 17763
                ? 'win10-1809'
                : 'win10-1511';

  return (
    <div className="space-y-6">
      {/* Toolbar: Mode switch + scenario presets */}
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-200 pb-4">
        <div
          className="inline-flex flex-wrap items-center gap-1 rounded-lg bg-slate-100 p-1"
          role="tablist"
          aria-label="Script execution phase"
        >
          <button
            type="button"
            role="tab"
            aria-selected={mode === 'audit-start'}
            onClick={() => onModeChange('audit-start')}
            className={`rounded-md px-3 py-1.5 text-sm font-medium whitespace-nowrap transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8] ${
              mode === 'audit-start'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Audit Mode Start
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === 'sysprep-oobe'}
            onClick={() => onModeChange('sysprep-oobe')}
            className={`rounded-md px-3 py-1.5 text-sm font-medium whitespace-nowrap transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8] ${
              mode === 'sysprep-oobe'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Mode [1] OOBE Only
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={mode === 'sysprep-generalize'}
            onClick={() => onModeChange('sysprep-generalize')}
            className={`rounded-md px-3 py-1.5 text-sm font-medium whitespace-nowrap transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8] ${
              mode === 'sysprep-generalize'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Mode [2] Generalize + OOBE
          </button>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => onApplyPreset('bitlocker')}
            className="rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            Simulate BitLocker Block
          </button>
          <button
            type="button"
            onClick={() => onApplyPreset('intune-mdm')}
            className="rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            Simulate Intune + Entra ID
          </button>
          <button
            type="button"
            onClick={() => onApplyPreset('reboot-battery')}
            className="rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            Simulate Reboot + Battery
          </button>
          <button
            type="button"
            onClick={() => onApplyPreset('win10-legacy')}
            className="rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            Simulate Win 10 1511 Upgrade
          </button>
          <button
            type="button"
            onClick={onReset}
            className="inline-flex items-center gap-1.5 rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" />
            Reset Baseline
          </button>
        </div>
      </div>

      {/* Summary metrics strip */}
      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <div className="rounded-lg border border-slate-200 bg-white px-4 py-3.5">
          <p className="text-xs font-medium text-slate-500">Overall Readiness</p>
          <p
            className={`mt-1 text-lg font-semibold ${
              blockCount > 0 ? 'text-[#DC2626]' : warnCount > 0 ? 'text-[#D97706]' : 'text-[#16A34A]'
            }`}
          >
            {blockCount > 0
              ? 'Blocked'
              : warnCount > 0
                ? 'Ready with Warnings'
                : mode === 'audit-start'
                  ? 'Ready for Updates'
                  : mode === 'sysprep-oobe'
                    ? 'Ready to Reseal (OOBE)'
                    : 'Ready to Generalize'}
          </p>
        </div>
        <div className="rounded-lg border border-slate-200 bg-white px-4 py-3.5">
          <p className="text-xs font-medium text-slate-500">Gates Passed</p>
          <p className="mt-1 font-mono text-lg font-semibold text-slate-900 tabular-nums">
            {passCount} / {gates.length}
          </p>
        </div>
        <div className="rounded-lg border border-slate-200 bg-white px-4 py-3.5">
          <p className="text-xs font-medium text-slate-500">Warnings / Blocks</p>
          <p className="mt-1 font-mono text-lg font-semibold text-slate-900 tabular-nums">
            {warnCount} warn · {blockCount} block
          </p>
        </div>
        <div className="rounded-lg border border-slate-200 bg-white px-4 py-3.5">
          <p className="text-xs font-medium text-slate-500">Projected Exit Code</p>
          <p className="mt-1 font-mono text-lg font-semibold text-slate-900 tabular-nums">
            {firstBlocker ? `Exit ${firstBlocker.exitCode}` : 'Exit 0'}
          </p>
        </div>
      </div>

      {/* Main 2-column workspace: left controls, right live parity gate matrix */}
      <div className="grid grid-cols-1 gap-6 xl:grid-cols-12">
        <section
          aria-label="Reference machine parameters"
          className="rounded-lg border border-slate-200 bg-white p-5 xl:col-span-5"
        >
          <div className="mb-4 border-b border-slate-100 pb-3">
            <h2 className="text-base font-semibold text-slate-900">Reference Machine State</h2>
            <p className="mt-0.5 text-xs text-slate-500">
              Toggle host conditions to verify exact exit codes and remediation output across Windows 10 and 11.
            </p>
          </div>

          <div className="space-y-4 text-sm">
            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">Operating System Build</span>
                <select
                  value={currentOsKey}
                  onChange={(e) => handleOsPreset(e.target.value)}
                  className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
                >
                  <option value="win11-26h2">Windows 11 26H2 (26300)</option>
                  <option value="win11-25h2">Windows 11 25H2 (26200)</option>
                  <option value="win11-24h2">Windows 11 24H2 / LTSC (26100)</option>
                  <option value="win11-23h2">Windows 11 23H2 (22631)</option>
                  <option value="win10-22h2">Windows 10 22H2 (19045)</option>
                  <option value="win10-1809">Windows 10 1809 LTSC (17763)</option>
                  <option value="win10-1511">Windows 10 1511 (10586)</option>
                </select>
              </label>

              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">EditionID</span>
                <select
                  value={state.editionId}
                  onChange={(e) => update('editionId', e.target.value as MachineState['editionId'])}
                  className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
                >
                  <option value="Enterprise">Enterprise</option>
                  <option value="Professional">Professional</option>
                  <option value="Education">Education</option>
                  <option value="EnterpriseS">EnterpriseS (LTSC)</option>
                  <option value="Core">Core (Home)</option>
                </select>
              </label>
            </div>

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">BitLocker Volume State</span>
                <select
                  value={state.bitLockerStatus}
                  onChange={(e) => update('bitLockerStatus', e.target.value as MachineState['bitLockerStatus'])}
                  className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
                >
                  <option value="FullyDecrypted">FullyDecrypted (0.0%)</option>
                  <option value="WaitingForActivation">Waiting for Activation</option>
                  <option value="UsedSpaceOnlyEncrypted">Used Space Only Encrypted</option>
                  <option value="FullyEncrypted">FullyEncrypted (100%)</option>
                  <option value="DecryptionInProgress">Decryption in Progress</option>
                </select>
              </label>

              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">ImageState</span>
                <select
                  value={state.imageState}
                  onChange={(e) => update('imageState', e.target.value as MachineState['imageState'])}
                  className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
                >
                  <option value="IMAGE_STATE_UNDEPLOYABLE">IMAGE_STATE_UNDEPLOYABLE</option>
                  <option value="IMAGE_STATE_GENERALIZE_RESEAL_TO_AUDIT">GENERALIZE_RESEAL_TO_AUDIT</option>
                  <option value="IMAGE_STATE_COMPLETE">IMAGE_STATE_COMPLETE</option>
                </select>
              </label>
            </div>

            <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">TPM SpecVersion</span>
                <select
                  value={state.tpmSpecVersion}
                  onChange={(e) => update('tpmSpecVersion', e.target.value as MachineState['tpmSpecVersion'])}
                  className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
                >
                  <option value="2.0">TPM 2.0</option>
                  <option value="1.2">TPM 1.2 (Legacy Win 10)</option>
                  <option value="None">No TPM Detected</option>
                </select>
              </label>

              <label className="block">
                <span className="mb-1 block text-xs font-medium text-slate-700">
                  System Drive Free Space ({state.freeSpaceGb.toFixed(1)} GB)
                </span>
                <input
                  type="range"
                  min={1}
                  max={80}
                  step={0.5}
                  value={state.freeSpaceGb}
                  onChange={(e) => update('freeSpaceGb', Number(e.target.value))}
                  className="mt-2 w-full accent-[#0067B8]"
                />
              </label>
            </div>

            <div className="grid grid-cols-1 gap-2.5 border-t border-slate-100 pt-3 sm:grid-cols-2">
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.physicalNicUp}
                  onChange={(e) => update('physicalNicUp', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Physical NIC Link Up
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.hasRoutedGateway}
                  onChange={(e) => update('hasRoutedGateway', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Default Route Present
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.partOfDomain}
                  onChange={(e) => update('partOfDomain', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Active Directory Joined
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.azureAdJoined}
                  onChange={(e) => update('azureAdJoined', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Microsoft Entra ID Joined
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.isLocalSystem}
                  onChange={(e) => update('isLocalSystem', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Running as LOCAL SYSTEM
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.cleanupState !== 2}
                  onChange={(e) => update('cleanupState', e.target.checked ? 1 : 2)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Broken CleanupState (1)
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.servicingActive}
                  onChange={(e) => update('servicingActive', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                TiWorker Active
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.rebootPending}
                  onChange={(e) => update('rebootPending', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                CBS / WU Reboot Pending
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.upgradedOs}
                  onChange={(e) => update('upgradedOs', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                In-Place Upgraded OS
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.thirdPartyAv.length > 0}
                  onChange={(e) =>
                    update('thirdPartyAv', e.target.checked ? ['Third-Party Endpoint Agent'] : [])
                  }
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Third-Party AV Registered
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.strayProfiles.length > 0}
                  onChange={(e) =>
                    update('strayProfiles', e.target.checked ? ['temp-tech', 'defaultuser0'] : [])
                  }
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Stray User Folders
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.mdmEnrolled}
                  onChange={(e) => update('mdmEnrolled', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Intune / MDM Enrolled
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.hasPolicyTattoos}
                  onChange={(e) => update('hasPolicyTattoos', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                WSUS / Telemetry Policy Tattoo
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.onBatteryPower}
                  onChange={(e) => update('onBatteryPower', e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Running on Battery Power
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={state.generalizationState !== 7}
                  onChange={(e) => update('generalizationState', e.target.checked ? 3 : 7)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Broken GeneralizationState (!= 7)
              </label>
              <label className="flex items-center gap-2 text-xs text-slate-700">
                <input
                  type="checkbox"
                  checked={!state.has2023Cert}
                  onChange={(e) => update('has2023Cert', !e.target.checked)}
                  className="h-4 w-4 rounded border-slate-300 accent-[#0067B8]"
                />
                Missing UEFI CA 2023
              </label>
            </div>
          </div>
        </section>

        <section
          aria-label="Pre-flight parity evaluation results"
          className="rounded-lg border border-slate-200 bg-white xl:col-span-7"
        >
          <div className="flex items-center justify-between border-b border-slate-200 px-5 py-3.5">
            <div>
              <h2 className="text-base font-semibold text-slate-900">
                1:1 Pre-Flight Parity Gates
              </h2>
              <p className="text-xs text-slate-500">
                {mode === 'audit-start'
                  ? 'Evaluating RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd (Audit-Mode gate before registry write)'
                  : mode === 'sysprep-oobe'
                    ? 'Evaluating Run-Sysprep.cmd Mode [1] (/oobe /shutdown — Recommended for Autopilot Pre-Provisioning)'
                    : 'Evaluating Run-Sysprep.cmd Mode [2] (/generalize /oobe /shutdown — Golden Image Capture)'}
              </p>
            </div>
            <span className="font-mono text-xs text-slate-500 tabular-nums">
              Build {state.buildNumber}
            </span>
          </div>

          <div className="divide-y divide-slate-100">
            {gates.map((gate) => (
              <div key={gate.id} className="px-5 py-3.5 hover:bg-slate-50/70 transition-colors">
                <div className="flex items-start justify-between gap-4">
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-2">
                      <span className="font-mono text-xs text-slate-400 tabular-nums">
                        0{gate.step}
                      </span>
                      <h3 className="text-sm font-semibold text-slate-900">{gate.name}</h3>
                    </div>
                    <p className="mt-1 text-xs leading-relaxed text-slate-600">{gate.summary}</p>
                    {gate.remediation && (
                      <p className="mt-1.5 font-mono text-xs text-slate-700">
                        Action: {gate.remediation}
                      </p>
                    )}
                  </div>

                  <div className="flex shrink-0 items-center gap-1.5 pt-0.5 text-xs font-semibold">
                    {gate.status === 'PASS' && (
                      <span className="inline-flex items-center gap-1 text-[#16A34A]">
                        <CheckCircle2 className="h-4 w-4" aria-hidden="true" />
                        PASS
                      </span>
                    )}
                    {gate.status === 'WARN' && (
                      <span className="inline-flex items-center gap-1 text-[#D97706]">
                        <AlertTriangle className="h-4 w-4" aria-hidden="true" />
                        WARN
                      </span>
                    )}
                    {gate.status === 'BLOCK' && (
                      <span className="inline-flex items-center gap-1 text-[#DC2626]">
                        <XCircle className="h-4 w-4" aria-hidden="true" />
                        BLOCK ({gate.exitCode})
                      </span>
                    )}
                  </div>
                </div>
              </div>
            ))}
          </div>
        </section>
      </div>
    </div>
  );
};
