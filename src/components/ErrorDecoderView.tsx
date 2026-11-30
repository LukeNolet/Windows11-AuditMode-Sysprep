import React, { useMemo, useState } from 'react';
import { ExternalLink, FileWarning, Search } from 'lucide-react';
import { decodeSysprepLog } from '../lib/sysprepEngine';
import { SAMPLE_SETUPERR_LOGS } from '../data/auditFindings';

export const ErrorDecoderView: React.FC = () => {
  const [logText, setLogText] = useState<string>(SAMPLE_SETUPERR_LOGS[0].content);

  const decoded = useMemo(() => decodeSysprepLog(logText), [logText]);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-200 pb-4">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">
            Sysprep Panther setuperr.log HRESULT Decoder
          </h2>
          <p className="mt-0.5 text-sm text-slate-600">
            Paste lines from <code className="text-xs">%WINDIR%\System32\Sysprep\Panther\setuperr.log</code> to diagnose official HRESULT failure codes.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {SAMPLE_SETUPERR_LOGS.map((sample) => (
            <button
              key={sample.label}
              type="button"
              onClick={() => setLogText(sample.content)}
              className="rounded-md border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 whitespace-nowrap hover:bg-slate-50 transition-colors focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#0067B8]"
            >
              {sample.label}
            </button>
          ))}
        </div>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        <div className="rounded-lg border border-slate-200 bg-white p-4 lg:col-span-6">
          <div className="mb-2 flex items-center justify-between">
            <label htmlFor="setuperr-input" className="text-xs font-semibold text-slate-800">
              Log Excerpt Input
            </label>
            <button
              type="button"
              onClick={() => setLogText('')}
              className="text-xs font-medium text-slate-500 hover:text-slate-800"
            >
              Clear
            </button>
          </div>
          <textarea
            id="setuperr-input"
            value={logText}
            onChange={(e) => setLogText(e.target.value)}
            rows={13}
            placeholder="Paste setuperr.log or setupact.log lines containing 0x80073cf2, 0x80310039, 0x80070005, 0x80070020, or 0xC004D307..."
            className="w-full rounded-md border border-slate-300 bg-slate-50 p-3 font-mono text-xs leading-relaxed text-slate-900 focus:border-[#0067B8] focus:bg-white focus:outline-none"
          />
          <p className="mt-2 text-xs text-slate-500">
            Reminder: Never re-run Sysprep on a failed image. Restore a clean VM snapshot or redeploy the base ISO after addressing the root cause.
          </p>
        </div>

        <div className="space-y-4 lg:col-span-6">
          {decoded.length === 0 ? (
            <div className="flex h-full min-h-[240px] flex-col items-center justify-center rounded-lg border border-slate-200 bg-white p-8 text-center">
              <Search className="h-6 w-6 text-slate-400" aria-hidden="true" />
              <h3 className="mt-3 text-sm font-semibold text-slate-900">
                No Known HRESULT Signatures Matched
              </h3>
              <p className="mt-1 max-w-sm text-xs text-slate-500">
                Paste a setuperr.log excerpt or choose one of the sample logs above to inspect official root cause and remediation steps.
              </p>
            </div>
          ) : (
            decoded.map((item) => (
              <article
                key={item.code}
                className="rounded-lg border border-slate-200 bg-white p-5"
              >
                <div className="flex items-start justify-between gap-3">
                  <div className="flex items-center gap-2">
                    <FileWarning className="h-4 w-4 shrink-0 text-[#DC2626]" aria-hidden="true" />
                    <h3 className="text-sm font-semibold text-slate-900">
                      <span className="font-mono text-[#DC2626]">{item.code}</span> · {item.title}
                    </h3>
                  </div>
                  <a
                    href={item.learnUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex shrink-0 items-center gap-1 text-xs font-medium text-[#0067B8] hover:underline whitespace-nowrap"
                  >
                    Microsoft Learn
                    <ExternalLink className="h-3 w-3" aria-hidden="true" />
                  </a>
                </div>

                <p className="mt-2.5 text-xs leading-relaxed text-slate-600">{item.cause}</p>

                <div className="mt-3 rounded-md bg-slate-50 p-3">
                  <p className="text-xs font-semibold text-slate-800">Official Remediation</p>
                  <p className="mt-1 font-mono text-xs leading-relaxed text-slate-700">
                    {item.remediation}
                  </p>
                </div>

                <div className="mt-3 border-t border-slate-100 pt-2.5">
                  <p className="text-xs font-medium text-slate-500">
                    Matched lines ({item.matchedLines.length})
                  </p>
                  <pre className="mt-1 overflow-x-auto font-mono text-[11px] text-slate-600">
                    {item.matchedLines.join('\n')}
                  </pre>
                </div>
              </article>
            ))
          )}
        </div>
      </div>
    </div>
  );
};
