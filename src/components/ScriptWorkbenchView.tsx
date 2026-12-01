import React, { useMemo, useState } from 'react';
import { Check, Copy, Download, FileText } from 'lucide-react';
import { inspectScriptContent } from '../lib/sysprepEngine';
import startScriptRaw from '../../RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd?raw';
import sysprepScriptRaw from '../../Run-Sysprep.cmd?raw';
import commonHelpersRaw from '../../components/Common-Helpers.ps1?raw';
import toolkitLogRaw from '../../components/shared/Toolkit-Log.ps1?raw';
import consoleProgressRaw from '../../components/shared/Toolkit-Activity.ps1?raw';
import scrollbackReplayRaw from '../../components/shared/Toolkit-ScrollbackReplay.ps1?raw';
import osAuditStateRaw from '../../components/Check-OsAndAuditState.ps1?raw';
import autopilotReadinessRaw from '../../components/Check-AutopilotReadiness.ps1?raw';
import offlineNetRaw from '../../components/Check-OfflineNetwork.ps1?raw';
import bitLockerRaw from '../../components/Check-BitLocker.ps1?raw';
import appxParityRaw from '../../components/Check-AppxParity.ps1?raw';
import lockStorePolicyRaw from '../../components/Lock-StorePolicy.ps1?raw';
import decodeErrorsRaw from '../../components/Decode-SysprepErrors.ps1?raw';
import startEntryRaw from '../../components/AuditMode-StartCheck.ps1?raw';
import sysprepEntryRaw from '../../components/AuditMode-SysprepReseal.ps1?raw';
import readmeRaw from '../../README.md?raw';
import changelogRaw from '../../CHANGELOG.md?raw';

type FileKey =
  | 'start'
  | 'sysprep'
  | 'helpers'
  | 'log'
  | 'console'
  | 'scrollback'
  | 'os-audit'
  | 'autopilot'
  | 'network'
  | 'bitlocker'
  | 'appx'
  | 'store-policy'
  | 'decoder'
  | 'start-entry'
  | 'sysprep-entry'
  | 'readme'
  | 'changelog';

interface RepoFile {
  key: FileKey;
  group: 'Orchestrators' | 'Components' | 'Docs';
  label: string;
  path: string;
  expectedEncoding: 'ASCII CRLF' | 'UTF-8 LF';
  content: string;
}

const REPO_FILES: RepoFile[] = [
  {
    key: 'start',
    group: 'Orchestrators',
    label: 'Audit Mode Start Orchestrator (v3.2.0)',
    path: 'RUN-IMMEDIATELY-NO-INTERNET-AUDIT-MODE-START.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: startScriptRaw,
  },
  {
    key: 'sysprep',
    group: 'Orchestrators',
    label: 'Run-Sysprep Orchestrator (v3.2.0)',
    path: 'Run-Sysprep.cmd',
    expectedEncoding: 'ASCII CRLF',
    content: sysprepScriptRaw,
  },
  {
    key: 'helpers',
    group: 'Components',
    label: 'Common-Helpers.ps1',
    path: 'components/Common-Helpers.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: commonHelpersRaw,
  },
  {
    key: 'log',
    group: 'Components',
    label: 'Toolkit-Log.ps1 (shared)',
    path: 'components/shared/Toolkit-Log.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: toolkitLogRaw,
  },
  {
    key: 'console',
    group: 'Components',
    label: 'Toolkit-Activity.ps1 (shared)',
    path: 'components/shared/Toolkit-Activity.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: consoleProgressRaw,
  },
  {
    key: 'scrollback',
    group: 'Components',
    label: 'Toolkit-ScrollbackReplay.ps1 (shared)',
    path: 'components/shared/Toolkit-ScrollbackReplay.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: scrollbackReplayRaw,
  },
  {
    key: 'os-audit',
    group: 'Components',
    label: 'Check-OsAndAuditState.ps1',
    path: 'components/Check-OsAndAuditState.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: osAuditStateRaw,
  },
  {
    key: 'autopilot',
    group: 'Components',
    label: 'Check-AutopilotReadiness.ps1',
    path: 'components/Check-AutopilotReadiness.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: autopilotReadinessRaw,
  },
  {
    key: 'network',
    group: 'Components',
    label: 'Check-OfflineNetwork.ps1',
    path: 'components/Check-OfflineNetwork.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: offlineNetRaw,
  },
  {
    key: 'bitlocker',
    group: 'Components',
    label: 'Check-BitLocker.ps1',
    path: 'components/Check-BitLocker.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: bitLockerRaw,
  },
  {
    key: 'appx',
    group: 'Components',
    label: 'Check-AppxParity.ps1',
    path: 'components/Check-AppxParity.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: appxParityRaw,
  },
  {
    key: 'store-policy',
    group: 'Components',
    label: 'Lock-StorePolicy.ps1',
    path: 'components/Lock-StorePolicy.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: lockStorePolicyRaw,
  },
  {
    key: 'decoder',
    group: 'Components',
    label: 'Decode-SysprepErrors.ps1',
    path: 'components/Decode-SysprepErrors.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: decodeErrorsRaw,
  },
  {
    key: 'start-entry',
    group: 'Components',
    label: 'AuditMode-StartCheck.ps1',
    path: 'components/AuditMode-StartCheck.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: startEntryRaw,
  },
  {
    key: 'sysprep-entry',
    group: 'Components',
    label: 'AuditMode-SysprepReseal.ps1',
    path: 'components/AuditMode-SysprepReseal.ps1',
    expectedEncoding: 'ASCII CRLF',
    content: sysprepEntryRaw,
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
              <optgroup label="Orchestrators (.cmd) — v3.2.0">
                {REPO_FILES.filter((f) => f.group === 'Orchestrators').map((file) => (
                  <option key={file.key} value={file.key}>
                    {file.path}
                  </option>
                ))}
              </optgroup>
              <optgroup label="PowerShell components (components/)">
                {REPO_FILES.filter((f) => f.group === 'Components').map((file) => (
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

        <div className="flex flex-wrap items-center gap-2">
          <a
            href="/docs/Windows11_AuditMode_Sysprep_Guide.pdf"
            download="Windows11_AuditMode_Sysprep_Guide.pdf"
            className="inline-flex items-center gap-1.5 rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors"
          >
            <FileText className="h-3.5 w-3.5 text-[#0067B8]" aria-hidden="true" />
            Download Guide PDF
          </a>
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

      {/* CLI switch quick reference + live encoding verification bar */}
      <div className="space-y-2">
        <div className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded-md border border-slate-200 bg-white px-3.5 py-2 text-xs text-slate-600">
          <span className="font-medium text-slate-900">CLI Switches:</span>
          <span className="font-mono text-slate-700">/NonInteractive</span>
          <span aria-hidden="true">·</span>
          <span className="font-mono text-slate-700">/ForcePS5</span>
          <span aria-hidden="true">·</span>
          <span className="font-mono text-slate-700">/NoLog</span>
          <span aria-hidden="true">·</span>
          <span className="font-mono text-slate-700">/NoWT</span>
          <span aria-hidden="true">·</span>
          <span className="font-mono text-slate-700">/AllowScroll</span>
        </div>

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
              <span
                className={inspection.deprecatedHits.length === 0 ? 'text-[#16A34A]' : 'text-[#DC2626]'}
              >
                {inspection.deprecatedHits.length === 0
                  ? 'Zero Deprecated APIs'
                  : `Deprecated: ${inspection.deprecatedHits.join(', ')}`}
              </span>
            </>
          )}
        </div>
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
