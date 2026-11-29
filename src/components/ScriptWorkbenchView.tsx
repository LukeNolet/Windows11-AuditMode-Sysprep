import React, { useMemo, useState } from 'react';
import { Check, Copy, Download } from 'lucide-react';
import { inspectScriptContent } from '../lib/sysprepEngine';
import startScriptRaw from '../../scripts/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd?raw';
import sysprepScriptRaw from '../../scripts/Run-Sysprep.cmd?raw';
import compatStartRaw from '../../scripts/compatibility/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START-24H2-AND-OLDER.cmd?raw';
import compatSysprepRaw from '../../scripts/compatibility/Run-Sysprep-24H2-And-Older.cmd?raw';
import orchestratorRaw from '../../scripts/modules/Invoke-AuditSysprepChecks.ps1?raw';
import commonHelpersRaw from '../../scripts/modules/Common-Helpers.ps1?raw';
import offlineNetRaw from '../../scripts/modules/Check-OfflineNetwork.ps1?raw';
import osEditionRaw from '../../scripts/modules/Check-OsAndEdition.ps1?raw';
import auditIdentityRaw from '../../scripts/modules/Check-AuditIdentity.ps1?raw';
import bitLockerRaw from '../../scripts/modules/Check-BitLocker.ps1?raw';
import servicingRaw from '../../scripts/modules/Check-ServicingAndDisk.ps1?raw';
import appxParityRaw from '../../scripts/modules/Check-AppxParity.ps1?raw';
import firmwareSecRaw from '../../scripts/modules/Check-FirmwareAndSecurity.ps1?raw';
import decodeErrorsRaw from '../../scripts/modules/Decode-SysprepErrors.ps1?raw';
import readmeRaw from '../../README.md?raw';
import changelogRaw from '../../CHANGELOG.md?raw';

type FileKey =
  | 'start'
  | 'sysprep'
  | 'compat-start'
  | 'compat-sysprep'
  | 'orchestrator'
  | 'helpers'
  | 'network'
  | 'os'
  | 'identity'
  | 'bitlocker'
  | 'servicing'
  | 'appx'
  | 'firmware'
  | 'decoder'
  | 'readme'
  | 'changelog';

interface RepoFile {
  key: FileKey;
  group: 'Main25H2' | 'Compat24H2' | 'Modular PS1' | 'Docs';
  label: string;
  path: string;
  expectedEncoding: 'ASCII CRLF' | 'UTF-8 LF';
  content: string;
}

const REPO_FILES: RepoFile[] = [
  {
    key: 'start',
    group: 'Main25H2',
    label: 'Audit Mode Start (Win 11 25H2+ Standalone)',
    path: 'scripts/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: startScriptRaw,
  },
  {
    key: 'sysprep',
    group: 'Main25H2',
    label: 'Run-Sysprep (Win 11 25H2+ Standalone)',
    path: 'scripts/Run-Sysprep.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: sysprepScriptRaw,
  },
  {
    key: 'compat-start',
    group: 'Compat24H2',
    label: 'Audit Mode Start (24H2 & Older Compat Standalone)',
    path: 'scripts/compatibility/RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START-24H2-AND-OLDER.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: compatStartRaw,
  },
  {
    key: 'compat-sysprep',
    group: 'Compat24H2',
    label: 'Run-Sysprep (24H2 & Older Compat Standalone)',
    path: 'scripts/compatibility/Run-Sysprep-24H2-And-Older.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: compatSysprepRaw,
  },
  {
    key: 'orchestrator',
    group: 'Modular PS1',
    label: 'Invoke-AuditSysprepChecks.ps1',
    path: 'scripts/modules/Invoke-AuditSysprepChecks.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: orchestratorRaw,
  },
  {
    key: 'helpers',
    group: 'Modular PS1',
    label: 'Common-Helpers.ps1',
    path: 'scripts/modules/Common-Helpers.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: commonHelpersRaw,
  },
  {
    key: 'network',
    group: 'Modular PS1',
    label: 'Check-OfflineNetwork.ps1',
    path: 'scripts/modules/Check-OfflineNetwork.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: offlineNetRaw,
  },
  {
    key: 'os',
    group: 'Modular PS1',
    label: 'Check-OsAndEdition.ps1',
    path: 'scripts/modules/Check-OsAndEdition.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: osEditionRaw,
  },
  {
    key: 'identity',
    group: 'Modular PS1',
    label: 'Check-AuditIdentity.ps1',
    path: 'scripts/modules/Check-AuditIdentity.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: auditIdentityRaw,
  },
  {
    key: 'bitlocker',
    group: 'Modular PS1',
    label: 'Check-BitLocker.ps1',
    path: 'scripts/modules/Check-BitLocker.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: bitLockerRaw,
  },
  {
    key: 'servicing',
    group: 'Modular PS1',
    label: 'Check-ServicingAndDisk.ps1',
    path: 'scripts/modules/Check-ServicingAndDisk.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: servicingRaw,
  },
  {
    key: 'appx',
    group: 'Modular PS1',
    label: 'Check-AppxParity.ps1',
    path: 'scripts/modules/Check-AppxParity.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: appxParityRaw,
  },
  {
    key: 'firmware',
    group: 'Modular PS1',
    label: 'Check-FirmwareAndSecurity.ps1',
    path: 'scripts/modules/Check-FirmwareAndSecurity.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: firmwareSecRaw,
  },
  {
    key: 'decoder',
    group: 'Modular PS1',
    label: 'Decode-SysprepErrors.ps1',
    path: 'scripts/modules/Decode-SysprepErrors.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: decodeErrorsRaw,
  },
  {
    key: 'readme',
    group: 'Docs',
    label: 'README.md',
    path: 'README.md',
    expectedEncoding: 'UTF-8 LF',
    content: readmeRaw,
  },
  {
    key: 'changelog',
    group: 'Docs',
    label: 'CHANGELOG.md',
    path: 'CHANGELOG.md',
    expectedEncoding: 'UTF-8 LF',
    content: changelogRaw,
  },
];

export const ScriptWorkbenchView: React.FC = () => {
  const [activeKey, setActiveKey] = useState<FileKey>('start');
  const [copied, setCopied] = useState(false);

  const activeFile = REPO_FILES.find((f) => f.key === activeKey) ?? REPO_FILES[0];
  const inspection = useMemo(() => inspectScriptContent(activeFile.content), [activeFile.content]);
  const lines = useMemo(() => activeFile.content.split(/\r?\n/), [activeFile.content]);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(activeFile.content);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      setCopied(false);
    }
  };

  const handleDownload = () => {
    const output =
      activeFile.expectedEncoding === 'ASCII CRLF'
        ? activeFile.content.replace(/\r?\n/g, '\r\n')
        : activeFile.content.replace(/\r\n/g, '\n');
    const blob = new Blob([output], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = activeFile.path.split('/').pop() ?? 'script.txt';
    document.body.appendChild(link);
    link.click();
    link.remove();
    URL.revokeObjectURL(url);
  };

  const isScript = activeFile.expectedEncoding === 'ASCII CRLF';

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-200 pb-4">
        <div className="flex flex-wrap items-center gap-3">
          <label className="flex items-center gap-2 text-xs font-medium text-slate-700">
            <span>File</span>
            <select
              aria-label="Select repository script or document"
              value={activeKey}
              onChange={(e) => setActiveKey(e.target.value as FileKey)}
              className="rounded-md border border-slate-300 bg-white px-3 py-1.5 font-mono text-xs text-slate-900 focus:border-[#0067B8] focus:outline-none"
            >
              <optgroup label="Main Standalone — Win 11 25H2+ (v3.0.0)">
                {REPO_FILES.filter((f) => f.group === 'Main25H2').map((file) => (
                  <option key={file.key} value={file.key}>
                    {file.path}
                  </option>
                ))}
              </optgroup>
              <optgroup label="Compatibility Standalone — Win 10 & Win 11 <= 24H2 (v3.0.0)">
                {REPO_FILES.filter((f) => f.group === 'Compat24H2').map((file) => (
                  <option key={file.key} value={file.key}>
                    {file.path}
                  </option>
                ))}
              </optgroup>
              <optgroup label="Synced Modular Reference Library (scripts/modules)">
                {REPO_FILES.filter((f) => f.group === 'Modular PS1').map((file) => (
                  <option key={file.key} value={file.key}>
                    {file.path}
                  </option>
                ))}
              </optgroup>
              <optgroup label="Documentation">
                {REPO_FILES.filter((f) => f.group === 'Docs').map((file) => (
                  <option key={file.key} value={file.key}>
                    {file.path}
                  </option>
                ))}
              </optgroup>
            </select>
          </label>
        </div>

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={handleCopy}
            className="inline-flex items-center gap-1.5 rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors"
          >
            {copied ? (
              <>
                <Check className="h-3.5 w-3.5 text-[#16A34A]" aria-hidden="true" />
                Copied
              </>
            ) : (
              <>
                <Copy className="h-3.5 w-3.5" aria-hidden="true" />
                Copy Source
              </>
            )}
          </button>
          <button
            type="button"
            onClick={handleDownload}
            className="inline-flex items-center gap-1.5 rounded-md bg-[#0067B8] px-3 py-1.5 text-xs font-medium text-white whitespace-nowrap hover:bg-[#005A9E] transition-colors"
          >
            <Download className="h-3.5 w-3.5" aria-hidden="true" />
            Download ({activeFile.expectedEncoding})
          </button>
        </div>
      </div>

      {/* Live encoding and policy verification bar */}
      <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-600">
        <span className="font-mono font-medium text-slate-900">{activeFile.path}</span>
        <span aria-hidden="true">·</span>
        <span className="font-mono tabular-nums">{inspection.lineCount} lines</span>
        <span aria-hidden="true">·</span>
        <span className="font-mono tabular-nums">
          CRLF {inspection.crlfCount} / LF {inspection.lfOnlyCount}
        </span>
        <span aria-hidden="true">·</span>
        <span
          className={
            isScript && !inspection.isPureAsciiCrlf
              ? 'font-medium text-[#D97706]'
              : 'font-medium text-[#16A34A]'
          }
        >
          {isScript
            ? inspection.isPureAsciiCrlf
              ? 'Pure ASCII + CRLF Verified'
              : `Non-ASCII: ${inspection.nonAsciiChars}, LF-only: ${inspection.lfOnlyCount}`
            : 'UTF-8 LF Documentation'}
        </span>
        {isScript && (
          <>
            <span aria-hidden="true">·</span>
            <span className={inspection.hasStrictMode ? 'text-[#16A34A]' : 'text-[#D97706]'}>
              {inspection.hasStrictMode ? 'StrictMode 2.0' : 'No StrictMode'}
            </span>
            <span aria-hidden="true">·</span>
            <span className={inspection.deprecatedHits.length === 0 ? 'text-[#16A34A]' : 'text-[#DC2626]'}>
              {inspection.deprecatedHits.length === 0
                ? 'Zero Deprecated APIs'
                : `Deprecated: ${inspection.deprecatedHits.join(', ')}`}
            </span>
          </>
        )}
      </div>

      {/* Source code viewer */}
      <div className="overflow-hidden rounded-lg border border-slate-200 bg-white">
        <div className="max-h-[560px] overflow-auto font-mono text-xs leading-relaxed">
          <table className="w-full border-collapse">
            <tbody>
              {lines.map((line, index) => (
                <tr key={index} className="hover:bg-slate-50">
                  <td className="w-12 select-none border-r border-slate-100 bg-slate-50/70 px-3 py-0.5 text-right text-slate-400 tabular-nums">
                    {index + 1}
                  </td>
                  <td className="whitespace-pre px-4 py-0.5 text-slate-800">{line || ' '}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
};
