import React, { useState } from 'react';
import { ExternalLink } from 'lucide-react';
import { AuditFinding, OFFICIAL_AUDIT_FINDINGS } from '../data/auditFindings';

type SeverityFilter = 'All' | AuditFinding['severity'];

export const AuditFindingsView: React.FC = () => {
  const [filter, setFilter] = useState<SeverityFilter>('All');

  const items =
    filter === 'All'
      ? OFFICIAL_AUDIT_FINDINGS
      : OFFICIAL_AUDIT_FINDINGS.filter((item) => item.severity === filter);

  const severityColor = (sev: AuditFinding['severity']) => {
    if (sev === 'Critical') return 'text-[#DC2626]';
    if (sev === 'Compatibility') return 'text-[#D97706]';
    return 'text-[#0067B8]';
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4 border-b border-slate-200 pb-4">
        <div>
          <h2 className="text-lg font-semibold text-slate-900">
            Official Microsoft Learn Audit Findings (Windows 10 &amp; 11)
          </h2>
          <p className="mt-0.5 text-sm text-slate-600">
            Official Microsoft Learn verified fixes implemented in v3.1.0 across the modular <code className="text-xs">scripts/components/</code> architecture for Windows 10 and Windows 11.
          </p>
        </div>

        <div className="inline-flex items-center gap-1 rounded-lg bg-slate-100 p-1">
          {(['All', 'Critical', 'Compatibility', 'Hardening'] as SeverityFilter[]).map((tab) => (
            <button
              key={tab}
              type="button"
              onClick={() => setFilter(tab)}
              className={`rounded-md px-3 py-1.5 text-xs font-medium whitespace-nowrap transition-colors ${
                filter === tab
                  ? 'bg-white text-slate-900 shadow-xs'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              {tab}
            </button>
          ))}
        </div>
      </div>

      <div className="divide-y divide-slate-200 rounded-lg border border-slate-200 bg-white">
        {items.map((finding) => (
          <article key={finding.id} className="p-5">
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div>
                <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500">
                  <span className="font-mono font-semibold text-slate-700">{finding.id}</span>
                  <span aria-hidden="true">·</span>
                  <span className={`font-semibold ${severityColor(finding.severity)}`}>
                    {finding.severity}
                  </span>
                  <span aria-hidden="true">·</span>
                  <span>{finding.scope}</span>
                </div>
                <h3 className="mt-1 text-sm font-semibold text-slate-900">{finding.title}</h3>
              </div>

              <a
                href={finding.learnUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1 text-xs font-medium text-[#0067B8] hover:underline whitespace-nowrap"
              >
                {finding.learnReference}
                <ExternalLink className="h-3 w-3" aria-hidden="true" />
              </a>
            </div>

            <p className="mt-2 text-xs leading-relaxed text-slate-600">{finding.summary}</p>
            <p className="mt-2 text-xs leading-relaxed text-slate-800">
              <span className="font-semibold">Implemented Fix:</span> {finding.fix}
            </p>
          </article>
        ))}
      </div>
    </div>
  );
};
