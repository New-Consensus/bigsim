import { VERDICT_CONFIG } from "@/lib/parameterData";

interface AuditBadgeProps {
  verdict: string | null;
  lastAudited?: string | null;
}

export function AuditBadge({ verdict, lastAudited }: AuditBadgeProps) {
  if (!verdict) {
    return (
      <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-medium bg-gray-100 text-gray-500 border border-gray-200">
        <span className="w-2 h-2 rounded-full bg-gray-300" />
        Unaudited
      </span>
    );
  }

  const config = VERDICT_CONFIG[verdict];
  if (!config) return null;

  return (
    <span
      className="inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-semibold"
      style={{
        backgroundColor: `${config.color}15`,
        color: config.color,
        border: `1px solid ${config.color}40`,
      }}
      title={lastAudited ? `Last audited: ${lastAudited}` : undefined}
    >
      <span>{config.emoji}</span>
      {config.label}
    </span>
  );
}
