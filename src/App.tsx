import React, { useMemo, useState } from 'react';
import {
  ClipboardCheck,
  FileCode2,
  FileSearch,
  Layers,
  ShieldCheck,
} from 'lucide-react';
import {
  AppxUserPackage,
  DEFAULT_MACHINE_STATE,
  DEFAULT_PROVISIONED_PACKAGES,
  DEFAULT_USER_PACKAGES,
  MachineState,
  ScriptMode,
  evaluateAppxParity,
  evaluatePreflightGates,
} from './lib/sysprepEngine';
import { PreFlightView } from './components/PreFlightView';
import { AppxParityView } from './components/AppxParityView';
import { ErrorDecoderView } from './components/ErrorDecoderView';
import { ScriptWorkbenchView } from './components/ScriptWorkbenchView';
import { AuditFindingsView } from './components/AuditFindingsView';

type ActiveSection = 'preflight' | 'appx' | 'decoder' | 'workbench' | 'audit';

interface NavItem {
  id: ActiveSection;
  label: string;
  icon: React.ComponentType<{ className?: string; 'aria-hidden'?: boolean }>;
}

const NAV_ITEMS: NavItem[] = [
  { id: 'preflight', label: 'Pre-Flight Simulator', icon: ShieldCheck },
  { id: 'appx', label: 'AppX Parity', icon: Layers },
  { id: 'decoder', label: 'Error Decoder', icon: FileSearch },
  { id: 'workbench', label: 'Script Workbench', icon: FileCode2 },
  { id: 'audit', label: 'Compliance Audit', icon: ClipboardCheck },
];

export function App() {
  const [section, setSection] = useState<ActiveSection>('preflight');
  const [mode, setMode] = useState<ScriptMode>('sysprep-oobe');
  const [machineState, setMachineState] = useState<MachineState>(DEFAULT_MACHINE_STATE);
  const [userPackages, setUserPackages] = useState<AppxUserPackage[]>(DEFAULT_USER_PACKAGES);

  const appxMismatches = useMemo(
    () =>
      evaluateAppxParity(
        userPackages,
        DEFAULT_PROVISIONED_PACKAGES,
        machineState.buildNumber
      ),
    [userPackages, machineState.buildNumber]
  );

  const gates = useMemo(
    () => evaluatePreflightGates(machineState, mode, appxMismatches),
    [machineState, mode, appxMismatches]
  );

  const handleReset = () => {
    setMachineState(DEFAULT_MACHINE_STATE);
    setUserPackages(DEFAULT_USER_PACKAGES);
  };

  const handleApplyPreset = (
    preset: 'clean' | 'intune-mdm' | 'bitlocker' | 'reboot-battery' | 'win10-legacy'
  ) => {
    if (preset === 'clean') {
      handleReset();
      return;
    }
    if (preset === 'bitlocker') {
      setMachineState({
        ...DEFAULT_MACHINE_STATE,
        bitLockerStatus: 'WaitingForActivation',
      });
      return;
    }
    if (preset === 'intune-mdm') {
      setMachineState({
        ...DEFAULT_MACHINE_STATE,
        physicalNicUp: true,
        hasRoutedGateway: true,
        azureAdJoined: true,
        mdmEnrolled: true,
      });
      return;
    }
    if (preset === 'reboot-battery') {
      setMachineState({
        ...DEFAULT_MACHINE_STATE,
        rebootPending: true,
        onBatteryPower: true,
        hasPolicyTattoos: true,
      });
      return;
    }
    if (preset === 'win10-legacy') {
      setMachineState({
        ...DEFAULT_MACHINE_STATE,
        osFamily: 'Windows 10',
        osVersion: '1511',
        buildNumber: 10586,
        editionId: 'Professional',
        upgradedOs: true,
        tpmSpecVersion: '1.2',
        has2023Cert: false,
      });
    }
  };

  const handleInjectAppxMismatch = () => {
    const sampleId = 'pkg-sample-bingnews';
    if (userPackages.some((p) => p.id === sampleId)) return;
    setUserPackages((prev) => [
      ...prev,
      {
        id: sampleId,
        name: 'Microsoft.BingNews',
        packageFullName: 'Microsoft.BingNews_4.55.62231.0_x64__8wekyb3d8bbwe',
        version: '4.55.62231.0',
        signatureKind: 'Store',
        isFramework: false,
        nonRemovable: false,
        installState: 'Installed',
      },
    ]);
  };

  const handleRemoveUserPackage = (id: string) => {
    setUserPackages((prev) => prev.filter((pkg) => pkg.id !== id));
  };

  const handleAddCustomPackage = (pkg: AppxUserPackage) => {
    setUserPackages((prev) => [...prev, pkg]);
  };

  const activeNav = NAV_ITEMS.find((n) => n.id === section) ?? NAV_ITEMS[0];

  return (
    <div className="min-h-screen bg-[#F8FAFC] text-[#0F172A] flex flex-col lg:flex-row">
      {/* Left Navigation Sidebar */}
      <aside className="w-full shrink-0 border-b border-slate-200 bg-white lg:w-64 lg:border-r lg:border-b-0">
        <div className="flex h-14 items-center border-b border-slate-200 px-5">
          <span className="text-sm font-bold tracking-tight text-slate-900 whitespace-nowrap">
            Audit Mode &amp; Sysprep
          </span>
        </div>

        <nav aria-label="Primary navigation" className="flex gap-1 overflow-x-auto p-3 lg:flex-col">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const isActive = item.id === section;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => setSection(item.id)}
                aria-current={isActive ? 'page' : undefined}
                className={`flex items-center gap-2.5 rounded-md px-3 py-2 text-left text-sm font-medium whitespace-nowrap transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8] ${
                  isActive
                    ? 'bg-[#0067B8]/10 text-[#005A9E]'
                    : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
                }`}
              >
                <Icon className="h-4 w-4 shrink-0" aria-hidden={true} />
                <span>{item.label}</span>
              </button>
            );
          })}
        </nav>

        <div className="hidden border-t border-slate-100 px-5 py-4 text-xs text-slate-500 lg:block">
          <p className="font-medium text-slate-700">Repository Baseline</p>
          <p className="mt-1 font-mono tabular-nums">v3.3.0 · Modular Components</p>
          <p className="mt-1">Win 10 &amp; 11 · Autopilot Safe</p>
        </div>
      </aside>

      {/* Main Content Viewport */}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex h-14 items-center justify-between gap-4 border-b border-slate-200 bg-white px-6">
          <div className="flex min-w-0 items-center gap-2 text-sm">
            <span className="text-slate-400 whitespace-nowrap">Sysprep Console</span>
            <span aria-hidden="true" className="text-slate-300">
              /
            </span>
            <h1 className="truncate font-semibold text-slate-900">{activeNav.label}</h1>
          </div>

          <button
            type="button"
            onClick={() => setSection(section === 'workbench' ? 'preflight' : 'workbench')}
            className="rounded-md bg-[#0067B8] px-3.5 py-1.5 text-xs font-medium text-white whitespace-nowrap shrink-0 hover:bg-[#005A9E] transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
          >
            {section === 'workbench' ? 'Back to Simulator' : 'Open Script Workbench'}
          </button>
        </header>

        <main className="mx-auto w-full max-w-[1240px] flex-1 p-6">
          {section === 'preflight' && (
            <PreFlightView
              mode={mode}
              onModeChange={setMode}
              state={machineState}
              onStateChange={setMachineState}
              gates={gates}
              onReset={handleReset}
              onApplyPreset={handleApplyPreset}
            />
          )}

          {section === 'appx' && (
            <AppxParityView
              userPackages={userPackages}
              provisionedPackages={DEFAULT_PROVISIONED_PACKAGES}
              mismatches={appxMismatches}
              buildNumber={machineState.buildNumber}
              onAddMismatchSample={handleInjectAppxMismatch}
              onRemoveUserPackage={handleRemoveUserPackage}
              onAddCustomPackage={handleAddCustomPackage}
            />
          )}

          {section === 'decoder' && <ErrorDecoderView />}

          {section === 'workbench' && <ScriptWorkbenchView />}

          {section === 'audit' && <AuditFindingsView />}
        </main>
      </div>
    </div>
  );
}

export default App;
