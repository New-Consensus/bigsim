import { DomainBadge } from "./DomainBadge";
import type { StructInfo } from "@/lib/parameterData";

interface StructCardProps {
  struct: StructInfo;
  onClick: () => void;
}

export function StructCard({ struct, onClick }: StructCardProps) {
  const auditPct = struct.paramCount > 0
    ? Math.round((struct.auditedCount / struct.paramCount) * 100)
    : 0;

  return (
    <div className="card cursor-pointer" onClick={onClick}>
      <div className="flex items-start justify-between mb-2">
        <h3 className="font-bold text-sm text-[var(--color-ink)]">{struct.name}</h3>
        <DomainBadge domain={struct.domain} color={struct.domainColor} />
      </div>
      <p className="text-xs text-[var(--nc-dark-50)] mb-3">
        {struct.paramCount} parameter{struct.paramCount !== 1 ? "s" : ""}
      </p>
      <div className="space-y-1">
        <div className="flex items-center justify-between text-xs text-[var(--nc-dark-50)]">
          <span>Audited</span>
          <span>{auditPct}%</span>
        </div>
        <div className="w-full h-1.5 bg-gray-100 rounded-full overflow-hidden">
          <div
            className="h-full rounded-full transition-all"
            style={{
              width: `${auditPct}%`,
              backgroundColor: auditPct === 0 ? "#D1D5DB" : auditPct < 50 ? "#F59E0B" : "#10B981",
            }}
          />
        </div>
      </div>
    </div>
  );
}
