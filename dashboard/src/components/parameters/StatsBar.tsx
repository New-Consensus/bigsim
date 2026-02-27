import type { ParameterData } from "@/lib/parameterData";

interface StatsBarProps {
  data: ParameterData;
}

function Stat({ label, value }: { label: string; value: string | number }) {
  return (
    <div className="text-center">
      <div className="text-2xl font-bold text-[var(--color-ink)]">{value}</div>
      <div className="text-xs text-[var(--nc-dark-50)] mt-0.5">{label}</div>
    </div>
  );
}

export function StatsBar({ data }: StatsBarProps) {
  const audited = data.parameters.filter((p) => p.verdict).length;
  const withSources = data.parameters.filter((p) => p.sources.length > 0).length;
  const auditPct = Math.round((audited / data.totalParams) * 100);
  const sourcePct = Math.round((withSources / data.totalParams) * 100);

  return (
    <div className="flex items-center justify-center gap-8 sm:gap-12 flex-wrap">
      <Stat label="Parameters" value={data.totalParams} />
      <div className="w-px h-8 bg-[var(--color-border)] hidden sm:block" />
      <Stat label="Structs" value={data.structs.length} />
      <div className="w-px h-8 bg-[var(--color-border)] hidden sm:block" />
      <Stat label="Audited" value={`${auditPct}%`} />
      <div className="w-px h-8 bg-[var(--color-border)] hidden sm:block" />
      <Stat label="With Sources" value={`${sourcePct}%`} />
    </div>
  );
}
