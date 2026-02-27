"use client";

import type { ParameterEntry } from "@/lib/parameterData";
import { AuditBadge } from "./AuditBadge";
import { ScheduleChart } from "./ScheduleChart";

interface ParamDetailProps {
  param: ParameterEntry;
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div>
      <h4 className="text-xs font-bold uppercase tracking-wider text-[var(--nc-dark-50)] mb-2">
        {title}
      </h4>
      {children}
    </div>
  );
}

function ValueCard({ label, value }: { label: string; value: string }) {
  return (
    <div className="bg-[var(--nc-smoke)] rounded-lg px-4 py-3">
      <div className="text-xs text-[var(--nc-dark-50)] mb-0.5">{label}</div>
      <div className="font-mono font-semibold text-sm text-[var(--color-ink)]">{value}</div>
    </div>
  );
}

export function ParamDetail({ param }: ParamDetailProps) {
  return (
    <div className="mt-4 pt-4 border-t border-[var(--color-border)] space-y-5" onClick={(e) => e.stopPropagation()}>
      {/* Meta row */}
      <div className="flex items-center gap-3 flex-wrap text-xs text-[var(--nc-dark-50)]">
        <span>
          Type: <code className="font-mono text-[var(--color-ink)]">{param.type}</code>
        </span>
        <span>&middot;</span>
        <span>
          Units: <code className="font-mono text-[var(--color-ink)]">{param.units}</code>
        </span>
        <span>&middot;</span>
        <span>
          File: <code className="font-mono text-[var(--color-ink)]">{param.sourceFile}</code>
        </span>
      </div>

      {/* Description */}
      <Section title="Description">
        <p className="text-sm text-[var(--color-ink-light)] leading-relaxed">{param.description}</p>
      </Section>

      {/* Value cards */}
      {(param.value1986 !== undefined || param.value !== undefined || param.realIndex2025 !== undefined || param.historicalRange) && (
        <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
          {param.value1986 !== undefined && (
            <ValueCard label="1986 Value" value={String(param.value1986)} />
          )}
          {param.value !== undefined && param.value1986 === undefined && (
            <ValueCard label="Value" value={String(param.value)} />
          )}
          {param.realIndex2025 !== undefined && (
            <ValueCard label="2025 Real Index" value={`${param.realIndex2025}\u00d7`} />
          )}
          {param.historicalRange && (
            <ValueCard label="Historical Range" value={`${param.historicalRange[0]}\u2013${param.historicalRange[1]}\u00d7`} />
          )}
          {param.tolerance !== undefined && (
            <ValueCard label="Tolerance" value={`\u00b1${param.tolerance}`} />
          )}
        </div>
      )}

      {/* Value Note */}
      {(param.valueNote || param.value1986Note || param.calibrationNote) && (
        <Section title="Value Note">
          <p className="text-sm text-[var(--color-ink-light)] leading-relaxed whitespace-pre-line">
            {param.valueNote || param.value1986Note || param.calibrationNote}
          </p>
        </Section>
      )}

      {/* Schedule chart for time-varying params */}
      {param.schedule && param.schedule.length > 0 && (
        <Section title="Schedule">
          <ScheduleChart
            schedule={param.schedule}
            interpolation={param.interpolation}
            units={param.units}
          />
          {param.scheduleNote && (
            <p className="mt-2 text-xs text-[var(--nc-dark-50)] leading-relaxed">{param.scheduleNote}</p>
          )}
        </Section>
      )}

      {/* Impact */}
      {param.impact && (
        <Section title="Impact">
          <p className="text-sm text-[var(--color-ink-light)] leading-relaxed whitespace-pre-line">
            {param.impact}
          </p>
        </Section>
      )}

      {/* Sensitivity */}
      {param.sensitivity && (
        <Section title="Sensitivity">
          <p className="text-sm text-[var(--color-ink-light)] leading-relaxed">{param.sensitivity}</p>
        </Section>
      )}

      {/* Sources */}
      {param.sources.length > 0 && (
        <Section title="Evidence &amp; Sources">
          <ul className="space-y-1">
            {param.sources.map((source, i) => (
              <li key={i} className="text-sm text-[var(--color-ink-light)] flex gap-2">
                <span className="text-[var(--nc-dark-50)] flex-shrink-0">&bull;</span>
                <span>{source}</span>
              </li>
            ))}
          </ul>
        </Section>
      )}

      {/* Cross-references */}
      {(param.linkedRules.length > 0 || param.linkedInvariants.length > 0 || param.linkedFlows.length > 0) && (
        <Section title="Cross-References">
          <div className="flex flex-wrap gap-2">
            {param.linkedRules.map((r) => (
              <code
                key={r}
                className="text-xs bg-blue-50 text-blue-700 px-2 py-1 rounded font-mono"
              >
                {r}
              </code>
            ))}
            {param.linkedFlows.map((f) => (
              <code
                key={f}
                className="text-xs bg-green-50 text-green-700 px-2 py-1 rounded font-mono"
              >
                {f}
              </code>
            ))}
            {param.linkedInvariants.map((inv) => (
              <code
                key={inv}
                className="text-xs bg-amber-50 text-amber-700 px-2 py-1 rounded font-mono"
              >
                {inv}
              </code>
            ))}
          </div>
        </Section>
      )}

      {/* Audit */}
      {param.verdict && (
        <Section title="Audit">
          <div className="flex items-center gap-3 mb-2">
            <AuditBadge verdict={param.verdict} lastAudited={param.lastAudited} />
            {param.lastAudited && (
              <span className="text-xs text-[var(--nc-dark-50)]">
                Last audited: {param.lastAudited}
              </span>
            )}
          </div>
          {param.auditNote && (
            <p className="text-sm text-[var(--color-ink-light)]">{param.auditNote}</p>
          )}
        </Section>
      )}
    </div>
  );
}
