import React, { useState } from 'react';
import { AlertTriangle, CheckCircle2, Plus, Trash2 } from 'lucide-react';
import {
  AppxMismatch,
  AppxProvisionedPackage,
  AppxUserPackage,
} from '../lib/sysprepEngine';

interface AppxParityViewProps {
  userPackages: AppxUserPackage[];
  provisionedPackages: AppxProvisionedPackage[];
  mismatches: AppxMismatch[];
  buildNumber: number;
  onAddMismatchSample: () => void;
  onRemoveUserPackage: (id: string) => void;
  onAddCustomPackage: (pkg: AppxUserPackage) => void;
}

export const AppxParityView: React.FC<AppxParityViewProps> = ({
  userPackages,
  provisionedPackages,
  mismatches,
  buildNumber,
  onAddMismatchSample,
  onRemoveUserPackage,
  onAddCustomPackage,
}) => {
  const [search, setSearch] = useState('');
  const [nameInput, setNameInput] = useState('');
  const [versionInput, setVersionInput] = useState('1.0.0.0');
  const [signatureInput, setSignatureInput] = useState<AppxUserPackage['signatureKind']>('Store');

  const mismatchSet = new Set(mismatches.map((m) => m.packageFullName));

  const filteredPackages = userPackages.filter((pkg) => {
    const q = search.trim().toLowerCase();
    if (!q) return true;
    return pkg.name.toLowerCase().includes(q) || pkg.packageFullName.toLowerCase().includes(q);
  });

  const handleAddSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleanName = nameInput.trim().replace(/\s+/g, '');
    const cleanVer = versionInput.trim().replace(/\s+/g, '');
    if (!cleanName || !cleanVer) return;

    const fullName = `${cleanName}_${cleanVer}_x64__8wekyb3d8bbwe`;
    onAddCustomPackage({
      id: `pkg-${Date.now()}`,
      name: cleanName,
      packageFullName: fullName,
      version: cleanVer,
      signatureKind: signatureInput,
      isFramework: false,
      nonRemovable: false,
      installState: 'Installed',
    });
    setNameInput('');
    setVersionInput('1.0.0.0');
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-200 pb-4">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">
            Store AppX Provisioning Parity (KB2769827 / 0x80073cf2)
          </h2>
          <p className="mt-0.5 text-sm text-slate-600">
            Compares installed per-user AppX packages against <code className="text-xs">Get-AppxProvisionedPackage -Online</code> for Build{' '}
            <span className="font-mono tabular-nums">{buildNumber}</span>. Mismatches are safe for Mode [1] (<code className="text-xs">/oobe /shutdown</code>) and hard-blocked only for Mode [2] (<code className="text-xs">/generalize</code>).
          </p>
        </div>

        <button
          type="button"
          onClick={onAddMismatchSample}
          className="rounded-md bg-[#0067B8] px-3.5 py-2 text-xs font-medium text-white whitespace-nowrap hover:bg-[#005A9E] transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
        >
          Inject Store Update Mismatch
        </button>
      </div>

      {/* Parity verdict banner */}
      <div className="rounded-lg border border-slate-200 bg-white p-4">
        {mismatches.length === 0 ? (
          <div className="flex items-center gap-2.5 text-sm text-[#16A34A]">
            <CheckCircle2 className="h-4 w-4 shrink-0" aria-hidden="true" />
            <span className="font-medium">
              All {userPackages.length} evaluated packages match the provisioned baseline. Both Mode [1] (/oobe) and Mode [2] (/generalize) pass.
            </span>
          </div>
        ) : (
          <div className="space-y-3">
            <div className="flex items-center gap-2 text-sm font-semibold text-[#DC2626]">
              <AlertTriangle className="h-4 w-4 shrink-0" aria-hidden="true" />
              <span>
                {mismatches.length} mismatch(es) hard-block Mode [2] (/generalize) due to 0x80073cf2 — safe for Mode [1] (/oobe /shutdown)
              </span>
            </div>
            <div className="divide-y divide-slate-100 border-t border-slate-100">
              {mismatches.map((m) => (
                <div key={m.packageFullName} className="py-2.5">
                  <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                    <span className="font-mono font-medium text-slate-900">{m.packageFullName}</span>
                    <span className="font-mono text-[#DC2626] tabular-nums">
                      {m.reason === 'not-provisioned'
                        ? 'Installed for user only (not provisioned)'
                        : `User ${m.userVersion} > Provisioned ${m.provisionedVersion}`}
                    </span>
                  </div>
                  <p className="mt-1 font-mono text-xs text-slate-600">{m.remediationCommand}</p>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>

      {/* Add package form */}
      <form
        onSubmit={handleAddSubmit}
        className="grid grid-cols-1 gap-3 rounded-lg border border-slate-200 bg-white p-4 md:grid-cols-12 md:items-end"
      >
        <label className="block md:col-span-5">
          <span className="mb-1 block text-xs font-medium text-slate-700">Package Name</span>
          <input
            type="text"
            value={nameInput}
            onChange={(e) => setNameInput(e.target.value)}
            placeholder="e.g. Microsoft.WindowsCalculator"
            className="w-full rounded-md border border-slate-300 px-3 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
          />
        </label>
        <label className="block md:col-span-3">
          <span className="mb-1 block text-xs font-medium text-slate-700">Installed Version</span>
          <input
            type="text"
            value={versionInput}
            onChange={(e) => setVersionInput(e.target.value)}
            placeholder="11.2501.0.0"
            className="w-full rounded-md border border-slate-300 px-3 py-1.5 font-mono text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
          />
        </label>
        <label className="block md:col-span-2">
          <span className="mb-1 block text-xs font-medium text-slate-700">Signature</span>
          <select
            value={signatureInput}
            onChange={(e) => setSignatureInput(e.target.value as AppxUserPackage['signatureKind'])}
            className="w-full rounded-md border border-slate-300 bg-white px-2.5 py-1.5 text-sm text-slate-900 focus:border-[#0067B8] focus:outline-none"
          >
            <option value="Store">Store</option>
            <option value="Developer">Developer</option>
            <option value="Enterprise">Enterprise</option>
            <option value="System">System</option>
          </select>
        </label>
        <div className="md:col-span-2">
          <button
            type="submit"
            className="inline-flex w-full items-center justify-center gap-1.5 rounded-md border border-slate-300 bg-slate-900 px-3 py-2 text-xs font-medium text-white whitespace-nowrap hover:bg-slate-800 transition-colors"
          >
            <Plus className="h-3.5 w-3.5" aria-hidden="true" />
            Add Package
          </button>
        </div>
      </form>

      {/* Package table */}
      <div className="rounded-lg border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 px-4 py-3">
          <span className="text-xs font-medium text-slate-500">
            {filteredPackages.length} user packages · {provisionedPackages.length} provisioned baseline entries
          </span>
          <input
            type="search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Filter packages..."
            aria-label="Filter AppX packages"
            className="w-60 rounded-md border border-slate-300 px-2.5 py-1 text-xs text-slate-900 focus:border-[#0067B8] focus:outline-none"
          />
        </div>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-50 text-slate-500">
                <th className="px-4 py-2.5 font-medium">Package Name</th>
                <th className="px-4 py-2.5 font-medium">User Version</th>
                <th className="px-4 py-2.5 font-medium">Provisioned</th>
                <th className="px-4 py-2.5 font-medium">Scope</th>
                <th className="px-4 py-2.5 font-medium">Status</th>
                <th className="px-4 py-2.5 text-right font-medium">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filteredPackages.map((pkg) => {
                const prov = provisionedPackages.find(
                  (p) => p.displayName.toLowerCase() === pkg.name.toLowerCase()
                );
                const isBad = mismatchSet.has(pkg.packageFullName);
                return (
                  <tr key={pkg.id} className="hover:bg-slate-50/70">
                    <td className="px-4 py-2.5 font-mono text-slate-900">{pkg.name}</td>
                    <td className="px-4 py-2.5 font-mono text-slate-700 tabular-nums">{pkg.version}</td>
                    <td className="px-4 py-2.5 font-mono text-slate-600 tabular-nums">
                      {prov ? prov.version : 'Not provisioned'}
                    </td>
                    <td className="px-4 py-2.5 text-slate-600">
                      {pkg.signatureKind}
                      {pkg.isFramework ? ' · Framework' : ''}
                    </td>
                    <td className="px-4 py-2.5 font-semibold">
                      {isBad ? (
                        <span className="text-[#DC2626]">Mismatch (0x80073cf2)</span>
                      ) : pkg.isFramework ? (
                        <span className="text-slate-500">Skipped (Framework)</span>
                      ) : pkg.signatureKind === 'System' ? (
                        <span className="text-slate-500">Skipped (System)</span>
                      ) : pkg.nonRemovable ? (
                        <span className="text-slate-500">Skipped (Non-Removable)</span>
                      ) : (
                        <span className="text-[#16A34A]">Aligned</span>
                      )}
                    </td>
                    <td className="px-4 py-2.5 text-right">
                      <button
                        type="button"
                        onClick={() => onRemoveUserPackage(pkg.id)}
                        aria-label={`Remove ${pkg.name}`}
                        className="inline-flex items-center gap-1 rounded px-2 py-1 text-xs font-medium text-slate-600 hover:bg-slate-100 hover:text-[#DC2626] transition-colors"
                      >
                        <Trash2 className="h-3.5 w-3.5" aria-hidden="true" />
                        Remove
                      </button>
                    </td>
                  </tr>
                );
              })}
              {filteredPackages.length === 0 && (
                <tr>
                  <td colSpan={6} className="px-4 py-8 text-center text-slate-500">
                    No packages match the current filter.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
};
