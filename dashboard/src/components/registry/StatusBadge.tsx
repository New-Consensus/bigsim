interface StatusBadgeProps {
  status?: string | null;
  className?: string;
}

const STATUS_CONFIG: Record<string, { label: string; classes: string }> = {
  audited: { label: "Audited", classes: "bg-green-100 text-green-700 border-green-200" },
  assumption: { label: "Assumption", classes: "bg-amber-100 text-amber-700 border-amber-200" },
  stub: { label: "Stub", classes: "bg-gray-100 text-gray-500 border-gray-200" },
  mixed: { label: "Mixed", classes: "bg-orange-100 text-orange-700 border-orange-200" },
};

export function StatusBadge({ status, className = "" }: StatusBadgeProps) {
  const config = status ? (STATUS_CONFIG[status] ?? null) : null;
  const label = config?.label ?? (status ?? "Unknown");
  const classes = config?.classes ?? "bg-gray-100 text-gray-500 border-gray-200";

  return (
    <span
      className={`inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium border ${classes} ${className}`}
    >
      {label}
    </span>
  );
}
